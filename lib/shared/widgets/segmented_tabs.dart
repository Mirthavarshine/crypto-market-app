import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Pill-style segmented control from the Figma design.
///
/// Used for the chart range (1D · 7D · 30D · 90D · 1Y) and the
/// Gainers / Losers toggle. Generic over the value type [T], so it works with
/// an enum or a bool.
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    this.expand = false,
    this.height = 36,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T> onSelected;

  /// true: tabs share the full width equally. false: tabs hug their labels.
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final value in values)
            expand ? Expanded(child: _tab(value)) : _tab(value),
        ],
      ),
    );
  }

  Widget _tab(T value) {
    final isSelected = value == selected;
    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        color: isSelected ? AppColors.selectedTab : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: () => onSelected(value),
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: Text(
              labelOf(value),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
