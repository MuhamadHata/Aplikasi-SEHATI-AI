// ==========================================
// BAGIAN: LAYANAN OPENGYM WORKOUT
// Manajemen penyimpanan lokal persisten untuk rutinitas, log sesi,
// personal records (PR), performa historis, dan kalkulator kelelahan otot.
// ==========================================

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../model/model_opengym_workout.dart';
import '../model/basis_data_latihan_lokal.dart';
import '../l10n/app_l10n.dart';

class OpenGymWorkoutService {
  static final OpenGymWorkoutService instance = OpenGymWorkoutService._internal();
  OpenGymWorkoutService._internal();

  factory OpenGymWorkoutService() => instance;

  String _sanitizeKey(String email) {
    if (email.trim().isEmpty) return 'guest';
    return email.trim().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
  }

  String _logsKey(String email) => 'opengym_logs_${_sanitizeKey(email)}';
  String _customRoutinesKey(String email) => 'opengym_custom_routines_${_sanitizeKey(email)}';
  String _prsKey(String email) => 'opengym_prs_${_sanitizeKey(email)}';
  String _lastPerfKey(String email) => 'opengym_last_perf_${_sanitizeKey(email)}';

  // ─── Default OpenGym Routines (Templates) ─────────────────────────────────
  List<WorkoutRoutine> getDefaultTemplates() {
    return [
      WorkoutRoutine(
        id: 'template_push_1',
        title: trPair('Push Day (Dada, Bahu, Triceps)', 'Push Day (Chest, Shoulders, Triceps)'),
        description: trPair(
          'Latihan dorong intensif untuk kekuatan dan hipertrofi dada, deltoid depan/samping, dan triceps.',
          'Intensive pushing workout for chest, front/lateral deltoid, and triceps strength & hypertrophy.',
        ),
        targetMuscles: trPair('Dada, Bahu, Triceps', 'Chest, Shoulders, Triceps'),
        difficulty: trPair('Menengah', 'Intermediate'),
        iconEmoji: '💥',
        exercises: [
          _createExerciseSession(
            name: 'dumbbell bench press',
            nameId: 'Bench Press Dumbbell',
            bodyPart: 'chest',
            target: 'pectorals',
            equipment: 'dumbbell',
            setsCount: 3,
            reps: 10,
            weight: 15.0,
          ),
          _createExerciseSession(
            name: 'incline dumbbell press',
            nameId: 'Incline Dumbbell Press',
            bodyPart: 'chest',
            target: 'upper pectorals',
            equipment: 'dumbbell',
            setsCount: 3,
            reps: 12,
            weight: 12.5,
          ),
          _createExerciseSession(
            name: 'overhead shoulder press',
            nameId: 'Overhead Shoulder Press',
            bodyPart: 'shoulders',
            target: 'deltoids',
            equipment: 'dumbbell',
            setsCount: 3,
            reps: 10,
            weight: 10.0,
          ),
          _createExerciseSession(
            name: 'lateral raise',
            nameId: trPair('Lateral Raise Samping', 'Side Lateral Raise'),
            bodyPart: 'shoulders',
            target: 'lateral deltoid',
            equipment: 'dumbbell',
            setsCount: 3,
            reps: 15,
            weight: 6.0,
          ),
          _createExerciseSession(
            name: 'tricep dips',
            nameId: 'Triceps Dips',
            bodyPart: 'arms',
            target: 'triceps',
            equipment: 'bodyweight',
            setsCount: 3,
            reps: 12,
            weight: 0.0,
          ),
        ],
      ),
      WorkoutRoutine(
        id: 'template_pull_1',
        title: trPair('Pull Day (Punggung, Biceps)', 'Pull Day (Back, Biceps)'),
        description: trPair(
          'Latihan tarik komprehensif untuk ketebalan punggung, lats, deltoid belakang, dan pembentukan biceps.',
          'Comprehensive pulling session for back thickness, lats, rear delts, and biceps development.',
        ),
        targetMuscles: trPair('Punggung, Biceps, Forearms', 'Back, Biceps, Forearms'),
        difficulty: trPair('Menengah', 'Intermediate'),
        iconEmoji: '🛡️',
        exercises: [
          _createExerciseSession(
            name: 'pull up',
            nameId: 'Pull Up / Chin Up',
            bodyPart: 'back',
            target: 'lats',
            equipment: 'bodyweight',
            setsCount: 3,
            reps: 8,
            weight: 0.0,
          ),
          _createExerciseSession(
            name: 'dumbbell row',
            nameId: 'One-Arm Dumbbell Row',
            bodyPart: 'back',
            target: 'lats & upper back',
            equipment: 'dumbbell',
            setsCount: 3,
            reps: 10,
            weight: 15.0,
          ),
          _createExerciseSession(
            name: 'face pull',
            nameId: trPair('Face Pull Bahu Belakang', 'Rear Delt Face Pull'),
            bodyPart: 'shoulders',
            target: 'rear deltoids',
            equipment: 'cable',
            setsCount: 3,
            reps: 15,
            weight: 15.0,
          ),
          _createExerciseSession(
            name: 'bicep curl',
            nameId: 'Bicep Curl Dumbbell',
            bodyPart: 'arms',
            target: 'biceps brachii',
            equipment: 'dumbbell',
            setsCount: 3,
            reps: 12,
            weight: 10.0,
          ),
          _createExerciseSession(
            name: 'hammer curl',
            nameId: trPair('Hammer Curl Lengan', 'Hammer Curl'),
            bodyPart: 'arms',
            target: 'brachialis & forearm',
            equipment: 'dumbbell',
            setsCount: 3,
            reps: 12,
            weight: 10.0,
          ),
        ],
      ),
      WorkoutRoutine(
        id: 'template_legs_1',
        title: trPair('Legs & Core Day (Kaki & Perut)', 'Legs & Core Day'),
        description: trPair(
          'Fondasi kekuatan tubuh bagian bawah meliputi paha depan (quads), paha belakang (hamstrings), glutes, dan otot inti.',
          'Lower-body strength foundation targeting quads, hamstrings, glutes, and core muscles.',
        ),
        targetMuscles: 'Quadriceps, Hamstrings, Glutes, Abs',
        difficulty: trPair('Menengah', 'Intermediate'),
        iconEmoji: '🦵',
        exercises: [
          _createExerciseSession(
            name: 'goblet squat',
            nameId: trPair('Goblet Squat Paha', 'Goblet Squat'),
            bodyPart: 'legs',
            target: 'quadriceps & glutes',
            equipment: 'dumbbell',
            setsCount: 3,
            reps: 12,
            weight: 16.0,
          ),
          _createExerciseSession(
            name: 'romanian deadlift',
            nameId: 'Dumbbell Romanian Deadlift',
            bodyPart: 'legs',
            target: 'hamstrings & glutes',
            equipment: 'dumbbell',
            setsCount: 3,
            reps: 10,
            weight: 16.0,
          ),
          _createExerciseSession(
            name: 'walking lunge',
            nameId: trPair('Walking Lunge Kaki', 'Walking Lunge'),
            bodyPart: 'legs',
            target: 'quadriceps & balance',
            equipment: 'bodyweight',
            setsCount: 3,
            reps: 12,
            weight: 0.0,
          ),
          _createExerciseSession(
            name: 'calf raise',
            nameId: 'Standing Calf Raise',
            bodyPart: 'legs',
            target: trPair('calves (betis)', 'calves'),
            equipment: 'bodyweight',
            setsCount: 3,
            reps: 20,
            weight: 0.0,
          ),
          _createExerciseSession(
            name: 'plank',
            nameId: trPair('Isometric Plank Inti', 'Isometric Core Plank'),
            bodyPart: 'abs',
            target: 'rectus abdominis',
            equipment: 'bodyweight',
            setsCount: 3,
            reps: 45, // 45 detik
            weight: 0.0,
          ),
        ],
      ),
      WorkoutRoutine(
        id: 'template_calisthenics_1',
        title: trPair('Full Body Calisthenics (Tanpa Alat)', 'Full Body Calisthenics (No Equipment)'),
        description: trPair(
          'Program kebugaran seluruh tubuh menggunakan berat badan sendiri. Sangat fleksibel dilakukan di rumah atau saat bepergian.',
          'Full-body fitness program using only your bodyweight. Flexible to perform at home or while traveling.',
        ),
        targetMuscles: trPair('Seluruh Tubuh', 'Full Body'),
        difficulty: trPair('Pemula', 'Beginner'),
        iconEmoji: '🤸',
        exercises: [
          _createExerciseSession(
            name: 'push up',
            nameId: trPair('Push Up Standar', 'Standard Push Up'),
            bodyPart: 'chest',
            target: 'pectorals & triceps',
            equipment: 'bodyweight',
            setsCount: 3,
            reps: 12,
            weight: 0.0,
          ),
          _createExerciseSession(
            name: 'bodyweight squat',
            nameId: trPair('Air Squat Kaki', 'Bodyweight Air Squat'),
            bodyPart: 'legs',
            target: 'quadriceps & glutes',
            equipment: 'bodyweight',
            setsCount: 3,
            reps: 15,
            weight: 0.0,
          ),
          _createExerciseSession(
            name: 'mountain climber',
            nameId: trPair('Mountain Climber Kardio', 'Mountain Climber Cardio'),
            bodyPart: 'abs',
            target: 'core & cardio',
            equipment: 'bodyweight',
            setsCount: 3,
            reps: 20,
            weight: 0.0,
          ),
          _createExerciseSession(
            name: 'glute bridge',
            nameId: trPair('Glute Bridge Pinggul', 'Glute Bridge'),
            bodyPart: 'glutes',
            target: 'gluteus maximus',
            equipment: 'bodyweight',
            setsCount: 3,
            reps: 15,
            weight: 0.0,
          ),
          _createExerciseSession(
            name: 'plank',
            nameId: trPair('Plank Penguat Inti', 'Core Strengthening Plank'),
            bodyPart: 'abs',
            target: 'core stability',
            equipment: 'bodyweight',
            setsCount: 3,
            reps: 40,
            weight: 0.0,
          ),
        ],
      ),
      WorkoutRoutine(
        id: 'template_upper_1',
        title: 'Upper Body Power & Tone',
        description: trPair(
          'Fokus intensif pada postur tubuh atas: dada tegap, punggung berbentuk V, dan bahu simetris.',
          'Intensive upper-body focus: upright chest, V-taper back, and balanced shoulders.',
        ),
        targetMuscles: trPair('Dada, Punggung, Bahu, Lengan', 'Chest, Back, Shoulders, Arms'),
        difficulty: trPair('Lanjutan', 'Advanced'),
        iconEmoji: '💪',
        exercises: [
          _createExerciseSession(
            name: 'dumbbell bench press',
            nameId: 'Dumbbell Bench Press',
            bodyPart: 'chest',
            target: 'chest',
            equipment: 'dumbbell',
            setsCount: 4,
            reps: 8,
            weight: 18.0,
          ),
          _createExerciseSession(
            name: 'dumbbell row',
            nameId: 'Dumbbell Bent-Over Row',
            bodyPart: 'back',
            target: 'upper back',
            equipment: 'dumbbell',
            setsCount: 4,
            reps: 8,
            weight: 18.0,
          ),
          _createExerciseSession(
            name: 'overhead shoulder press',
            nameId: 'Arnold / Shoulder Press',
            bodyPart: 'shoulders',
            target: 'deltoids',
            equipment: 'dumbbell',
            setsCount: 3,
            reps: 10,
            weight: 12.0,
          ),
          _createExerciseSession(
            name: 'dumbbell fly',
            nameId: 'Dumbbell Chest Fly',
            bodyPart: 'chest',
            target: 'chest isolation',
            equipment: 'dumbbell',
            setsCount: 3,
            reps: 12,
            weight: 10.0,
          ),
        ],
      ),
    ];
  }

