// ==========================================
// BAGIAN: LAYAR RINGKASAN LATIHAN (OPENGYM SUMMARY)
// Menampilkan pencapaian sesi latihan:
// Total Tonase (Volume kg), Set & Reps selesai, PR baru,
// distribusi otot yang dilatih, serta sinkronisasi kalori ke profil user.
// ==========================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../../inti/tema/ikon_mapper.dart';
import '../../inti/model/catatan_aktivitas.dart';
import '../../inti/model/model_opengym_workout.dart';
import '../../penyedia/penyedia_aktivitas.dart';

class WorkoutSummaryScreen extends StatefulWidget {
  final Map<String, dynamic> workoutData;
  final int totalDurationSeconds;
  final List<ExerciseSetRecord> sessionHistory;
  final double totalCalories;
  final WorkoutSessionLog? sessionLog;

  const WorkoutSummaryScreen({
    super.key,
    required this.workoutData,
    required this.totalDurationSeconds,
    this.sessionHistory = const [],
    this.totalCalories = 0.0,
    this.sessionLog,
  });

  @override
  State<WorkoutSummaryScreen> createState() => _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends State<WorkoutSummaryScreen> {
  String _selectedFeeling = 'Pas';

  int _parseCalories(dynamic cal) {
    if (cal == null) return 0;
    if (cal is num) return cal.toInt();
    if (cal is String) return double.tryParse(cal)?.toInt() ?? 0;
    return 0;
  }

  void _finishAndSave() {
    final provider = context.read<ActivityProvider>();
    final cal = widget.totalCalories > 0
        ? widget.totalCalories.round()
        : _parseCalories(widget.workoutData['caloriesBurned']);

    final session = ActivityRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'Latihan Beban (Gym)',
      date: DateTime.now(),
      durationSeconds: widget.totalDurationSeconds,
      distanceKm: 0.0,
      calories: cal,
      steps: 0,
      averagePace: 0.0,
      route: [],
    );

    provider.saveActivitySession(session);
    Navigator.of(context)
        .popUntil((route) => route.settings.name == '/home' || route.isFirst);
  }

