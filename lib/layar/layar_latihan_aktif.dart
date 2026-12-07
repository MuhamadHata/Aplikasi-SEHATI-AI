// ==========================================
// BAGIAN: LAYAR LATIHAN AKTIF (OPENGYM LIVE TRACKER)
// Pelacak sesi latihan real-time berstandar OpenGym:
// Logging set/reps/beban (kg), estimasi 1RM, waktu istirahat (Rest Timer),
// pergantian gerakan, dan audio coach TTS.
// ==========================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';

import '../../inti/model/model_opengym_workout.dart';
import '../../inti/model/basis_data_latihan_lokal.dart';
import '../../inti/model/catatan_aktivitas.dart';
import '../../inti/layanan/layanan_workout_opengym.dart';
import '../../inti/layanan/cache_gif_latihan.dart';
import '../../penyedia/penyedia_aktivitas.dart';
import 'layar_ringkasan_latihan.dart';
import 'pemutar_video_lokal.dart';
import 'pemutar_youtube_latihan.dart';

class ActiveWorkoutScreen extends StatefulWidget {
  final Map<String, dynamic>? workoutData;
  final WorkoutRoutine? routine;
  final double userWeightKg;

  const ActiveWorkoutScreen({
    super.key,
    this.workoutData,
    this.routine,
    this.userWeightKg = 65.0,
  });

  @override
  State<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends State<ActiveWorkoutScreen>
    with TickerProviderStateMixin {
  late WorkoutRoutine _activeRoutine;
  final DateTime _sessionStartTime = DateTime.now();

  // Elapsed Timer
  int _elapsedSeconds = 0;
  Timer? _elapsedTimer;

  // Rest Timer
  bool _isRestActive = false;
  int _restSecondsRemaining = 60;
  int _restTotalSeconds = 60;
  Timer? _restTimer;

  // Calorie & Volume
  double _totalCaloriesBurned = 0.0;
  Map<String, String> _lastPerformances = {};
  Map<String, double> _currentPRs = {};

  // Audio TTS
  final FlutterTts _tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _initRoutineData();
    _initTts();
    _startElapsedTimer();
    _loadHistoricalData();
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _restTimer?.cancel();
    _tts.stop();
    super.dispose();
  }

  void _initRoutineData() {
    if (widget.routine != null) {
      _activeRoutine = widget.routine!.clone();
    } else if (widget.workoutData != null) {
      _activeRoutine = OpenGymWorkoutService.instance
          .convertAiDataToRoutine(widget.workoutData!);
    } else {
      _activeRoutine = WorkoutRoutine(
        id: 'quick_blank_workout',
        title: trPair('Sesi Latihan Mandiri', 'Solo Workout Session'),
        description: trPair(
            'Latihan fleksibel dengan pencatatan beban & set',
            'Flexible workout with weight & set logging'),
        targetMuscles: trPair('Seluruh Tubuh', 'Full Body'),
        exercises: [],
      );
    }

    // Pre-warm GIF cache
    final names = _activeRoutine.exercises.map((e) => e.name).toList();
    if (names.isNotEmpty) {
      ExerciseGifCache.preWarm(names);
    }
  }

  Future<void> _loadHistoricalData() async {
    final provider = context.read<ActivityProvider>();
    final email = provider.userEmail;
    final lastPerf =
        await OpenGymWorkoutService.instance.getLastPerformances(email);
    final prs = await OpenGymWorkoutService.instance.getPersonalRecords(email);

    if (mounted) {
      setState(() {
        _lastPerformances = lastPerf;
        _currentPRs = prs;

        // Auto assign previous performances to exercises
        for (final ex in _activeRoutine.exercises) {
          final perf = _lastPerformances[ex.name.toLowerCase()];
          if (perf != null && perf.isNotEmpty) {
            ex.previousPerformance = perf;
          }
        }
      });
    }
  }

  String _ttsLang = '';

  Future<void> _initTts() async {
    try {
      _ttsLang = AppL10n.isEnglish ? 'en-US' : 'id-ID';
      await _tts.setLanguage(_ttsLang);
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
    } catch (e) {
      debugPrint('TTS Init Error: $e');
    }
  }

  Future<void> _speak(String text) async {
    try {
      final targetLang = AppL10n.isEnglish ? 'en-US' : 'id-ID';
      if (_ttsLang != targetLang) {
        _ttsLang = targetLang;
        await _tts.setLanguage(targetLang);
      }
      await _tts.speak(text);
    } catch (_) {}
  }

