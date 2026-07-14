import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

/// App-wide theme configuration.
/// Matches the parchment and gold aesthetic of the Quran Reading screens,
/// and provides a corresponding soothing dark mode.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: const Color(0xFF40916C), // _kDividerGold
      onPrimary: const Color(0xFFD8F3DC), 
      secondary: const Color(0xFF2D6A4F), // _kAyahNumBg
      onSecondary: const Color(0xFFD8F3DC), // _kAyahNumFg
      surface: const Color(0xFFD8F3DC), // _kPageBg
      onSurface: const Color(0xFF081C15), // _kArabicText
      surfaceContainerHighest: const Color(0xFFB7E4C7), // _kHighlight
      onSurfaceVariant: const Color(0xFF1B4332), // _kUrduText
      outlineVariant: const Color(0xFF95D5B2), // _kPageLines
      error: Colors.red.shade700,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1.5,
        space: 1.5,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
      ),
      fontFamily: 'Amiri',
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: SharedAxisPageTransitionsBuilder(
            transitionType: SharedAxisTransitionType.horizontal,
          ),
          TargetPlatform.iOS: SharedAxisPageTransitionsBuilder(
            transitionType: SharedAxisTransitionType.horizontal,
          ),
        },
      ),
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: const Color(0xFF52B788), // bright mint gold equivalent
      onPrimary: const Color(0xFF081C15),
      secondary: const Color(0xFF40916C), // medium green for badges
      onSecondary: const Color(0xFFD8F3DC), // light parchment for badge text
      surface: const Color(0xFF081C15), // deep black-green parchment
      onSurface: const Color(0xFFD8F3DC), // light parchment text
      surfaceContainerHighest: const Color(0xFF1B4332), // subtle green highlight
      onSurfaceVariant: const Color(0xFF95D5B2), // soft green for Urdu
      outlineVariant: const Color(0xFF1B4332), // deep ruled lines
      error: Colors.red.shade400,
      onError: Colors.black,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1.5,
        space: 1.5,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
      ),
      fontFamily: 'Amiri',
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: SharedAxisPageTransitionsBuilder(
            transitionType: SharedAxisTransitionType.horizontal,
          ),
          TargetPlatform.iOS: SharedAxisPageTransitionsBuilder(
            transitionType: SharedAxisTransitionType.horizontal,
          ),
        },
      ),
    );
  }
}
