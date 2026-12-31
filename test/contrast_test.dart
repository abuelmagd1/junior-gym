import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/core/theme/app_colors.dart';

/// WCAG 2.x contrast ratio between two opaque colors.
double _ratio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  const surfaces = {
    'background': AppColors.background,
    'surface': AppColors.surface,
    'surfaceElevated': AppColors.surfaceElevated,
    'surfaceOverlay': AppColors.surfaceOverlay,
  };

  // AA for normal-size text.
  const minimum = 4.5;

  group('text colours are readable on every surface', () {
    const texts = {
      'textPrimary': AppColors.textPrimary,
      'textSecondary': AppColors.textSecondary,
      'textMuted': AppColors.textMuted,
      'brandRedText': AppColors.brandRedText,
      'statusActive': AppColors.statusActive,
      'statusExpiringSoon': AppColors.statusExpiringSoon,
    };

    for (final text in texts.entries) {
      for (final surface in surfaces.entries) {
        test('${text.key} on ${surface.key}', () {
          expect(_ratio(text.value, surface.value), greaterThanOrEqualTo(minimum));
        });
      }
    }
  });

  group('status badge labels on their own tinted background', () {
    Color tinted(Color tint) => Color.alphaBlend(tint, AppColors.surface);

    test('active', () {
      expect(_ratio(AppColors.statusActive, tinted(AppColors.statusActiveDim)),
          greaterThanOrEqualTo(minimum));
    });

    test('expiring soon', () {
      expect(_ratio(AppColors.statusExpiringSoon, tinted(AppColors.statusExpiringSoonDim)),
          greaterThanOrEqualTo(minimum));
    });

    test('expired uses the readable red, not the brand red', () {
      final background = tinted(AppColors.statusExpiredDim);
      expect(_ratio(AppColors.brandRedText, background), greaterThanOrEqualTo(minimum));
      // Documents WHY brandRedText exists: the raw brand red is too dim here.
      expect(_ratio(AppColors.statusExpired, background), lessThan(minimum));
    });

    test('inactive label on its overlay background', () {
      expect(_ratio(AppColors.textMuted, AppColors.surfaceOverlay),
          greaterThanOrEqualTo(minimum));
    });
  });

  test('dark label on the WhatsApp green button', () {
    expect(_ratio(AppColors.background, const Color(0xFF25D366)), greaterThanOrEqualTo(minimum));
  });
}
