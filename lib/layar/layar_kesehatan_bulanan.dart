import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../inti/l10n/app_l10n.dart';
import '../../penyedia/penyedia_aktivitas.dart';
import '../../inti/model/catatan_aktivitas.dart';

class MonthlyHealthScreen extends StatelessWidget {
  const MonthlyHealthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ActivityProvider>();
    final summaries = provider.monthlySummaries;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;

    // Calculate averages
    final avgCalIn = summaries.isEmpty
        ? 0
        : summaries.map((s) => s.caloriesConsumed).reduce((a, b) => a + b) ~/
            summaries.length;
    final avgCalBurned = summaries.isEmpty
        ? 0
        : summaries.map((s) => s.caloriesBurned).reduce((a, b) => a + b) ~/
            summaries.length;
    final avgWater = summaries.isEmpty
        ? 0.0
        : summaries.map((s) => s.waterGlasses).reduce((a, b) => a + b) /
            summaries.length;
    final avgSteps = summaries.isEmpty
        ? 0
        : summaries.map((s) => s.steps).reduce((a, b) => a + b) ~/
            summaries.length;

    // Health score (0-100)
    final stepTarget = provider.stepTarget > 0 ? provider.stepTarget : 10000;
    final waterScore = (avgWater / 8).clamp(0.0, 1.0);
    final stepsScore = (avgSteps / stepTarget).clamp(0.0, 1.0);
    final calScore =
        avgCalBurned > 0 ? (avgCalBurned / 300).clamp(0.0, 1.0) : 0.0;
    final healthScore =
        ((waterScore + stepsScore + calScore) / 3 * 100).round();

