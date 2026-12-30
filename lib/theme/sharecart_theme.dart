import 'package:flutter/material.dart';

class ShareCartColors {
  static const primary = Color(0xFF2E7D62);
  static const primaryDark = Color(0xFF1F5E49);
  static const mint = Color(0xFFDDF3E8);
  static const secondary = Color(0xFFFF9F43);
  static const teal = Color(0xFF168C8C);
  static const background = Color(0xFFF7F8F3);
  static const text = Color(0xFF19323C);
  static const muted = Color(0xFF66777F);
  static const error = Color(0xFFD64545);
}

class ShareCartTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: ShareCartColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: ShareCartColors.primary,
      onPrimary: Colors.white,
      secondary: ShareCartColors.secondary,
      error: ShareCartColors.error,
      surface: Colors.white,
      onSurface: ShareCartColors.text,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: ShareCartColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: ShareCartColors.background,
        foregroundColor: ShareCartColors.text,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: ShareCartColors.text,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: ShareCartColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: ShareCartColors.primary,
          side: const BorderSide(color: ShareCartColors.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: ShareCartColors.primary,
            width: 1.5,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: ShareCartColors.mint,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontWeight:
                states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
          ),
        ),
      ),
      dividerColor: Colors.grey.shade200,
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          color: ShareCartColors.text,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: TextStyle(
          color: ShareCartColors.text,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: ShareCartColors.text,
          fontWeight: FontWeight.w700,
        ),
        bodyMedium: TextStyle(color: ShareCartColors.text),
        bodySmall: TextStyle(color: ShareCartColors.muted),
      ),
    );
  }

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: ShareCartColors.primary,
      brightness: Brightness.dark,
    ),
  );
}
