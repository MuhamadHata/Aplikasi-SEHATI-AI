import 'package:flutter/material.dart';
import '../../inti/tema/ikon_mapper.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';
import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../../penyedia/penyedia_aktivitas.dart';
import '../../inti/model/catatan_aktivitas.dart';
import 'layar_detail_aktivitas.dart';

class ActivityHistoryScreen extends StatefulWidget {
  const ActivityHistoryScreen({super.key});

  @override
  State<ActivityHistoryScreen> createState() => _ActivityHistoryScreenState();
}

class _ActivityHistoryScreenState extends State<ActivityHistoryScreen> {
  int _selectedTab = 0; // 0: Daily, 1: All Records

  Map<String, List<ActivityRecord>> _groupByDate(List<ActivityRecord> history) {
    final Map<String, List<ActivityRecord>> grouped = {};
    for (final record in history) {
      final dateKey = DateFormat('yyyy-MM-dd', 'id_ID').format(record.date);
      if (!grouped.containsKey(dateKey)) {
        grouped[dateKey] = [];
      }
      grouped[dateKey]!.add(record);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ActivityProvider>();
    final history = provider.history;
    final groupedByDate = _groupByDate(history);

    // Merge dates from history, daily summaries, and today
    final allDatesSet = <String>{...groupedByDate.keys};
    for (final s in provider.dailySummaries) {
      allDatesSet.add(s.date);
    }
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    allDatesSet.add(todayStr);

    final sortedDates = allDatesSet.toList()..sort((a, b) => b.compareTo(a));
    final hasAnyData = sortedDates.isNotEmpty || history.isNotEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        title: Text(
          context.trPair('Riwayat Aktivitas', 'Activity History'),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                  ) ??
              const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 17,
              ),
        ),
      ),
      body: !hasAnyData
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          Icons.calendar_month_rounded,
                          size: 42,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      context.trPair('Belum Ada Riwayat Aktivitas',
                          'No Activity History Yet'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Poppins',
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.trPair(
                        'Mulai bergerak, minum air, atau lakukan olahraga untuk mulai merekam progres harian Anda!',
                        'Start moving, drinking water, or working out to start recording your daily progress!',
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white60 : const Color(0xFF64748B),
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        context.trPair('Mulai Aktivitas', 'Start Activity'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                // Tab buttons
                Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: _TabButton(
                          label: context.trPair('Per Hari (${sortedDates.length})',
                              'Daily (${sortedDates.length})'),
                          isActive: _selectedTab == 0,
                          onPressed: () => setState(() => _selectedTab = 0),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _TabButton(
                          label: context.trPair(
                              'Semua Catatan (${history.length})',
                              'All Records (${history.length})'),
                          isActive: _selectedTab == 1,
                          onPressed: () => setState(() => _selectedTab = 1),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _selectedTab == 0
                      ? ListView.separated(
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          padding: EdgeInsets.fromLTRB(
                            16,
                            16,
                            16,
                            28 + MediaQuery.paddingOf(context).bottom,
                          ),
                          itemCount: sortedDates.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final dateKey = sortedDates[index];
                            final items = groupedByDate[dateKey] ?? [];
                            return _DailyCard(records: items, dateKey: dateKey);
                          },
                        )
                      : (history.isEmpty
                          ? Center(
                              child: Text(
                                context.trPair(
                                    'Belum ada catatan olahraga GPS tersimpan.',
                                    'No GPS workout records saved yet.'),
                                style: TextStyle(
                                  color: isDark ? Colors.white54 : const Color(0xFF64748B),
                                  fontSize: 13,
                                ),
                              ),
                            )
                          : ListView.separated(
                              physics: const BouncingScrollPhysics(
                                parent: AlwaysScrollableScrollPhysics(),
                              ),
                              padding: EdgeInsets.fromLTRB(
                                16,
                                16,
                                16,
                                28 + MediaQuery.paddingOf(context).bottom,
                              ),
                              itemCount: history.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                final record = history[index];
                                return _HistoryCard(record: record);
                              },
                            )),
                ),
              ],
            ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onPressed;

  const _TabButton({
    required this.label,
    required this.isActive,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: isActive
                ? Theme.of(context).primaryColor.withValues(alpha: 0.2)
                : Colors.transparent,
            border: Border.all(
              color: isActive
                  ? Theme.of(context).primaryColor
                  : Theme.of(context).dividerColor,
              width: isActive ? 2 : 1,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isActive
                        ? Theme.of(context).primaryColor
                        : Theme.of(context).textTheme.bodyMedium?.color,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyCard extends StatefulWidget {
  final List<ActivityRecord> records;
  final String dateKey;

  const _DailyCard({required this.records, required this.dateKey});

  @override
  State<_DailyCard> createState() => _DailyCardState();
}

class _DailyCardState extends State<_DailyCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ActivityProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Calculate daily totals from records
    int totalStepsFromRecords = 0;
    int totalCaloriesBurned = 0;

    for (final record in widget.records) {
      totalStepsFromRecords += record.steps;
      totalCaloriesBurned += record.calories;
    }

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final isToday = widget.dateKey == todayStr;

    int stepsAchieved = totalStepsFromRecords;
    int waterAchieved = 0;
    int caloriesConsumed = 0;
    List<FoodLog> displayFoodLogs = [];
    int stepTarget = provider.stepTarget;
    int waterTarget = provider.waterTarget;
    int calorieTarget = provider.calorieTarget;

    if (isToday) {
      stepsAchieved = provider.steps;
      waterAchieved = provider.waterGlasses;
      caloriesConsumed = provider.calorieConsumed;
      totalCaloriesBurned = provider.caloriesBurned;
      displayFoodLogs = provider.foodLogs;
    } else {
      // Find summary for this date
      final summary = provider.dailySummaries.firstWhere(
        (s) => s.date == widget.dateKey,
        orElse: () => DailySummary(
            date: widget.dateKey,
            caloriesConsumed: 0,
            caloriesBurned: totalCaloriesBurned,
            steps: stepsAchieved,
            waterGlasses: 0,
            foodLogs: []),
      );
      stepsAchieved = summary.steps;
      waterAchieved = summary.waterGlasses;
      caloriesConsumed = summary.caloriesConsumed;
      totalCaloriesBurned = summary.caloriesBurned;
      displayFoodLogs = summary.foodLogs;
    }

    final dateObj = DateTime.parse(widget.dateKey);
    final isEn = context.isEn;
    final dayFormat =
        DateFormat('EEEE, dd MMMM yyyy', isEn ? 'en_US' : 'id_ID');
    final dayStr = dayFormat.format(dateObj);

    SleepRecord? sleepRecord;
    for (final s in provider.sleepLogs) {
      if (s.date == widget.dateKey) {
        sleepRecord = s;
        break;
      }
    }

    int targetsMet = 0;
    if (stepTarget > 0 && stepsAchieved >= stepTarget) targetsMet++;
    if (waterTarget > 0 && waterAchieved >= waterTarget) targetsMet++;
    if (calorieTarget > 0 && caloriesConsumed > 0 && caloriesConsumed <= calorieTarget) {
      targetsMet++;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    isToday
                                        ? context.trPair('Hari Ini', 'Today')
                                        : dayStr,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          fontFamily: 'Poppins',
                                          color: isToday
                                              ? Theme.of(context).primaryColor
                                              : null,
                                        ),
                                  ),
                                ),
                                if (targetsMet > 0) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: Colors.green.withValues(alpha: 0.3)),
                                    ),
                                    child: Text(
                                      context.trPair('$targetsMet/3 Target',
                                          '$targetsMet/3 Targets'),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              context.trPair(
                                '${widget.records.length} aktivitas olahraga • $waterAchieved/$waterTarget gelas air',
                                '${widget.records.length} workouts • $waterAchieved/$waterTarget glasses of water',
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .primaryColor
                              .withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: Theme.of(context).primaryColor,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Progress Bars for Targets
                  _TargetProgressRow(
                    label: context.trPair('Langkah', 'Steps'),
                    icon: '👟',
                    achieved: stepsAchieved,
                    target: stepTarget,
                    unit: context.trPair('langkah', 'steps'),
                    color: Colors.blue,
                  ),
                  const SizedBox(height: 10),
                  _TargetProgressRow(
                    label: context.trPair('Air Minum', 'Water Intake'),
                    icon: '💧',
                    achieved: waterAchieved,
                    target: waterTarget,
                    unit: context.trPair('gelas', 'glasses'),
                    color: Colors.cyan,
                  ),
                  const SizedBox(height: 10),
                  _TargetProgressRow(
                    label: context.trPair('Kalori Masuk', 'Calories In'),
                    icon: '🔥',
                    achieved: caloriesConsumed,
                    target: calorieTarget,
                    unit: context.trPair('kkal', 'kcal'),
                    color: Colors.orange,
                  ),

                  if (_isExpanded) ...[
                    const SizedBox(height: 20),
                    const Divider(),
                    const SizedBox(height: 16),

                    // Exercises Section
                    _SectionHeader(
                        title: context.trPair('Olahraga', 'Workouts'),
                        icon: Icons.fitness_center_rounded),
                    const SizedBox(height: 10),
                    if (widget.records.isEmpty)
                      _EmptySection(
                          text: context.trPair(
                              'Tidak ada aktivitas olahraga tercatat',
                              'No workout activities recorded'))
                    else
                      Column(
                        children: widget.records
                            .map((r) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _DailyRecordRow(
                                      record: r, isDark: isDark),
                                ))
                            .toList(),
                      ),

                    const SizedBox(height: 18),

                    // Food Section
                    _SectionHeader(
                        title: context.trPair(
                            'Makanan & Minuman', 'Food & Drinks'),
                        icon: Icons.restaurant_rounded),
                    const SizedBox(height: 10),
                    if (displayFoodLogs.isNotEmpty)
                      Column(
                        children: displayFoodLogs
                            .map((f) => _FoodLogRow(log: f, isDark: isDark))
                            .toList(),
                      )
                    else if (caloriesConsumed > 0)
                      _SummaryRow(
                        label: context.trPair(
                            'Total Asupan Kalori', 'Total Calorie Intake'),
                        value: context.trPair(
                            '$caloriesConsumed kkal', '$caloriesConsumed kcal'),
                        icon: '🍽️',
                        isDark: isDark,
                      )
                    else
                      _EmptySection(
                          text: context.trPair('Tidak ada data makanan tercatat',
                              'No food data recorded')),

                    const SizedBox(height: 18),

                    // Sleep Section
                    _SectionHeader(
                        title: context.trPair(
                            'Tidur & Pemulihan', 'Sleep & Recovery'),
                        icon: Icons.bedtime_rounded),
                    const SizedBox(height: 10),
                    if (sleepRecord != null)
                      _SummaryRow(
                        label: context.trPair('Durasi Tidur', 'Sleep Duration'),
                        value:
                            '${sleepRecord.durationLabel} (${sleepRecord.bedtimeLabel} - ${sleepRecord.wakeLabel})',
                        icon: '🌙',
                        isDark: isDark,
                      )
                    else
                      _EmptySection(
                          text: context.trPair('Tidak ada data tidur tercatat',
                              'No sleep data recorded')),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TargetProgressRow extends StatelessWidget {
  final String label;
  final String icon;
  final int achieved;
  final int target;
  final String unit;
  final Color color;

  const _TargetProgressRow({
    required this.label,
    required this.icon,
    required this.achieved,
    required this.target,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (achieved / target).clamp(0.0, 1.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                '$icon $label',
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${NumberFormat('#,###').format(achieved)} / ${NumberFormat('#,###').format(target)} $unit',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: progress >= 1.0
                    ? Colors.green
                    : (isDark ? Colors.white70 : Colors.black54),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: color.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation<Color>(
                progress >= 1.0 ? Colors.green : color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).primaryColor),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            fontFamily: 'Poppins',
          ),
        ),
      ],
    );
  }
}

