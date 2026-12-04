import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/binance_socket.dart';
import '../../data/market_repository.dart';
import '../../data/models/ticker.dart';
import 'market_state.dart';

/// App-wide owner of market prices — the single source of truth.
///
/// Market, Statistics and Watchlist all read from this one Cubit, so the
/// big ticker list is downloaded once and shared (no duplicate API calls).
///
/// Data flow:
/// 1. REST `/ticker/24hr` gives the full, accurate starting snapshot.
/// 2. Then ONE WebSocket (`!miniTicker@arr`) pushes price changes every
///    second, which we merge into that snapshot.
/// If the socket drops, the REST data stays on screen and we reconnect.
class MarketCubit extends Cubit<MarketState> {
  MarketCubit(this._repository) : super(const MarketState());

  final MarketRepository _repository;

  /// Guards against duplicate requests (e.g. pull-to-refresh while the first
  /// load is still running).
  bool _isFetching = false;

  BinanceSocket? _socket;
  StreamSubscription<dynamic>? _eventsSub;
  StreamSubscription<SocketStatus>? _statusSub;

  /// Initial load. Shows the skeleton only when we have no data yet.
  Future<void> load() async {
    if (_isFetching) return;
    _isFetching = true;
    if (!state.hasData) {
      emit(state.copyWith(status: MarketStatus.loading, clearError: true));
    }

    try {
      final list = await _repository.fetchUsdtTickers();
      if (isClosed) return;
      emit(
        state.copyWith(
          status: MarketStatus.loaded,
          tickers: {for (final t in list) t.symbol: t},
          lastUpdated: DateTime.now(),
          clearError: true,
        ),
      );
      _startLiveUpdates(); // only after we have a snapshot to update
    } on AppException catch (e) {
      if (isClosed) return;
      // If we already have data, keep showing it; the page shows a SnackBar.
      emit(
        state.copyWith(
          status: state.hasData ? MarketStatus.loaded : MarketStatus.failure,
          errorMessage: e.message,
          errorDetails: e.details,
        ),
      );
    } finally {
      _isFetching = false;
    }
  }

  /// Pull-to-refresh. Same as [load] but never shows the skeleton.
  Future<void> refresh() => load();

  /// App came back to the foreground: iOS usually killed the socket while
  /// we were in the background, so reconnect immediately and refresh the
  /// 24h snapshot (fields like trade count only come from REST).
  void onAppResumed() {
    if (state.streamStatus != StreamStatus.live) _socket?.reconnectNow();
    if (state.hasData) refresh();
  }

  /// "Retry" on the "Live updates paused" banner.
  void reconnect() => _socket?.reconnectNow();

  void _startLiveUpdates() {
    if (_socket != null) return; // already running (e.g. after a refresh)
    final socket = _repository.allMiniTickersSocket();
    _socket = socket;
    _statusSub = socket.status.listen(_onSocketStatus);
    _eventsSub = socket.events.listen(_onSocketEvent);
    socket.connect();
  }

  void _onSocketStatus(SocketStatus status) {
    final mapped = switch (status) {
      SocketStatus.connected => StreamStatus.live,
      // First connection shows "Connecting…"; later drops show
      // "Reconnecting…" (amber) because we're now showing older prices.
      SocketStatus.connecting || SocketStatus.disconnected =>
        state.streamStatus == StreamStatus.connecting
            ? StreamStatus.connecting
            : StreamStatus.reconnecting,
    };
    if (mapped != state.streamStatus) {
      emit(state.copyWith(streamStatus: mapped));
    }
  }

  /// Merges one second of price changes into the ticker map.
  /// Creating a NEW map (instead of mutating) is what lets Equatable and
  /// BlocBuilder see that state changed.
  void _onSocketEvent(dynamic event) {
    if (event is! List || state.tickers.isEmpty) return;

    Map<String, Ticker>? updated;
    for (final item in event) {
      if (item is! Map<String, dynamic>) continue;
      final current = state.tickers[item['s']];
      // Unknown symbols (stablecoins we filtered out, non-USDT pairs) skip.
      if (current == null) continue;
      updated ??= Map.of(state.tickers);
      updated[current.symbol] = current.applyMiniTicker(item);
    }
    if (updated == null) return; // nothing we display changed

    emit(
      state.copyWith(
        tickers: updated,
        streamStatus: StreamStatus.live,
        lastUpdated: DateTime.now(),
      ),
    );
  }

  void search(String query) => emit(state.copyWith(query: query));

  void setFilter(MarketFilter filter) => emit(state.copyWith(filter: filter));

  /// Picking a sort also resets the filter to "All" (as in the Figma flow),
  /// because Gainers/Losers have their own fixed ordering.
  void setSort(MarketSort sort) =>
      emit(state.copyWith(sort: sort, filter: MarketFilter.all));

  /// Lets the UI clear an error after showing it in a SnackBar.
  void clearError() => emit(state.copyWith(clearError: true));

  /// Called automatically by BlocProvider. Cancel everything we started,
  /// otherwise the socket, timers and listeners would leak.
  @override
  Future<void> close() async {
    await _eventsSub?.cancel();
    await _statusSub?.cancel();
    await _socket?.close();
    return super.close();
  }
}
