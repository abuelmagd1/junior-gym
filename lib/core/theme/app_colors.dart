import 'package:flutter/material.dart';

/// Junior Gym palette — "Athletic Luxury".
/// One dominant dark base, one disciplined brand red, and three
/// non-negotiable status colors that never carry a second meaning.
class AppColors {
  AppColors._();

  // Base surfaces — layered charcoal, never pure black.
  static const Color background = Color(0xFF0E0E10);
  static const Color surface = Color(0xFF17171A);
  static const Color surfaceElevated = Color(0xFF1F1F23);
  static const Color surfaceOverlay = Color(0xFF2A2A2F);
  static const Color divider = Color(0xFF2C2C31);

  // Brand
  static const Color brandRed = Color(0xFFE31B23);
  static const Color brandRedDim = Color(0xFF7A0F13);
  static const Color brandRedGlow = Color(0x33E31B23);

  /// The brand red is 3.0-4.1:1 against the dark surfaces - fine for icons,
  /// fills and large numerals, too dim for small TEXT. Use this lighter tone
  /// whenever red is the colour of words (errors, links, "expired" labels).
  static const Color brandRedText = Color(0xFFFF5A60);

  // Text
  static const Color textPrimary = Color(0xFFF5F3F0);
  static const Color textSecondary = Color(0xFFA5A3A8);
  // Was 0xFF6B6970: only 2.6-3.6:1 on the dark surfaces (WCAG AA needs 4.5:1
  // for normal text), so hints, captions and inactive tab labels were hard
  // to read. test/contrast_test.dart now guards every text/background pair.
  static const Color textMuted = Color(0xFF96949B);
  static const Color textOnRed = Color(0xFFFFF5F5);

  // Status — meaning is fixed, never reused elsewhere.
  static const Color statusActive = Color(0xFF3DDC84);
  static const Color statusActiveDim = Color(0x263DDC84);
  static const Color statusExpiringSoon = Color(0xFFF2A93B);
  static const Color statusExpiringSoonDim = Color(0x26F2A93B);
  static const Color statusExpired = Color(0xFFE31B23);
  static const Color statusExpiredDim = Color(0x26E31B23);

  // Gender accents — quiet, informational only, never used for status.
  static const Color menAccent = Color(0xFF5B7FDE);
  static const Color womenAccent = Color(0xFFD65B9E);

  static const List<Color> heroGradient = [
    Color(0xFF17171A),
    Color(0xFF0E0E10),
  ];
}


