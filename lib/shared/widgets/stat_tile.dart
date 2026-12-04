import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'app_card.dart';

/// Card with a small label, a big number and an optional hint line.
/// Used by the Statistics KPIs and the Coin Details "Market data" grid.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.hint,
    this.valueColor = AppColors.textPrimary,
    this.valueSize = 22,
    this.radius = 16,
  });

  final String label;
  final String value;
  final String? hint;
  final Color valueColor;
  final double valueSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: radius,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: AppTextStyles.label, maxLines: 1),
          const SizedBox(height: 6),
          // Long numbers shrink to fit instead of overflowing.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTextStyles.number(size: valueSize, color: valueColor),
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: 6),
            Text(hint!, style: AppTextStyles.caption, maxLines: 1),
          ],
        ],
      ),
    );
  }
}
