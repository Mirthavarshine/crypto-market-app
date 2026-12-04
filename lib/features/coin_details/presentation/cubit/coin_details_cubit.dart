import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/binance_socket.dart';
import '../../../market/data/market_repository.dart';
import '../../../market/data/models/ticker.dart';
import '../../data/models/chart_range.dart';
import 'coin_details_state.dart';

/// State for ONE coin's details screen.
///
/// Unlike MarketCubit, this Cubit is *route-scoped*: it's created when the
/// screen opens and closed automatically by BlocProvider when the user
/// navigates back, so its data and subscriptions don't outlive the screen.
class CoinDetailsCubit extends Cubit<CoinDetailsState> {
  CoinDetailsCubit(this._repository, Ticker initialTicker)
    : super(CoinDetailsState(ticker: initialTicker));

  final MarketRepository _repository;

  /// Ranges currently being downloaded (prevents duplicate requests when the
  /// user taps the same tab repeatedly).
  final _inFlight = <ChartRange>{};

  BinanceSocket? _socket;
  StreamSubscription<dynamic>? _socketSub;

  String get symbol => state.ticker.symbol;

  Future<void> init() async {
    _startLivePrice();
    await Future.wait([_refreshTicker(), _loadChart(state.range)]);
  }

  /// Subscribes to `<symbol>@miniTicker`: this coin's price, pushed every
  /// second while the screen is open.
  void _startLivePrice() {
    final socket = _repository.miniTickerSocket(symbol);
    _socket = socket;
    _socketSub = socket.events.listen((event) {
      if (event is Map<String, dynamic> && event['s'] == symbol) {
        emit(state.copyWith(ticker: state.ticker.applyMiniTicker(event)));
      }
    });
    socket.connect();
  }

  /// Runs when the user leaves the screen: stop the live stream so we don't
  /// keep a connection open (and keep emitting) for a screen that's gone.
  @override
  Future<void> close() async {
    await _socketSub?.cancel();
    await _socket?.close();
    return super.close();
  }

  void selectRange(ChartRange range) {
    if (range == state.range) return;
    emit(state.copyWith(range: range));
    // Already cached (or failed): don't download again.
    if (!state.klines.containsKey(range) &&
        !state.chartErrors.containsKey(range)) {
      _loadChart(range);
    }
  }

  void retryChart() {
    emit(
      state.copyWith(chartErrors: {...state.chartErrors}..remove(state.range)),
    );
    _loadChart(state.range);
  }

  /// Fresh 24h stats (high/low/volume/trades). If it fails we silently keep
  /// the Market list's copy: the screen still has valid data to show.
  Future<void> _refreshTicker() async {
    try {
      final ticker = await _repository.fetchTicker(symbol);
      if (!isClosed) emit(state.copyWith(ticker: ticker));
    } on AppException {
      // Non-critical; keep the existing ticker.
    }
  }

  Future<void> _loadChart(ChartRange range) async {
    if (!_inFlight.add(range)) return;
    try {
      final klines = await _repository.fetchKlines(symbol, range);
      if (isClosed) return;
      // Results are stored under their own range key, so a slow 1Y response
      // arriving after the user switched to 7D can't overwrite the 7D chart.
      emit(state.copyWith(klines: {...state.klines, range: klines}));
    } on AppException catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(chartErrors: {...state.chartErrors, range: e.message}),
      );
    } finally {
      _inFlight.remove(range);
    }
  }
}
