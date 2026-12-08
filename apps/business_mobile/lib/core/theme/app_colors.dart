import 'package:flutter/material.dart';

/// Warm kitchen palette from the venue design brief.
abstract final class AppColors {
  static const Color bg = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surface2 = Color(0xFFF3EADF);
  static const Color line = Color(0xFFE9DDCF);
  static const Color ink = Color(0xFF2B1E15);
  static const Color ink2 = Color(0xFF6F5E50);
  static const Color ink3 = Color(0xFFA08F80);

  static const Color primary = Color(0xFFC4441A);
  static const Color primaryPressed = Color(0xFFA23614);
  static const Color primaryTint = Color(0xFFFBE4D8);

  static const Color saffron = Color(0xFFD99412);
  static const Color saffronTint = Color(0xFFFBEFD3);
  static const Color saffronInk = Color(0xFF7A5100);

  static const Color teal = Color(0xFF1C7486);
  static const Color tealTint = Color(0xFFDCEFF1);
  static const Color tealInk = Color(0xFF0F4F5C);

  static const Color green = Color(0xFF2F7A4E);
  static const Color greenTint = Color(0xFFE2F0E6);
  static const Color greenInk = Color(0xFF1D5535);

  static const Color danger = Color(0xFFC2342B);
  static const Color dangerTint = Color(0xFFFBE2DF);

  static const Color muted = Color(0xFF8C7F73);
  static const Color mutedTint = Color(0xFFEEE8E1);

  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color shadow = Color(0xFF4A2810);

  // Names already used across the app, mapped onto the new palette.
  static const Color primaryDark = primaryPressed;
  static const Color primarySoft = primaryTint;
  static const Color restaurant = primary;
  static const Color restaurantSoft = primaryTint;
  static const Color restaurantMuted = primaryPressed;
  static const Color accent = primary;
  static const Color accentSoft = primaryTint;
  static const Color surfaceMuted = surface2;
  static const Color background = bg;
  static const Color backgroundRestaurant = bg;
  static const Color border = line;
  static const Color borderLight = line;
  static const Color borderRestaurant = line;
  static const Color textPrimary = ink;
  static const Color textRestaurant = ink;
  static const Color textSecondary = ink2;
  static const Color textSecondaryRestaurant = ink2;
  static const Color textMuted = ink3;
  static const Color dangerSoft = dangerTint;
  static const Color success = green;
  static const Color successSoft = greenTint;
  static const Color warning = saffronInk;
  static const Color warningSoft = saffronTint;
  static const Color info = teal;
  static const Color infoSoft = tealTint;

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x1F4A2810),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> sheetShadow = [
    BoxShadow(
      color: Color(0x1A4A2810),
      blurRadius: 24,
      offset: Offset(0, -6),
    ),
  ];
}
