import 'package:flutter/material.dart';

class FluentTheme {
  // Fluent Colors
  static const Color accentColor = Color(0xFF0078D4); // Windows Accent Blue
  static const Color accentHoverColor = Color(0xFF106EBE);
  static const Color accentPressedColor = Color(0xFF005A9E);
  
  static const Color successColor = Color(0xFF107C41); // Excel green / battery good
  static const Color warningColor = Color(0xFFD83B01); // Windows Warning Red/Orange
  static const Color infoColor = Color(0xFF0078D4);
  
  // Dark Theme Colors
  static const Color darkBackground = Color(0xFF202020); // Mica-like dark base
  static const Color darkSurface = Color(0xFF2C2C2C); // Acrylic cards
  static const Color darkSurfaceSecondary = Color(0xFF333333);
  static const Color darkBorder = Color(0xFF404040);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFADADAD);

  // Light Theme Colors
  static const Color lightBackground = Color(0xFFF3F3F3); // Mica-like light base
  static const Color lightSurface = Color(0xFFFFFFFF); // Acrylic cards
  static const Color lightSurfaceSecondary = Color(0xFFE5E5E5);
  static const Color lightBorder = Color(0xFFE0E0E0);
  static const Color lightTextPrimary = Color(0xFF202020);
  static const Color lightTextSecondary = Color(0xFF5F5F5F);

  // Light ThemeData
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: accentColor,
      scaffoldBackgroundColor: lightBackground,
      colorScheme: const ColorScheme.light(
        primary: accentColor,
        secondary: accentColor,
        surface: lightSurface,
        error: warningColor,
      ),
      fontFamily: 'Segoe UI',
      cardTheme: CardThemeData(
        color: lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: lightBorder, width: 1.0),
          borderRadius: BorderRadius.circular(8.0),
        ),
      ),
      switchTheme: _buildSwitchTheme(
        thumbUnselected: lightTextSecondary,
        disabledTrackUnselected: lightSurfaceSecondary.withValues(alpha: 0.5),
        disabledOutline: lightBorder,
        unselectedOutline: const Color(0xFF8A8A8A),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(color: lightTextPrimary, fontWeight: FontWeight.w600, fontSize: 20),
        titleMedium: TextStyle(color: lightTextPrimary, fontWeight: FontWeight.w500, fontSize: 16),
        bodyLarge: TextStyle(color: lightTextPrimary, fontSize: 14),
        bodyMedium: TextStyle(color: lightTextSecondary, fontSize: 13),
      ),
    );
  }

  // Dark ThemeData
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: accentColor,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: accentColor,
        secondary: accentColor,
        surface: darkSurface,
        error: warningColor,
      ),
      fontFamily: 'Segoe UI',
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: darkBorder, width: 1.0),
          borderRadius: BorderRadius.circular(8.0),
        ),
      ),
      switchTheme: _buildSwitchTheme(
        thumbUnselected: darkTextSecondary,
        disabledTrackUnselected: darkSurfaceSecondary.withValues(alpha: 0.5),
        disabledOutline: darkBorder.withValues(alpha: 0.5),
        unselectedOutline: const Color(0xFF8A8A8A),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.w600, fontSize: 20),
        titleMedium: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.w500, fontSize: 16),
        bodyLarge: TextStyle(color: darkTextPrimary, fontSize: 14),
        bodyMedium: TextStyle(color: darkTextSecondary, fontSize: 13),
      ),
    );
  }

  static SwitchThemeData _buildSwitchTheme({
    required Color thumbUnselected,
    required Color disabledTrackUnselected,
    required Color disabledOutline,
    required Color unselectedOutline,
  }) {
    return SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.disabled)) {
          return states.contains(WidgetState.selected)
              ? Colors.white.withValues(alpha: 0.65)
              : thumbUnselected.withValues(alpha: 0.38);
        }
        if (states.contains(WidgetState.selected)) return Colors.white;
        return thumbUnselected;
      }),
      trackColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.disabled)) {
          return states.contains(WidgetState.selected)
              ? accentColor.withValues(alpha: 0.35)
              : disabledTrackUnselected;
        }
        if (states.contains(WidgetState.selected)) return accentColor;
        return Colors.transparent;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.disabled)) {
          return states.contains(WidgetState.selected)
              ? Colors.transparent
              : disabledOutline;
        }
        if (states.contains(WidgetState.selected)) return Colors.transparent;
        return unselectedOutline;
      }),
    );
  }

  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Context-aware WCAG AA contrast-safe accent color.
  static Color accentColorFor(BuildContext context) =>
      _isDark(context) ? const Color(0xFF4CC2FF) : const Color(0xFF005A9E);

  /// Context-aware WCAG AA contrast-safe success color.
  static Color successColorFor(BuildContext context) =>
      _isDark(context) ? const Color(0xFF6CCB5F) : const Color(0xFF107C41);

  /// Context-aware WCAG AA contrast-safe warning color.
  static Color warningColorFor(BuildContext context) =>
      _isDark(context) ? const Color(0xFFFF6B4A) : const Color(0xFFC43100);

  /// Context-aware secondary text color.
  static Color secondaryTextColor(BuildContext context) =>
      _isDark(context) ? darkTextSecondary : lightTextSecondary;

  // Acrylic card-like styling helper
  static BoxDecoration cardDecoration(BuildContext context) {
    final isDark = _isDark(context);
    return BoxDecoration(
      color: isDark ? darkSurface : lightSurface,
      border: Border.all(
        color: isDark ? darkBorder : lightBorder,
        width: 1.0,
      ),
      borderRadius: BorderRadius.circular(8.0),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  // Inner border effect (Fluent look)
  static BoxDecoration fluentCardDecoration(BuildContext context, {bool isSelected = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isSelected
          ? (isDark ? accentColor.withValues(alpha: 0.1) : accentColor.withValues(alpha: 0.08))
          : (isDark ? darkSurface : lightSurface),
      border: Border.all(
        color: isSelected
            ? accentColor
            : (isDark ? darkBorder : lightBorder),
        width: 1.2,
      ),
      borderRadius: BorderRadius.circular(8.0),
      boxShadow: isSelected
          ? [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.15),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ]
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
    );
  }
}
