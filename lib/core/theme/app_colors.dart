import 'package:flutter/material.dart';

/// Every color used in the app, copied from the Figma design tokens.
/// Widgets never hard-code hex values; they read from here so the
/// whole palette can be changed in one place.
abstract final class AppColors {
  // Surfaces
  static const background = Color(0xFF0A0D13);
  static const surface = Color(0xFF121621);
  static const navBar = Color(0xFF0F131C);
  static const selectedTab = Color(0xFF232A3A);
  static const border = Color(0xFF242A39);
  static const borderStrong = Color(0xFF333C50);
  static const divider = Color(0xFF1C2230);
  static const skeleton = Color(0xFF1A1F2B);

  // Text
  static const textPrimary = Color(0xFFEDF0F6);
  static const textSecondary = Color(0xFFA3ACBE);
  static const textMuted = Color(0xFF7D879B);
  static const iconInactive = Color(0xFF5D667A);

  // Brand + semantic
  static const accent = Color(0xFF8C7BFF);
  static const up = Color(0xFF2FD186);
  static const down = Color(0xFFFF5D6E);
  static const warning = Color(0xFFF5A524);
  static const othersBar = Color(0xFF3A4256);

  /// Green for a rise (or no change), red for a fall.
  static Color forChange(double percent) => percent >= 0 ? up : down;

  /// Translucent background behind a colored badge (Figma uses 12% alpha).
  static Color tintFor(double percent) =>
      forChange(percent).withValues(alpha: 0.12);
}