  static WorkoutExerciseSession _createExerciseSession({
    required String name,
    required String nameId,
    required String bodyPart,
    required String target,
    required String equipment,
    required int setsCount,
    required int reps,
    required double weight,
  }) {
    final localEx = LocalExerciseDatabase.findByName(name);
    return WorkoutExerciseSession(
      id: '${name.replaceAll(' ', '_')}_${DateTime.now().microsecondsSinceEpoch}',
      exerciseId: localEx?.id ?? name,
      name: name,
      nameId: nameId,
      bodyPart: bodyPart,
      targetMuscle: target,
      equipment: equipment,
      gifUrl: (localEx != null && !localEx.gifUrl.contains('/search'))
          ? localEx.gifUrl
          : '',
      assetPath: '',
      restDurationSeconds: 60,
      sets: List.generate(
        setsCount,
        (i) => WorkoutSet(
          setNumber: i + 1,
          type: i == 0 && weight > 10 ? WorkoutSetType.warmup : WorkoutSetType.normal,
          weightKg: i == 0 && weight > 10 ? (weight * 0.6) : weight,
          reps: reps,
          isCompleted: false,
        ),
      ),
    );
  }

  // ─── Convert SEHATI-AI Program to WorkoutRoutine ─────────────────────────
  WorkoutRoutine convertAiDataToRoutine(Map<String, dynamic> aiData) {
    final rawExercises = aiData['exercises'] as List<dynamic>? ?? [];
    final List<WorkoutExerciseSession> sessions = [];

    for (int i = 0; i < rawExercises.length; i++) {
      final ex = rawExercises[i] as Map<String, dynamic>;
      final name = (ex['name'] as String? ?? 'Exercise').toLowerCase();
      final nameId = ex['name_id'] as String? ??
          ex['name'] ??
          trPair('Latihan', 'Exercise');
      final bodyPart = (ex['muscleGroup'] as String? ?? ex['bodyPart'] ?? 'general').toLowerCase();
      final equipment = ex['equipment'] as String? ?? 'bodyweight';
      final setsCount =
          ((ex['sets'] as num?)?.toInt() ?? int.tryParse('${ex['sets']}') ?? 3)
              .clamp(1, 8);
      final reps =
          ((ex['reps'] as num?)?.toInt() ?? int.tryParse('${ex['reps']}') ?? 12)
              .clamp(1, 50);
      final dur = (ex['durationSeconds'] as num?)?.toInt() ??
          int.tryParse('${ex['durationSeconds']}') ??
          0;
      final phase = ex['phase'] as String? ?? (i == 0 ? 'warmup' : (i == rawExercises.length - 1 ? 'cooldown' : 'main'));

      final localEx = LocalExerciseDatabase.findByName(name);
      final rawMediaUrl = ex['mediaUrl']?.toString() ?? '';
      final safeGifUrl = (rawMediaUrl.isNotEmpty && !rawMediaUrl.contains('/search'))
          ? rawMediaUrl
          : (localEx != null && !localEx.gifUrl.contains('/search')
              ? localEx.gifUrl
              : '');

      sessions.add(WorkoutExerciseSession(
        id: 'ai_${name}_$i',
        exerciseId: localEx?.id ?? name,
        name: name,
        nameId: nameId,
        bodyPart: bodyPart,
        targetMuscle: ex['target'] as String? ?? localEx?.target ?? bodyPart,
        secondaryMuscles: localEx?.secondaryMuscles ?? [],
        equipment: equipment,
        gifUrl: safeGifUrl,
        assetPath: '',
        phase: phase,
        notes: ex['instruction'] as String? ?? '',
        restDurationSeconds: phase == 'warmup' ? 30 : 60,
        sets: List.generate(
          setsCount,
          (sIdx) => WorkoutSet(
            setNumber: sIdx + 1,
            type: phase == 'warmup' ? WorkoutSetType.warmup : WorkoutSetType.normal,
            weightKg: 0.0,
            reps: dur > 0 ? dur : reps,
            isCompleted: false,
          ),
        ),
      ));
    }

    final aiTitle = aiData['title'] as String?;
    return WorkoutRoutine(
      id: 'sehati_ai_personalized_routine',
      title: (aiTitle != null && aiTitle.isNotEmpty)
          ? aiTitle
          : trPair('Latihan Personal SEHATI', 'SEHATI Personalized Workout'),
      description: trPair(
        'Program pintar terkalibrasi BMI dan pembakaran kalori harian.',
        'Smart program calibrated to your BMI and daily calorie burn.',
      ),
      targetMuscles: trPair('Adaptif Seluruh Tubuh', 'Adaptive Full Body'),
      difficulty: trPair('Adaptif', 'Adaptive'),
      iconEmoji: '🧠',
      exercises: sessions,
      isAiGenerated: true,
    );
  }

