import 'package:shared_preferences/shared_preferences.dart';

/// Saves the watchlist (a list of symbols like ["BTCUSDT", "ETHUSDT"]) on
/// the device using shared_preferences: a simple key–value store
/// (NSUserDefaults on iOS, SharedPreferences on Android).
///
/// We only store symbols, never prices. Prices are always live from Binance.
class WatchlistStorage {
  WatchlistStorage(this._prefs);

  final SharedPreferences _prefs;

  static const _key = 'watchlist_symbols';

  /// Coins shown the very first time the app opens (matches the Figma demo).
  static const defaultSymbols = ['BTCUSDT', 'ETHUSDT', 'SOLUSDT'];

  /// Returns the saved list, or the defaults on first launch.
  /// (An empty saved list stays empty: the user removed everything.)
  List<String> load() => _prefs.getStringList(_key) ?? defaultSymbols;

  Future<void> save(List<String> symbols) =>
      _prefs.setStringList(_key, symbols);
}
