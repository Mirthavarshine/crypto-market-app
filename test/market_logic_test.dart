import 'package:crypto_market_app/features/market/data/models/ticker.dart';
import 'package:crypto_market_app/features/market/presentation/cubit/market_state.dart';
import 'package:crypto_market_app/features/statistics/data/market_stats.dart';
import 'package:flutter_test/flutter_test.dart';

Ticker _t(
  String base, {
  required double price,
  required double pct,
  required double vol,
}) => Ticker(
  symbol: '${base}USDT',
  lastPrice: price,
  openPrice: price,
  highPrice: price,
  lowPrice: price,
  priceChange: 0,
  priceChangePercent: pct,
  baseVolume: 0,
  quoteVolume: vol,
  tradeCount: 10,
);

void main() {
  final tickers = {
    for (final t in [
      _t('BTC', price: 50000, pct: 2, vol: 5e9),
      _t('ETH', price: 3000, pct: -1, vol: 3e9),
      _t('SOL', price: 200, pct: 8, vol: 1e9),
      _t('PEPE', price: 0.00001, pct: 30, vol: 5e5), // illiquid
    ])
      t.symbol: t,
  };
  final base = MarketState(status: MarketStatus.loaded, tickers: tickers);

  List<String> symbols(MarketState s) =>
      s.visibleTickers.map((t) => t.baseAsset).toList();

  group('MarketState.visibleTickers', () {
    test('default sort is volume, descending', () {
      expect(symbols(base), ['BTC', 'ETH', 'SOL', 'PEPE']);
    });

    test('search matches symbol and full name, case-insensitive', () {
      expect(symbols(base.copyWith(query: 'sol')), ['SOL']);
      expect(symbols(base.copyWith(query: 'Ether')), ['ETH']);
      expect(symbols(base.copyWith(query: 'zzz')), isEmpty);
    });

    test('gainers / losers filter and order by move size', () {
      expect(symbols(base.copyWith(filter: MarketFilter.gainers)), [
        'PEPE',
        'SOL',
        'BTC',
      ]);
      expect(symbols(base.copyWith(filter: MarketFilter.losers)), ['ETH']);
    });

    test('sort by name and by price', () {
      expect(symbols(base.copyWith(sort: MarketSort.name)), [
        'BTC',
        'ETH',
        'PEPE',
        'SOL',
      ]);
      expect(symbols(base.copyWith(sort: MarketSort.price)).first, 'BTC');
    });
  });

  group('MarketStats', () {
    final stats = MarketStats.from(tickers.values);

    test('totals and breadth', () {
      expect(stats.pairCount, 4);
      expect(stats.totalQuoteVolume, 5e9 + 3e9 + 1e9 + 5e5);
      expect(stats.rising, 3);
      expect(stats.falling, 1);
      expect(stats.btcVolumeShare, closeTo(55.55, 0.01));
    });

    test('movers ignore illiquid pairs (< \$1M volume)', () {
      expect(stats.topGainers.map((t) => t.baseAsset), ['SOL', 'BTC']);
      expect(stats.topLosers.map((t) => t.baseAsset), ['ETH']);
    });

    test('volume shares add up to 100%', () {
      final sum = stats.volumeShares.fold<double>(0, (a, s) => a + s.percent);
      expect(sum, closeTo(100, 0.001));
    });

    test('empty input does not divide by zero', () {
      final empty = MarketStats.from(const []);
      expect(empty.averageChange, 0);
      expect(empty.risingRatio, 0);
      expect(empty.volumeShares, isEmpty);
    });
  });
}
