import 'dart:async';

import 'package:crypto_market_app/core/errors/app_exception.dart';
import 'package:crypto_market_app/core/network/binance_socket.dart';
import 'package:crypto_market_app/features/market/data/market_repository.dart';
import 'package:crypto_market_app/features/market/data/models/ticker.dart';
import 'package:crypto_market_app/features/market/presentation/cubit/market_cubit.dart';
import 'package:crypto_market_app/features/market/presentation/cubit/market_state.dart';
import 'package:flutter_test/flutter_test.dart';

/// Socket we can push events into by hand.
class FakeSocket extends BinanceSocket {
  FakeSocket() : super('fake');
  final eventsCtrl = StreamController<dynamic>.broadcast();
  final statusCtrl = StreamController<SocketStatus>.broadcast();
  bool closed = false;

  @override
  Stream<dynamic> get events => eventsCtrl.stream;
  @override
  Stream<SocketStatus> get status => statusCtrl.stream;
  @override
  Future<void> connect() async => statusCtrl.add(SocketStatus.connected);
  @override
  Future<void> close() async => closed = true;
}

class FakeRepository extends MarketRepository {
  FakeRepository({this.fail = false});
  final bool fail;
  final socket = FakeSocket();
  int fetchCount = 0;

  @override
  Future<List<Ticker>> fetchUsdtTickers() async {
    fetchCount++;
    if (fail) throw const AppException('No internet connection.');
    return [
      Ticker.fromJson({
        'symbol': 'BTCUSDT',
        'lastPrice': '100',
        'openPrice': '100',
        'priceChangePercent': '0',
        'quoteVolume': '1000',
        'count': 5,
      }),
    ];
  }

  @override
  BinanceSocket allMiniTickersSocket() => socket;
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  test('REST load, then live WebSocket events update the price', () async {
    final repo = FakeRepository();
    final cubit = MarketCubit(repo);

    await cubit.load();
    await _flush();
    expect(cubit.state.status, MarketStatus.loaded);
    expect(cubit.state.streamStatus, StreamStatus.live);
    expect(cubit.state.tickers['BTCUSDT']!.lastPrice, 100);

    // One second of mini-tickers: BTC up 10%, plus a pair we don't list.
    repo.socket.eventsCtrl.add([
      {'s': 'BTCUSDT', 'c': '110', 'o': '100', 'h': '111', 'l': '99'},
      {'s': 'USDCUSDT', 'c': '1.0', 'o': '1.0'},
    ]);
    await _flush();

    final btc = cubit.state.tickers['BTCUSDT']!;
    expect(btc.lastPrice, 110);
    expect(btc.priceChangePercent, closeTo(10, 1e-9));
    expect(cubit.state.tickers.containsKey('USDCUSDT'), isFalse);

    await cubit.close();
    expect(repo.socket.closed, isTrue); // no leaked connection
  });

  test('socket drop after being live shows "reconnecting"', () async {
    final repo = FakeRepository();
    final cubit = MarketCubit(repo);
    await cubit.load();
    await _flush();

    repo.socket.statusCtrl.add(SocketStatus.disconnected);
    await _flush();
    expect(cubit.state.streamStatus, StreamStatus.reconnecting);
    expect(cubit.state.hasData, isTrue); // old prices stay visible
    await cubit.close();
  });

  test('first load failure shows the error state', () async {
    final cubit = MarketCubit(FakeRepository(fail: true));
    await cubit.load();
    expect(cubit.state.status, MarketStatus.failure);
    expect(cubit.state.errorMessage, 'No internet connection.');
    await cubit.close();
  });

  test('concurrent loads make only one request', () async {
    final repo = FakeRepository();
    final cubit = MarketCubit(repo);
    await Future.wait([cubit.load(), cubit.refresh(), cubit.refresh()]);
    expect(repo.fetchCount, 1);
    await cubit.close();
  });
}