  void _startElapsedTimer() {
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _elapsedSeconds++;
          // MET-based live calorie estimation
          _totalCaloriesBurned = (_elapsedSeconds / 3600.0) *
              5.5 *
              widget.userWeightKg;
        });
      }
    });
  }

  // ─── Rest Timer Logic ──────────────────────────────────────────────────────
  void _triggerRestTimer(int durationSeconds) {
    _restTimer?.cancel();
    HapticFeedback.mediumImpact();

    setState(() {
      _isRestActive = true;
      _restTotalSeconds = durationSeconds;
      _restSecondsRemaining = durationSeconds;
    });

    _speak(trPair('Istirahat dimulai. Bernapaslah teratur.',
        'Rest started. Breathe steadily.'));

    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_restSecondsRemaining <= 1) {
        timer.cancel();
        setState(() => _isRestActive = false);
        HapticFeedback.heavyImpact();
        _speak(trPair('Waktu istirahat selesai! Mulai set berikutnya.',
            'Rest time is over! Start your next set.'));
      } else {
        setState(() => _restSecondsRemaining--);
        if (_restSecondsRemaining == 5) {
          _speak(trPair('5 detik lagi.', '5 seconds left.'));
        }
      }
    });
  }

  void _adjustRestTimer(int deltaSeconds) {
    setState(() {
      _restSecondsRemaining =
          (_restSecondsRemaining + deltaSeconds).clamp(5, 600);
      if (_restSecondsRemaining > _restTotalSeconds) {
        _restTotalSeconds = _restSecondsRemaining;
      }
    });
  }

  void _skipRestTimer() {
    _restTimer?.cancel();
    setState(() => _isRestActive = false);
    HapticFeedback.lightImpact();
    _speak(trPair('Istirahat dilewati. Lanjut latihan!',
        'Rest skipped. Keep going!'));
  }

  // ─── Metric Calculations ───────────────────────────────────────────────────
  double get _totalVolumeKg {
    double vol = 0.0;
    for (final ex in _activeRoutine.exercises) {
      vol += ex.totalVolumeKg;
    }
    return vol;
  }

  int get _totalCompletedSets {
    int count = 0;
    for (final ex in _activeRoutine.exercises) {
      count += ex.completedSetsCount;
    }
    return count;
  }

  int get _totalSets {
    int count = 0;
    for (final ex in _activeRoutine.exercises) {
      count += ex.sets.length;
    }
    return count;
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // ─── Finish Workout Flow ───────────────────────────────────────────────────
  void _confirmFinishWorkout() {
    if (_totalCompletedSets == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(trPair(
              'Selesaikan minimal 1 set sebelum mengakhiri latihan!',
              'Complete at least 1 set before finishing the workout!')),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_circle_rounded,
                  color: theme.colorScheme.primary, size: 24),
            ),
            const SizedBox(width: 12),
            const TrText('Selesaikan Latihan?',
                enText: 'Finish Workout?',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ],
        ),
        content: Text(
          trPair(
              'Total Tonase: ${_totalVolumeKg.toStringAsFixed(0)} kg\n'
              'Set Selesai: $_totalCompletedSets dari $_totalSets set\n'
              'Durasi: ${_formatDuration(_elapsedSeconds)}\n\n'
              'Sesi ini akan otomatis disimpan ke riwayat dan kalori harian Anda.',
              'Total Volume: ${_totalVolumeKg.toStringAsFixed(0)} kg\n'
              'Completed Sets: $_totalCompletedSets of $_totalSets sets\n'
              'Duration: ${_formatDuration(_elapsedSeconds)}\n\n'
              'This session will automatically be saved to your history and daily calories.'),
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: TrText('Lanjut Latihan',
                enText: 'Keep Training',
                style: TextStyle(color: theme.colorScheme.onSurface)),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _finishAndNavigateSummary();
            },
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const TrText('Simpan & Selesai',
                enText: 'Save & Finish',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Future<void> _finishAndNavigateSummary() async {
    _elapsedTimer?.cancel();
    _restTimer?.cancel();
    _speak(trPair('Latihan selesai! Kerja keras yang luar biasa.',
        'Workout complete! Great job.'));

    final provider = context.read<ActivityProvider>();
    final userEmail = provider.userEmail;

    // Build muscle sets map & PR records
    final Map<String, int> muscleSets = {};
    final Map<String, double> prMap = {};

    for (final ex in _activeRoutine.exercises) {
      final compCount = ex.completedSetsCount;
      if (compCount > 0) {
        final muscle = ex.bodyPart.toUpperCase();
        muscleSets[muscle] = (muscleSets[muscle] ?? 0) + compCount;

        // Check if any set broke a PR
        final best1RM = ex.best1RM;
        final oldPR = _currentPRs[ex.name.toLowerCase()] ?? 0.0;
        if (best1RM > oldPR && best1RM > 0) {
          prMap[ex.name] = best1RM;
        }
      }
    }

    // Convert sets to ExerciseSetRecord for legacy summary compatibility
    final List<ExerciseSetRecord> setRecords = [];
    for (final ex in _activeRoutine.exercises) {
      for (final s in ex.sets) {
        if (s.isCompleted) {
          setRecords.add(ExerciseSetRecord(
            exerciseName: ex.name,
            exerciseNameId: ex.nameId,
            setNumber: s.setNumber,
            repsCompleted: s.reps,
            durationSeconds: s.weightKg == 0 ? s.reps : 0,
            caloriesBurned: calculateCaloriesForReps(
              exerciseName: ex.name,
              repsCompleted: s.reps,
              weightKg: widget.userWeightKg,
            ),
            completedAt: DateTime.now(),
          ));
        }
      }
    }

    final sessionLog = WorkoutSessionLog(
      id: 'log_${DateTime.now().millisecondsSinceEpoch}',
      routineTitle: _activeRoutine.title,
      startTime: _sessionStartTime,
      endTime: DateTime.now(),
      durationSeconds: _elapsedSeconds,
      totalVolumeKg: _totalVolumeKg,
      totalSets: _totalCompletedSets,
      totalReps: _activeRoutine.exercises.fold(
          0,
          (acc, e) =>
              acc +
              e.sets
                  .where((s) => s.isCompleted)
                  .fold(0, (sub, s) => sub + s.reps)),
      totalCalories: _totalCaloriesBurned,
      exercises: _activeRoutine.exercises,
      muscleSetsMap: muscleSets,
      prRecords: prMap,
      feeling: 'Pas',
    );

    // Save locally
    await OpenGymWorkoutService.instance.saveWorkoutLog(userEmail, sessionLog);

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => WorkoutSummaryScreen(
            workoutData: {
              'title': _activeRoutine.title,
              'exercises': _activeRoutine.exercises
                  .map((e) => {
                        'name': e.name,
                        'name_id': e.nameId,
                        'sets': e.completedSetsCount,
                        'reps': e.sets.isNotEmpty ? e.sets.first.reps : 10,
                        'muscleGroup': e.bodyPart,
                      })
                  .toList(),
              'caloriesBurned': _totalCaloriesBurned.round(),
            },
            totalDurationSeconds: _elapsedSeconds,
            sessionHistory: setRecords,
            totalCalories: _totalCaloriesBurned,
            sessionLog: sessionLog,
          ),
        ),
      );
    }
  }

  void _confirmCancelWorkout() {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const TrText('Batalkan Latihan?',
            enText: 'Cancel Workout?',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        content: const TrText(
          'Data set yang sudah selesai pada sesi ini tidak akan tersimpan jika Anda keluar.',
          enText:
              'Completed sets in this session will not be saved if you exit.',
          style: TextStyle(fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const TrText('Tetap di Sini', enText: 'Stay Here'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const TrText('Keluar & Buang',
                enText: 'Exit & Discard',
                style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ─── Add Exercise On-the-Fly ───────────────────────────────────────────────
  void _showAddExerciseSheet() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    String searchQuery = '';
    String selectedBodyPart = 'all';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final _ = ctx.isEn;
          const allList = LocalExerciseDatabase.all;
          final filtered = allList.where((ex) {
            final matchBp = selectedBodyPart == 'all' ||
                ex.bodyPart.toLowerCase() == selectedBodyPart.toLowerCase();
            final matchQ = searchQuery.isEmpty ||
                ex.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
                ex.nameId.toLowerCase().contains(searchQuery.toLowerCase());
            return matchBp && matchQ;
          }).toList();

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, scrollCtrl) => Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const TrText(
                        'Tambah Gerakan Latihan',
                        enText: 'Add Exercise',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: ctx.trPair(
                          'Cari gerakan (contoh: Bench Press, Squat)...',
                          'Search exercises (e.g., Bench Press, Squat)...'),
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF1F5F9),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (q) => setSheetState(() => searchQuery = q),
                  ),
                ),
                const SizedBox(height: 10),
                // Body Part Chips
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _buildFilterChip(
                          'all',
                          ctx.trPair('Semua Otot', 'All Muscles'),
                          selectedBodyPart,
                          (v) => setSheetState(() => selectedBodyPart = v)),
                      _buildFilterChip(
                          'chest',
                          ctx.trPair('Dada', 'Chest'),
                          selectedBodyPart,
                          (v) => setSheetState(() => selectedBodyPart = v)),
                      _buildFilterChip(
                          'back',
                          ctx.trPair('Punggung', 'Back'),
                          selectedBodyPart,
                          (v) => setSheetState(() => selectedBodyPart = v)),
                      _buildFilterChip(
                          'legs',
                          ctx.trPair('Kaki', 'Legs'),
                          selectedBodyPart,
                          (v) => setSheetState(() => selectedBodyPart = v)),
                      _buildFilterChip(
                          'shoulders',
                          ctx.trPair('Bahu', 'Shoulders'),
                          selectedBodyPart,
                          (v) => setSheetState(() => selectedBodyPart = v)),
                      _buildFilterChip(
                          'arms',
                          ctx.trPair('Lengan', 'Arms'),
                          selectedBodyPart,
                          (v) => setSheetState(() => selectedBodyPart = v)),
                      _buildFilterChip(
                          'abs',
                          ctx.trPair('Perut / Core', 'Abs / Core'),
                          selectedBodyPart,
                          (v) => setSheetState(() => selectedBodyPart = v)),
                      _buildFilterChip(
                          'glutes',
                          ctx.trPair('Bokong', 'Glutes'),
                          selectedBodyPart,
                          (v) => setSheetState(() => selectedBodyPart = v)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    controller: scrollCtrl,
                    padding: EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      16 + MediaQuery.paddingOf(ctx).bottom,
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (lCtx, i) {
                      final item = filtered[i];
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        tileColor: isDark
                            ? const Color(0xFF1E293B)
                            : Colors.white,
                        leading: CircleAvatar(
                          backgroundColor:
                              theme.colorScheme.primary.withValues(alpha: 0.1),
                          child: Text(item.emoji,
                              style: const TextStyle(fontSize: 18)),
                        ),
                        title: Text(item.displayName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15)),
                        subtitle: Text(
                          '${item.name.toUpperCase()} • ${item.displayEquipment}',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                        trailing: Icon(Icons.add_circle_outline_rounded,
                            color: theme.colorScheme.primary),
                        onTap: () {
                          _addExerciseToActiveRoutine(item);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(String value, String label, String currentSelected,
      Function(String) onSelect) {
    final isSelected = currentSelected == value;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onSelect(value),
        selectedColor: theme.colorScheme.primary,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : theme.colorScheme.onSurface,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.transparent,
      ),
    );
  }

  void _addExerciseToActiveRoutine(LocalExercise ex) {
    final lastPerf = _lastPerformances[ex.name.toLowerCase()];
    final newSession = WorkoutExerciseSession(
      id: '${ex.id}_${DateTime.now().millisecondsSinceEpoch}',
      exerciseId: ex.id,
      name: ex.name,
      nameId: ex.nameId,
      bodyPart: ex.bodyPart,
      targetMuscle: ex.target,
      equipment: ex.equipment,
      gifUrl: ex.gifUrl,
      assetPath: ex.assetPath,
      previousPerformance: lastPerf,
      sets: [
        WorkoutSet(
            setNumber: 1,
            type: WorkoutSetType.normal,
            weightKg: 10.0,
            reps: ex.defaultReps > 0 ? ex.defaultReps : 10),
        WorkoutSet(
            setNumber: 2,
            type: WorkoutSetType.normal,
            weightKg: 10.0,
            reps: ex.defaultReps > 0 ? ex.defaultReps : 10),
        WorkoutSet(
            setNumber: 3,
            type: WorkoutSetType.normal,
            weightKg: 10.0,
            reps: ex.defaultReps > 0 ? ex.defaultReps : 10),
      ],
    );

    setState(() {
      _activeRoutine.exercises.add(newSession);
    });

    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ ${trPair('Ditambahkan', 'Added')}: ${ex.displayName}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ─── Exercise Preview Sheet ────────────────────────────────────────────────
  void _showExercisePreview(WorkoutExerciseSession ex) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final localEx = LocalExerciseDatabase.findByName(ex.name) ??
        LocalExerciseDatabase.findByName(ex.nameId);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final _ = ctx.isEn;
        final bottomPad = MediaQuery.paddingOf(ctx).bottom;
        return DraggableScrollableSheet(
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.55,
        expand: false,
        builder: (_, scrollCtrl) => SingleChildScrollView(
          controller: scrollCtrl,
          padding: EdgeInsets.fromLTRB(20, 12, 20, 28 + bottomPad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Indicator
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),

              // Title Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ex.displayName,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${ex.name.toUpperCase()} • ${ex.displayBodyPart.toUpperCase()}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: isDark ? 0.2 : 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, size: 20),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Badges Info Row
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildTagChip(
                    icon: Icons.fitness_center_rounded,
                    label: ex.displayTargetMuscle,
                    color: primary,
                    isDark: isDark,
                  ),
                  _buildTagChip(
                    icon: Icons.accessibility_new_rounded,
                    label: ex.displayEquipment,
                    color: const Color(0xFF10B981),
                    isDark: isDark,
                  ),
                  _buildTagChip(
                    icon: Icons.flash_on_rounded,
                    label: ex.displayPhase,
                    color: const Color(0xFFF59E0B),
                    isDark: isDark,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ─── Hero Animation Visual Card ───
              Container(
                height: 240,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    // Visual Media (Animated GIF or Video)
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: _buildExerciseMediaWidget(ex),
                      ),
                    ),

                    // Top-Left Badge: "Animasi Gerakan"
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: (isDark ? const Color(0xFF1E293B) : Colors.white)
                              .withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF10B981),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const TrText(
                              'Animasi Gerakan',
                              enText: 'Movement Animation',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Bottom-Right: Subtle YouTube Guide Button
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => openYouTubeSearch(ex.name),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444).withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.smart_display_rounded,
                                    color: Colors.white, size: 14),
                                SizedBox(width: 5),
                                TrText(
                                  'Tutorial YouTube',
                                  enText: 'YouTube Tutorial',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // ─── Target & Routine Details ───
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildModalMetric(
                      icon: Icons.repeat_rounded,
                      label: ctx.trPair('Target Sesi', 'Session Target'),
                      value: ex.sets.isNotEmpty
                          ? '${ex.sets.length} ${ctx.trPair('Set', 'Sets')} × ${ex.sets.first.reps > 0 ? ex.sets.first.reps : 12}'
                          : ctx.trPair('Mobilitas', 'Mobility'),
                      primary: primary,
                    ),
                    Container(width: 1, height: 28, color: Colors.grey.withValues(alpha: 0.2)),
                    _buildModalMetric(
                      icon: Icons.timer_outlined,
                      label: ctx.trPair('Istirahat', 'Rest'),
                      value:
                          '${ex.restDurationSeconds} ${ctx.trPair('detik', 'sec')}',
                      primary: const Color(0xFF10B981),
                    ),
                    Container(width: 1, height: 28, color: Colors.grey.withValues(alpha: 0.2)),
                    _buildModalMetric(
                      icon: Icons.fitness_center_rounded,
                      label: ctx.trPair('Fokus', 'Focus'),
                      value: ex.displayTargetMuscle,
                      primary: const Color(0xFFF59E0B),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ─── Step-by-Step Instructions ───
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.format_list_numbered_rounded,
                        color: primary, size: 18),
                  ),
                  const SizedBox(width: 10),
                  const TrText('Langkah-Langkah Pelaksanaan',
                      enText: 'Step-by-Step Instructions',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ],
              ),
              const SizedBox(height: 12),

              if (localEx != null && localEx.displayInstructions.isNotEmpty)
                ...List.generate(localEx.displayInstructions.length, (idx) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Text('${idx + 1}',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: primary)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            localEx.displayInstructions[idx],
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.9)
                                  : const Color(0xFF334155),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                })
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, color: primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          ex.notes.isNotEmpty
                              ? ex.notes
                              : ctx.trPair(
                                  'Lakukan gerakan ini dengan kontrol penuh, jaga pernapasan teratur dan postur tubuh yang stabil.',
                                  'Perform this movement with full control, steady breathing, and stable posture.'),
                          style: const TextStyle(fontSize: 13.5, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              // ─── Pro-Tip & Safety Advice ───
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.12 : 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.tips_and_updates_rounded,
                        color: Color(0xFFF59E0B), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const TrText(
                            'Tips Form & Keamanan:',
                            enText: 'Form & Safety Tips:',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: Color(0xFFD97706),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _getExerciseProTip(ex),
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.85)
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Close / Back Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const TrText('Tutup Panduan',
                      enText: 'Close Guide',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      );
      },
    );
  }

  Widget _buildModalMetric({
    required IconData icon,
    required String label,
    required String value,
    required Color primary,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: primary),
            const SizedBox(width: 4),
            Text(label,
                style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 3),
        Text(value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
      ],
    );
  }

  String _getExerciseProTip(WorkoutExerciseSession ex) {
    final lower = ex.name.toLowerCase();
    if (lower.contains('push up') || lower.contains('press')) {
      return trPair(
          'Kunci otot perut dan jangan biarkan pinggul melorot. Buang napas saat mendorong, tarik napas saat menurunkan beban.',
          'Brace your core and do not let your hips sag. Exhale as you press up, and inhale as you lower.');
    } else if (lower.contains('squat') || lower.contains('lunge')) {
      return trPair(
          'Pastikan lutut selalu sejajar dengan arah jari kaki, jangan menekuk melebihi jari kaki. Beban bertumpu pada tumit.',
          'Keep your knees aligned with your toes and avoid excessive forward cave. Drive weight through your heels.');
    } else if (lower.contains('plank') || lower.contains('core')) {
      return trPair(
          'Tarik pusar ke arah tulang belakang. Jaga garis lurus sempurna dari kepala, punggung, hingga tumit.',
          'Draw your navel toward your spine. Maintain a straight line from your head through your back to your heels.');
    } else if (lower.contains('stretch') || lower.contains('child')) {
      return trPair(
          'Tarik napas dalam melalui hidung dan hembuskan perlahan. Jangan memaksakan regangan hingga terasa sakit.',
          'Inhale deeply through your nose and exhale slowly. Never force a stretch to the point of pain.');
    }
    return trPair(
        'Lakukan gerakan dengan tempo terkontrol: 2 detik turun, 1 detik jeda, 1 detik dorong/tarik.',
        'Perform each rep with controlled tempo: 2 seconds down, 1 second pause, 1 second drive.');
  }

  Widget _buildTagChip({
    required IconData icon,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseMediaWidget(WorkoutExerciseSession ex) {
    // 1. High priority: Local 3D Animated GIF (100% offline, instant Skia decode, seamless loop)
    final gifPath = getLocalGifPath(ex.name, ex.nameId);
    if (gifPath != null && !gifPath.startsWith('networkGif:')) {
      final cleanPath = gifPath.replaceFirst('localGif:', '');
      return Center(
        child: Image.asset(
          cleanPath,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => _fallbackVisual(ex),
        ),
      );
    }

    // 2. Local Video MP4 Loop (if GIF is absent)
    final videoPath = getLocalVideoPath(ex.name, ex.nameId);
    if (videoPath != null) {
      return LocalVideoPlayer(
        assetPath: videoPath,
        autoPlay: true,
        fallbackBuilder: (_) => _fallbackVisual(ex),
      );
    }

    // 3. Network GIF (fallback from online library)
    if (gifPath != null && gifPath.startsWith('networkGif:')) {
      final cleanUrl = gifPath.replaceFirst('networkGif:', '');
      return Center(
        child: Image.network(
          cleanUrl,
          fit: BoxFit.contain,
          loadingBuilder: (_, child, p) => p == null
              ? child
              : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          errorBuilder: (_, __, ___) => _fallbackVisual(ex),
        ),
      );
    }

    // 4. Fallback athletic visual
    return _fallbackVisual(ex);
  }

  Widget _fallbackVisual(WorkoutExerciseSession ex) {
    // Smart muscle-based animated GIF fallback so we ALWAYS show a real workout movement
    final body = ex.bodyPart.toLowerCase();
    final target = ex.targetMuscle.toLowerCase();
    final name = '${ex.name} ${ex.nameId}'.toLowerCase();

    String fallbackGif = 'assets/exercises/gifs/jumping_jack.webp';
    if (body.contains('dada') || body.contains('chest') || target.contains('chest') || name.contains('push')) {
      fallbackGif = 'assets/exercises/gifs/push_up.webp';
    } else if (body.contains('bahu') || body.contains('shoulder') || target.contains('shoulder') || name.contains('lengan') || name.contains('circle')) {
      fallbackGif = 'assets/exercises/gifs/arm_circles.webp';
    } else if (body.contains('punggung') || body.contains('back') || target.contains('back') || body.contains('stretch') || name.contains('peregangan') || name.contains('child')) {
      fallbackGif = 'assets/exercises/gifs/child_pose.webp';
    } else if (body.contains('inti') || body.contains('core') || body.contains('perut') || target.contains('abs') || name.contains('plank')) {
      fallbackGif = 'assets/exercises/gifs/plank.webp';
    } else if (body.contains('kaki') || body.contains('leg') || target.contains('quad') || target.contains('glute') || name.contains('squat') || name.contains('lunge')) {
      fallbackGif = 'assets/exercises/gifs/squat.webp';
    } else if (body.contains('lengan') || body.contains('arm') || target.contains('bicep') || target.contains('tricep') || name.contains('curl')) {
      fallbackGif = 'assets/exercises/gifs/bicep_curl.webp';
    }

    return Center(
      child: Image.asset(
        fallbackGif,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.fitness_center_rounded,
                size: 52, color: Color(0xFF0D9488)),
            const SizedBox(height: 8),
            Text(
              ex.displayName,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExerciseThumbnail(WorkoutExerciseSession ex) {
    // 1. Direct animated GIF preview (plays seamlessly inside thumbnail box!)
    final gifPath = getLocalGifPath(ex.name, ex.nameId);
    if (gifPath != null && !gifPath.startsWith('networkGif:')) {
      final cleanPath = gifPath.replaceFirst('localGif:', '');
      return Image.asset(
        cleanPath,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _thumbnailFallback(ex),
      );
    }

    // 2. Check local image (jpg/png) for this specific exercise
    final imgPath = getLocalImagePath(ex.name, ex.nameId);
    if (imgPath != null && !imgPath.contains('default.jpg')) {
      return Image.asset(
        imgPath,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _thumbnailFallback(ex),
      );
    }

    return _thumbnailFallback(ex);
  }

  Widget _thumbnailFallback(WorkoutExerciseSession ex) {
    return Container(
      color: const Color(0xFF0D9488).withValues(alpha: 0.1),
      child: const Center(
        child: Icon(Icons.fitness_center_rounded,
            size: 22, color: Color(0xFF0D9488)),
      ),
    );
  }

  // ─── Set Type Selector Modal ───────────────────────────────────────────────
  void _showSetTypePicker(WorkoutSet setItem) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final _ = ctx.isEn;
        return Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.paddingOf(ctx).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TrText('Pilih Tipe Set',
                enText: 'Select Set Type',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            ...WorkoutSetType.values.map((type) => ListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  leading: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _getSetTypeColor(type).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      type.shortCode.isEmpty ? '${setItem.setNumber}' : type.shortCode,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _getSetTypeColor(type),
                      ),
                    ),
                  ),
                  title: Text(type.label,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: setItem.type == type
                      ? Icon(Icons.check_rounded, color: theme.colorScheme.primary)
                      : null,
                  onTap: () {
                    setState(() => setItem.type = type);
                    Navigator.pop(ctx);
                  },
                )),
          ],
        ),
      );
      },
    );
  }

  Color _getSetTypeColor(WorkoutSetType type) {
    switch (type) {
      case WorkoutSetType.normal:
        return const Color(0xFF0D9488); // Indigo
      case WorkoutSetType.warmup:
        return const Color(0xFFF59E0B); // Amber
      case WorkoutSetType.dropSet:
        return const Color(0xFF0EA5E9); // Sky
      case WorkoutSetType.failure:
        return const Color(0xFFEF4444); // Red
    }
  }

  // ─── BUILD ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final _ = context.isEn;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _confirmCancelWorkout();
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: _confirmCancelWorkout,
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _activeRoutine.displayTitle.replaceAll(
                    'SEHATI-AI Personalized Routine',
                    context.trPair(
                        'Latihan Personal SEHATI', 'SEHATI Personalized Workout')),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.timer_outlined, size: 12, color: primary),
                  const SizedBox(width: 4),
                  Text(
                    _formatDuration(_elapsedSeconds),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: FilledButton.icon(
                onPressed: _confirmFinishWorkout,
                icon: const Icon(Icons.flag_rounded, size: 14),
                label: const TrText(
                  'Selesai',
                  enText: 'Finish',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981), // Emerald
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
        body: Stack(
          children: [
            CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Top OpenGym Session Stats Banner
                SliverToBoxAdapter(
                  child: _buildSessionMetricsHeader(isDark, primary),
                ),

                // List of Exercises
                if (_activeRoutine.exercises.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          24,
                          24,
                          MediaQuery.paddingOf(context).bottom + 96,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.fitness_center_rounded,
                                size: 56,
                                color: Colors.grey.withValues(alpha: 0.4)),
                            const SizedBox(height: 12),
                            const TrText(
                              'Belum ada gerakan dalam sesi ini.',
                              enText: 'No exercises in this session yet.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                            const TrText(
                              'Tekan tombol "+ Tambah Gerakan Latihan" di bawah untuk mulai.',
                              enText:
                                  'Tap "+ Add Exercise" below to get started.',
                              textAlign: TextAlign.center,
                              style:
                                  TextStyle(fontSize: 13, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      MediaQuery.paddingOf(context).bottom + 150,
                    ),
                    sliver: SliverList.separated(
                      itemCount: _activeRoutine.exercises.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (ctx, exIdx) => _buildExerciseCard(
                        _activeRoutine.exercises[exIdx],
                        exIdx,
                        isDark,
                        primary,
                      ),
                    ),
                  ),
              ],
            ),

            // Floating Bottom Bar: Add Exercise Button & Docked Rest Timer
            // Gunakan SafeArea + padding.bottom agar tidak pernah menabrak navigation bar OS
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Docked Rest Timer
                      if (_isRestActive) _buildDockedRestTimerBar(isDark),

                      if (_isRestActive) const SizedBox(height: 8),

                      // Add Exercise Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _showAddExerciseSheet,
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: const TrText('Tambah Gerakan Latihan',
                              enText: 'Add Exercise',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark
                                ? const Color(0xFF1E293B)
                                : Colors.white,
                            foregroundColor: primary,
                            elevation: 4,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                  color: primary.withValues(alpha: 0.3),
                                  width: 1.5),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Header Metrics ────────────────────────────────────────────────────────
  Widget _buildSessionMetricsHeader(bool isDark, Color primary) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildMetricCol(
                'VOLUME',
                '${_totalVolumeKg.toStringAsFixed(0)} kg',
                Icons.fitness_center_rounded,
                const Color(0xFF0D9488)),
          ),
          _buildDivider(),
          Expanded(
            child: _buildMetricCol(
                context.trPair('SET SELESAI', 'SETS DONE'),
                '$_totalCompletedSets / $_totalSets',
                Icons.check_circle_outline_rounded,
                const Color(0xFF10B981)),
          ),
          _buildDivider(),
          Expanded(
            child: _buildMetricCol(
                context.trPair('KALORI', 'CALORIES'),
                '${_totalCaloriesBurned.round()} ${context.trPair('kkal', 'kcal')}',
                Icons.local_fire_department_rounded,
                const Color(0xFFF43F5E)),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 28,
      color: Colors.grey.withValues(alpha: 0.25),
    );
  }

  Widget _buildMetricCol(
      String label, String value, IconData icon, Color iconColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: iconColor),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: Colors.grey.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Exercise Card with OpenGym Set Table ──────────────────────────────────
  Widget _buildExerciseCard(WorkoutExerciseSession ex, int exIdx, bool isDark,
      Color primary) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: ex.isAllCompleted
              ? const Color(0xFF10B981).withValues(alpha: 0.4)
              : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
          width: ex.isAllCompleted ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => _showExercisePreview(ex),
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: primary.withValues(alpha: 0.25),
                        width: 1.2,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: _buildExerciseThumbnail(ex),
                          ),
                        ),
                        Positioned(
                          right: 3,
                          bottom: 3,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.play_arrow_rounded,
                                color: Colors.white, size: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ex.displayName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${ex.name.toUpperCase()} • ${ex.displayBodyPart.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Interactive Pill to open exercise guide
                      InkWell(
                        onTap: () => _showExercisePreview(ex),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: primary.withValues(alpha: 0.25),
                              width: 0.9,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.play_circle_outline_rounded,
                                  size: 13, color: primary),
                              const SizedBox(width: 4),
                              TrText(
                                'Panduan Gerakan & Form',
                                enText: 'Exercise & Form Guide',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(Icons.arrow_forward_ios_rounded,
                                  size: 9, color: primary),
                            ],
                          ),
                        ),
                      ),
                      if (ex.previousPerformance != null &&
                          ex.previousPerformance!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${context.trPair('Sesi lalu', 'Previous')}: ${ex.previousPerformance}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.withValues(alpha: 0.9),
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, size: 20),
                  onSelected: (val) {
                    if (val == 'note') _showAddNoteDialog(ex);
                    if (val == 'delete') {
                      setState(() => _activeRoutine.exercises.removeAt(exIdx));
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'note',
                      child: Row(
                        children: [
                          Icon(Icons.edit_note_rounded, size: 18),
                          SizedBox(width: 8),
                          TrText('Catatan Gerakan', enText: 'Exercise Note'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 18, color: Colors.redAccent),
                          SizedBox(width: 8),
                          TrText('Hapus Gerakan',
                              enText: 'Remove Exercise',
                              style: TextStyle(color: Colors.redAccent)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (ex.notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.3)
                        : const Color(0xFFFDE68A),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_rounded,
                        size: 15, color: Color(0xFFF59E0B)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ex.notes,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: isDark
                              ? const Color(0xFFFDE68A)
                              : const Color(0xFF92400E),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ─── OpenGym Table Header (Responsif untuk semua ukuran layar) ───
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    'SET',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 2,
                  child: Text(
                    'PREV',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 3,
                  child: Text(
                    'KG',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 3,
                  child: Text(
                    'REPS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 34,
                  child: Center(
                    child: Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),

          // ─── OpenGym Set Rows ───
          ...List.generate(ex.sets.length, (sIdx) {
            final s = ex.sets[sIdx];
            return _buildSetRow(ex, s, sIdx, isDark, primary);
          }),

          // Add Set Button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              height: 38,
              child: OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    final lastWeight =
                        ex.sets.isNotEmpty ? ex.sets.last.weightKg : 10.0;
                    final lastReps =
                        ex.sets.isNotEmpty ? ex.sets.last.reps : 10;
                    ex.sets.add(WorkoutSet(
                      setNumber: ex.sets.length + 1,
                      type: WorkoutSetType.normal,
                      weightKg: lastWeight,
                      reps: lastReps,
                    ));
                  });
                },
                icon: Icon(Icons.add_rounded, size: 16, color: primary),
                label: TrText(
                  'Tambah Set',
                  enText: 'Add Set',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                      color: primary.withValues(alpha: 0.3), width: 1.0),
                  backgroundColor: primary.withValues(alpha: 0.05),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetRow(WorkoutExerciseSession ex, WorkoutSet s, int sIdx,
      bool isDark, Color primary) {
    final isCompleted = s.isCompleted;

    return Dismissible(
      key: ValueKey('set_${ex.id}_$sIdx'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: Colors.redAccent.withValues(alpha: 0.85),
        child: const Icon(Icons.delete_outline_rounded,
            color: Colors.white, size: 20),
      ),
      onDismissed: (_) {
        setState(() {
          ex.sets.removeAt(sIdx);
          for (int i = 0; i < ex.sets.length; i++) {
            ex.sets[i].setNumber = i + 1;
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        color: isCompleted
            ? (const Color(0xFF10B981)
                .withValues(alpha: isDark ? 0.14 : 0.08))
            : Colors.transparent,
        child: Row(
          children: [
            // Set Number & Type Badge
            GestureDetector(
              onTap: () => _showSetTypePicker(s),
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? const Color(0xFF10B981).withValues(alpha: 0.18)
                      : _getSetTypeColor(s.type).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: isCompleted
                        ? const Color(0xFF10B981).withValues(alpha: 0.5)
                        : _getSetTypeColor(s.type).withValues(alpha: 0.4),
                    width: 1.0,
                  ),
                ),
                child: Text(
                  s.type.shortCode.isEmpty
                      ? '${s.setNumber}'
                      : s.type.shortCode,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: isCompleted
                        ? const Color(0xFF10B981)
                        : _getSetTypeColor(s.type),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),

            // Prev Ghost Metric
            Expanded(
              flex: 2,
              child: Center(
                child: Text(
                  ex.previousPerformance != null &&
                          ex.previousPerformance!.isNotEmpty
                      ? ex.previousPerformance!
                      : '-',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.grey.withValues(alpha: 0.7),
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 6),

            // KG Weight Stepper Input - Responsif!
            Expanded(
              flex: 3,
              child: SizedBox(
                height: 34,
                child: Container(
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? (isDark
                            ? const Color(0xFF0F291E)
                            : const Color(0xFFECFDF5))
                        : (isDark
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFF8FAFC)),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: isCompleted
                          ? const Color(0xFF10B981).withValues(alpha: 0.4)
                          : (isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFCBD5E1)),
                      width: 1.0,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: TextFormField(
                    key: ValueKey('weight_${ex.id}_${s.setNumber}_$sIdx'),
                    initialValue: s.weightKg > 0
                        ? (s.weightKg % 1 == 0
                            ? s.weightKg.toInt().toString()
                            : s.weightKg.toString())
                        : '0',
                    textAlign: TextAlign.center,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      filled: false,
                      contentPadding: EdgeInsets.symmetric(vertical: 7),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                    ),
                    onChanged: (val) {
                      final parsed = double.tryParse(val) ?? 0.0;
                      s.weightKg = parsed;
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),

            // Reps Stepper Input - Responsif!
            Expanded(
              flex: 3,
              child: SizedBox(
                height: 34,
                child: Container(
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? (isDark
                            ? const Color(0xFF0F291E)
                            : const Color(0xFFECFDF5))
                        : (isDark
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFF8FAFC)),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: isCompleted
                          ? const Color(0xFF10B981).withValues(alpha: 0.4)
                          : (isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFCBD5E1)),
                      width: 1.0,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: TextFormField(
                    key: ValueKey('reps_${ex.id}_${s.setNumber}_$sIdx'),
                    initialValue: '${s.reps}',
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      filled: false,
                      contentPadding: EdgeInsets.symmetric(vertical: 7),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                    ),
                    onChanged: (val) {
                      final parsed = int.tryParse(val) ?? 0;
                      s.reps = parsed;
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),

            // Checkbox Completed Button
            SizedBox(
              width: 34,
              height: 34,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() {
                      s.isCompleted = !s.isCompleted;
                    });
                    if (s.isCompleted) {
                      _triggerRestTimer(ex.restDurationSeconds);
                    }
                  },
                  borderRadius: BorderRadius.circular(9),
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? const Color(0xFF10B981)
                            : (isDark
                                ? const Color(0xFF1E293B)
                                : const Color(0xFFE2E8F0)),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: isCompleted
                              ? const Color(0xFF059669)
                              : (isDark
                                  ? const Color(0xFF475569)
                                  : const Color(0xFFCBD5E1)),
                          width: 1.2,
                        ),
                        boxShadow: isCompleted
                            ? [
                                BoxShadow(
                                  color: const Color(0xFF10B981)
                                      .withValues(alpha: 0.35),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                )
                              ]
                            : null,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 19,
                        color: isCompleted
                            ? Colors.white
                            : (isDark ? Colors.white30 : Colors.black26),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Docked Rest Timer Bar ─────────────────────────────────────────────────
  Widget _buildDockedRestTimerBar(bool isDark) {
    final progress = _restTotalSeconds > 0
        ? (_restSecondsRemaining / _restTotalSeconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              SizedBox(
                width: 38,
                height: 38,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 3.5,
                      backgroundColor: Colors.white24,
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                    ),
                    Text(
                      '$_restSecondsRemaining',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TrText('Waktu Istirahat (Rest Timer)',
                        enText: 'Rest Timer',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                    TrText('Atur napas & minum air sebelum set selanjutnya',
                        enText: 'Catch your breath & hydrate before the next set',
                        style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ),
              // -15s
              TextButton(
                onPressed: () => _adjustRestTimer(-15),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('-15s',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
              ),
              // +30s
              TextButton(
                onPressed: () => _adjustRestTimer(30),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('+30s',
                    style: TextStyle(
                        color: Color(0xFF10B981),
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
              ),
              // Skip
              IconButton(
                icon: const Icon(Icons.skip_next_rounded,
                    color: Colors.white, size: 22),
                onPressed: _skipRestTimer,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddNoteDialog(WorkoutExerciseSession ex) {
    final ctrl = TextEditingController(text: ex.notes);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${trPair('Catatan', 'Note')}: ${ex.displayName}'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: trPair('Contoh: Gunakan grip netral, jaga siku rapat...',
                'e.g., Use neutral grip, keep elbows tucked...'),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const TrText('Batal', enText: 'Cancel'),
          ),
          FilledButton(
            onPressed: () {
              setState(() => ex.notes = ctrl.text.trim());
              Navigator.pop(ctx);
            },
            child: const TrText('Simpan', enText: 'Save'),
          ),
        ],
      ),
    );
  }
}
