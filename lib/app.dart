import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'features/market/data/market_repository.dart';
import 'features/market/presentation/cubit/market_cubit.dart';
import 'features/watchlist/data/watchlist_storage.dart';
import 'features/watchlist/presentation/cubit/watchlist_cubit.dart';
import 'home_shell.dart';

/// Root widget. This is our whole "dependency injection":
///
/// - [RepositoryProvider] creates ONE [MarketRepository] for the app, and
///   any widget below can get it with `context.read<MarketRepository>()`.
/// - [BlocProvider] creates the app-wide [MarketCubit] and starts the first
///   load immediately (`..load()`).
///
/// flutter_bloc closes the Cubit and disposes the repository automatically
/// when this widget is removed, so nothing leaks.
class App extends StatelessWidget {
  const App({super.key, required this.prefs});

  final SharedPreferences prefs;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider(
      create: (_) => MarketRepository(),
      dispose: (repo) => repo.dispose(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) =>
                MarketCubit(context.read<MarketRepository>())..load(),
          ),
          BlocProvider(
            create: (context) => WatchlistCubit(
              WatchlistStorage(prefs),
              context.read<MarketRepository>(),
            )..loadSparklines(),
          ),
        ],
        child: MaterialApp(
          title: 'Pulse',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          home: const HomeShell(),
        ),
      ),
    );
  }
}
