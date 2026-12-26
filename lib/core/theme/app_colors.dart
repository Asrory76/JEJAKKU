import 'package:flutter/material.dart';

/// Palet warna asli JEJAKKU dari branch main (Teal) yang dipasangkan
/// dengan struktur layout, radius, spacing, dan tipografi docs/DESIGN-uber.md.
abstract final class AppColors {
  // Brand (Teal asli dari branch main)
  static const Color primary = Color(0xFF087789);
  static const Color primaryBright = Color(0xFF15803D); // Status online/GPS aktif asli main
  static const Color primaryDark = Color(0xFF065C6A);
  static const Color headerDark = Color(0xFF05445E);
  static const Color primaryLight = Color(0xFFE8F4F6);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color blackElevated = Color(0xFF05445E);
  static const Color surfacePressed = Color(0xFFD2DCE2);

  // Accent aliases (selaras dengan palet asli main)
  static const Color accent = primaryBright;
  static const Color accentDark = primaryDark;
  static const Color accentLight = primaryLight;
  static const Color onAccent = onPrimary;

  // Surface (latar asli main)
  static const Color background = Color(0xFFF4FAFB);
  static const Color canvas = Color(0xFFFFFFFF);
  static const Color canvasSoft = Color(0xFFF0F3F4);
  static const Color canvasSofter = Color(0xFFF4FAFB);

  // Text & Ink (kontras WCAG AA asli main)
  static const Color ink = Color(0xFF172033);
  static const Color body = Color(0xFF4A5568);
  static const Color hairlineMid = Color(0xFF4A5568);
  static const Color mute = Color(0xFF596780);
  static const Color onDark = Color(0xFFFFFFFF);
  static const Color link = Color(0xFF065C6A);

  // Semantic (asli main: darurat/offline, sukses, peringatan)
  static const Color error = Color(0xFFC81E1E);
  static const Color errorSoft = Color(0xFFFDECEC);
  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);
}
