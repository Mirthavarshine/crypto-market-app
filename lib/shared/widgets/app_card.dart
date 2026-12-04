import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// The rounded, bordered surface used for every card in the Figma design.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 16,
    this.strongBorder = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool strongBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: strongBorder ? AppColors.borderStrong : AppColors.border,
        ),
      ),
      child: child,
    );
  }
}
