import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';

/// "+2.84%" in green on a light-green pill (or red when negative).
class ChangeBadge extends StatelessWidget {
  const ChangeBadge({super.key, required this.percent, this.fontSize = 12});

  final double percent;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.tintFor(percent),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          Formatters.percent(percent),
          style: AppTextStyles.number(
            size: fontSize,
            color: AppColors.forChange(percent),
          ),
        ),
      ),
    );
  }
}
