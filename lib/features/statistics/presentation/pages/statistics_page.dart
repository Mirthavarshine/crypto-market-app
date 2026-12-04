import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/stat_tile.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../market/data/models/ticker.dart';
import '../../../market/presentation/cubit/market_cubit.dart';
import '../../../market/presentation/cubit/market_state.dart';
import '../../data/market_stats.dart';
import '../widgets/ranked_coins_card.dart';
import '../widgets/stat_widgets.dart';

/// Statistics tab: market-wide numbers computed from the SAME ticker data
/// MarketCubit already downloaded. No extra API call, no extra Cubit.
class StatisticsPage extends StatelessWidget {
  const StatisticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuild only when the tickers or load status change, not when the user
    // types in Market's search box (query/filter/sort live in the same state).
    final status = context.select<MarketCubit, MarketStatus>(
      (c) => c.state.status,
    );
    final tickers = context.select<MarketCubit, Map<String, Ticker>>(
      (c) => c.state.tickers,
    );

    return SafeArea(
      bottom: false,
      child: switch (status) {
        MarketStatus.failure when tickers.isEmpty => ErrorView(
          message:
              context.read<MarketCubit>().state.errorMessage ??
              'Something went wrong.',
          onRetry: context.read<MarketCubit>().load,
        ),
        _ when tickers.isEmpty => const _StatsSkeleton(),
        _ => _StatsBody(stats: MarketStats.from(tickers.values)),
      },
    );
  }
}

class _StatsBody extends StatelessWidget {
  const _StatsBody({required this.stats});

  final MarketStats stats;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      onRefresh: context.read<MarketCubit>().refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          PageHeader(
            title: 'Statistics',
            subtitle: 'Last 24 hours · ${stats.pairCount} USDT pairs',
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              StatTile(
                label: 'Total volume (USDT)',
                value: Formatters.compactUsd(stats.totalQuoteVolume),
                hint: 'all USDT pairs',
              ),
              StatTile(
                label: 'Trades executed',
                value: Formatters.compact(stats.totalTrades.toDouble()),
                hint: 'across all pairs',
              ),
              StatTile(
                label: 'Average 24h change',
                value: Formatters.percent(stats.averageChange),
                valueColor: AppColors.forChange(stats.averageChange),
                hint: 'equal-weighted',
              ),
              StatTile(
                label: 'Volume-weighted change',
                value: Formatters.percent(stats.volumeWeightedChange),
                valueColor: AppColors.forChange(stats.volumeWeightedChange),
                hint: 'large pairs count more',
              ),
            ],
          ),
          const SizedBox(height: 16),
          BreadthCard(stats: stats),
          const SizedBox(height: 16),
          VolumeShareCard(shares: stats.volumeShares),
          const SizedBox(height: 16),
          ChangeDistributionCard(buckets: stats.distribution),
          const SizedBox(height: 16),
          TopMoversCard(gainers: stats.topGainers, losers: stats.topLosers),
          const SizedBox(height: 16),
          TopVolumeCard(tickers: stats.topByVolume),
          const SizedBox(height: 20),
          Text(
            'Computed from Binance 24h ticker statistics.\n'
            'Market cap, supply and global dominance are not available from '
            'this source.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body(
              size: 11,
              color: AppColors.textMuted,
            ).copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _StatsSkeleton extends StatelessWidget {
  const _StatsSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      children: [
        const PageHeader(title: 'Statistics', subtitle: 'Last 24 hours'),
        const SizedBox(height: 16),
        const Row(
          children: [
            Expanded(
              child: SkeletonBox(
                width: double.infinity,
                height: 96,
                radius: 16,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: SkeletonBox(
                width: double.infinity,
                height: 96,
                radius: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const SkeletonBox(width: double.infinity, height: 156, radius: 16),
        const SizedBox(height: 16),
        const SkeletonBox(width: double.infinity, height: 220, radius: 16),
      ],
    );
  }
}