class _FoodLogRow extends StatelessWidget {
  final FoodLog log;
  final bool isDark;

  const _FoodLogRow({required this.log, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF0F172A).withValues(alpha: 0.3)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(IkonMapper.dariEmoji(log.emoji), size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.foodName,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600),
                ),
                Text(
                  log.time,
                  style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white54 : Colors.black54),
                ),
              ],
            ),
          ),
          Text(
            context.trPair('${log.calories} kkal', '${log.calories} kcal'),
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.orange),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final String icon;
  final bool isDark;

  const _SummaryRow(
      {required this.label,
      required this.value,
      required this.icon,
      required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF0F172A).withValues(alpha: 0.3)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Text(label,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const Spacer(),
          Text(value,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  final String text;
  const _EmptySection({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        style: const TextStyle(
            fontSize: 13, fontStyle: FontStyle.italic, color: Colors.grey),
      ),
    );
  }
}



class _DailyRecordRow extends StatelessWidget {
  final ActivityRecord record;
  final bool isDark;

  const _DailyRecordRow({
    required this.record,
    required this.isDark,
  });

  String _formatTime(DateTime dt, bool isEn) {
    return DateFormat('HH:mm', isEn ? 'en_US' : 'id_ID').format(dt);
  }

  String _getActivityLabel(BuildContext context, String type) {
    final lower = type.toLowerCase();
    if (lower.contains('lari trail') || lower.contains('trail run')) {
      return '🌲 Trail';
    }
    if (lower.contains('sepeda trail')) {
      return context.trPair('🚵 Sepeda Trail', '🚵 Trail Cycling');
    }
    if (lower.contains('lari')) return context.trPair('🏃 Lari', '🏃 Run');
    if (lower.contains('sepeda') || lower.contains('cycling')) {
      return context.trPair('🚴 Sepeda', '🚴 Cycling');
    }
    if (lower.contains('renang') || lower.contains('swim')) {
      return context.trPair('🏊 Renang', '🏊 Swim');
    }
    if (lower.contains('gym')) return '🏋️ Gym';
    if (lower.contains('yoga')) return '🧘 Yoga';
    if (lower.contains('zumba')) return '💃 Zumba';
    if (lower.contains('pilates')) return '🤸 Pilates';
    if (lower.contains('crossfit')) return '🔥 CrossFit';
    if (lower.contains('lompat tali') || lower.contains('skipping')) {
      return '🪢 Skipping';
    }
    if (lower.contains('badminton')) return '🏸 Badminton';
    if (lower.contains('tennis')) return '🎾 Tennis';
    if (lower.contains('basket')) {
      return context.trPair('🏀 Basket', '🏀 Basketball');
    }
    if (lower.contains('futsal')) return '⚽ Futsal';
    if (lower.contains('hiking')) return '🥾 Hiking';
    return '🚶 $type';
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final formatter = NumberFormat('#,###', isEn ? 'en_US' : 'id_ID');
    final isDistance = record.distanceKm > 0;
    final statSubtitle = isDistance
        ? context.trPair(
            '${record.distanceKm.toStringAsFixed(2)} km • ${formatter.format(record.steps)} langkah',
            '${record.distanceKm.toStringAsFixed(2)} km • ${formatter.format(record.steps)} steps',
          )
        : context.trPair(
            '${(record.durationSeconds / 60).round()} menit durasi',
            '${(record.durationSeconds / 60).round()} min duration',
          );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ActivityDetailScreen(activity: record),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: isDark
                ? const Color(0xFF0F172A).withValues(alpha: 0.3)
                : const Color(0xFFF8FAFC),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 70,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatTime(record.date, isEn),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      _getActivityLabel(context, record.type),
                      style: Theme.of(context).textTheme.labelSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      context.trPair('${formatter.format(record.calories)} kkal',
                          '${formatter.format(record.calories)} kcal'),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Theme.of(context).dividerColor,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatefulWidget {
  final ActivityRecord record;
  const _HistoryCard({required this.record});

  @override
  State<_HistoryCard> createState() => _HistoryCardState();
}

class _HistoryCardState extends State<_HistoryCard> {
  final GlobalKey _globalKey = GlobalKey();
  bool _isSharing = false;

  Future<void> _shareActivity() async {
    setState(() => _isSharing = true);
    try {
      await Future.delayed(const Duration(milliseconds: 100));
      RenderRepaintBoundary boundary = _globalKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      final directory = await getTemporaryDirectory();
      final imagePath = '${directory.path}/activity_${widget.record.id}.png';
      final file = File(imagePath);
      await file.writeAsBytes(pngBytes);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(imagePath)],
          text: trPair(
            'Cek aktivitas saya di SEHATI-AI App!',
            'Check out my activity on the SEHATI-AI App!',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(trPair(
                'Gagal membagikan: $e', 'Failed to share: $e'))));
      }
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  String _getTimeOfDay(DateTime dt, bool isEn) {
    if (dt.hour >= 5 && dt.hour < 11) return isEn ? 'Morning' : 'Pagi';
    if (dt.hour >= 11 && dt.hour < 14) return isEn ? 'Afternoon' : 'Siang';
    if (dt.hour >= 14 && dt.hour < 18) return isEn ? 'Evening' : 'Sore';
    return isEn ? 'Night' : 'Malam';
  }

  String _localizedType(BuildContext context, String type) {
    final lower = type.toLowerCase();
    if (lower == 'lari') return context.trPair('Lari', 'Run');
    if (lower == 'bersepeda' || lower == 'sepeda') {
      return context.trPair('Bersepeda', 'Cycling');
    }
    if (lower == 'sepeda trail') {
      return context.trPair('Sepeda Trail', 'Trail Cycling');
    }
    if (lower == 'trail run' || lower == 'lari trail') return 'Trail Run';
    if (lower == 'hiking') return 'Hiking';
    if (lower.contains('renang')) return context.trPair('Renang', 'Swimming');
    if (lower.contains('basket')) {
      return context.trPair('Basket', 'Basketball');
    }
    return type;
  }

  String _formatPace(double paceMinPerKm) {
    if (paceMinPerKm <= 0) return '-';
    int minutes = paceMinPerKm.floor();
    int seconds = ((paceMinPerKm - minutes) * 60).round();
    return '$minutes:${seconds.toString().padLeft(2, '0')} /km';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEn = context.isEn;
    final dateFormat = DateFormat(
      isEn ? "dd MMMM yyyy 'at' HH.mm" : "dd MMMM yyyy 'pukul' HH.mm",
      isEn ? 'en_US' : 'id_ID',
    );
    final dateStr = dateFormat.format(widget.record.date);
    final timeOfDay = _getTimeOfDay(widget.record.date, isEn);
    final isAI = widget.record.type == 'Latihan AI';
    final formatter = NumberFormat('#,###', isEn ? 'en_US' : 'id_ID');

    String title;
    if (isAI) {
      title = context.trPair('Latihan AI $timeOfDay', '$timeOfDay AI Workout');
    } else {
      final typeLabel = _localizedType(context, widget.record.type);
      title = isEn ? '$timeOfDay $typeLabel' : '$typeLabel $timeOfDay';
    }

    return RepaintBoundary(
      key: _globalKey,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header (Avatar + Name/Date)
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Theme.of(context).primaryColor,
                  child: const Text('A',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 21)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.trPair('Anda', 'You'),
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                      Text(
                        '$dateStr • SEHATI-AI App',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Activity Title
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Poppins',
                  ),
            ),
            const SizedBox(height: 12),

            // Stats Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isAI && widget.record.distanceKm > 0)
                  Expanded(
                      child: _HistoryStatCol(
                          context.trPair('Jarak', 'Distance'),
                          '${widget.record.distanceKm.toStringAsFixed(2)} km')),
                if (!isAI && widget.record.steps > 0)
                  Expanded(
                      child: _HistoryStatCol(
                          context.trPair('Langkah', 'Steps'),
                          formatter.format(widget.record.steps))),
                if (!isAI && widget.record.averagePace > 0)
                  Expanded(
                      child: _HistoryStatCol(
                          'Pace', _formatPace(widget.record.averagePace))),
                if (isAI || widget.record.distanceKm == 0)
                  Expanded(
                      child: _HistoryStatCol(
                          context.trPair('Durasi', 'Duration'),
                          '${(widget.record.durationSeconds / 60).round()} min')),
                Expanded(
                    child: _HistoryStatCol(
                        context.trPair('Kalori', 'Calories'),
                        context.trPair(
                            '${formatter.format(widget.record.calories)} kkal',
                            '${formatter.format(widget.record.calories)} kcal'))),
              ],
            ),
            const SizedBox(height: 16),

            // Banner / Kudos replica (Hide when sharing to make cleaner receipt)
            if (!_isSharing)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F172A).withValues(alpha: 0.5)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFE8E7FA),
                        shape: BoxShape.circle,
                      ),
                      child: const Text('🌟', style: TextStyle(fontSize: 21)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.trPair(
                            'Aktivitas yang luar biasa!', 'Awesome activity!'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ActivityDetailScreen(activity: widget.record),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).primaryColor,
                        side:
                            BorderSide(color: Theme.of(context).primaryColor),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                      ),
                      child: Text(context.trPair('Detail', 'Details'),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: _shareActivity,
                      style: TextButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 0),
                      ),
                      child: Text(context.trPair('Bagikan', 'Share'),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // Map View
            if (!isAI)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 250,
                  width: double.infinity,
                  child: widget.record.route.isNotEmpty
                      ? _RouteMapView(route: widget.record.route)
                      : Container(
                          color: isDark
                              ? const Color(0xFF1E293B)
                              : const Color(0xFFF8FAFC),
                          child: Center(
                            child: Icon(Icons.map_rounded,
                                color: Theme.of(context).dividerColor,
                                size: 40),
                          ),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HistoryStatCol extends StatelessWidget {
  final String label;
  final String value;
  const _HistoryStatCol(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontFamily: 'Poppins',
              ),
        ),
      ],
    );
  }
}

// ─── Route Map View (flutter_map / OpenStreetMap) ─────────────────────────────
class _RouteMapView extends StatelessWidget {
  final List<LatLng> route;
  const _RouteMapView({required this.route});

  @override
  Widget build(BuildContext context) {
    if (route.isEmpty) return const SizedBox.shrink();
    final center = route[route.length ~/ 2];
    return fm.FlutterMap(
      options: fm.MapOptions(
        initialCenter: center,
        initialZoom: 15,
        interactionOptions: const fm.InteractionOptions(
          flags: fm.InteractiveFlag.none,
        ),
      ),
      children: [
        fm.TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.sehati.ai',
        ),
        if (route.length >= 2)
          fm.PolylineLayer(
            polylines: [
              fm.Polyline(
                points: route,
                strokeWidth: 5,
                color: Colors.deepOrange,
                borderStrokeWidth: 1,
                borderColor: Colors.white.withValues(alpha: 0.5),
              ),
            ],
          ),
        if (route.isNotEmpty)
          fm.MarkerLayer(
            markers: [
              fm.Marker(
                point: route.first,
                width: 20,
                height: 20,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              if (route.length >= 2)
                fm.Marker(
                  point: route.last,
                  width: 20,
                  height: 20,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.orange,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
