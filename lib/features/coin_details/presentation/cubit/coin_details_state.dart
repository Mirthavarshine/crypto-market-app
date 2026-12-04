import 'package:equatable/equatable.dart';

import '../../../market/data/models/ticker.dart';
import '../../data/models/chart_range.dart';
import '../../data/models/kline.dart';

class CoinDetailsState extends Equatable {
  const CoinDetailsState({
    required this.ticker,
    this.range = ChartRange.day,
    this.klines = const {},
    this.chartErrors = const {},
  });

  /// Latest 24h data for this coin (starts with the Market list's copy, so
  /// the screen renders instantly, then is refreshed/updated live).
  final Ticker ticker;

  /// The selected chart tab.
  final ChartRange range;

  /// Cache: each range's candles are downloaded once per screen visit.
  final Map<ChartRange, List<Kline>> klines;

  /// Chart errors per range (a failed 1Y load doesn't break the 1D chart).
  final Map<ChartRange, String> chartErrors;

  List<Kline>? get currentKlines => klines[range];
  String? get chartError => chartErrors[range];
  bool get isChartLoading => currentKlines == null && chartError == null;

  /// Price change over the selected range, ending at the *live* price.
  /// 1D uses Binance's own 24h numbers. Other ranges compare against the
  /// first candle's open. Null while that range's candles are loading.
  double? get rangeChange {
    if (range == ChartRange.day) return ticker.priceChange;
    final first = currentKlines?.firstOrNull;
    return first == null ? null : ticker.lastPrice - first.open;
  }

  double? get rangeChangePercent {
    if (range == ChartRange.day) return ticker.priceChangePercent;
    final first = currentKlines?.firstOrNull;
    if (first == null || first.open == 0) return null;
    return (ticker.lastPrice - first.open) / first.open * 100;
  }

  CoinDetailsState copyWith({
    Ticker? ticker,
    ChartRange? range,
    Map<ChartRange, List<Kline>>? klines,
    Map<ChartRange, String>? chartErrors,
  }) => CoinDetailsState(
    ticker: ticker ?? this.ticker,
    range: range ?? this.range,
    klines: klines ?? this.klines,
    chartErrors: chartErrors ?? this.chartErrors,
  );

  @override
  List<Object?> get props => [ticker, range, klines, chartErrors];
}
