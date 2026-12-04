import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/coin_avatar.dart';
import '../../../market/data/market_repository.dart';
import '../../../market/data/models/ticker.dart';
import '../../../market/presentation/cubit/market_cubit.dart';
import '../../../watchlist/presentation/cubit/watchlist_cubit.dart';
import '../cubit/coin_details_cubit.dart';
import '../cubit/coin_details_state.dart';
import '../widgets/market_data_section.dart';
import '../widgets/price_chart_card.dart';

/// Pushed screen (no tab bar) with one coin's price, chart and 24h stats.
class CoinDetailsPage extends StatelessWidget {
  const CoinDetailsPage({super.key});

  /// Opens the details screen for [ticker].
  ///
  /// The [CoinDetailsCubit] is created *inside the route*, so it lives
  /// exactly as long as the screen. When the user goes back, BlocProvider
  /// calls `close()` on it automatically.
  static Future<void> open(BuildContext context, Ticker ticker) {
    final repository = context.read<MarketRepository>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => CoinDetailsCubit(repository, ticker)..init(),
          child: const CoinDetailsPage(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final symbol = context.read<CoinDetailsCubit>().symbol;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _TopBar(symbol: symbol),
            Expanded(
              child: BlocBuilder<CoinDetailsCubit, CoinDetailsState>(
                builder: (context, state) {
                  final cubit = context.read<CoinDetailsCubit>();
                  final percent = state.rangeChangePercent;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      _PriceHeader(state: state),
                      const SizedBox(height: 20),
                      PriceChartCard(
                        range: state.range,
                        klines: state.currentKlines,
                        isLoading: state.isChartLoading,
                        error: state.chartError,
                        isUp: (percent ?? state.ticker.priceChangePercent) >= 0,
                        onRangeSelected: cubit.selectRange,
                        onRetry: cubit.retryChart,
                      ),
                      const SizedBox(height: 20),
                      MarketDataSection(ticker: state.ticker),
                      const SizedBox(height: 20),
                      const SupplyUnavailableCard(),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _WatchlistButton(symbol: symbol),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final base = symbol.replaceFirst(RegExp(r'USDT$'), '');
    // BlocSelector: this star rebuilds only when *this coin's* watched flag
    // changes, not on every watchlist or price update.
    final isWatched = context.select<WatchlistCubit, bool>(
      (c) => c.state.contains(symbol),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(
        children: [
          _SquareButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Icon(Icons.chevron_left_rounded, size: 26),
          ),
          Expanded(
            child: Text(
              '$base / USDT',
              textAlign: TextAlign.center,
              style: AppTextStyles.body(
                weight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          _SquareButton(
            tooltip: isWatched ? 'Remove from watchlist' : 'Add to watchlist',
            onPressed: () => context.read<WatchlistCubit>().toggle(symbol),
            child: Icon(
              isWatched ? Icons.star_rounded : Icons.star_outline_rounded,
              color: isWatched ? AppColors.accent : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({
    required this.child,
    required this.onPressed,
    required this.tooltip,
  });

  final Widget child;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      color: AppColors.textPrimary,
      style: IconButton.styleFrom(
        fixedSize: const Size(44, 44),
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      icon: child,
    );
  }
}

class _PriceHeader extends StatelessWidget {
  const _PriceHeader({required this.state});

  final CoinDetailsState state;

  @override
  Widget build(BuildContext context) {
    final ticker = state.ticker;
    // Rank by 24h USDT volume, read from the shared market list (no API call).
    final rank = context.select<MarketCubit, int?>((cubit) {
      final all = cubit.state.tickers.values;
      if (all.isEmpty) return null;
      return all.where((t) => t.quoteVolume > ticker.quoteVolume).length + 1;
    });
    final change = state.rangeChange;
    final percent = state.rangeChangePercent;
    final color = AppColors.forChange(percent ?? 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CoinAvatar(baseAsset: ticker.baseAsset, size: 44),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticker.name,
                  style: AppTextStyles.body(size: 18, weight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  rank == null
                      ? ticker.baseAsset
                      : '${ticker.baseAsset} · Rank by volume #$rank',
                  style: AppTextStyles.body(
                    size: 13,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          Formatters.price(ticker.lastPrice),
          style: AppTextStyles.number(
            size: 36,
            weight: FontWeight.w700,
          ).copyWith(letterSpacing: -1),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            if (percent != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.tintFor(percent),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  Formatters.percent(percent),
                  style: AppTextStyles.number(size: 14, color: color),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Formatters.signedPrice(change!),
                style: AppTextStyles.number(
                  size: 14,
                  weight: FontWeight.w500,
                  color: color,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              '· past ${state.range.description}',
              style: AppTextStyles.body(size: 13, color: AppColors.textMuted),
            ),
          ],
        ),
      ],
    );
  }
}

class _WatchlistButton extends StatelessWidget {
  const _WatchlistButton({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final isWatched = context.select<WatchlistCubit, bool>(
      (c) => c.state.contains(symbol),
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: () => context.read<WatchlistCubit>().toggle(symbol),
              icon: Icon(
                isWatched ? Icons.star_rounded : Icons.star_outline_rounded,
                color: isWatched ? AppColors.accent : AppColors.background,
              ),
              label: Text(
                isWatched ? 'In your watchlist · Remove' : 'Add to watchlist',
              ),
              // Primary style comes from the theme; once the coin is saved the
              // button switches to a quieter "secondary" look.
              style: isWatched
                  ? FilledButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.borderStrong),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
