import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/market_state.dart';

/// Opens the "Sort by" bottom sheet and returns the option the user picked,
/// or null if they dismissed it.
Future<MarketSort?> showSortSheet(BuildContext context, MarketSort current) {
  return showModalBottomSheet<MarketSort>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sort by',
              style: AppTextStyles.sectionTitle.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 8),
            // RadioGroup manages which Radio is selected (Flutter 3.35+ API).
            RadioGroup<MarketSort>(
              groupValue: current,
              onChanged: (value) => Navigator.pop(context, value),
              child: Column(
                children: [
                  for (final option in MarketSort.values)
                    RadioListTile<MarketSort>(
                      value: option,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.trailing,
                      activeColor: AppColors.accent,
                      title: Text(option.label, style: AppTextStyles.body()),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
