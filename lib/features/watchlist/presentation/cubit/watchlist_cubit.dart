import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../market/data/market_repository.dart';
import '../../data/watchlist_storage.dart';

class WatchlistState extends Equatable {
  const WatchlistState({this.symbols = const [], this.sparklines = const {}});

  /// Saved symbols in the order the user added them.
  final List<String> symbols;

  /// symbol -> last 24 hourly closes, for the mini chart on each row.
  final Map<String, List<double>> sparklines;

  bool contains(String symbol) => symbols.contains(symbol);

  WatchlistState copyWith({
    List<String>? symbols,
    Map<String, List<double>>? sparklines,
  }) => WatchlistState(
    symbols: symbols ?? this.symbols,
    sparklines: sparklines ?? this.sparklines,
  );

  @override
  List<Object?> get props => [symbols, sparklines];
}

/// App-wide watchlist. Stores only *which* coins are saved. The prices
/// shown on the Watchlist screen come from [MarketCubit], so the watchlist
/// costs no extra price requests.
class WatchlistCubit extends Cubit<WatchlistState> {
  WatchlistCubit(this._storage, this._repository)
    : super(WatchlistState(symbols: _storage.load()));

  final WatchlistStorage _storage;
  final MarketRepository _repository;

  /// Symbols whose sparkline request is in progress (no duplicate requests).
  final _loadingSparklines = <String>{};

  void toggle(String symbol) =>
      state.contains(symbol) ? remove(symbol) : add(symbol);

  void add(String symbol, {int? atIndex}) {
    if (state.contains(symbol)) return;
    final updated = [...state.symbols];
    updated.insert(
      (atIndex ?? updated.length).clamp(0, updated.length),
      symbol,
    );
    _update(updated);
    loadSparklines(); // only fetches the new coin (others are cached)
  }

  /// Returns the removed index, so "Undo" can put it back in the same place.
  int remove(String symbol) {
    final index = state.symbols.indexOf(symbol);
    if (index == -1) return -1;
    _update([...state.symbols]..removeAt(index));
    return index;
  }

  void _update(List<String> symbols) {
    emit(state.copyWith(symbols: symbols));
    _storage.save(symbols); // fire-and-forget; prefs writes are fast
  }

  /// Fetches a 24h hourly sparkline for each saved coin that doesn't have
  /// one yet. Already-loaded sparklines are cached for the app session.
  Future<void> loadSparklines() async {
    final missing = state.symbols.where(
      (s) =>
          !state.sparklines.containsKey(s) && !_loadingSparklines.contains(s),
    );
    await Future.wait(missing.toList().map(_loadSparkline));
  }

  Future<void> _loadSparkline(String symbol) async {
    _loadingSparklines.add(symbol);
    try {
      final klines = await _repository.fetchKlinesRaw(
        symbol,
        interval: '1h',
        limit: 24,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          sparklines: {
            ...state.sparklines,
            symbol: [for (final k in klines) k.close],
          },
        ),
      );
    } on AppException {
      // A sparkline is decoration: on failure the row just doesn't show one.
    } finally {
      _loadingSparklines.remove(symbol);
    }
  }
}