    String healthLabel;
    String healthIcon;
    Color healthColor;
    if (healthScore >= 75) {
      healthLabel =
          context.trPair('Kesehatan Sangat Baik', 'Excellent Health');
      healthIcon = '💪';
      healthColor = const Color(0xFF10B981);
    } else if (healthScore >= 50) {
      healthLabel = context.trPair('Kesehatan Cukup Baik', 'Good Health');
      healthIcon = '👍';
      healthColor = const Color(0xFFF59E0B);
    } else if (healthScore >= 25) {
      healthLabel =
          context.trPair('Perlu Ditingkatkan', 'Needs Improvement');
      healthIcon = '⚠️';
      healthColor = const Color(0xFFF97316);
    } else {
      healthLabel = context.trPair('Kurang Aktif', 'Less Active');
      healthIcon = '😔';
      healthColor = const Color(0xFFEF4444);
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: Theme.of(context).textTheme.titleLarge?.color),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          context.trPair('Laporan Bulanan', 'Monthly Report'),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins',
            color: Theme.of(context).textTheme.titleLarge?.color,
          ),
        ),
      ),
      body: summaries.isEmpty
          ? _EmptyState()
          : CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    20,
                    20,
                    28 + MediaQuery.paddingOf(context).bottom,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Health Score Card
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              healthColor.withValues(alpha: 0.15),
                              healthColor.withValues(alpha: 0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: healthColor.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          children: [
                            Text(healthIcon,
                                style: const TextStyle(fontSize: 48)),
                            const SizedBox(height: 8),
                            Text(
                              '$healthScore / 100',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                color: healthColor,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            Text(
                              healthLabel,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: healthColor,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: healthScore / 100,
                                backgroundColor:
                                    healthColor.withValues(alpha: 0.15),
                                valueColor: AlwaysStoppedAnimation(healthColor),
                                minHeight: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Average Stats
                      _SectionTitle(
                        context.trPair('Rata-rata Harian', 'Daily Average'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _AvgCard(
                            icon: Icons.local_fire_department_rounded,
                            label: context.trPair(
                              'Kalori\nMasuk',
                              'Calories\nIn',
                            ),
                            value: context.trPair(
                              '$avgCalIn kkal',
                              '$avgCalIn kcal',
                            ),
                            color: const Color(0xFFF97316),
                            isDark: isDark,
                          ),
                          const SizedBox(width: 10),
                          _AvgCard(
                            icon: Icons.health_and_safety_rounded,
                            label: context.trPair(
                              'Kalori\nTerbakar',
                              'Calories\nBurned',
                            ),
                            value: context.trPair(
                              '$avgCalBurned kkal',
                              '$avgCalBurned kcal',
                            ),
                            color: const Color(0xFF10B981),
                            isDark: isDark,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _AvgCard(
                            icon: Icons.water_drop_rounded,
                            label: context.trPair(
                              'Air\nMinum',
                              'Water\nIntake',
                            ),
                            value: context.trPair(
                              '${avgWater.toStringAsFixed(1)} gls',
                              '${avgWater.toStringAsFixed(1)} glasses',
                            ),
                            color: const Color(0xFF0D9488),
                            isDark: isDark,
                          ),
                          const SizedBox(width: 10),
                          _AvgCard(
                            icon: Icons.directions_walk_rounded,
                            label: context.trPair(
                              'Langkah\nKaki',
                              'Daily\nSteps',
                            ),
                            value: NumberFormat('#,###', context.isEn ? 'en_US' : 'id_ID').format(avgSteps),
                            color: primaryColor,
                            isDark: isDark,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Calorie Bar Chart
                      _SectionTitle(
                        context.trPair(
                          'Kalori Masuk (30 Hari)',
                          'Calories In (30 Days)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _BarChartCard(
                        summaries: summaries,
                        valueSelector: (s) => s.caloriesConsumed.toDouble(),
                        barColor: const Color(0xFFF97316),
                        isDark: isDark,
                      ),
                      const SizedBox(height: 20),

                      // Steps Line Chart
                      _SectionTitle(
                        context.trPair(
                          'Langkah Kaki (30 Hari)',
                          'Steps (30 Days)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _LineChartCard(
                        summaries: summaries,
                        lineColor: primaryColor,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 20),

                      // Water Bar Chart
                      _SectionTitle(
                        context.trPair(
                          'Air Minum (30 Hari)',
                          'Water Intake (30 Days)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _BarChartCard(
                        summaries: summaries,
                        valueSelector: (s) => s.waterGlasses.toDouble(),
                        barColor: const Color(0xFF0D9488),
                        isDark: isDark,
                        maxY: 10,
                      ),
                      const SizedBox(height: 20),

                      // Achievement breakdown + Responsive Pie Chart (Distribusi Target)
                      _SectionTitle(
                        context.trPair(
                          'Distribusi Keseimbangan Target',
                          'Target Balance Distribution',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _TargetPieChartCard(
                        waterScore: waterScore,
                        stepsScore: stepsScore,
                        calScore: calScore,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 20),

                      // Achievement breakdown
                      _SectionTitle(
                        context.trPair(
                          'Detail Pencapaian Target',
                          'Target Achievement Details',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _AchievRow(
                        icon: Icons.water_drop_rounded,
                        label: context.trPair(
                          'Target Air Minum',
                          'Water Intake Target',
                        ),
                        currentText: context.trPair(
                          '${avgWater.toStringAsFixed(1)} / 8 gls/hari',
                          '${avgWater.toStringAsFixed(1)} / 8 glasses/day',
                        ),
                        percent: waterScore,
                        color: const Color(0xFF0D9488),
                      ),
                      const SizedBox(height: 10),
                      _AchievRow(
                        icon: Icons.directions_walk_rounded,
                        label: context.trPair(
                          'Target Langkah Kaki',
                          'Step Count Target',
                        ),
                        currentText: context.trPair(
                          '${NumberFormat('#,###', 'id_ID').format(avgSteps)} / ${NumberFormat('#,###', 'id_ID').format(stepTarget)}/hari',
                          '${NumberFormat('#,###', 'en_US').format(avgSteps)} / ${NumberFormat('#,###', 'en_US').format(stepTarget)}/day',
                        ),
                        percent: stepsScore,
                        color: primaryColor,
                      ),
                      const SizedBox(height: 10),
                      _AchievRow(
                        icon: Icons.local_fire_department_rounded,
                        label: context.trPair(
                          'Target Kalori Terbakar',
                          'Calories Burned Target',
                        ),
                        currentText: context.trPair(
                          '$avgCalBurned / 300 kkal/hari',
                          '$avgCalBurned / 300 kcal/day',
                        ),
                        percent: calScore,
                        color: const Color(0xFF10B981),
                      ),
                      const SizedBox(height: 12),
                    ]),
                  ),
                ),
              ],
            ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bar_chart_rounded, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            context.trPair('Belum ada data bulanan', 'No monthly data yet'),
            style: TextStyle(
              fontSize: 18,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.trPair(
              'Lakukan aktivitas selama beberapa hari\nuntuk melihat laporan bulanan Anda.',
              'Stay active for a few days\nto see your monthly health report.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).textTheme.titleLarge?.color,
          fontFamily: 'Poppins',
        ),
      );
}

class _AvgCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isDark;

  const _AvgCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.08),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 20, color: color),
                  ),
                  Icon(
                    Icons.trending_up_rounded,
                    size: 18,
                    color: color.withValues(alpha: 0.6),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: color,
                    fontFamily: 'Poppins',
                    letterSpacing: -0.5,
                  ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label.replaceAll('\n', ' '),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.color
                      ?.withValues(alpha: 0.7),
                  letterSpacing: 0.1,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      );
}

class _BarChartCard extends StatelessWidget {
  final List<DailySummary> summaries;
  final double Function(DailySummary) valueSelector;
  final Color barColor;
  final bool isDark;
  final double? maxY;

  const _BarChartCard({
    required this.summaries,
    required this.valueSelector,
    required this.barColor,
    required this.isDark,
    this.maxY,
  });

  @override
  Widget build(BuildContext context) {
    final data = summaries.reversed.toList();
    final values = data.map(valueSelector).toList();
    final maxVal =
        values.isEmpty ? 1.0 : values.reduce((a, b) => a > b ? a : b);
    final rawMax = maxY ?? (maxVal == 0 ? 10.0 : maxVal * 1.2);
    final chartMaxY = rawMax < 4.0 ? 4.0 : rawMax;
    final yInterval = math.max((chartMaxY / 4).ceilToDouble(), 1.0);
    final xStep = math.max(1, (data.length / 5).ceil());

    return LayoutBuilder(
      builder: (context, constraints) {
        final chartWidth = math.max(constraints.maxWidth - 64, 140.0);
        final computedBarWidth = data.isEmpty
            ? 12.0
            : (chartWidth / (data.length * 1.85)).clamp(5.0, 18.0);
        final adaptiveHeight = constraints.maxWidth < 340 ? 185.0 : 210.0;

        return Container(
          height: adaptiveHeight,
          padding: const EdgeInsets.fromLTRB(12, 20, 14, 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
            border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.08)),
          ),
          child: BarChart(
            BarChartData(
              maxY: chartMaxY,
              alignment: BarChartAlignment.spaceAround,
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  getTooltipColor: (_) =>
                      isDark ? const Color(0xFF334155) : Colors.white,
                  tooltipBorder:
                      BorderSide(color: barColor.withValues(alpha: 0.3)),
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final d = data[groupIndex].date;
                    final shortDate = d.length >= 10 ? d.substring(8) : d;
                    return BarTooltipItem(
                      '$shortDate\n',
                      TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 12),
                      children: [
                        TextSpan(
                          text: rod.toY.toStringAsFixed(0),
                          style: TextStyle(
                              color: barColor,
                              fontWeight: FontWeight.w900,
                              fontSize: 15),
                        ),
                      ],
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    interval: yInterval,
                    getTitlesWidget: (val, meta) {
                      if (val == 0 || val >= meta.max * 0.96) {
                        return const SizedBox.shrink();
                      }
                      final String text;
                      if (val >= 1000) {
                        text =
                            '${(val / 1000).toStringAsFixed(val % 1000 == 0 ? 0 : 1)}k';
                      } else {
                        text = val.toInt().toString();
                      }
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        space: 4,
                        child: Text(
                          text,
                          style: TextStyle(
                              fontSize: 10, color: Theme.of(context).hintColor),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: 1,
                    getTitlesWidget: (val, meta) {
                      if ((val - val.roundToDouble()).abs() > 0.01) {
                        return const SizedBox.shrink();
                      }
                      final idx = val.round();
                      if (idx < 0 || idx >= data.length) {
                        return const SizedBox.shrink();
                      }
                      final isFirst = idx == 0;
                      final isLast = idx == data.length - 1;
                      final isStep = idx % xStep == 0;
                      final tooCloseToLast = !isLast &&
                          (data.length - 1 - idx) <
                              math.max(1, (xStep * 0.7).ceil());

                      if (isFirst || (isStep && !tooCloseToLast) || isLast) {
                        final rawDate = data[idx].date;
                        final dateStr = rawDate.length >= 10
                            ? rawDate.substring(8)
                            : '${idx + 1}';
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          space: 6,
                          child: Text(
                            dateStr,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color:
                                  Theme.of(context).textTheme.bodySmall?.color,
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: yInterval,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.06),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              barGroups: List.generate(data.length, (i) {
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: valueSelector(data[i]),
                      color: barColor,
                      width: computedBarWidth,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(4)),
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: chartMaxY,
                        color: barColor.withValues(alpha: 0.05),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        );
      },
    );
  }
}

class _LineChartCard extends StatelessWidget {
  final List<DailySummary> summaries;
  final Color lineColor;
  final bool isDark;

  const _LineChartCard(
      {required this.summaries, required this.lineColor, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final data = summaries.reversed.toList();
    final values = data.map((s) => s.steps.toDouble()).toList();
    final maxSteps =
        values.isEmpty ? 10000.0 : values.reduce((a, b) => a > b ? a : b);
    final rawMax = maxSteps == 0 ? 10000.0 : maxSteps * 1.2;
    final chartMaxY = rawMax < 100.0 ? 100.0 : rawMax;
    final yInterval = math.max((chartMaxY / 4).ceilToDouble(), 25.0);
    final xStep = math.max(1, (data.length / 5).ceil());

    return LayoutBuilder(
      builder: (context, constraints) {
        final adaptiveHeight = constraints.maxWidth < 340 ? 185.0 : 210.0;
        return Container(
          height: adaptiveHeight,
          padding: const EdgeInsets.fromLTRB(12, 20, 14, 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
            border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.08)),
          ),
          child: LineChart(
            LineChartData(
              maxY: chartMaxY,
              minY: 0,
              minX: 0,
              maxX: math.max(1.0, (data.length - 1).toDouble()),
              clipData: const FlClipData.all(),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  getTooltipColor: (_) =>
                      isDark ? const Color(0xFF334155) : Colors.white,
                  getTooltipItems: (items) {
                    return items.map((item) {
                      return LineTooltipItem(
                        '${NumberFormat('#,###', isEn ? 'en_US' : 'id_ID').format(item.y)} ${isEn ? 'steps' : 'langkah'}',
                        TextStyle(color: lineColor, fontWeight: FontWeight.bold),
                      );
                    }).toList();
                  },
                ),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: yInterval,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.06),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 42,
                    interval: yInterval,
                    getTitlesWidget: (val, meta) {
                      if (val == 0 || val >= meta.max * 0.96) {
                        return const SizedBox.shrink();
                      }
                      if (val >= 1000) {
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          space: 4,
                          child: Text(
                            '${(val / 1000).toStringAsFixed(val % 1000 == 0 ? 0 : 1)}k',
                            style: TextStyle(
                                fontSize: 10,
                                color: Theme.of(context).hintColor),
                          ),
                        );
                      }
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        space: 4,
                        child: Text(val.toInt().toString(),
                            style: TextStyle(
                                fontSize: 10,
                                color: Theme.of(context).hintColor)),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: 1,
                    getTitlesWidget: (val, meta) {
                      if ((val - val.roundToDouble()).abs() > 0.01) {
                        return const SizedBox.shrink();
                      }
                      final idx = val.round();
                      if (idx < 0 || idx >= data.length) {
                        return const SizedBox.shrink();
                      }
                      final isFirst = idx == 0;
                      final isLast = idx == data.length - 1;
                      final isStep = idx % xStep == 0;
                      final tooCloseToLast = !isLast &&
                          (data.length - 1 - idx) <
                              math.max(1, (xStep * 0.7).ceil());

                      if (isFirst || (isStep && !tooCloseToLast) || isLast) {
                        final rawDate = data[idx].date;
                        final dateStr = rawDate.length >= 10
                            ? rawDate.substring(8)
                            : '${idx + 1}';
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          space: 6,
                          child: Text(
                            dateStr,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color:
                                  Theme.of(context).textTheme.bodySmall?.color,
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: List.generate(data.length, (i) {
                    return FlSpot(i.toDouble(), data[i].steps.toDouble());
                  }),
                  isCurved: true,
                  preventCurveOverShooting: true,
                  curveSmoothness: 0.32,
              color: lineColor,
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) =>
                    FlDotCirclePainter(
                  radius: 4,
                  color: Colors.white,
                  strokeWidth: 3,
                  strokeColor: lineColor,
                ),
                checkToShowDot: (spot, barData) =>
                    spot.x % 5 == 0 || spot.x == barData.spots.length - 1,
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    lineColor.withValues(alpha: 0.3),
                    lineColor.withValues(alpha: 0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
      },
    );
  }
}

class _TargetPieChartCard extends StatelessWidget {
  final double waterScore;
  final double stepsScore;
  final double calScore;
  final bool isDark;

  const _TargetPieChartCard({
    required this.waterScore,
    required this.stepsScore,
    required this.calScore,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final w = waterScore.clamp(0.05, 1.0);
    final s = stepsScore.clamp(0.05, 1.0);
    final c = calScore.clamp(0.05, 1.0);
    final total = w + s + c;

    final segments = [
      (
        label: context.trPair('Air Minum', 'Water'),
        pct: (w / total) * 100,
        scorePct: (waterScore * 100).round(),
        color: const Color(0xFF0D9488),
      ),
      (
        label: context.trPair('Langkah', 'Steps'),
        pct: (s / total) * 100,
        scorePct: (stepsScore * 100).round(),
        color: const Color(0xFF0284C7),
      ),
      (
        label: context.trPair('Bakar Kalori', 'Calories Burned'),
        pct: (c / total) * 100,
        scorePct: (calScore * 100).round(),
        color: const Color(0xFF10B981),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 330;
        final chartSize = compact ? 136.0 : 158.0;
        final radius = compact ? 36.0 : 42.0;

        final pieWidget = SizedBox(
          width: chartSize,
          height: chartSize,
          child: PieChart(
            PieChartData(
              sectionsSpace: 3,
              centerSpaceRadius: compact ? 28 : 34,
              sections: segments.map((seg) {
                final showInside = seg.pct >= 12.0;
                return PieChartSectionData(
                  value: seg.pct,
                  color: seg.color,
                  radius: radius,
                  showTitle: showInside,
                  title: '${seg.pct.round()}%',
                  titlePositionPercentageOffset: 0.56,
                  titleStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                );
              }).toList(),
            ),
          ),
        );

        final legendWidget = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: segments.map((seg) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: seg.color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      seg.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white70 : const Color(0xFF334155),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${seg.scorePct}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: seg.color,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.08),
            ),
          ),
          child: compact
              ? Column(
                  children: [
                    pieWidget,
                    const SizedBox(height: 14),
                    legendWidget,
                  ],
                )
              : Row(
                  children: [
                    pieWidget,
                    const SizedBox(width: 16),
                    Expanded(child: legendWidget),
                  ],
                ),
        );
      },
    );
  }
}

class _AchievRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String currentText;
  final double percent;
  final Color color;

  const _AchievRow({
    required this.icon,
    required this.label,
    required this.currentText,
    required this.percent,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final int pct = (percent * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).textTheme.titleSmall?.color,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      currentText,
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.color
                            ?.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$pct%',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percent.clamp(0.0, 1.0),
              backgroundColor: color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}
