import 'package:flutter/material.dart';

abstract final class FinanceTheme {
  static const petrol = Color(0xFF123F3C);
  static const ivory = Color(0xFFFAF7EF);
  static const ochre = Color(0xFFB47826);
  static const lightOchre = Color(0xFFF2CC8B);

  static final light = _buildLight();

  static ThemeData _buildLight() {
    final colors = ColorScheme.fromSeed(
      seedColor: petrol,
      primary: petrol,
      onPrimary: ivory,
      primaryContainer: const Color(0xFFDAEAE1),
      onPrimaryContainer: const Color(0xFF143E37),
      secondary: const Color(0xFF835219),
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFF6E5C6),
      onSecondaryContainer: const Color(0xFF56350E),
      surface: ivory,
      surfaceContainerLowest: const Color(0xFFFFFDFA),
      surfaceContainerLow: const Color(0xFFF8F3E9),
      surfaceContainer: const Color(0xFFF1EBDD),
      surfaceContainerHigh: const Color(0xFFEBE5D8),
      surfaceContainerHighest: const Color(0xFFE5DED0),
      onSurface: const Color(0xFF1D2D28),
      onSurfaceVariant: const Color(0xFF47574F),
      outline: const Color(0xFF777D70),
      outlineVariant: const Color(0xFFD9D2C3),
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.outline),
    );

    return ThemeData(
      colorScheme: colors,
      scaffoldBackgroundColor: ivory,
      appBarTheme: const AppBarThemeData(
        backgroundColor: ivory,
        foregroundColor: petrol,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceContainerLowest,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surfaceContainerLowest,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: petrol, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surfaceContainerLow,
        indicatorColor: colors.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            color: selected
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: 0,
          );
        }),
      ),
    );
  }
}
