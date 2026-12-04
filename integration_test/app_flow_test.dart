// End-to-end test of the main user journey against the REAL Binance API,
// running the real app on a simulator/device:
// Market → search → filter → details (chart ranges) → Statistics → Watchlist.
import 'dart:async';

import 'package:crypto_market_app/core/network/binance_rest_client.dart';
import 'package:crypto_market_app/core/theme/app_theme.dart';
import 'package:crypto_market_app/features/market/data/market_repository.dart';
import 'package:crypto_market_app/features/market/presentation/cubit/market_cubit.dart';
import 'package:crypto_market_app/features/market/presentation/cubit/market_state.dart';
import 'package:crypto_market_app/features/market/presentation/pages/market_page.dart';
import 'package:crypto_market_app/main.dart' as app;
import 'package:crypto_market_app/shared/widgets/state_views.dart';
import 'package:dio/dio.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Network data arrives asynchronously, so pump frames until [finder]
  /// matches (pumpAndSettle can't be used: live data never "settles").
  Future<void> pumpUntil(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 25),
  }) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 250));
      if (finder.evaluate().isNotEmpty) return;
    }
    throw TestFailure('Timed out waiting for $finder');
  }

  Future<void> settle(WidgetTester tester, [int ms = 800]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(String name) => binding.takeScreenshot(name);

  String fieldText(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  testWidgets('main user journey', (tester) async {
    // Start from a clean watchlist (defaults: BTC, ETH, SOL).
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    app.main();

    // ── Loading state (skeletons, before data arrives) ───────
    await pumpUntil(tester, find.byType(SkeletonCoinList));
    await shot('00_loading');

    // ── Market ───────────────────────────────────────────────
    await pumpUntil(tester, find.text('BTC'));
    expect(find.text('Markets'), findsOneWidget);
    expect(find.textContaining('rising'), findsOneWidget);
    await settle(tester, 1500); // let coin icons load
    await shot('01_market');

    // Search by full name.
    await tester.enterText(find.byType(TextField), 'solana');
    await settle(tester);
    expect(find.text('SOL'), findsOneWidget);
    expect(find.text('BTC'), findsNothing);
    await shot('02_search');

    // Empty search state.
    await tester.enterText(find.byType(TextField), 'zzzz');
    await settle(tester);
    expect(find.textContaining('No coins match'), findsOneWidget);
    await shot('03_search_empty');

    // Regression: "Clear search" on the empty state returns to the full list.
    await tester.tap(find.text('Clear search'));
    await settle(tester);
    expect(find.text('BTC'), findsOneWidget);
    expect(fieldText(tester), isEmpty);

    // Regression: the field must still show the active query after being
    // scrolled far off-screen (disposed) and rebuilt.
    // Tap first: enterText alone won't re-focus a field it already typed into
    // once that field has been unfocused (flutter_test only re-focuses when
    // the target field changes).
    await tester.tap(find.byType(TextField));
    await settle(tester, 300);
    await tester.enterText(find.byType(TextField), 'a');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1500));
      await settle(tester, 300);
    }
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 1500));
      await settle(tester, 300);
    }
    expect(fieldText(tester), 'a');

    // Regression: switching tabs closes the keyboard (field loses focus).
    await tester.tap(find.byType(TextField));
    await settle(tester, 300);
    await tester.tap(find.byKey(const Key('nav_1')));
    await settle(tester);
    expect(
      FocusManager.instance.primaryFocus?.context?.widget,
      isNot(isA<EditableText>()),
    );
    await tester.tap(find.byKey(const Key('nav_0')));
    await settle(tester);

    // The "×" clear button also resets the list.
    await tester.tap(find.byTooltip('Clear search'));
    await settle(tester);
    expect(fieldText(tester), isEmpty);
    expect(find.text('BTC'), findsOneWidget);

    // Gainers filter.
    await tester.tap(find.text('Gainers'));
    await settle(tester);
    await shot('04_gainers');
    await tester.tap(find.text('All'));
    await settle(tester);

    // Sort sheet.
    await tester.tap(find.text('Volume'));
    await settle(tester);
    expect(find.text('Sort by'), findsOneWidget);
    await shot('05_sort_sheet');
    await tester.tap(find.text('24h change'));
    await settle(tester);
    expect(find.text('24h change'), findsOneWidget); // pill label updated
    await tester.tap(find.text('24h change'));
    await settle(tester);
    await tester.tap(find.text('Volume'));
    await settle(tester);

    // ── Coin details ─────────────────────────────────────────
    await tester.tap(find.text('BTC'));
    await pumpUntil(tester, find.byType(LineChart));
    expect(find.text('BTC / USDT'), findsOneWidget);
    expect(find.text('Market data · 24h'), findsOneWidget);
    await settle(tester, 1000);
    await shot('06_details_1d');

    await tester.tap(find.text('7D'));
    await pumpUntil(tester, find.textContaining('past 7 days'));
    await settle(tester, 1500);
    await shot('07_details_7d');

    await tester.tap(find.text('1Y'));
    await settle(tester, 2500);
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await settle(tester);
    expect(find.textContaining('Supply'), findsOneWidget);
    await shot('08_details_stats');

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    // ── Statistics ───────────────────────────────────────────
    await tester.tap(find.byKey(const Key('nav_1')));
    await settle(tester);
    expect(find.text('Market breadth'), findsOneWidget);
    await shot('09_statistics');
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await settle(tester);
    await shot('10_statistics_charts');
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await settle(tester);
    await shot('11_statistics_movers');

    // ── Watchlist ────────────────────────────────────────────
    await tester.tap(find.byKey(const Key('nav_2')));
    await settle(tester, 2000); // sparklines
    expect(find.text('Bitcoin'), findsOneWidget);
    expect(find.text('3 coins · live prices'), findsOneWidget);
    await shot('12_watchlist');

    // Remove + Undo.
    await tester.tap(find.byTooltip('Remove Bitcoin from watchlist'));
    await settle(tester);
    expect(find.text('2 coins · live prices'), findsOneWidget);
    await shot('13_watchlist_removed');
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(find.text('3 coins · live prices'), findsOneWidget);

    // Regression: the Undo SnackBar is removed when switching tabs.
    await tester.tap(find.byTooltip('Remove Bitcoin from watchlist'));
    await settle(tester);
    expect(find.text('Undo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_0')));
    await settle(tester);
    expect(find.text('Undo'), findsNothing);
    await tester.tap(find.byKey(const Key('nav_2')));
    await settle(tester);

    // Regression: the Undo SnackBar auto-dismisses after its 4s duration.
    await tester.tap(find.byTooltip('Remove Ethereum from watchlist'));
    await settle(tester);
    expect(find.text('Undo'), findsOneWidget);
    await settle(tester, 5500);
    expect(find.text('Undo'), findsNothing);

    // Empty state.
    for (final name in ['Solana']) {
      await tester.tap(find.byTooltip('Remove $name from watchlist'));
      await settle(tester, 300);
    }
    expect(find.text('Your watchlist is empty'), findsOneWidget);
    await shot('14_watchlist_empty');

    // Leave the device with the default watchlist.
    await prefs.clear();
  });

  testWidgets('shows the error state when Binance is unreachable', (
    tester,
  ) async {
    // Real Dio client pointed at a host that does not exist: exercises the
    // real failure path (DioException → AppException → ErrorView).
    final unreachable = MarketRepository(
      client: BinanceRestClient(
        dio: Dio(
          BaseOptions(
            baseUrl: 'https://binance.invalid',
            connectTimeout: const Duration(seconds: 5),
          ),
        ),
      ),
    );
    final cubit = MarketCubit(unreachable);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          home: const Scaffold(body: MarketPage()),
        ),
      ),
    );
    unawaited(cubit.load());

    await pumpUntil(tester, find.text("Couldn't load market data"));
    expect(find.text('Try again'), findsOneWidget);
    await settle(tester); // let the frame render before the screenshot
    await shot('15_error');

    // Retry goes back through loading and fails again (host still invalid).
    await tester.tap(find.text('Try again'));
    await pumpUntil(tester, find.text("Couldn't load market data"));
    expect(cubit.state.status, MarketStatus.failure);

    await cubit.close();
  });
}
