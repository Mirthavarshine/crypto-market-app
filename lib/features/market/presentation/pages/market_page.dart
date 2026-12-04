import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/live_chip.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/stream_banner.dart';
import '../../../coin_details/presentation/pages/coin_details_page.dart';
import '../../../statistics/data/market_stats.dart';
import '../../../watchlist/presentation/cubit/watchlist_cubit.dart';
import '../../data/models/ticker.dart';
import '../cubit/market_cubit.dart';
import '../cubit/market_state.dart';
import '../widgets/coin_list_tile.dart';
import '../widgets/filter_bar.dart';
import '../widgets/market_search_field.dart';
import '../widgets/market_summary_card.dart';
import '../widgets/sort_sheet.dart';

/// Market tab: search, summary, filters/sort and the coin list.
///
/// The page is Stateless: all state lives in [MarketCubit]. The page only
/// (1) renders the current [MarketState] and (2) forwards user actions to
/// the Cubit.
class MarketPage extends StatelessWidget {
  const MarketPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      // BlocConsumer = BlocBuilder (rebuild UI) + BlocListener (one-off side
      // effects like SnackBars, which must not happen inside build()).
      child: BlocConsumer<MarketCubit, MarketState>(
        listenWhen: (prev, curr) =>
            curr.errorMessage != null &&
            curr.errorMessage != prev.errorMessage &&
            curr.hasData,
        listener: (context, state) {
          // Refresh failed but we still have data: keep the list, show a
          // SnackBar instead of replacing the whole screen with an error.
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
          context.read<MarketCubit>().clearError();
        },
        builder: (context, state) {
          return switch (state.status) {
            MarketStatus.initial || MarketStatus.loading => _LoadingBody(
              streamStatus: state.streamStatus,
            ),
            MarketStatus.failure => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _Header(streamStatus: state.streamStatus),
                ),
                Expanded(
                  child: ErrorView(
                    message: state.errorMessage ?? 'Something went wrong.',
                    details: state.errorDetails,
                    onRetry: context.read<MarketCubit>().load,
                  ),
                ),
              ],
            ),
            MarketStatus.loaded => _LoadedBody(state: state),
          };
        },
      ),
    );
  }
}

class _LoadedBody extends StatelessWidget {
  const _LoadedBody({required this.state});

  final MarketState state;

  Future<void> _openSort(BuildContext context) async {
    final cubit = context.read<MarketCubit>();
    final picked = await showSortSheet(context, state.sort);
    if (picked != null) cubit.setSort(picked);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MarketCubit>();
    // Computed once per build and reused below.
    final coins = state.visibleTickers;
    final stats = MarketStats.from(state.tickers.values);

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      onRefresh: cubit.refresh,
      // CustomScrollView lets the header widgets and the long coin list
      // scroll together as ONE scrollable, while the list stays lazy.
      child: CustomScrollView(
        // Dismiss the keyboard when the user starts scrolling.
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            sliver: SliverList.list(
              children: [
                _Header(streamStatus: state.streamStatus),
                if (state.streamStatus == StreamStatus.reconnecting) ...[
                  const SizedBox(height: 12),
                  StreamPausedBanner(
                    lastUpdated: state.lastUpdated,
                    onRetry: cubit.reconnect,
                  ),
                ],
                const SizedBox(height: 16),
                MarketSearchField(query: state.query, onChanged: cubit.search),
                const SizedBox(height: 16),
                MarketSummaryCard(stats: stats),
                const SizedBox(height: 16),
                FilterBar(
                  filter: state.filter,
                  sort: state.sort,
                  onFilterChanged: cubit.setFilter,
                  onSortTap: () => _openSort(context),
                ),
                const SizedBox(height: 14),
                const _ColumnLabels(),
              ],
            ),
          ),
          if (coins.isEmpty)
            SliverToBoxAdapter(
              child: EmptyView(
                icon: Icons.search_off_rounded,
                title: state.query.trim().isEmpty
                    ? 'No coins in this filter'
                    : 'No coins match "${state.query.trim()}"',
                message: 'Try a symbol like BTC or a name like Solana.',
                // Always give a visible way back to the full list.
                action: OutlinedButton(
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    state.query.trim().isEmpty
                        ? cubit.setFilter(MarketFilter.all)
                        : cubit.search('');
                  },
                  child: Text(
                    state.query.trim().isEmpty
                        ? 'Show all coins'
                        : 'Clear search',
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
              // Lazy + fixed height: only visible rows are built, and Flutter
              // doesn't need to measure each row to know the scroll extent.
              sliver: SliverFixedExtentList.builder(
                itemExtent: CoinListTile.height,
                itemCount: coins.length,
                itemBuilder: (context, index) => _CoinRow(
                  key: ValueKey(coins[index].symbol),
                  ticker: coins[index],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Connects one [CoinListTile] to navigation and the watchlist.
///
/// `context.select` makes each row listen ONLY to "is this coin starred?".
/// Starring BTC rebuilds just the BTC row, not all 600+ rows.
class _CoinRow extends StatelessWidget {
  const _CoinRow({super.key, required this.ticker});

  final Ticker ticker;

  @override
  Widget build(BuildContext context) {
    final isStarred = context.select<WatchlistCubit, bool>(
      (c) => c.state.contains(ticker.symbol),
    );
    return CoinListTile(
      ticker: ticker,
      isStarred: isStarred,
      onTap: () => CoinDetailsPage.open(context, ticker),
      onStarTap: () => context.read<WatchlistCubit>().toggle(ticker.symbol),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.streamStatus});

  final StreamStatus streamStatus;

  @override
  Widget build(BuildContext context) => PageHeader(
    title: 'Markets',
    subtitle: 'Spot · USDT pairs',
    trailing: LiveChip(status: streamStatus),
  );
}

class _ColumnLabels extends StatelessWidget {
  const _ColumnLabels();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Asset · 24h vol', style: AppTextStyles.caption),
          Text('Price · 24h', style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

/// Figma "State · Loading": header + skeleton card + skeleton rows.
class _LoadingBody extends StatelessWidget {
  const _LoadingBody({required this.streamStatus});

  final StreamStatus streamStatus;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        _Header(streamStatus: streamStatus),
        const SizedBox(height: 16),
        const SkeletonBox(width: double.infinity, height: 46, radius: 12),
        const SizedBox(height: 16),
        const SkeletonBox(width: double.infinity, height: 118, radius: 16),
        const SizedBox(height: 16),
        const Row(
          children: [
            SkeletonBox(width: 52, height: 34, radius: 17),
            SizedBox(width: 8),
            SkeletonBox(width: 80, height: 34, radius: 17),
            SizedBox(width: 8),
            SkeletonBox(width: 70, height: 34, radius: 17),
          ],
        ),
        const SizedBox(height: 16),
        const SkeletonCoinList(),
      ],
    );
  }
}
