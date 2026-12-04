import 'package:material_ui/material_ui.dart';

class RentEasyTypography {
  RentEasyTypography._();

  static const headingFontFamily = 'Plus Jakarta Sans';
  static const bodyFontFamily = 'Instrument Sans';
  static const codeFontFamily = 'Source Code Pro';

  static const textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: headingFontFamily,
      fontSize: 36,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.75,
    ),
    displayMedium: TextStyle(
      fontFamily: headingFontFamily,
      fontSize: 32,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
    ),
    displaySmall: TextStyle(
      fontFamily: headingFontFamily,
      fontSize: 28,
      fontWeight: FontWeight.w700,
    ),
    headlineLarge: TextStyle(
      fontFamily: headingFontFamily,
      fontSize: 24,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
    ),
    headlineMedium: TextStyle(
      fontFamily: headingFontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
    ),
    headlineSmall: TextStyle(
      fontFamily: headingFontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    ),
    titleLarge: TextStyle(
      fontFamily: headingFontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
    ),
    titleMedium: TextStyle(
      fontFamily: headingFontFamily,
      fontSize: 17,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: TextStyle(
      fontFamily: headingFontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: TextStyle(
      fontFamily: bodyFontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w400,
    ),
    bodyMedium: TextStyle(
      fontFamily: bodyFontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w400,
    ),
    bodySmall: TextStyle(
      fontFamily: bodyFontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w400,
    ),
    labelLarge: TextStyle(
      fontFamily: bodyFontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
    labelMedium: TextStyle(
      fontFamily: bodyFontFamily,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.1,
    ),
    labelSmall: TextStyle(
      fontFamily: bodyFontFamily,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
    ),
  );

  static const code = TextStyle(
    fontFamily: codeFontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 12,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const tabularNumbers = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const heroAmount = TextStyle(
    fontFamily: headingFontFamily,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
