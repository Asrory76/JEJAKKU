import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Tipografi berdasarkan docs/DESIGN-uber.md.
/// Menggunakan Inter sebagai substitusi open-source untuk UberMove (display,
/// weight 700 dengan stylistic set ss01) dan UberMoveText (body/button,
/// weight 400 / 500). Semua display/judul menggunakan sentence-case dengan
/// tracking netral (letterSpacing: 0).
abstract final class AppTypography {
  static const List<FontFeature> _displayFeatures = <FontFeature>[
    FontFeature('ss01'),
  ];

  static TextStyle _display({
    required double fontSize,
    required double lineHeight,
    Color color = AppColors.ink,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: lineHeight / fontSize,
      letterSpacing: 0,
      color: color,
      fontFeatures: _displayFeatures,
    );
  }

  static TextStyle _text({
    required double fontSize,
    required FontWeight fontWeight,
    required double lineHeight,
    Color color = AppColors.ink,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: lineHeight / fontSize,
      letterSpacing: 0,
      color: color,
    );
  }

  // Display scale (UberMove substitute)
  static TextStyle get displayXxl => _display(fontSize: 52, lineHeight: 64);
  static TextStyle get displayXl => _display(fontSize: 36, lineHeight: 44);
  static TextStyle get displayLg => _display(fontSize: 32, lineHeight: 40);
  static TextStyle get displayMd => _display(fontSize: 24, lineHeight: 32);
  static TextStyle get displaySm => _display(fontSize: 20, lineHeight: 28);

  // Body scale (UberMoveText substitute)
  static TextStyle get bodyLg =>
      _text(fontSize: 18, fontWeight: FontWeight.w500, lineHeight: 24);
  static TextStyle get bodyMd =>
      _text(fontSize: 16, fontWeight: FontWeight.w400, lineHeight: 24);
  static TextStyle get bodyMdStrong =>
      _text(fontSize: 16, fontWeight: FontWeight.w500, lineHeight: 20);
  static TextStyle get bodySm => _text(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        lineHeight: 20,
        color: AppColors.body,
      );
  static TextStyle get bodySmStrong =>
      _text(fontSize: 14, fontWeight: FontWeight.w500, lineHeight: 16);
  static TextStyle get caption => _text(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        lineHeight: 20,
        color: AppColors.body,
      );

  // Button scale
  static TextStyle get buttonLarge =>
      _text(fontSize: 18, fontWeight: FontWeight.w500, lineHeight: 24);
  static TextStyle get buttonMd =>
      _text(fontSize: 16, fontWeight: FontWeight.w500, lineHeight: 20);

  /// Pemetaan token tipografi ke slot Material 3 TextTheme.
  static TextTheme get textTheme => TextTheme(
        displayLarge: displayXxl,
        displayMedium: displayXl,
        displaySmall: displayLg,
        headlineLarge: displayXl,
        headlineMedium: displayMd,
        headlineSmall: displaySm,
        titleLarge: displaySm,
        titleMedium: bodyMdStrong,
        titleSmall: bodySmStrong,
        bodyLarge: bodyLg,
        bodyMedium: bodyMd,
        bodySmall: bodySm,
        labelLarge: buttonMd,
        labelMedium: bodySmStrong,
        labelSmall: caption,
      );
}
