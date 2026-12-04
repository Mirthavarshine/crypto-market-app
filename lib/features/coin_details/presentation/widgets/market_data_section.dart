import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/stat_tile.dart';
import '../../../market/data/models/ticker.dart';

/// "Market data · 24h": 2-column stat tiles + the 24h range bar.
class MarketDataSection extends StatelessWidget {
  const MarketDataSection({super.key, required this.ticker});

  final Ticker ticker;

  @override
  Widget build(BuildContext context) {
    final stats = [
      ('24h high', Formatters.price(ticker.highPrice)),
      ('24h low', Formatters.price(ticker.lowPrice)),
      ('Volume (${ticker.baseAsset})', Formatters.amount(ticker.baseVolume)),
      ('Volume (USDT)', Formatters.compactUsd(ticker.quoteVolume)),
      ('Open price', Formatters.price(ticker.openPrice)),
      ('Trades', Formatters.compact(ticker.tradeCount.toDouble())),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Market data · 24h', style: AppTextStyles.sectionTitle),
        const SizedBox(height: 12),
        // A GridView inside a scrolling page: shrinkWrap + no own scrolling.
        // Fine here because it only has 6 small, fixed tiles.
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.5,
          children: [
            for (final (label, value) in stats)
              StatTile(label: label, value: value, valueSize: 16, radius: 12),
          ],
        ),
        const SizedBox(height: 10),
        _DayRangeBar(ticker: ticker),
      ],
    );
  }
}

/// Where the current price sits between today's low and high.
class _DayRangeBar extends StatelessWidget {
  const _DayRangeBar({required this.ticker});

  final Ticker ticker;

  @override
  Widget build(BuildContext context) {
    final span = ticker.highPrice - ticker.lowPrice;
    final position = span <= 0
        ? 0.5
        : ((ticker.lastPrice - ticker.lowPrice) / span).clamp(0.0, 1.0);

    return AppCard(
      radius: 12,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('24h range', style: AppTextStyles.label),
              Text(
                'Price at ${(position * 100).round()}%',
                style: AppTextStyles.label,
              ),
            ],
          ),
          const SizedBox(height: 12),
          // LayoutBuilder gives us the bar's real width so we can place the
          // thumb at the right pixel position.
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return SizedBox(
                height: 14,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Container(
                      height: 6,
                      width: width * position,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Positioned(
                      left: (width * position - 7).clamp(0, width - 14),
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: AppColors.textPrimary,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.accent, width: 3),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                Formatters.price(ticker.lowPrice),
                style: AppTextStyles.number(size: 12, color: AppColors.down),
              ),
              Text(
                Formatters.price(ticker.highPrice),
                style: AppTextStyles.number(size: 12, color: AppColors.up),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Binance's market API has no supply data; we say so instead of inventing it.
class SupplyUnavailableCard extends StatelessWidget {
  const SupplyUnavailableCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 12,
      strongBorder: true,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Supply & market cap',
                  style: AppTextStyles.body(size: 14, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  "Circulating supply, max supply and market cap are not part of "
                  "Binance's public market API, so they are shown as \"—\".",
                  style: AppTextStyles.body(
                    size: 13,
                    weight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ).copyWith(height: 1.45),
                ),
                const SizedBox(height: 8),
                Text(
                  'Circulating —    Max supply —    Market cap —',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
