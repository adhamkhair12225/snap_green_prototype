import 'package:flutter/material.dart';

/// App-wide brand constants and colors matching the GreenSnap reference design.
class AppConstants {
  AppConstants._();

  static const String appName = 'GreenSnap';
  static const String tagline = 'Scan. Learn. Recycle. Earn.';
  static const int pointsPerScan = 10;
}

class AppColors {
  AppColors._();

  // Light theme colors from specification
  static const Color primaryGreen = Color(0xFF16864B);
  static const Color darkGreen = Color(0xFF075C3B);
  static const Color lightGreen = Color(0xFFE8F5EC);
  static const Color background = Color(0xFFF8FBF8);
  static const Color white = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF173C2D);
  static const Color secondaryText = Color(0xFF6B8175);
  static const Color borderLight = Color(0xFFDDEAE1);

  // Dark theme palette
  static const Color darkBackground = Color(0xFF0F1B16);
  static const Color darkSurface = Color(0xFF162620);
  static const Color darkSurfaceElevated = Color(0xFF1D3129);
  static const Color darkBorder = Color(0xFF284237);
  static const Color darkTextPrimary = Color(0xFFEDF5F0);
  static const Color darkTextSecondary = Color(0xFF9CB3A6);

  // Status colors
  static const Color errorRed = Color(0xFFD14343);
  static const Color warningAmber = Color(0xFFF2B705);
}

class AppAssets {
  AppAssets._();

  static const String leafLogo = 'assets/images/greensnap_leaf.png';
  static const String leafLogoLight = 'assets/images/logo_leaf_light.png';
  static const String leafLogoDark = 'assets/images/logo_leaf_dark.png';
  static const String recycleIcon = 'assets/images/icon_recycle.png';
  static const String cupIcon = 'assets/images/icon_cup.png';
  static const String globeLight = 'assets/images/globe_light.png';
  static const String globeDark = 'assets/images/globe_dark.png';
}
