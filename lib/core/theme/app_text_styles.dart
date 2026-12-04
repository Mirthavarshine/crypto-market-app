import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Text styles from the Figma design.
/// - Inter for normal text.
/// - Space Grotesk for headings and numbers. Numbers use tabular figures,
///   so every digit has the same width and live prices don't "jump" sideways
///   when they change.
abstract final class AppTextStyles {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle get pageTitle => GoogleFonts.spaceGrotesk(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  );

  static TextStyle get sectionTitle => GoogleFonts.spaceGrotesk(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Numbers (prices, percentages, volumes).
  static TextStyle number({
    double size = 15,
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.textPrimary,
  }) => GoogleFonts.spaceGrotesk(
    fontSize: size,
    fontWeight: weight,
    color: color,
    fontFeatures: _tabular,
  );

  static TextStyle body({
    double size = 15,
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.textPrimary,
  }) => GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color);

  static TextStyle get label =>
      body(size: 12, weight: FontWeight.w500, color: AppColors.textSecondary);

  static TextStyle get caption =>
      body(size: 12, weight: FontWeight.w400, color: AppColors.textMuted);
}
