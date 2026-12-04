import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/change_badge.dart';
import '../../../../shared/widgets/coin_avatar.dart';
import '../../data/models/ticker.dart';

/// One coin row: icon · symbol/name/volume · price/change · star.
///
/// Fixed height ([height]) so the list can use `SliverFixedExtentList`,
/// which lets Flutter skip measuring every row while scrolling.
class CoinListTile extends StatelessWidget {
  const CoinListTile({
    super.key,
    required this.ticker,
    required this.onTap,
    this.isStarred = false,
    this.onStarTap,
  });

  static const double height = 64;

  final Ticker ticker;
  final VoidCallback onTap;
  final bool isStarred;
  final VoidCallback? onStarTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    CoinAvatar(baseAsset: ticker.baseAsset),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ticker.baseAsset,
                            style: AppTextStyles.body(weight: FontWeight.w600),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${ticker.name} · ${Formatters.compactUsd(ticker.quoteVolume)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          Formatters.price(ticker.lastPrice),
                          style: AppTextStyles.number(),
                        ),
                        const SizedBox(height: 4),
                        ChangeBadge(percent: ticker.priceChangePercent),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (onStarTap != null)
            IconButton(
              onPressed: onStarTap,
              tooltip: isStarred
                  ? 'Remove ${ticker.name} from watchlist'
                  : 'Add ${ticker.name} to watchlist',
              icon: Icon(
                isStarred ? Icons.star_rounded : Icons.star_outline_rounded,
                color: isStarred ? AppColors.accent : AppColors.iconInactive,
              ),
            ),
        ],
      ),
    );
  }
}
