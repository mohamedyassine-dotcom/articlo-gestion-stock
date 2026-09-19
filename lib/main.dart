// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR', null);
  await Firebase.initializeApp();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Articlo',
      theme: theme.currentTheme,
      // AuthGate decides which screen to show based on auth state
      home: const AuthGate(),
    );
  }
}

/// Listens to Firebase auth state and routes accordingly.
/// No manual session management needed.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    switch (auth.status) {
      case AuthStatus.unknown:
        // Firebase is still initializing auth state
        return const SplashScreen();

      case AuthStatus.authenticated:
        // User is logged in → go directly to Home
        return HomeScreen(uid: auth.uid!);

      case AuthStatus.unauthenticated:
        return const LoginScreen();
    }
  }
}