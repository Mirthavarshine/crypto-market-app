import 'package:intl/intl.dart';

/// All number → text formatting lives here so every screen shows prices,
/// percentages and volumes the same way.
///
/// NumberFormat objects are created once (static final) and reused, because
/// creating them inside build() on every price tick would be wasteful.
abstract final class Formatters {
  static final _price2 = NumberFormat('#,##0.00', 'en_US');
  static final _price4 = NumberFormat('#,##0.0000', 'en_US');
  static final _price5 = NumberFormat('0.00000', 'en_US');

  /// $97,412.50 · $46.18 · $2.4135 · $0.39214 · $0.00001234 (as in Figma)
  /// Cheaper coins get more decimals so the price is still meaningful.
  static String price(double value) {
    final abs = value.abs();
    if (abs >= 10) return '\$${_price2.format(value)}';
    if (abs >= 1) return '\$${_price4.format(value)}';
    if (abs >= 0.01) return '\$${_price5.format(value)}';
    if (abs == 0) return '\$0.00';
    // Very small prices (SHIB, PEPE): 4 significant digits.
    return '\$${value.toStringAsPrecision(4)}';
  }

  /// +2.84% / -3.42%
  static String percent(double value) =>
      '${value >= 0 ? '+' : ''}${value.toStringAsFixed(2)}%';

  /// +$2,690.40 / -$9,001.27
  static String signedPrice(double value) =>
      '${value >= 0 ? '+' : '-'}${price(value.abs())}';

  /// $96.40B · $4.87M · $812.30K
  static String compactUsd(double value) => '\$${compact(value)}';

  /// 96.40B · 4.82M · 812.30K · 950
  static String compact(double value) {
    final abs = value.abs();
    if (abs >= 1e12) return '${(value / 1e12).toStringAsFixed(2)}T';
    if (abs >= 1e9) return '${(value / 1e9).toStringAsFixed(2)}B';
    if (abs >= 1e6) return '${(value / 1e6).toStringAsFixed(2)}M';
    if (abs >= 1e3) return '${(value / 1e3).toStringAsFixed(2)}K';
    return value.toStringAsFixed(0);
  }

  /// 291,640.18
  static String amount(double value) => _price2.format(value);
}
