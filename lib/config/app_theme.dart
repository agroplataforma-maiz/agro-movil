import 'package:flutter/material.dart';

class AppTheme {
  static const verdeCultivo = Color(0xFF1F5A3A);
  static const Color tierra = Color(0xFFF4EFE4);
  static const Color doradoMaiz = Color(0xFFD4A73A);

  static ThemeData claro = ThemeData(
    brightness: Brightness.light,
    useMaterial3: true,

    scaffoldBackgroundColor: tierra,

    colorScheme:
        ColorScheme.fromSeed(
          seedColor: verdeCultivo,
          brightness: Brightness.light,
        ).copyWith(
          primary: verdeCultivo,
          secondary: doradoMaiz,
          surface: Colors.white,
        ),

    appBarTheme: const AppBarTheme(
      backgroundColor: verdeCultivo,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),

    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: verdeCultivo, width: 2),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: verdeCultivo,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: doradoMaiz,
      foregroundColor: Colors.white,
    ),

    dividerTheme: DividerThemeData(color: Colors.grey.shade300),
  );

  static ThemeData oscuro = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,

    scaffoldBackgroundColor: const Color(0xFF121814),

    colorScheme:
        ColorScheme.fromSeed(
          seedColor: verdeCultivo,
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFF6FA889),
          secondary: doradoMaiz,
          surface: const Color(0xFF1B241E),
        ),

    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1B241E),
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),

    cardTheme: CardThemeData(
      color: const Color(0xFF1B241E),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1B241E),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF39453D)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6FA889), width: 2),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: verdeCultivo,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: doradoMaiz,
      foregroundColor: Colors.white,
    ),

    dividerTheme: const DividerThemeData(color: Color(0xFF39453D)),
  );
}
