/// The time-range tabs on the Coin Details chart (1D · 7D · 30D · 90D · 1Y).
///
/// Each range maps to a Binance kline `interval` and `limit` so that every
/// chart has roughly 90–365 points: enough detail, small download.
enum ChartRange {
  day('1D', '24 hours', interval: '15m', limit: 96), // 96 × 15 min = 24 h
  week('7D', '7 days', interval: '1h', limit: 168), // 168 × 1 h = 7 d
  month('30D', '30 days', interval: '4h', limit: 180), // 180 × 4 h = 30 d
  quarter('90D', '90 days', interval: '1d', limit: 90),
  year('1Y', 'year', interval: '1d', limit: 365);

  const ChartRange(
    this.label,
    this.description, {
    required this.interval,
    required this.limit,
  });

  final String label;
  final String description;
  final String interval;
  final int limit;
}
