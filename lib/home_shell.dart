import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/app_colors.dart';
import 'features/market/presentation/cubit/market_cubit.dart';
import 'features/market/presentation/pages/market_page.dart';
import 'features/statistics/presentation/pages/statistics_page.dart';
import 'features/watchlist/presentation/pages/watchlist_page.dart';

/// The screen with the bottom tab bar: Market · Statistics · Watchlist.
///
/// Uses an [IndexedStack]: all three tabs stay alive, only one is visible.
/// Switching tabs keeps each tab's scroll position and search text.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// Lets a child switch tab, e.g. Watchlist's "Browse markets" button.
  static void selectTab(BuildContext context, int index) =>
      context.findAncestorStateOfType<_HomeShellState>()?._select(index);

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = [MarketPage(), StatisticsPage(), WatchlistPage()];

  /// Tells MarketCubit when the app returns from the background, so the
  /// live stream reconnects immediately instead of waiting for its retry.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => context.read<MarketCubit>().onAppResumed(),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle; // create the listener now (late final is lazy)
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (index == _index) return;
    // Tabs stay alive in the IndexedStack, so without this the hidden
    // Market search field would keep focus (keyboard open on other tabs)…
    FocusManager.instance.primaryFocus?.unfocus();
    // …and a tab's SnackBar (e.g. Watchlist "Undo") would follow the user,
    // because all tabs share one Scaffold. Undo only makes sense in context.
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: _BottomNav(currentIndex: _index, onTap: _select),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    (icon: Icons.trending_up_rounded, label: 'Market'),
    (icon: Icons.bar_chart_rounded, label: 'Statistics'),
    (icon: Icons.star_outline_rounded, label: 'Watchlist'),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.navBar,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    key: Key('nav_$i'), // used by the integration test
                    onTap: () => onTap(i),
                    child: _NavItem(
                      icon: _items[i].icon,
                      label: _items[i].label,
                      selected: i == currentIndex,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
  });

  final IconData icon;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.textMuted;
    return Semantics(
      selected: selected,
      button: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
