import 'package:flutter/material.dart';
import 'app_colors.dart';

abstract final class AppShadows {
  static List<BoxShadow> get card => AppColors.cardShadow;
  static List<BoxShadow> get sheet => AppColors.sheetShadow;

  static List<BoxShadow> get button => const [
        BoxShadow(
          color: Color(0x1F4A2810),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ];
}
