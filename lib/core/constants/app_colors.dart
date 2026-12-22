import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF087789);
  static const Color primaryLight = Color(0xFFE8F4F6);
  static const Color primaryDark = Color(0xFF065C6A);
  static const Color headerDark = Color(0xFF05445E);

  static const Color background = Color(0xFFF4FAFB);
  static const Color surface = Colors.white;
  static const Color canvas = Color(0xFFF0F3F4);

  // Seluruh pasangan teks diuji >= 4.5:1 dengan contrast-check.py (WCAG AA)
  static const Color textPrimary = Color(0xFF172033);
  static const Color textSecondary = Color(0xFF4A5568);
  static const Color textMuted = Color(0xFF596780);

  static const Color success = Color(0xFF15803D);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFB45309);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFC81E1E);
  static const Color dangerLight = Color(0xFFFDECEC);
}

class AppRadii {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 18.0;
  static const double xl = 24.0;
}
