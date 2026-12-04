import 'package:material_ui/material_ui.dart';

import 'rent_easy_typography.dart';

class RentEasyTheme {
  RentEasyTheme._();

  static const primary = Color(0xFF004AC6);
  static const onPrimary = Colors.white;
  static const ink = Color(0xFF111827);
  static const muted = Color(0xFF666C7A);
  static const neutralInk = Color(0xFF374151);
  static const outline = Color(0xFFE2E5EB);
  static const surface = Colors.white;
  static const canvas = Color(0xFFF6F7F9);
  static const fieldFill = Color(0xFFF1F3F5);
  static const neutralContainer = Color(0xFFECEEF2);
  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFEE2E2);
  static const onErrorContainer = Color(0xFF991B1B);
  static const successContainer = Color(0xFFDCFCE7);
  static const onSuccessContainer = Color(0xFF166534);
  static const warningContainer = Color(0xFFFEF3C7);
  static const onWarningContainer = Color(0xFF92400E);
  static const infoContainer = Color(0xFFDBEAFE);
  static const onInfoContainer = Color(0xFF1E40AF);

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(seedColor: primary)
        .copyWith(primary: primary, onPrimary: onPrimary, error: error);
    final buttonShape = const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(999)),
    );
    final buttonSize = const Size(48, 48);

    return ThemeData(
      colorScheme: colorScheme,
      fontFamily: RentEasyTypography.bodyFontFamily,
      textTheme: RentEasyTypography.textTheme,
      useMaterial3: true,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: buttonSize,
          backgroundColor: primary,
          foregroundColor: onPrimary,
          disabledBackgroundColor: neutralContainer,
          disabledForegroundColor: muted,
          textStyle: RentEasyTypography.textTheme.labelLarge,
          shape: buttonShape,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          backgroundColor: primary,
          foregroundColor: onPrimary,
          disabledBackgroundColor: neutralContainer,
          disabledForegroundColor: muted,
          textStyle: RentEasyTypography.textTheme.labelLarge,
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          backgroundColor: surface,
          foregroundColor: primary,
          disabledBackgroundColor: neutralContainer,
          disabledForegroundColor: muted,
          side: const BorderSide(color: outline),
          textStyle: RentEasyTypography.textTheme.labelLarge,
          shape: buttonShape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        hintStyle: RentEasyTypography.textTheme.bodyMedium?.copyWith(
          color: muted,
        ),
        errorStyle: RentEasyTypography.textTheme.labelSmall?.copyWith(
          color: error,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error, width: 2),
        ),
      ),
    );
  }
}
