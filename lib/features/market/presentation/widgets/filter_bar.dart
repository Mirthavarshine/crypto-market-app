import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../cubit/market_state.dart';

/// "All · Gainers · Losers" chips plus the "Sort" button on the right.
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    required this.filter,
    required this.sort,
    required this.onFilterChanged,
    required this.onSortTap,
  });

  final MarketFilter filter;
  final MarketSort sort;
  final ValueChanged<MarketFilter> onFilterChanged;
  final VoidCallback onSortTap;

  static const _labels = {
    MarketFilter.all: 'All',
    MarketFilter.gainers: 'Gainers',
    MarketFilter.losers: 'Losers',
  };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final f in MarketFilter.values) ...[
          _Pill(
            label: _labels[f]!,
            selected: f == filter,
            onTap: () => onFilterChanged(f),
          ),
          const SizedBox(width: 8),
        ],
        const Spacer(),
        _Pill(
          label: filter == MarketFilter.all ? sort.label : 'By change',
          icon: Icons.swap_vert_rounded,
          selected: false,
          onTap: onSortTap,
          semanticLabel: 'Sort list',
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.semanticLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? AppColors.background
        : (icon != null ? AppColors.textPrimary : AppColors.textSecondary);

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        color: selected ? AppColors.accent : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.accent : AppColors.border,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
