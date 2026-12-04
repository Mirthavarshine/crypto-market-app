import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Search box. Stateful only because it owns a [TextEditingController]
/// (needed for the clear "×" button), which must be disposed.
///
/// The Cubit's [query] is the single source of truth. The controller is kept
/// in sync with it, so the field always shows what the list is filtered by,
/// even if this widget is disposed while scrolled off-screen and rebuilt, or
/// the query is cleared from elsewhere (empty-state button, Android back).
///
/// No debounce: search filters an in-memory list of ~700 coins, which takes
/// well under a millisecond, so there's no API call to protect.
class MarketSearchField extends StatefulWidget {
  const MarketSearchField({
    super.key,
    required this.query,
    required this.onChanged,
  });

  final String query;
  final ValueChanged<String> onChanged;

  @override
  State<MarketSearchField> createState() => _MarketSearchFieldState();
}

class _MarketSearchFieldState extends State<MarketSearchField> {
  late final _controller = TextEditingController(text: widget.query);

  @override
  void didUpdateWidget(MarketSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Query changed outside the field (e.g. "Clear search"): show it.
    // While typing, query == text already, so this does nothing.
    if (widget.query != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.query,
        selection: TextSelection.collapsed(offset: widget.query.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: AppColors.border),
    );

    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      // Tapping anywhere outside the field closes the keyboard.
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      textInputAction: TextInputAction.search,
      autocorrect: false,
      style: AppTextStyles.body(),
      cursorColor: AppColors.accent,
      decoration: InputDecoration(
        hintText: 'Search name or symbol',
        hintStyle: AppTextStyles.body(color: AppColors.textMuted),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.textMuted,
        ),
        // Rebuild only the suffix icon when the text changes.
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (_, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  color: AppColors.textMuted,
                  onPressed: _clear,
                ),
        ),
        filled: true,
        fillColor: AppColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.accent),
        ),
      ),
    );
  }
}
