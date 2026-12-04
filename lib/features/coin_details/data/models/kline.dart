/// One candlestick from `GET /api/v3/klines`.
///
/// Binance returns each kline as a JSON *array*, not an object:
/// [openTime, open, high, low, close, volume, closeTime, ...]
/// so we read by index. We only keep what the chart needs.
class Kline {
  const Kline({
    required this.openTime,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
  });

  final DateTime openTime;
  final double open;
  final double high;
  final double low;
  final double close;

  factory Kline.fromJson(List<dynamic> json) {
    if (json.length < 5) throw const FormatException('Invalid kline');
    double d(int i) => double.parse('${json[i]}');
    return Kline(
      openTime: DateTime.fromMillisecondsSinceEpoch((json[0] as num).toInt()),
      open: d(1),
      high: d(2),
      low: d(3),
      close: d(4),
    );
  }
}
