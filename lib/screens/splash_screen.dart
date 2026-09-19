import 'package:flutter/material.dart';

// ✅ CORRIGÉ : `dart:async` (Timer) et l'import de login_screen.dart ont été
// retirés car ils ne sont plus utilisés — voir explication ci-dessous.

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  // ✅ CORRIGÉ (BUG LOGIQUE) :
  //
  // Avant, ce widget lançait lui-même, après 3 secondes, un
  // `Navigator.pushReplacement(... LoginScreen())`, indépendamment de l'état
  // réel de connexion Firebase.
  //
  // Or `AuthGate` (dans main.dart) est l'unique route initiale de l'appli et
  // affiche déjà SplashScreen / LoginScreen / HomeScreen de façon réactive,
  // selon `AuthProvider.status`. Le `pushReplacement` de SplashScreen
  // remplaçait CETTE route initiale (celle qui contient AuthGate) par une
  // nouvelle route contenant uniquement LoginScreen — ce qui détruit
  // AuthGate.
  //
  // Conséquence concrète : si la résolution de l'état Firebase (normalement
  // quasi instantanée, mais pouvant dépasser 3s sur un réseau lent ou un
  // démarrage à froid) prenait plus de 3 secondes, AuthGate disparaissait de
  // l'arbre de widgets AVANT même de savoir si l'utilisateur était connecté.
  // Résultat : un utilisateur déjà connecté pouvait rester bloqué sur
  // LoginScreen indéfiniment (plus personne n'écoutait les changements
  // d'état pour le rediriger vers HomeScreen), et login_screen.dart suppose
  // justement — dans son commentaire — que "AuthGate... redirige
  // automatiquement", ce qui devenait faux.
  //
  // La correction : SplashScreen n'a plus besoin de naviguer lui-même.
  // AuthGate se charge déjà de basculer automatiquement vers LoginScreen ou
  // HomeScreen dès que `AuthStatus` change. SplashScreen redevient un simple
  // écran d'attente passif, affiché uniquement tant que `AuthStatus.unknown`.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color(0xFF8E24AA),
              Color(0xFF6200EE),
              Color(0xFF4A00E0),
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/logo.png',
              height: 280,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 30),
            const Text(
              "Gestion Articles",
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 2,
                shadows: [
                  Shadow(
                    blurRadius: 15,
                    color: Colors.black38,
                    offset: Offset(0, 5),
                  )
                ],
              ),
            ),
            const SizedBox(height: 80),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              strokeWidth: 3,
            ),
          ],
        ),
      ),
    );
  }
}