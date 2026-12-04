import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/market_stats.dart';
import '../../../../shared/widgets/app_card.dart';

/// Donut chart: share of pairs rising vs falling (fl_chart PieChart).
class BreadthCard extends StatelessWidget {
  const BreadthCard({super.key, required this.stats});

  final MarketStats stats;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          SizedBox.square(
            dimension: 124,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    startDegreeOffset: -90,
                    sectionsSpace: 2,
                    centerSpaceRadius: 46,
                    sections: [
                      PieChartSectionData(
                        value: stats.rising.toDouble(),
                        color: AppColors.up,
                        radius: 12,
                        showTitle: false,
                      ),
                      PieChartSectionData(
                        value: stats.falling.toDouble(),
                        color: AppColors.down,
                        radius: 12,
                        showTitle: false,
                      ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${(stats.risingRatio * 100).round()}%',
                      style: AppTextStyles.number(
                        size: 24,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'rising',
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
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Market breadth', style: AppTextStyles.sectionTitle),
                const SizedBox(height: 12),
                _LegendRow(
                  color: AppColors.up,
                  label: 'Rising',
                  value: stats.rising,
                ),
                const SizedBox(height: 12),
                _LegendRow(
                  color: AppColors.down,
                  label: 'Falling',
                  value: stats.falling,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: AppTextStyles.body(size: 13))),
        Text('$value', style: AppTextStyles.number(size: 13)),
      ],
    );
  }
}

/// Horizontal bars: % of total USDT volume per top coin + "Others".
class VolumeShareCard extends StatelessWidget {
  const VolumeShareCard({super.key, required this.shares});

  final List<VolumeShare> shares;

  @override
  Widget build(BuildContext context) {
    // Scale bars so the biggest one fills the track.
    final maxPercent = shares.fold<double>(
      1,
      (m, s) => s.percent > m ? s.percent : m,
    );

    return AppCard(
      child: Column(
        children: [
          const _CardTitle(
            title: 'Volume share',
            trailing: 'of 24h USDT volume',
          ),
          const SizedBox(height: 14),
          for (final s in shares)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 52,
                    child: Text(
                      s.label,
                      style: AppTextStyles.body(
                        size: 13,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: s.percent / maxPercent,
                        minHeight: 10,
                        backgroundColor: AppColors.divider,
                        color: s.isOthers
                            ? AppColors.othersBar
                            : AppColors.accent,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 56,
                    child: Text(
                      '${s.percent.toStringAsFixed(1)}%',
                      textAlign: TextAlign.right,
                      style: AppTextStyles.number(size: 13),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Histogram of 24h % change (fl_chart BarChart).
class ChangeDistributionCard extends StatelessWidget {
  const ChangeDistributionCard({super.key, required this.buckets});

  final List<ChangeBucket> buckets;

  @override
  Widget build(BuildContext context) {
    final maxCount = buckets.fold<int>(1, (m, b) => b.count > m ? b.count : m);

    return AppCard(
      child: Column(
        children: [
          const _CardTitle(title: '24h change distribution', trailing: 'pairs'),
          const SizedBox(height: 16),
          SizedBox(
            height: 150,
            child: BarChart(
              BarChartData(
                maxY: maxCount * 1.2,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  // Count above each bar.
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 18,
                      getTitlesWidget: (value, meta) => Text(
                        '${buckets[value.toInt()].count}',
                        style: AppTextStyles.number(
                          size: 11,
                          weight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  // Bucket label under each bar.
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, meta) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          buckets[value.toInt()].label,
                          style: AppTextStyles.body(
                            size: 10,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < buckets.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: buckets[i].count.toDouble(),
                          width: 26,
                          color: buckets[i].isPositive
                              ? AppColors.up
                              : AppColors.down,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                            bottom: Radius.circular(2),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: Text(title, style: AppTextStyles.sectionTitle)),
        Text(trailing, style: AppTextStyles.caption),
      ],
    );
  }
}
