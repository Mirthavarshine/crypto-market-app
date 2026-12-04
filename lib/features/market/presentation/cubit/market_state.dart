import 'package:equatable/equatable.dart';

import '../../data/models/ticker.dart';

enum MarketStatus { initial, loading, loaded, failure }

/// Status of the live WebSocket price stream (drives the "Live" chip).
enum StreamStatus { connecting, live, reconnecting }

enum MarketFilter { all, gainers, losers }

enum MarketSort {
  volume('Volume'),
  change('24h change'),
  price('Price'),
  name('Name (A–Z)');

  const MarketSort(this.label);
  final String label;
}

/// Everything the Market screen needs, in one immutable object.
///
/// We store the raw data ([tickers]) and the user's choices
/// ([query], [filter], [sort]). The list on screen ([visibleTickers]) is
/// *derived* from those, never stored separately, so it can't get out of sync.
class MarketState extends Equatable {
  const MarketState({
    this.status = MarketStatus.initial,
    this.tickers = const {},
    this.query = '',
    this.filter = MarketFilter.all,
    this.sort = MarketSort.volume,
    this.streamStatus = StreamStatus.connecting,
    this.errorMessage,
    this.errorDetails,
    this.lastUpdated,
  });

  final MarketStatus status;

  /// symbol -> Ticker. A Map makes WebSocket updates O(1) per coin.
  final Map<String, Ticker> tickers;
  final String query;
  final MarketFilter filter;
  final MarketSort sort;
  final StreamStatus streamStatus;
  final String? errorMessage;
  final String? errorDetails;
  final DateTime? lastUpdated;

  bool get hasData => tickers.isNotEmpty;

  /// Search + filter + sort applied to [tickers].
  List<Ticker> get visibleTickers {
    final q = query.trim().toLowerCase();
    final list = tickers.values.where((t) {
      if (q.isNotEmpty &&
          !t.baseAsset.toLowerCase().contains(q) &&
          !t.name.toLowerCase().contains(q)) {
        return false;
      }
      return switch (filter) {
        MarketFilter.all => true,
        MarketFilter.gainers => t.priceChangePercent > 0,
        MarketFilter.losers => t.priceChangePercent < 0,
      };
    }).toList();

    // Gainers/Losers are always ordered by size of the move (like Figma);
    // "All" uses the sort the user picked.
    switch (filter) {
      case MarketFilter.gainers:
        list.sort(
          (a, b) => b.priceChangePercent.compareTo(a.priceChangePercent),
        );
      case MarketFilter.losers:
        list.sort(
          (a, b) => a.priceChangePercent.compareTo(b.priceChangePercent),
        );
      case MarketFilter.all:
        list.sort(_comparator(sort));
    }
    return list;
  }

  static int Function(Ticker, Ticker) _comparator(MarketSort sort) =>
      switch (sort) {
        MarketSort.volume => (a, b) => b.quoteVolume.compareTo(a.quoteVolume),
        MarketSort.change => (a, b) => b.priceChangePercent.compareTo(
          a.priceChangePercent,
        ),
        MarketSort.price => (a, b) => b.lastPrice.compareTo(a.lastPrice),
        MarketSort.name => (a, b) => a.name.toLowerCase().compareTo(
          b.name.toLowerCase(),
        ),
      };

  MarketState copyWith({
    MarketStatus? status,
    Map<String, Ticker>? tickers,
    String? query,
    MarketFilter? filter,
    MarketSort? sort,
    StreamStatus? streamStatus,
    String? errorMessage,
    String? errorDetails,
    DateTime? lastUpdated,
    bool clearError = false,
  }) {
    return MarketState(
      status: status ?? this.status,
      tickers: tickers ?? this.tickers,
      query: query ?? this.query,
      filter: filter ?? this.filter,
      sort: sort ?? this.sort,
      streamStatus: streamStatus ?? this.streamStatus,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      errorDetails: clearError ? null : errorDetails ?? this.errorDetails,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  @override
  List<Object?> get props => [
    status,
    tickers,
    query,
    filter,
    sort,
    streamStatus,
    errorMessage,
    errorDetails,
    lastUpdated,
  ];
}
