import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

/// Figma "Inline variant · live stream dropped": shown above the list while
/// the WebSocket is reconnecting. The list keeps showing the last prices.
class StreamPausedBanner extends StatelessWidget {
  const StreamPausedBanner({
    super.key,
    required this.lastUpdated,
    required this.onRetry,
  });

  final DateTime? lastUpdated;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final time = lastUpdated == null
        ? ''
        : ' Showing prices from ${DateFormat('HH:mm').format(lastUpdated!)}.';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            size: 18,
            color: AppColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Live updates paused.$time Reconnecting…',
              style: AppTextStyles.body(size: 12, weight: FontWeight.w500),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(foregroundColor: AppColors.warning),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