  // ─── Load & Save Routines (User Isolation) ───────────────────────────────
  Future<List<WorkoutRoutine>> getAllRoutines(String userEmail) async {
    final templates = getDefaultTemplates();
    final customRoutines = await getCustomRoutines(userEmail);
    return [...customRoutines, ...templates];
  }

  Future<List<WorkoutRoutine>> getCustomRoutines(String userEmail) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_customRoutinesKey(userEmail));
      if (raw == null || raw.isEmpty) return [];
      final List<dynamic> decoded = jsonDecode(raw);
      return decoded.map((e) => WorkoutRoutine.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> saveCustomRoutine(String userEmail, WorkoutRoutine routine) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getCustomRoutines(userEmail);
      final existingIdx = list.indexWhere((r) => r.id == routine.id);
      if (existingIdx >= 0) {
        list[existingIdx] = routine;
      } else {
        list.insert(0, routine);
      }
      await prefs.setString(_customRoutinesKey(userEmail), jsonEncode(list.map((r) => r.toJson()).toList()));
    } catch (_) {}
  }

  Future<void> deleteCustomRoutine(String userEmail, String routineId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getCustomRoutines(userEmail);
      list.removeWhere((r) => r.id == routineId);
      await prefs.setString(_customRoutinesKey(userEmail), jsonEncode(list.map((r) => r.toJson()).toList()));
    } catch (_) {}
  }

  // ─── Workout Session Logs ────────────────────────────────────────────────
  Future<List<WorkoutSessionLog>> getWorkoutLogs(String userEmail) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_logsKey(userEmail));
      if (raw == null || raw.isEmpty) return [];
      final List<dynamic> decoded = jsonDecode(raw);
      final logs = decoded.map((e) => WorkoutSessionLog.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      logs.sort((a, b) => b.startTime.compareTo(a.startTime));
      return logs;
    } catch (e) {
      return [];
    }
  }

  Future<void> saveWorkoutLog(String userEmail, WorkoutSessionLog log) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final logs = await getWorkoutLogs(userEmail);
      logs.insert(0, log);
      await prefs.setString(_logsKey(userEmail), jsonEncode(logs.map((l) => l.toJson()).toList()));

      // Update PRs & last performance per exercise
      final prs = await getPersonalRecords(userEmail);
      final lastPerf = await getLastPerformances(userEmail);

      for (final ex in log.exercises) {
        final completedSets = ex.sets.where((s) => s.isCompleted).toList();
        if (completedSets.isNotEmpty) {
          // Find max 1RM / heaviest working set (skip warmup if normal sets exist)
          final workingSets = completedSets
              .where((s) => s.type != WorkoutSetType.warmup)
              .toList();
          final candidateSets =
              workingSets.isNotEmpty ? workingSets : completedSets;
          WorkoutSet bestSet = candidateSets.first;
          double max1RM = 0.0;
          for (final s in candidateSets) {
            if (s.estimated1RM > max1RM ||
                (s.estimated1RM == max1RM && s.reps > bestSet.reps)) {
              max1RM = s.estimated1RM;
              bestSet = s;
            }
          }
          lastPerf[ex.name.toLowerCase()] = '${bestSet.weightKg > 0 ? '${bestSet.weightKg.toStringAsFixed(1)} kg' : 'BW'} × ${bestSet.reps} reps';

          final currentPR = prs[ex.name.toLowerCase()] ?? 0.0;
          if (max1RM > currentPR) {
            prs[ex.name.toLowerCase()] = max1RM;
          }
        }
      }

      await prefs.setString(_prsKey(userEmail), jsonEncode(prs));
      await prefs.setString(_lastPerfKey(userEmail), jsonEncode(lastPerf));

      // Sinkronisasi cloud cadangan ke Supabase jika pengguna login
      try {
        final user = Supabase.instance.client.auth.currentUser;
        if (user != null) {
          await Supabase.instance.client.auth.updateUser(
            UserAttributes(data: {
              'opengym_last_workout_title': log.routineTitle,
              'opengym_last_workout_volume': log.totalVolumeKg,
              'opengym_last_workout_date': log.startTime.toIso8601String(),
              'opengym_prs': prs,
            }),
          );
        }
      } catch (_) {}
    } catch (_) {}
  }

  Future<Map<String, double>> getPersonalRecords(String userEmail) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prsKey(userEmail));
      if (raw == null || raw.isEmpty) return {};
      final Map<String, dynamic> decoded = jsonDecode(raw);
      return decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
    } catch (_) {
      return {};
    }
  }

  Future<Map<String, String>> getLastPerformances(String userEmail) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_lastPerfKey(userEmail));
      if (raw == null || raw.isEmpty) return {};
      final Map<String, dynamic> decoded = jsonDecode(raw);
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return {};
    }
  }

  // ─── Muscle Recovery & Fatigue Heatmap (OpenGym Core) ────────────────────
  Future<List<MuscleRecoveryStatus>> getMuscleRecoveryStatuses(String userEmail) async {
    final logs = await getWorkoutLogs(userEmail);
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));

    // Filter sessions in the last 7 days
    final recentLogs = logs.where((l) => l.startTime.isAfter(sevenDaysAgo)).toList();

    // Mapping body part keys to standard groups
    final muscleGroups = <String, Map<String, dynamic>>{
      'Dada': {
        'key': 'chest',
        'label': trPair('Dada', 'Chest'),
        'sets': 0,
        'last': null,
      },
      'Punggung': {
        'key': 'back',
        'label': trPair('Punggung', 'Back'),
        'sets': 0,
        'last': null,
      },
      'Bahu': {
        'key': 'shoulders',
        'label': trPair('Bahu', 'Shoulders'),
        'sets': 0,
        'last': null,
      },
      'Lengan': {
        'key': 'arms',
        'label': trPair('Lengan', 'Arms'),
        'sets': 0,
        'last': null,
      },
      'Kaki': {
        'key': 'legs',
        'label': trPair('Kaki', 'Legs'),
        'sets': 0,
        'last': null,
      },
      'Core (Perut)': {
        'key': 'abs',
        'label': trPair('Core (Perut)', 'Core (Abs)'),
        'sets': 0,
        'last': null,
      },
      'Glutes': {
        'key': 'glutes',
        'label': 'Glutes',
        'sets': 0,
        'last': null,
      },
    };

    for (final log in recentLogs) {
      for (final ex in log.exercises) {
        final completedSets = ex.sets.where((s) => s.isCompleted).length;
        if (completedSets == 0) continue;

        final bp = ex.bodyPart.toLowerCase();
        String targetGroup = 'Core (Perut)';

        if (bp.contains('chest') || bp.contains('dada') || bp.contains('pectoral')) {
          targetGroup = 'Dada';
        } else if (bp.contains('back') || bp.contains('punggung') || bp.contains('lat')) {
          targetGroup = 'Punggung';
        } else if (bp.contains('shoulder') || bp.contains('bahu') || bp.contains('deltoid')) {
          targetGroup = 'Bahu';
        } else if (bp.contains('arm') || bp.contains('lengan') || bp.contains('bicep') || bp.contains('tricep')) {
          targetGroup = 'Lengan';
        } else if (bp.contains('leg') || bp.contains('kaki') || bp.contains('quad') || bp.contains('hamstring') || bp.contains('calf')) {
          targetGroup = 'Kaki';
        } else if (bp.contains('glute') || bp.contains('bokong') || bp.contains('hip')) {
          targetGroup = 'Glutes';
        }

        final grp = muscleGroups[targetGroup]!;
        grp['sets'] = (grp['sets'] as int) + completedSets;
        final currentLast = grp['last'] as DateTime?;
        if (currentLast == null || log.startTime.isAfter(currentLast)) {
          grp['last'] = log.startTime;
        }
      }
    }

    final List<MuscleRecoveryStatus> results = [];
    muscleGroups.forEach((name, data) {
      final sets = data['sets'] as int;
      final lastTrained = data['last'] as DateTime?;

      double recovery = 1.0;
      if (lastTrained != null) {
        final hoursSince = now.difference(lastTrained).inHours;
        // Pemulihan fisiologis: 0-24j pemulihan intensif, 24-48j mendekati optimal, >48j siap latihan
        if (hoursSince < 12) {
          recovery = sets > 8 ? 0.30 : 0.45;
        } else if (hoursSince < 24) {
          recovery = sets > 8 ? 0.50 : 0.65;
        } else if (hoursSince < 48) {
          recovery = sets > 12 ? 0.75 : 0.85;
        } else {
          recovery = 1.0;
        }
      }

      results.add(MuscleRecoveryStatus(
        muscleName: data['label'] as String,
        bodyPartKey: data['key'] as String,
        setsLast7Days: sets,
        lastTrained: lastTrained,
        recoveryPercentage: recovery,
      ));
    });

    return results;
  }
}
