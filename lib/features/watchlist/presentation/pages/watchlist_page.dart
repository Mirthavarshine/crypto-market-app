import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../home_shell.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../coin_details/presentation/pages/coin_details_page.dart';
import '../../../market/data/models/ticker.dart';
import '../../../market/presentation/cubit/market_cubit.dart';
import '../../../market/presentation/cubit/market_state.dart';
import '../cubit/watchlist_cubit.dart';
import '../widgets/watchlist_tile.dart';

/// Watchlist tab.
///
/// Combines TWO Cubits:
/// - [WatchlistCubit] says WHICH coins are saved (and their sparklines).
/// - [MarketCubit] says their CURRENT prices.
/// So the watchlist needs no price requests of its own.
class WatchlistPage extends StatelessWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    final watchlist = context.watch<WatchlistCubit>().state;
    // select (not watch): rebuild only when prices or load status change,
    // NOT when the user types in Market's search box or changes its sort.
    final allTickers = context.select<MarketCubit, Map<String, Ticker>>(
      (c) => c.state.tickers,
    );
    final marketStatus = context.select<MarketCubit, MarketStatus>(
      (c) => c.state.status,
    );

    // Keep the user's order. Skip symbols Binance no longer lists.
    final tickers = [
      for (final s in watchlist.symbols)
        if (allTickers[s] case final Ticker t) t,
    ];
    final marketLoading =
        allTickers.isEmpty && marketStatus != MarketStatus.failure;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            sliver: SliverList.list(
              children: [
                _Header(count: watchlist.symbols.length),
                if (tickers.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _SummaryCard(tickers: tickers),
                  const SizedBox(height: 12),
                  Text(
                    'Tap the star or swipe left to remove a coin.',
                    style: AppTextStyles.caption,
                  ),
                ],
              ],
            ),
          ),
          if (watchlist.symbols.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: EmptyView(
                  icon: Icons.star_outline_rounded,
                  title: 'Your watchlist is empty',
                  message:
                      'Star any coin on the Market screen to track it here.',
                  action: FilledButton(
                    onPressed: () => HomeShell.selectTab(context, 0),
                    child: const Text('Browse markets'),
                  ),
                ),
              ),
            )
          else if (marketLoading)
            const SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(child: SkeletonCoinList(count: 4)),
            )
          else
            SliverList.builder(
              itemCount: tickers.length,
              itemBuilder: (context, index) {
                final t = tickers[index];
                return Dismissible(
                  key: ValueKey('watch-${t.symbol}'),
                  direction: DismissDirection.endToStart,
                  background: const _RemoveBackground(),
                  onDismissed: (_) => _remove(context, t),
                  child: WatchlistTile(
                    ticker: t,
                    sparkline: watchlist.sparklines[t.symbol],
                    onTap: () => CoinDetailsPage.open(context, t),
                    onRemove: () => _remove(context, t),
                  ),
                );
              },
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  /// Remove + "Undo" SnackBar that restores the coin at the same position.
  void _remove(BuildContext context, Ticker ticker) {
    final cubit = context.read<WatchlistCubit>();
    final index = cubit.remove(ticker.symbol);
    if (index == -1) return; // already removed (e.g. a fast double tap)

    ScaffoldMessenger.of(context)
      // Replace instantly when removing several coins quickly, so SnackBars
      // don't queue up behind each other.
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${ticker.name} removed from watchlist'),
          // In current Flutter, a SnackBar with an action persists by default
          // until tapped (`persist` defaults to `action != null`). Opt out
          // so "Undo" disappears on its own after [duration].
          persist: false,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => cubit.add(ticker.symbol, atIndex: index),
          ),
        ),
      );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return PageHeader(
      title: 'Watchlist',
      subtitle: '$count ${count == 1 ? 'coin' : 'coins'} · live prices',
      trailing: OutlinedButton.icon(
        onPressed: () => HomeShell.selectTab(context, 0),
        icon: const Icon(Icons.add_rounded, size: 16),
        label: const Text('Add coins'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.border),
          shape: const StadiumBorder(),
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.tickers});

  final List<Ticker> tickers;

  @override
  Widget build(BuildContext context) {
    final avg =
        tickers.fold<double>(0, (a, t) => a + t.priceChangePercent) /
        tickers.length;
    final up = tickers.where((t) => t.priceChangePercent >= 0).length;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Average 24h change', style: AppTextStyles.label),
                const SizedBox(height: 4),
                Text(
                  Formatters.percent(avg),
                  style: AppTextStyles.number(
                    size: 22,
                    color: AppColors.forChange(avg),
                  ),
                ),
              ],
            ),
          ),
          _CountPill(count: up, label: 'up', color: AppColors.up),
          const SizedBox(width: 8),
          _CountPill(
            count: tickers.length - up,
            label: 'down',
            color: AppColors.down,
          ),
        ],
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({
    required this.count,
    required this.label,
    required this.color,
  });

  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count $label',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RemoveBackground extends StatelessWidget {
  const _RemoveBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.down,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delete_outline_rounded, color: Colors.white),
          SizedBox(width: 6),
          Text(
            'Remove',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
