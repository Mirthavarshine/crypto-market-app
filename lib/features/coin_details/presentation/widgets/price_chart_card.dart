import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/segmented_tabs.dart';
import '../../data/models/chart_range.dart';
import '../../data/models/kline.dart';

/// Card with range high/low, the line chart, time labels and range tabs.
class PriceChartCard extends StatelessWidget {
  const PriceChartCard({
    super.key,
    required this.range,
    required this.klines,
    required this.isLoading,
    required this.error,
    required this.isUp,
    required this.onRangeSelected,
    required this.onRetry,
  });

  final ChartRange range;
  final List<Kline>? klines;
  final bool isLoading;
  final String? error;
  final bool isUp;
  final ValueChanged<ChartRange> onRangeSelected;
  final VoidCallback onRetry;

  static const double _chartHeight = 200;

  @override
  Widget build(BuildContext context) {
    final data = klines;
    final hasData = data != null && data.length > 1;

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _HighLow(label: 'High', value: hasData ? _high(data) : null),
                _HighLow(label: 'Low', value: hasData ? _low(data) : null),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: _chartHeight,
            child: switch ((hasData, error, isLoading)) {
              (true, _, _) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: _LineChart(klines: data!, range: range, isUp: isUp),
              ),
              (false, final String message, _) => _ChartError(
                message: message,
                onRetry: onRetry,
              ),
              (false, null, true) => const Center(
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              _ => Center(
                child: Text('No chart data', style: AppTextStyles.caption),
              ),
            },
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _TimeAxis(klines: hasData ? data : null, range: range),
          ),
          const SizedBox(height: 12),
          _RangeTabs(selected: range, onSelected: onRangeSelected),
        ],
      ),
    );
  }

  static double _high(List<Kline> k) => k.map((e) => e.high).reduce(math.max);
  static double _low(List<Kline> k) => k.map((e) => e.low).reduce(math.min);
}

class _LineChart extends StatelessWidget {
  const _LineChart({
    required this.klines,
    required this.range,
    required this.isUp,
  });

  final List<Kline> klines;
  final ChartRange range;
  final bool isUp;

  @override
  Widget build(BuildContext context) {
    final color = isUp ? AppColors.up : AppColors.down;
    // X = candle index, Y = close price.
    final spots = [
      for (var i = 0; i < klines.length; i++)
        FlSpot(i.toDouble(), klines[i].close),
    ];
    final closes = klines.map((k) => k.close);
    final minY = closes.reduce(math.min);
    final maxY = closes.reduce(math.max);
    final pad = (maxY - minY) * 0.08;

    return LineChart(
      duration: const Duration(milliseconds: 250),
      LineChartData(
        minY: minY - pad,
        maxY: maxY + pad,
        minX: 0,
        maxX: (klines.length - 1).toDouble(),
        borderData: FlBorderData(show: false),
        // We draw our own time labels below the chart (simpler layout).
        titlesData: const FlTitlesData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: maxY == minY ? 1 : (maxY - minY + 2 * pad) / 4,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.divider, strokeWidth: 1),
        ),
        lineTouchData: LineTouchData(
          // Dashed vertical line + dot at the touched point.
          getTouchedSpotIndicator: (bar, indexes) => [
            for (final _ in indexes)
              TouchedSpotIndicatorData(
                const FlLine(
                  color: AppColors.textSecondary,
                  strokeWidth: 1,
                  dashArray: [3, 4],
                ),
                FlDotData(
                  getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                    radius: 4.5,
                    color: color,
                    strokeWidth: 2,
                    strokeColor: AppColors.background,
                  ),
                ),
              ),
          ],
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.selectedTab,
            tooltipBorderRadius: BorderRadius.circular(10),
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (touched) => [
              for (final s in touched)
                LineTooltipItem(
                  '${Formatters.price(s.y)}\n',
                  AppTextStyles.number(size: 13),
                  children: [
                    TextSpan(
                      text: _tooltipTime(klines[s.x.toInt()].openTime),
                      style: AppTextStyles.body(
                        size: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            color: color,
            barWidth: 2,
            isStrokeJoinRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: 0.22),
                  color.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _tooltipTime(DateTime t) => switch (range) {
    ChartRange.day || ChartRange.week => DateFormat('MMM d, HH:mm').format(t),
    ChartRange.month => DateFormat('MMM d, HH:00').format(t),
    _ => DateFormat('MMM d, y').format(t),
  };
}

/// 4 evenly spaced time labels under the chart.
class _TimeAxis extends StatelessWidget {
  const _TimeAxis({required this.klines, required this.range});

  final List<Kline>? klines;
  final ChartRange range;

  @override
  Widget build(BuildContext context) {
    final k = klines;
    if (k == null) return const SizedBox(height: 14);
    final format = switch (range) {
      ChartRange.day => DateFormat('HH:mm'),
      ChartRange.week || ChartRange.month => DateFormat('MMM d'),
      ChartRange.quarter || ChartRange.year => DateFormat('MMM'),
    };
    const count = 4;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < count; i++)
          Text(
            i == count - 1
                ? 'Now'
                : format.format(k[(k.length - 1) * i ~/ (count - 1)].openTime),
            style: AppTextStyles.body(size: 11, color: AppColors.textMuted),
          ),
      ],
    );
  }
}

class _HighLow extends StatelessWidget {
  const _HighLow({required this.label, required this.value});

  final String label;
  final double? value;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: '$label ',
        style: AppTextStyles.label,
        children: [
          TextSpan(
            text: value == null ? '—' : Formatters.price(value!),
            style: AppTextStyles.number(size: 12, weight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _ChartError extends StatelessWidget {
  const _ChartError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.show_chart_rounded, color: AppColors.textMuted),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body(
                size: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _RangeTabs extends StatelessWidget {
  const _RangeTabs({required this.selected, required this.onSelected});

  final ChartRange selected;
  final ValueChanged<ChartRange> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SegmentedTabs<ChartRange>(
        values: ChartRange.values,
        selected: selected,
        labelOf: (range) => range.label,
        onSelected: onSelected,
        expand: true,
      ),
    );
  }
}
