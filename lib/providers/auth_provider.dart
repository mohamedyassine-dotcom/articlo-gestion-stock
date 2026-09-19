// lib/providers/auth_provider.dart
//
// Reactive wrapper around FirebaseAuth state.
// Screens listen to this instead of calling FirebaseAuth directly.
//
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    // Listen to Firebase auth state changes globally
    _subscription = AuthService.instance.authStateChanges.listen(_onAuthChanged);
  }

  late final StreamSubscription<User?> _subscription;

  AuthStatus _status = AuthStatus.unknown;
  User?      _user;

  AuthStatus get status      => _status;
  User?      get currentUser => _user;
  String?    get uid         => _user?.uid;
  bool       get isLoggedIn  => _status == AuthStatus.authenticated;

  void _onAuthChanged(User? user) {
    _user   = user;
    _status = user != null
        ? AuthStatus.authenticated
        : AuthStatus.unauthenticated;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}