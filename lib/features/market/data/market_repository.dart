import '../../../core/constants/api_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/binance_rest_client.dart';
import '../../../core/network/binance_socket.dart';
import '../../coin_details/data/models/chart_range.dart';
import '../../coin_details/data/models/kline.dart';
import 'models/ticker.dart';

/// The single gateway between the app and Binance market data.
///
/// Cubits call methods like [fetchUsdtTickers] and get back clean Dart
/// models. They never see URLs, JSON or Dio. That is the Repository
/// pattern: the UI doesn't care *where* data comes from.
///
/// All four features use the same Binance data, so one shared repository
/// is enough (no repository per feature).
class MarketRepository {
  MarketRepository({BinanceRestClient? client})
    : _client = client ?? BinanceRestClient();

  final BinanceRestClient _client;

  /// All active USDT pairs from `GET /api/v3/ticker/24hr` (one request).
  ///
  /// Filtering:
  /// - only symbols ending in USDT
  /// - skip delisted pairs (0 trades in 24h)
  /// - skip stablecoins/fiat (USDCUSDT ≈ 1.00 is not interesting)
  Future<List<Ticker>> fetchUsdtTickers() async {
    final data = await _client.get(ApiConstants.ticker24h);
    if (data is! List) {
      throw const AppException('Unexpected response from Binance.');
    }

    final tickers = <Ticker>[];
    for (final item in data) {
      if (item is! Map<String, dynamic>) continue;
      final symbol = item['symbol'];
      // Cheap string check first, so we only parse the ~800 USDT pairs
      // instead of all ~3,700 pairs.
      if (symbol is! String || !symbol.endsWith(ApiConstants.quoteAsset)) {
        continue;
      }
      try {
        final ticker = Ticker.fromJson(item);
        if (ticker.tradeCount == 0) continue;
        if (ApiConstants.excludedBaseAssets.contains(ticker.baseAsset)) {
          continue;
        }
        tickers.add(ticker);
      } on FormatException {
        // Skip one broken item rather than failing the whole list.
        continue;
      }
    }
    return tickers;
  }

  /// Fresh 24h stats for one pair: `GET /api/v3/ticker/24hr?symbol=BTCUSDT`.
  Future<Ticker> fetchTicker(String symbol) async {
    final data = await _client.get(
      ApiConstants.ticker24h,
      query: {'symbol': symbol},
    );
    if (data is! Map<String, dynamic>) {
      throw const AppException('Unexpected response from Binance.');
    }
    try {
      return Ticker.fromJson(data);
    } on FormatException {
      throw const AppException('Received invalid data for this coin.');
    }
  }

  /// Historical candles for the chart:
  /// `GET /api/v3/klines?symbol=BTCUSDT&interval=1h&limit=168`.
  Future<List<Kline>> fetchKlines(String symbol, ChartRange range) =>
      fetchKlinesRaw(symbol, interval: range.interval, limit: range.limit);

  Future<List<Kline>> fetchKlinesRaw(
    String symbol, {
    required String interval,
    required int limit,
  }) async {
    final data = await _client.get(
      ApiConstants.klines,
      query: {'symbol': symbol, 'interval': interval, 'limit': limit},
    );
    if (data is! List) {
      throw const AppException('Unexpected chart data from Binance.');
    }
    try {
      return [for (final row in data) Kline.fromJson(row as List<dynamic>)];
    } on Object {
      throw const AppException('Received invalid chart data.');
    }
  }

  /// Live mini-tickers for ALL pairs, pushed about once per second.
  /// Each event is a JSON list of `24hrMiniTicker` objects (only the pairs
  /// that changed in that second).
  BinanceSocket allMiniTickersSocket() => BinanceSocket('!miniTicker@arr');

  /// Live mini-ticker for ONE pair (used by the Coin Details screen).
  BinanceSocket miniTickerSocket(String symbol) =>
      BinanceSocket('${symbol.toLowerCase()}@miniTicker');

  void dispose() => _client.close();
}
