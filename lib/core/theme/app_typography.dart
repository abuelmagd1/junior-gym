import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// One family — Tajawal — carries both display and body duty so Arabic
/// and English never look like two different products stitched together.
/// Display weights (ExtraBold/Black) do the "characterful" job that a
/// separate display font would normally do.
class AppTypography {
  AppTypography._();

  static TextStyle _base(double size, FontWeight weight,
      {double? letterSpacing, double? height, Color? color}) {
    return GoogleFonts.tajawal(
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: height,
      color: color ?? AppColors.textPrimary,
    );
  }

  // Scoreboard numerals — the signature "urgency ledger" treatment.
  static TextStyle scoreboard({Color? color}) => _base(
        56,
        FontWeight.w800,
        letterSpacing: -1.5,
        height: 1.0,
        color: color,
      );

  static TextStyle statNumber({Color? color}) => _base(
        30,
        FontWeight.w800,
        letterSpacing: -0.5,
        height: 1.0,
        color: color,
      );

  static TextStyle displayLarge({Color? color}) => _base(
        30,
        FontWeight.w800,
        letterSpacing: -0.3,
        height: 1.15,
        color: color,
      );

  static TextStyle headline({Color? color}) => _base(
        20,
        FontWeight.w700,
        height: 1.2,
        color: color,
      );

  static TextStyle title({Color? color}) => _base(
        17,
        FontWeight.w700,
        height: 1.25,
        color: color,
      );

  static TextStyle body({Color? color}) => _base(
        15,
        FontWeight.w500,
        height: 1.4,
        color: color ?? AppColors.textSecondary,
      );

  static TextStyle bodyStrong({Color? color}) => _base(
        15,
        FontWeight.w700,
        height: 1.4,
        color: color,
      );

  static TextStyle caption({Color? color}) => _base(
        12.5,
        FontWeight.w600,
        letterSpacing: 0.2,
        height: 1.3,
        color: color ?? AppColors.textMuted,
      );

  static TextStyle overline({Color? color}) => _base(
        11.5,
        FontWeight.w800,
        letterSpacing: 1.4,
        height: 1.2,
        color: color ?? AppColors.textMuted,
      );

  static TextStyle button({Color? color}) => _base(
        15.5,
        FontWeight.w800,
        letterSpacing: 0.2,
        color: color,
      );
}
