import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../statistics/data/market_stats.dart';

/// Top card on Market: total 24h volume, BTC's share, and a breadth bar
/// (how many coins are up vs down).
class MarketSummaryCard extends StatelessWidget {
  const MarketSummaryCard({super.key, required this.stats});

  final MarketStats stats;

  @override
  Widget build(BuildContext context) {
    final risingFlex = (stats.risingRatio * 1000).round();

    return AppCard(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '24h volume · all USDT pairs',
                      style: AppTextStyles.label,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Formatters.compactUsd(stats.totalQuoteVolume),
                      style: AppTextStyles.number(size: 24),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('BTC share of volume', style: AppTextStyles.label),
                  const SizedBox(height: 4),
                  Text(
                    '${stats.btcVolumeShare.toStringAsFixed(1)}%',
                    style: AppTextStyles.number(size: 17),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Breadth bar: two rounded segments sized by rising/falling ratio.
          SizedBox(
            height: 6,
            child: Row(
              // Without stretch, Row gives children a loose height and the
              // empty DecoratedBox segments collapse to 0px tall.
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: risingFlex.clamp(1, 999),
                  child: const _Segment(color: AppColors.up),
                ),
                const SizedBox(width: 3),
                Expanded(
                  flex: (1000 - risingFlex).clamp(1, 999),
                  child: const _Segment(color: AppColors.down),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${stats.rising} rising',
                style: AppTextStyles.label.copyWith(color: AppColors.up),
              ),
              Text('Market breadth 24h', style: AppTextStyles.label),
              Text(
                '${stats.falling} falling',
                style: AppTextStyles.label.copyWith(color: AppColors.down),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(999),
    ),
  );
}
