import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

abstract final class AppTypography {
  static TextStyle _face(TextStyle style) {
    return GoogleFonts.onest(
      textStyle: style,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle get display => _face(const TextStyle(
        fontSize: 40,
        height: 44 / 40,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ));

  static TextStyle get kitchen => _face(const TextStyle(
        fontSize: 72,
        height: 76 / 72,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ));

  static TextStyle get screen => _face(const TextStyle(
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ));

  static TextStyle get title => _face(const TextStyle(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ));

  static TextStyle get subtitle => _face(const TextStyle(
        fontSize: 17,
        height: 24 / 17,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ));

  static TextStyle get body => _face(const TextStyle(
        fontSize: 17,
        height: 24 / 17,
        fontWeight: FontWeight.w400,
        color: AppColors.ink,
      ));

  static TextStyle get bodySmall => _face(const TextStyle(
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w500,
        color: AppColors.ink2,
      ));

  static TextStyle get caption => _face(const TextStyle(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
        color: AppColors.ink2,
      ));

  static TextStyle get button => _face(const TextStyle(
        fontSize: 18,
        height: 22 / 18,
        fontWeight: FontWeight.w600,
        color: AppColors.onPrimary,
      ));
}
