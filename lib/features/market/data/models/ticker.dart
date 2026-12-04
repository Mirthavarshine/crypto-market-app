import 'package:equatable/equatable.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/utils/coin_names.dart';

/// 24-hour market data for one trading pair (e.g. BTCUSDT).
///
/// Binance sends every number as a String ("97412.50000000"), so we parse
/// them to double once here. Equatable gives value equality, which lets
/// BlocBuilder/select skip rebuilds when nothing actually changed.
class Ticker extends Equatable {
  const Ticker({
    required this.symbol,
    required this.lastPrice,
    required this.openPrice,
    required this.highPrice,
    required this.lowPrice,
    required this.priceChange,
    required this.priceChangePercent,
    required this.baseVolume,
    required this.quoteVolume,
    required this.tradeCount,
  });

  /// e.g. "BTCUSDT"
  final String symbol;
  final double lastPrice;
  final double openPrice;
  final double highPrice;
  final double lowPrice;
  final double priceChange;
  final double priceChangePercent;

  /// Volume in the coin itself (e.g. 291,640 BTC).
  final double baseVolume;

  /// Volume in USDT (e.g. $28.41B). Used for sorting by volume.
  final double quoteVolume;

  /// Number of trades in 24h. Not sent by the WebSocket mini-ticker,
  /// so it keeps the last REST value.
  final int tradeCount;

  /// "BTCUSDT" -> "BTC"
  String get baseAsset => symbol.endsWith(ApiConstants.quoteAsset)
      ? symbol.substring(0, symbol.length - ApiConstants.quoteAsset.length)
      : symbol;

  /// "Bitcoin" (falls back to "BTC" when we don't know the name).
  String get name => CoinNames.nameFor(baseAsset);

  bool get isUp => priceChangePercent >= 0;

  /// Parses one item of `GET /api/v3/ticker/24hr`.
  /// Throws [FormatException] if required fields are missing/invalid.
  factory Ticker.fromJson(Map<String, dynamic> json) {
    return Ticker(
      symbol:
          json['symbol'] as String? ??
          (throw const FormatException('symbol missing')),
      lastPrice: _requireDouble(json, 'lastPrice'),
      openPrice: _double(json['openPrice']),
      highPrice: _double(json['highPrice']),
      lowPrice: _double(json['lowPrice']),
      priceChange: _double(json['priceChange']),
      priceChangePercent: _double(json['priceChangePercent']),
      baseVolume: _double(json['volume']),
      quoteVolume: _double(json['quoteVolume']),
      tradeCount: (json['count'] as num?)?.toInt() ?? 0,
    );
  }

  /// Applies a WebSocket `24hrMiniTicker` event:
  /// `{"s":"BTCUSDT","c":"close","o":"open","h":"high","l":"low","v":"vol","q":"quoteVol"}`
  ///
  /// The mini-ticker has no "percent change" field, so we compute it:
  /// change% = (close - open) / open * 100 — the same formula Binance uses.
  Ticker applyMiniTicker(Map<String, dynamic> json) {
    final close = _double(json['c'], fallback: lastPrice);
    final open = _double(json['o'], fallback: openPrice);
    final change = close - open;
    return Ticker(
      symbol: symbol,
      lastPrice: close,
      openPrice: open,
      highPrice: _double(json['h'], fallback: highPrice),
      lowPrice: _double(json['l'], fallback: lowPrice),
      priceChange: change,
      priceChangePercent: open == 0 ? 0 : change / open * 100,
      baseVolume: _double(json['v'], fallback: baseVolume),
      quoteVolume: _double(json['q'], fallback: quoteVolume),
      tradeCount: tradeCount,
    );
  }

  static double _double(Object? value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  static double _requireDouble(Map<String, dynamic> json, String key) {
    final v = double.tryParse('${json[key]}');
    if (v == null) throw FormatException('$key is not a number');
    return v;
  }

  @override
  List<Object?> get props => [
    symbol,
    lastPrice,
    openPrice,
    highPrice,
    lowPrice,
    priceChangePercent,
    quoteVolume,
    tradeCount,
  ];
}
