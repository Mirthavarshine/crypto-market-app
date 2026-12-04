/// Binance public market-data endpoints. No API key is needed for any of these.
/// Docs: https://developers.binance.com/docs/binance-spot-api-docs
abstract final class ApiConstants {
  static const restBaseUrl = 'https://data-api.binance.vision';
  static const wsBaseUrl = 'wss://data-stream.binance.vision:443';

  // REST paths
  static const ticker24h = '/api/v3/ticker/24hr';
  static const klines = '/api/v3/klines';

  /// We only list pairs quoted in USDT, so every price is in "dollars".
  static const quoteAsset = 'USDT';

  /// Stablecoins / fiat pairs (e.g. USDCUSDT ≈ 1.0000). They clutter the
  /// list and the gainers/losers, so we hide them.
  static const excludedBaseAssets = {
    'USDC', 'FDUSD', 'TUSD', 'BUSD', 'DAI', 'USDP', 'USDE', 'USD1', //
    'EUR', 'EURI', 'AEUR', 'GBP', 'TRY', 'BRL', 'XUSD', 'RLUSD', 'BFUSD',
  };

  static const connectTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 20);
}
