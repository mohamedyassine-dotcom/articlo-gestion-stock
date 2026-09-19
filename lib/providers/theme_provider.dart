import 'package:flutter/material.dart';

class ThemeProvider with ChangeNotifier {
  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  ThemeData get currentTheme {
    return _isDarkMode 
      ? ThemeData.dark().copyWith(
          primaryColor: const Color(0xFF6200EE),
          colorScheme: const ColorScheme.dark(primary: Color(0xFFBB86FC)),
        ) 
      : ThemeData.light().copyWith(
          primaryColor: const Color(0xFF6200EE),
          appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF6200EE)),
        );
  }
}