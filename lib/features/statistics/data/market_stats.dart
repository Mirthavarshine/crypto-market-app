import '../../market/data/models/ticker.dart';

/// One bar of the "24h change distribution" histogram.
class ChangeBucket {
  const ChangeBucket(this.label, this.count, {required this.isPositive});
  final String label;
  final int count;
  final bool isPositive;
}

/// One row of the "Volume share" bars.
class VolumeShare {
  const VolumeShare(this.label, this.percent, {this.isOthers = false});
  final String label;
  final double percent;
  final bool isOthers;
}

/// Market-wide numbers computed from the 24h tickers we already have.
///
/// This is a pure calculation: same input -> same output, no API call, no
/// Flutter. That makes it trivial to unit-test, and it can be reused by the
/// Market summary card and the Statistics screen.
///
/// Binance does NOT give market cap, circulating supply or global dominance,
/// so we deliberately compute only volume-based metrics.
class MarketStats {
  const MarketStats._({
    required this.pairCount,
    required this.totalQuoteVolume,
    required this.totalTrades,
    required this.rising,
    required this.falling,
    required this.averageChange,
    required this.volumeWeightedChange,
    required this.btcVolumeShare,
    required this.volumeShares,
    required this.distribution,
    required this.topGainers,
    required this.topLosers,
    required this.topByVolume,
  });

  /// Movers need at least this much 24h volume, so tiny illiquid coins with
  /// a +80% spike on $5k volume don't dominate the gainers list.
  static const minMoverVolume = 1000000.0; // $1M

  final int pairCount;
  final double totalQuoteVolume;
  final int totalTrades;
  final int rising;
  final int falling;
  final double averageChange;
  final double volumeWeightedChange;
  final double btcVolumeShare;
  final List<VolumeShare> volumeShares;
  final List<ChangeBucket> distribution;
  final List<Ticker> topGainers;
  final List<Ticker> topLosers;
  final List<Ticker> topByVolume;

  /// Fraction of pairs that are up (0..1), for the breadth bar/donut.
  double get risingRatio =>
      rising + falling == 0 ? 0 : rising / (rising + falling);

  factory MarketStats.from(Iterable<Ticker> input, {int topCount = 5}) {
    final tickers = input.toList();

    var totalVolume = 0.0;
    var totalTrades = 0;
    var rising = 0;
    var falling = 0;
    var sumChange = 0.0;
    var weightedChange = 0.0;
    // Bucket edges: <-10, -10..-5, -5..-2, -2..0, 0..2, 2..5, 5..10, >10
    final buckets = List<int>.filled(8, 0);

    for (final t in tickers) {
      final pct = t.priceChangePercent;
      totalVolume += t.quoteVolume;
      totalTrades += t.tradeCount;
      sumChange += pct;
      weightedChange += pct * t.quoteVolume;
      if (pct > 0) rising++;
      if (pct < 0) falling++;
      buckets[_bucketIndex(pct)]++;
    }

    final byVolume = [...tickers]
      ..sort((a, b) => b.quoteVolume.compareTo(a.quoteVolume));
    final liquid =
        tickers.where((t) => t.quoteVolume >= minMoverVolume).toList()..sort(
          (a, b) => b.priceChangePercent.compareTo(a.priceChangePercent),
        );

    double shareOf(Ticker t) =>
        totalVolume == 0 ? 0 : t.quoteVolume / totalVolume * 100;

    final topShares = [
      for (final t in byVolume.take(topCount))
        VolumeShare(t.baseAsset, shareOf(t)),
    ];
    final topSum = topShares.fold<double>(0, (a, s) => a + s.percent);

    return MarketStats._(
      pairCount: tickers.length,
      totalQuoteVolume: totalVolume,
      totalTrades: totalTrades,
      rising: rising,
      falling: falling,
      averageChange: tickers.isEmpty ? 0 : sumChange / tickers.length,
      volumeWeightedChange: totalVolume == 0 ? 0 : weightedChange / totalVolume,
      btcVolumeShare: tickers
          .where((t) => t.baseAsset == 'BTC')
          .map(shareOf)
          .fold(0, (a, b) => a + b),
      volumeShares: tickers.isEmpty
          ? const []
          : [
              ...topShares,
              VolumeShare(
                'Others',
                (100 - topSum).clamp(0, 100),
                isOthers: true,
              ),
            ],
      distribution: [
        for (var i = 0; i < buckets.length; i++)
          ChangeBucket(_bucketLabels[i], buckets[i], isPositive: i >= 4),
      ],
      topGainers: liquid
          .where((t) => t.priceChangePercent > 0)
          .take(topCount)
          .toList(),
      topLosers: liquid.reversed
          .where((t) => t.priceChangePercent < 0)
          .take(topCount)
          .toList(),
      topByVolume: byVolume.take(topCount).toList(),
    );
  }

  static const _bucketLabels = [
    '<-10', '-10', '-5', '-2', '0', '+2', '+5', '>+10', //
  ];

  static int _bucketIndex(double pct) {
    if (pct < -10) return 0;
    if (pct < -5) return 1;
    if (pct < -2) return 2;
    if (pct < 0) return 3;
    if (pct < 2) return 4;
    if (pct < 5) return 5;
    if (pct < 10) return 6;
    return 7;
  }
}
