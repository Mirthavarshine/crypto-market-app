import 'package:crypto_market_app/features/coin_details/data/models/kline.dart';
import 'package:crypto_market_app/features/market/data/models/ticker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Shape copied from a real GET /api/v3/ticker/24hr?symbol=BTCUSDT response.
  final restJson = <String, dynamic>{
    'symbol': 'BTCUSDT',
    'priceChange': '-7108.75000000',
    'priceChangePercent': '-11.983',
    'lastPrice': '52215.80000000',
    'openPrice': '59324.55000000',
    'highPrice': '59457.15000000',
    'lowPrice': '50855.00000000',
    'volume': '131911.42739000',
    'quoteVolume': '7087615559.52833630',
    'count': 15829636,
  };

  group('Ticker.fromJson', () {
    test('parses Binance string numbers into doubles', () {
      final t = Ticker.fromJson(restJson);
      expect(t.symbol, 'BTCUSDT');
      expect(t.baseAsset, 'BTC');
      expect(t.name, 'Bitcoin');
      expect(t.lastPrice, 52215.8);
      expect(t.priceChangePercent, -11.983);
      expect(t.quoteVolume, closeTo(7087615559.53, 0.01));
      expect(t.tradeCount, 15829636);
      expect(t.isUp, isFalse);
    });

    test('unknown coin falls back to its symbol as name', () {
      final t = Ticker.fromJson({...restJson, 'symbol': 'ABCXYZUSDT'});
      expect(t.name, 'ABCXYZ');
    });

    test('throws FormatException when lastPrice is invalid', () {
      expect(
        () => Ticker.fromJson({...restJson, 'lastPrice': 'oops'}),
        throwsFormatException,
      );
    });
  });

  group('Ticker.applyMiniTicker', () {
    test('updates price and recomputes percent change from open', () {
      final t = Ticker.fromJson(restJson);
      final updated = t.applyMiniTicker({
        's': 'BTCUSDT',
        'c': '60000.00',
        'o': '50000.00',
        'h': '61000.00',
        'l': '49000.00',
        'v': '100',
        'q': '5000000',
      });
      expect(updated.lastPrice, 60000);
      expect(updated.priceChange, 10000);
      expect(updated.priceChangePercent, 20); // (60000-50000)/50000*100
      expect(updated.tradeCount, t.tradeCount); // kept from REST
      expect(updated, isNot(equals(t)));
    });
  });

  group('Kline.fromJson', () {
    test('reads the array format by index', () {
      final k = Kline.fromJson([
        1796346000000,
        '52879.81000000',
        '53637.54000000',
        '52326.36000000',
        '52542.89000000',
        '2989.04698000',
        1796349599999,
      ]);
      expect(k.open, 52879.81);
      expect(k.close, 52542.89);
      expect(k.openTime.millisecondsSinceEpoch, 1796346000000);
    });

    test('rejects malformed rows', () {
      expect(() => Kline.fromJson([1, '2']), throwsFormatException);
    });
  });
}
