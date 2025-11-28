import 'package:flutter/material.dart';

class AppTheme {
  // Main Theme Colors (Modern Blue Palette)
  static const Color primaryBlue = Color(0xFF007AFF); // Brighter blue
  static const Color lightBlue = Color(0xFF5AC8FA); // Lighter accent blue
  static const Color veryLightBlue = Color(0xFFEBF5FF); // Softer background blue
  static const Color darkBlueText = Color(0xFF0A2540); // Darker blue for text
  static const Color subtleBlueText = Color(0xFF6B778C); // Softer blue-grey text

  // Period Tracker Colors (Modern Pink Palette)
  static const Color primaryPink = Color(0xFFFF2D55); // Brighter pink
  static const Color lightPink = Color(0xFFFF95B0); // Lighter accent pink
  static const Color veryLightPink = Color(0xFFFFF0F3); // Softer background pink
  static const Color darkPinkText = Color(0xFF4D0A1A); // Darker pink for text
  static const Color subtlePinkText = Color(0xFFAC6B7E); // Softer pink-grey text

  // Common Colors
  static const Color white = Colors.white;
  static const Color black = Colors.black;
  static const Color lightGrey = Color(0xFFF2F2F7);
  static const Color mediumGrey = Color(0xFFE5E5EA);
  static const Color darkGreyText = Color(0xFF3A3A3C);

  // Glassmorphism Properties
  static const double blurSigma = 8.0;
  static const double containerOpacity = 0.65;
  static const double borderOpacity = 0.2;

  // Text Styles
  static const TextStyle displayStyle = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.bold,
    color: darkBlueText,
    letterSpacing: 0.4,
  );

  static const TextStyle headingStyle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: darkBlueText,
    letterSpacing: 0.25,
  );

  static const TextStyle subheadingStyle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600, // Semi-bold
    color: darkBlueText,
    letterSpacing: 0.2,
  );

  static const TextStyle bodyStyle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.normal,
    color: darkGreyText,
    height: 1.5, // Line height
  );

  static const TextStyle captionStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.normal,
    color: subtleBlueText,
  );

  // Base Theme Data
  static ThemeData _baseTheme(ColorScheme colorScheme, Color focusColor, Color subtleTextColor) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent, // Fully transparent for gradient background
        elevation: 0,
        titleTextStyle: headingStyle.copyWith(color: colorScheme.primary, fontSize: 20),
        iconTheme: IconThemeData(color: colorScheme.primary, size: 24),
      ),
      cardTheme: ThemeData().cardTheme.copyWith(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20), // Smoother radius
        ),
        color: Colors.transparent, // Base card is transparent for glass effect
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface.withOpacity(0.5), // Use surface color for fill
        hintStyle: bodyStyle.copyWith(color: subtleTextColor),
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: focusColor, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: subheadingStyle.copyWith(color: white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.primary,
          textStyle: subheadingStyle.copyWith(fontSize: 16),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.primary.withOpacity(0.1),
        labelStyle: bodyStyle.copyWith(color: colorScheme.primary, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: mediumGrey,
        linearMinHeight: 6,
      ),
    );
  }

  // Main app theme (blue and white)
  static ThemeData lightTheme = _baseTheme(
    const ColorScheme.light(
      primary: primaryBlue,
      secondary: lightBlue, // Use light grey for background
      surface: white,       // Use white for surfaces like cards before glass
      onPrimary: white,
      onSecondary: black,
      onSurface: darkGreyText,
      error: Colors.redAccent,
      onError: white,
    ),
    primaryBlue,
    subtleBlueText,
  );

  // Period tracker theme (pink and white)
  static ThemeData periodTrackerTheme = _baseTheme(
    const ColorScheme.light(
      primary: primaryPink,
      secondary: lightPink,   // Consistent light grey background
      surface: white,          // White surface
      onPrimary: white,
      onSecondary: black,
      onSurface: darkGreyText,
      error: Colors.redAccent,
      onError: white,
    ),
    primaryPink,
    subtlePinkText,
  ).copyWith(
    // Customize text styles for pink theme if needed
    textTheme: ThemeData.light().textTheme.copyWith(
          displayLarge: displayStyle.copyWith(color: darkPinkText),
          headlineMedium: headingStyle.copyWith(color: darkPinkText),
          titleMedium: subheadingStyle.copyWith(color: darkPinkText),
          bodyMedium: bodyStyle.copyWith(color: darkGreyText), // Keep body text consistent
          labelLarge: subheadingStyle.copyWith(color: white, fontWeight: FontWeight.bold, fontSize: 16), // Button text
          bodySmall: captionStyle.copyWith(color: subtlePinkText),
        ).apply(fontFamily: 'YourCustomFont'), // Optional: Apply a custom font
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: headingStyle.copyWith(color: primaryPink, fontSize: 20),
      iconTheme: const IconThemeData(color: primaryPink, size: 24),
    ),
  );

  // Refined Glassmorphism Decoration
  static BoxDecoration glassDecoration({
    required Color color,
    double borderRadius = 20,
    bool isDense = false,
  }) {
    return BoxDecoration(
      color: color.withOpacity(isDense ? 0.1 : 0.05), // Very subtle base color
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: white.withOpacity(borderOpacity),
        width: 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: black.withOpacity(0.05), // Softer shadow
          blurRadius: 12,
          spreadRadius: 0,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  // Method to get background decoration
  static BoxDecoration getBackgroundDecoration(BuildContext context, {ThemeData? themeOverride}) {
    // Use the override theme if provided, otherwise use the context's theme
    final theme = themeOverride ?? Theme.of(context);
    final isPink = theme.colorScheme.primary == primaryPink;

    // Define slightly richer base colors for gradients
    final Color baseColor1 = isPink ? white : white;
    final Color baseColor2 = isPink ? veryLightPink.withOpacity(0.9) : veryLightBlue.withOpacity(0.9);
    final Color accentColor = isPink ? lightPink.withOpacity(0.6) : lightBlue.withOpacity(0.6);
    final Color deepAccent = isPink ? primaryPink.withOpacity(0.2) : primaryBlue.withOpacity(0.15);

    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          baseColor1,
          baseColor2,
          accentColor,
          deepAccent,
        ],
        stops: const [0.0, 0.35, 0.75, 1.0],
      ),
    );
  }
} 