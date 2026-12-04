import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../features/market/presentation/cubit/market_state.dart';

/// Small pill in the top-right of the Market screen:
/// green "Live" / amber "Reconnecting…" / grey "Connecting…".
class LiveChip extends StatelessWidget {
  const LiveChip({super.key, required this.status});

  final StreamStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      StreamStatus.live => (AppColors.up, 'Live'),
      StreamStatus.reconnecting => (AppColors.warning, 'Reconnecting…'),
      StreamStatus.connecting => (AppColors.textSecondary, 'Connecting…'),
    };

    return Semantics(
      label: 'Price stream: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.2),
                    spreadRadius: 3,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
