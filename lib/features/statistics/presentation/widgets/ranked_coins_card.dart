import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/coin_avatar.dart';
import '../../../../shared/widgets/segmented_tabs.dart';
import '../../../coin_details/presentation/pages/coin_details_page.dart';
import '../../../market/data/models/ticker.dart';

/// "Top movers" card with a Gainers/Losers toggle.
///
/// The toggle is purely visual, local state, so a StatefulWidget with
/// setState is the right tool: no need to put it in a Cubit.
class TopMoversCard extends StatefulWidget {
  const TopMoversCard({super.key, required this.gainers, required this.losers});

  final List<Ticker> gainers;
  final List<Ticker> losers;

  @override
  State<TopMoversCard> createState() => _TopMoversCardState();
}

class _TopMoversCardState extends State<TopMoversCard> {
  bool _showGainers = true;

  @override
  Widget build(BuildContext context) {
    final list = _showGainers ? widget.gainers : widget.losers;

    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Top movers', style: AppTextStyles.sectionTitle),
              ),
              SegmentedTabs<bool>(
                values: const [true, false],
                selected: _showGainers,
                labelOf: (gainers) => gainers ? 'Gainers' : 'Losers',
                onSelected: (v) => setState(() => _showGainers = v),
                height: 30,
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text('No pairs to show', style: AppTextStyles.caption),
            ),
          for (var i = 0; i < list.length; i++)
            _RankedRow(
              rank: i + 1,
              ticker: list[i],
              trailing: Formatters.percent(list[i].priceChangePercent),
              trailingColor: AppColors.forChange(list[i].priceChangePercent),
            ),
          const SizedBox(height: 4),
          Text(
            'Pairs with at least \$1M 24h volume',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

/// "Highest volume" card: the most traded pairs in the last 24h.
class TopVolumeCard extends StatelessWidget {
  const TopVolumeCard({super.key, required this.tickers});

  final List<Ticker> tickers;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Highest volume pairs',
                  style: AppTextStyles.sectionTitle,
                ),
              ),
              Text('24h USDT volume', style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < tickers.length; i++)
            _RankedRow(
              rank: i + 1,
              ticker: tickers[i],
              trailing: Formatters.compactUsd(tickers[i].quoteVolume),
              trailingColor: AppColors.textPrimary,
            ),
        ],
      ),
    );
  }
}

class _RankedRow extends StatelessWidget {
  const _RankedRow({
    required this.rank,
    required this.ticker,
    required this.trailing,
    required this.trailingColor,
  });

  final int rank;
  final Ticker ticker;
  final String trailing;
  final Color trailingColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => CoinDetailsPage.open(context, ticker),
      child: Container(
        height: 54,
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 20,
              child: Text(
                '$rank',
                style: AppTextStyles.number(
                  size: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            CoinAvatar(baseAsset: ticker.baseAsset, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ticker.baseAsset,
                    style: AppTextStyles.body(
                      size: 14,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.price(ticker.lastPrice),
                    style: AppTextStyles.number(
                      size: 12,
                      weight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              trailing,
              style: AppTextStyles.number(size: 14, color: trailingColor),
            ),
          ],
        ),
      ),
    );
  }
}
