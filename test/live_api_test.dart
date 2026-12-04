// Hits the real Binance API. Skipped by default so normal test runs are
// fast and work offline. Run with:  LIVE=1 flutter test test/live_api_test.dart
import 'dart:io';

import 'package:crypto_market_app/features/coin_details/data/models/chart_range.dart';
import 'package:crypto_market_app/features/market/data/market_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final skip = Platform.environment['LIVE'] == '1' ? false : 'set LIVE=1';
  final repo = MarketRepository();

  test('fetches filtered USDT tickers', () async {
    final tickers = await repo.fetchUsdtTickers();
    expect(tickers.length, greaterThan(100));
    expect(tickers.every((t) => t.symbol.endsWith('USDT')), isTrue);
    expect(tickers.any((t) => t.baseAsset == 'USDC'), isFalse);
    expect(tickers.any((t) => t.symbol == 'BTCUSDT'), isTrue);
  }, skip: skip);

  test('WebSocket pushes live mini-tickers', () async {
    final socket = repo.allMiniTickersSocket();
    final first = socket.events.first.timeout(const Duration(seconds: 10));
    await socket.connect();
    final event = await first;
    expect(event, isA<List<dynamic>>());
    expect((event as List).first, containsPair('e', '24hrMiniTicker'));
    await socket.close();
  }, skip: skip);

  test('fetches klines for each range', () async {
    for (final range in ChartRange.values) {
      final klines = await repo.fetchKlines('BTCUSDT', range);
      expect(klines.length, range.limit, reason: range.label);
    }
  }, skip: skip);
}
