import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/coin_avatar.dart';
import '../../../market/data/models/ticker.dart';
import 'sparkline.dart';

/// Watchlist row: icon · name/symbol · 24h sparkline · price/change · star.
class WatchlistTile extends StatelessWidget {
  const WatchlistTile({
    super.key,
    required this.ticker,
    required this.sparkline,
    required this.onTap,
    required this.onRemove,
  });

  final Ticker ticker;
  final List<double>? sparkline;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forChange(ticker.priceChangePercent);

    return Material(
      color: AppColors.background,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 72,
          padding: const EdgeInsets.only(left: 20),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.divider)),
          ),
          child: Row(
            children: [
              CoinAvatar(baseAsset: ticker.baseAsset, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticker.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body(weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 3),
                    Text(ticker.baseAsset, style: AppTextStyles.caption),
                  ],
                ),
              ),
              Sparkline(values: sparkline ?? const [], color: color),
              const SizedBox(width: 12),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Formatters.price(ticker.lastPrice),
                    style: AppTextStyles.number(),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Formatters.percent(ticker.priceChangePercent),
                    style: AppTextStyles.number(size: 12, color: color),
                  ),
                ],
              ),
              IconButton(
                tooltip: 'Remove ${ticker.name} from watchlist',
                onPressed: onRemove,
                icon: const Icon(Icons.star_rounded, color: AppColors.accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