  String _formatDuration(int seconds) {
    if (seconds == 0) return '00:00';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final _ = context.isEn;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final onSurface = theme.colorScheme.onSurface;
    final bgColor = theme.scaffoldBackgroundColor;

    final log = widget.sessionLog;
    final double volumeKg = log != null ? log.totalVolumeKg : 0.0;
    final int completedSets = log != null
        ? log.totalSets
        : widget.sessionHistory.length;
    final double calories = widget.totalCalories > 0
        ? widget.totalCalories
        : _parseCalories(widget.workoutData['caloriesBurned']).toDouble();
    final String timeStr = _formatDuration(widget.totalDurationSeconds);
    final prRecords = log?.prRecords ?? {};

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Hero Header ──
            SliverToBoxAdapter(
              child: Container(
                constraints: const BoxConstraints(minHeight: 220),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      primary.withValues(alpha: 0.18),
                      bgColor,
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 20),
                          child: Icon(Icons.fitness_center_rounded,
                              size: 110,
                              color: primary.withValues(alpha: 0.12)),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconButton(
                            icon: Icon(Icons.arrow_back_ios_new_rounded,
                                color: onSurface),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.verified_rounded,
                                    size: 14, color: Color(0xFF10B981)),
                                SizedBox(width: 4),
                                TrText(
                                  'SESI LATIHAN SELESAI',
                                  enText: 'WORKOUT SESSION COMPLETE',
                                  style: TextStyle(
                                    color: Color(0xFF10B981),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.trPair('Pencapaian Hebat!\nLatihan Selesai',
                                'Great Achievement!\nWorkout Complete'),
                            style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: onSurface,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          log?.displayRoutineTitle ??
                              ((widget.workoutData['title']?.toString() ?? '')
                                      .isNotEmpty
                                  ? WorkoutRoutine.localizeTitle(
                                      widget.workoutData['title'].toString())
                                  : context.trPair('Program Latihan SEHATI-AI',
                                      'SEHATI-AI Workout Program')),
                          style: TextStyle(
                            fontSize: 15,
                            color: theme.textTheme.bodyMedium?.color,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ],
                ),
              ),
            ),

            // ── Personal Records Broken Badge (if any) ──
            if (prRecords.isNotEmpty)
              SliverToBoxAdapter(
                child: Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      const Text('🏆', style: TextStyle(fontSize: 28)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const TrText(
                              'Rekor Baru (Personal Record)!',
                              enText: 'New Personal Record!',
                              style: TextStyle(
                                color: Color(0xFF92400E),
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              prRecords.entries
                                  .map((e) =>
                                      '${e.key}: ${e.value.toStringAsFixed(1)} kg 1RM')
                                  .join(', '),
                              style: const TextStyle(
                                color: Color(0xFF78350F),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // ── OpenGym 4-Metric Grid ──
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildMetricCol(
                        context,
                        context.trPair('TONASE', 'VOLUME'),
                        volumeKg > 0
                            ? '${volumeKg.toStringAsFixed(0)} kg'
                            : '-',
                        const Color(0xFF0D9488),
                      ),
                      _buildDivider(),
                      _buildMetricCol(
                        context,
                        context.trPair('SET SELESAI', 'SETS DONE'),
                        '$completedSets',
                        const Color(0xFF10B981),
                      ),
                      _buildDivider(),
                      _buildMetricCol(
                        context,
                        context.trPair('DURASI', 'DURATION'),
                        timeStr,
                        const Color(0xFF0EA5E9),
                      ),
                      _buildDivider(),
                      _buildMetricCol(
                        context,
                        context.trPair('KALORI', 'CALORIES'),
                        '${calories.round()}',
                        const Color(0xFFF43F5E),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Target Muscle Groups Hit ──
            if (log != null && log.muscleSetsMap.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20.0, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const TrText(
                        'Otot yang Dilatih Hari Ini',
                        enText: 'Muscles Trained Today',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: log.muscleSetsMap.entries.map((e) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: primary.withValues(alpha: 0.25)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.fitness_center_rounded,
                                    size: 14, color: primary),
                                const SizedBox(width: 6),
                                Text(
                                  '${WorkoutExerciseSession.localizeMuscleGroup(e.key)} (${e.value} ${e.value == 1 ? 'set' : context.trPair('set', 'sets')})',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: primary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),

            // ── Feeling Feedback ──
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.trPair(
                          'Bagaimana Perasaan Anda?', 'How Did It Feel?'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.trPair(
                          'Data ini membantu SEHATI-AI menyesuaikan intensitas beban pada sesi berikutnya.',
                          'This helps SEHATI-AI adjust intensity for your next session.'),
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.textTheme.bodyMedium?.color,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildFeelingOption(
                            context,
                            'Mudah',
                            context.trPair('Mudah', 'Easy'),
                            '😊',
                            const Color(0xFF10B981)),
                        _buildFeelingOption(
                            context,
                            'Pas',
                            context.trPair('Pas', 'Just Right'),
                            '💪',
                            const Color(0xFF0D9488)),
                        _buildFeelingOption(
                            context,
                            'Keras',
                            context.trPair('Keras', 'Hard'),
                            '🔥',
                            const Color(0xFFF59E0B)),
                        _buildFeelingOption(
                            context,
                            'Maksimal',
                            context.trPair('Maksimal', 'Max Effort'),
                            '🥵',
                            const Color(0xFFEF4444)),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Exercises Sets Breakdown ──
            if (log != null && log.exercises.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                sliver: SliverList.separated(
                  itemCount: log.exercises.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) {
                    final ex = log.exercises[i];
                    final doneSets =
                        ex.sets.where((s) => s.isCompleted).toList();
                    if (doneSets.isEmpty) return const SizedBox.shrink();

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E293B)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  ex.displayName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800, fontSize: 15),
                                ),
                              ),
                              Text(
                                '${doneSets.length} ${doneSets.length == 1 ? 'Set' : context.trPair('Set', 'Sets')}',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: primary,
                                    fontSize: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: doneSets.map((s) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF0F172A)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  s.weightKg > 0
                                      ? '${s.weightKg % 1 == 0 ? s.weightKg.toInt() : s.weightKg}kg × ${s.reps}'
                                      : 'BW × ${s.reps}',
                                  style: const TextStyle(
                                      fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              )
            else
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      bottomSheet: SafeArea(
        top: false,
        child: Container(
          color: bgColor,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: ElevatedButton(
            onPressed: _finishAndSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: const TrText(
              'Simpan ke Aktivitas & Selesai',
              enText: 'Save to Activity & Finish',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 32,
      color: Colors.grey.withValues(alpha: 0.25),
    );
  }

  Widget _buildMetricCol(
      BuildContext context, String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.withValues(alpha: 0.8),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            color: color,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _buildFeelingOption(BuildContext context, String value,
      String displayLabel, String emoji, Color accentColor) {
    final theme = Theme.of(context);
    final isSelected = _selectedFeeling == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedFeeling = value),
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: isSelected
                  ? accentColor.withValues(alpha: 0.15)
                  : theme.colorScheme.surfaceContainerHighest,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? accentColor : Colors.transparent,
                width: 2.5,
              ),
            ),
            child: Center(
              child: Icon(
                IkonMapper.dariEmoji(emoji),
                size: 28,
                color: isSelected ? accentColor : Colors.grey,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            displayLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
              color: isSelected
                  ? theme.colorScheme.onSurface
                  : theme.textTheme.bodyMedium?.color,
            ),
          )
        ],
      ),
    );
  }
}
