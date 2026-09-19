// lib/services/auth_service.dart
//
// Centralized Firebase Authentication service.
// All auth logic lives here — screens never touch FirebaseAuth directly.
//
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Typed result so callers know what happened without catching exceptions.
class AuthResult {
  final bool success;
  final String? errorMessage;
  final User?   user;

  const AuthResult._({required this.success, this.errorMessage, this.user});

  factory AuthResult.ok(User user)         => AuthResult._(success: true,  user: user);
  // ✅ CORRIGÉ : nouveau constructeur pour un succès "sans utilisateur"
  // (ex: reset de mot de passe, où il n'y a pas forcément de session active).
  // Évite d'avoir à simuler un User via une astuce exception/catch.
  factory AuthResult.okNoUser()            => const AuthResult._(success: true);
  factory AuthResult.fail(String message)  => AuthResult._(success: false, errorMessage: message);
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth     _auth  = FirebaseAuth.instance;
  final FirebaseFirestore _db   = FirebaseFirestore.instance;

  // ── Current user (nullable) ────────────────────────────────────────
  User? get currentUser => _auth.currentUser;

  /// Stream of auth state changes — listen in AuthProvider.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ── Sign Up ────────────────────────────────────────────────────────
  Future<AuthResult> register({
    required String email,
    required String password,
    required String prenom,
    required String nom,
    required String tel,
    required String nomVille,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email:    email.trim().toLowerCase(),
        password: password,
      );

      final user = credential.user!;

      // Update display name in Firebase Auth profile
      await user.updateDisplayName('$prenom $nom');

      // Send email verification
      await user.sendEmailVerification();

      // Create Firestore profile — keyed by uid, NOT email
      //
      // ✅ CORRIGÉ : cette écriture est maintenant isolée dans son propre
      // try/catch. Avant, si elle échouait (ex: coupure réseau juste après
      // la création du compte Auth), toute la méthode register() renvoyait
      // une erreur générique alors que le compte Auth existait déjà bel et
      // bien — l'utilisateur se retrouvait avec un compte "fantôme" sans
      // profil Firestore, et ProfileScreen restait bloqué en chargement
      // infini. Maintenant : si l'écriture du profil échoue ici, la
      // création de compte est quand même considérée réussie (le compte
      // Auth est valide), et ensureProfileDocument() (appelée depuis
      // ProfileScreen) se chargera de créer le profil manquant au prochain
      // affichage.
      try {
        await _db.collection('Vendeurs').doc(user.uid).set({
          'uid'             : user.uid,
          'email'           : email.trim().toLowerCase(),
          'prenom'          : prenom.trim(),
          'nom'             : nom.trim(),
          'tel'             : tel.trim(),
          'nomVille'        : nomVille,
          'photoUrl'        : _generateAvatar(email),
          'dateInscription' : FieldValue.serverTimestamp(),
          // No password stored — Firebase Auth handles it securely
        });
      } catch (e) {
        debugPrint('[AuthService.register] Profil Firestore non créé (sera recréé automatiquement) : $e');
      }

      return AuthResult.ok(user);
    } on FirebaseAuthException catch (e) {
      return AuthResult.fail(_authErrorMessage(e.code));
    } catch (e) {
      debugPrint('[AuthService.register] $e');
      return AuthResult.fail('Une erreur inattendue s\'est produite.');
    }
  }

  // ── Sign In ────────────────────────────────────────────────────────
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email:    email.trim().toLowerCase(),
        password: password,
      );
      return AuthResult.ok(credential.user!);
    } on FirebaseAuthException catch (e) {
      return AuthResult.fail(_authErrorMessage(e.code));
    } catch (e) {
      debugPrint('[AuthService.login] $e');
      return AuthResult.fail('Une erreur inattendue s\'est produite.');
    }
  }

  // ── Sign Out ───────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // ── Password Reset ─────────────────────────────────────────────────
  //
  // ✅ CORRIGÉ : l'ancienne version faisait
  //   `AuthResult.ok(_auth.currentUser ?? (throw Exception('no user')))`
  // Or, sendPasswordResetEmail() n'exige PAS d'utilisateur connecté (c'est
  // justement fait pour un utilisateur qui a oublié son mot de passe et
  // n'est PAS connecté). Donc `_auth.currentUser` est quasi systématiquement
  // null ici, ce qui déclenchait le throw à chaque appel réussi — capté
  // par le catch générique qui renvoyait success:true quand même. Le
  // résultat final était correct, mais par un chemin fragile et trompeur
  // (une exception utilisée comme flux de contrôle normal). Simplifié
  // ci-dessous, avec le même comportement observable : ne jamais confirmer
  // si un email existe ou non, pour des raisons de sécurité.
  Future<AuthResult> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
      return AuthResult.okNoUser();
    } on FirebaseAuthException catch (e) {
      return AuthResult.fail(_authErrorMessage(e.code));
    } catch (_) {
      // Ne jamais confirmer/infirmer l'existence d'un compte (sécurité).
      return AuthResult.okNoUser();
    }
  }

  // ── Update profile field in Firestore ─────────────────────────────
  //
  // ✅ CORRIGÉ : `.update()` lève une exception si le document n'existe pas.
  // `.set(..., SetOptions(merge: true))` crée le document s'il n'existe
  // pas, et fusionne les champs s'il existe déjà — donc plus robuste face
  // à un profil manquant (voir ensureProfileDocument ci-dessous).
  Future<void> updateProfile(Map<String, dynamic> fields) async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    await _db.collection('Vendeurs').doc(uid).set(fields, SetOptions(merge: true));
  }

  // ── Recrée le profil Firestore s'il est manquant ───────────────────
  //
  // ✅ AJOUTÉ : couvre le cas où un utilisateur Firebase Auth existe mais
  // où son document `Vendeurs/{uid}` a été supprimé (ou n'a jamais été
  // créé suite à une erreur réseau pendant l'inscription). Sans ça,
  // ProfileScreen et HomeScreen restaient bloqués indéfiniment sur un
  // indicateur de chargement.
  Future<void> ensureProfileDocument() async {
    final user = currentUser;
    if (user == null) return;

    final docRef = _db.collection('Vendeurs').doc(user.uid);
    final snap = await docRef.get();
    if (snap.exists) return;

    await docRef.set({
      'uid'             : user.uid,
      'email'           : user.email ?? '',
      'prenom'          : '',
      'nom'             : '',
      'tel'             : '',
      'nomVille'        : '',
      'photoUrl'        : _generateAvatar(user.email ?? user.uid),
      'dateInscription' : FieldValue.serverTimestamp(),
    });
  }

  // ── Helpers ────────────────────────────────────────────────────────
  String _generateAvatar(String email) =>
      'https://api.dicebear.com/7.x/avataaars/png?seed=${email.trim().toLowerCase()}';

  /// Maps Firebase error codes to user-friendly French messages.
  String _authErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'Aucun compte associé à cet email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email ou mot de passe incorrect.';
      case 'email-already-in-use':
        return 'Cet email est déjà utilisé.';
      case 'weak-password':
        return 'Mot de passe trop faible (6 caractères minimum).';
      case 'invalid-email':
        return 'Format d\'email invalide.';
      case 'user-disabled':
        return 'Ce compte a été désactivé.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez dans quelques minutes.';
      case 'network-request-failed':
        return 'Pas de connexion internet.';
      default:
        return 'Erreur d\'authentification ($code).';
    }
  }
}