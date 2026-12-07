// ==========================================
// BAGIAN: LAYAR WORKOUT HUB SEHATI-AI (OPENGYM SYSTEM)
// Sistem manajemen latihan komprehensif berstandar OpenGym:
// 1. Tab Rutinitas: Program cerdas AI (BMI & Defisit Lari), template OpenGym (Push/Pull/Legs), & rutinitas kustom.
// 2. Tab Distribusi Otot: Heatmap pemulihan & kelelahan otot fisiologis 7 hari.
// 3. Tab Riwayat & Analitik: Total tonase (kg), rekor PR, dan grafik perkembangan volume.
// ==========================================

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../penyedia/penyedia_aktivitas.dart';
import '../../inti/layanan/layanan_gemini.dart';
import '../../inti/layanan/layanan_media_latihan.dart';
import '../../inti/layanan/layanan_workout_opengym.dart';
import '../../inti/model/basis_data_latihan_lokal.dart';
import '../../inti/model/model_opengym_workout.dart';
import '../../inti/model/referensi.dart';
import '../../inti/layanan/layanan_referensi.dart';
import 'layar_latihan_aktif.dart';
import 'layar_preferensi_latihan.dart';

class WorkoutAIScreen extends StatefulWidget {
  const WorkoutAIScreen({super.key});

  @override
  State<WorkoutAIScreen> createState() => _WorkoutAIScreenState();
}

class _WorkoutAIScreenState extends State<WorkoutAIScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // AI Workout State
  bool _isLoadingAI = true;
  Map<String, dynamic>? _aiWorkoutData;

  // OpenGym State
  List<WorkoutRoutine> _allRoutines = [];
  List<WorkoutSessionLog> _workoutLogs = [];
  List<MuscleRecoveryStatus> _recoveryStatuses = [];
  Map<String, double> _personalRecords = {};
  bool _isLoadingGymData = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _initData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    await Future.wait([
      _loadAIWorkout(),
      _loadOpenGymData(),
    ]);
  }

  String _getStorageKey(String email) {
    final sanitized = email.trim().isEmpty
        ? 'guest'
        : email.trim().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
    return 'sehati_saved_workout_program_$sanitized';
  }

  // ─── Load OpenGym System Data ──────────────────────────────────────────────
  Future<void> _loadOpenGymData() async {
    final provider = context.read<ActivityProvider>();
    final email = provider.userEmail;

    final routines =
        await OpenGymWorkoutService.instance.getAllRoutines(email);
    final logs = await OpenGymWorkoutService.instance.getWorkoutLogs(email);
    final recovery =
        await OpenGymWorkoutService.instance.getMuscleRecoveryStatuses(email);
    final prs =
        await OpenGymWorkoutService.instance.getPersonalRecords(email);

    if (mounted) {
      setState(() {
        _allRoutines = routines;
        _workoutLogs = logs;
        _recoveryStatuses = recovery;
        _personalRecords = prs;
        _isLoadingGymData = false;
      });
    }
  }

  // ─── Load AI Workout Program (Persistence Check) ───────────────────────────
  Future<void> _loadAIWorkout() async {
    try {
      final provider = context.read<ActivityProvider>();
      final prefs = await SharedPreferences.getInstance();
      final key = _getStorageKey(provider.userEmail);
      final savedJson = prefs.getString(key);

      if (savedJson != null && savedJson.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(savedJson);
        final List<dynamic>? rawExercises = decoded['exercises'];
        final bool wasFallback = decoded['isFallback'] == true;

        if (!wasFallback && rawExercises != null && rawExercises.isNotEmpty) {
          _ensurePhasesAssigned(decoded);

          if (mounted) {
            setState(() {
              _aiWorkoutData = decoded;
              _isLoadingAI = false;
            });
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading saved workout program: $e');
    }

    await _fetchAIWorkout(forceRegenerate: false);
  }

  void _ensurePhasesAssigned(Map<String, dynamic> data) {
    final list = data['exercises'] as List<dynamic>;
    if (list.isEmpty) return;

    bool hasAnyPhase = list.any((e) => e is Map && e['phase'] != null);
    if (!hasAnyPhase) {
      for (int i = 0; i < list.length; i++) {
        final ex = list[i] as Map<String, dynamic>;
        if (i == 0) {
          ex['phase'] = 'warmup';
        } else if (i == list.length - 1) {
          ex['phase'] = 'cooldown';
        } else {
          ex['phase'] = 'main';
        }
      }
    }
  }

  Future<void> _saveAIWorkoutToPrefs(Map<String, dynamic> data) async {
    try {
      final provider = context.read<ActivityProvider>();
      final prefs = await SharedPreferences.getInstance();
      final key = _getStorageKey(provider.userEmail);
      await prefs.setString(key, jsonEncode(data));
    } catch (_) {}
  }

  // ─── AI Workout Generation ─────────────────────────────────────────────────
  Future<void> _fetchAIWorkout({bool forceRegenerate = false}) async {
    final provider = context.read<ActivityProvider>();
    if (mounted) setState(() => _isLoadingAI = true);

    try {
      final age = provider.age;
      final gender = provider.gender;
      final bmi = provider.bmi;
      final weight = provider.weight;
      final height = provider.heightCm;
      final goals = provider.workoutGoal ??
          trPair('Menjaga Kebugaran & Pembakaran Kalori',
              'Maintain Fitness & Burn Calories');
      final muscles = provider.workoutMuscleGroups.isNotEmpty
          ? provider.workoutMuscleGroups.join(', ')
          : trPair('seluruh tubuh', 'full body');
      final equipment = provider.workoutEquipment ?? 'bodyweight';

      final runningKm = provider.runningDistance;
      final hasRunToday = runningKm >= 0.5;
      final steps = provider.steps;
      final caloriesBurned = provider.caloriesBurned;
      final calorieTarget = provider.calorieTarget;
      final targetBurn = (calorieTarget - caloriesBurned).clamp(160, 320);

      final isJointFriendly = bmi >= 25.0;
      final isUnderweight = bmi < 18.5;

      final List<ReferenceItem> refItems =
          await ReferenceService.instance.getByTags(
        const ['activity', 'fasting', 'campaign'],
      );

      String citeName(ReferenceItem it) {
        final p = it.publisher.toLowerCase();
        if (p.contains('world health organization')) return 'WHO';
        if (p.contains('kementerian kesehatan')) return 'Kemenkes RI';
        return it.publisher;
      }

      String? citeYear(ReferenceItem it) {
        final v = it.published;
        if (v == null || v.trim().isEmpty) return null;
        final dt = DateTime.tryParse(v.trim());
        if (dt != null) return dt.year.toString();
        final m = RegExp(r'\b(19\d{2}|20\d{2})\b').firstMatch(v);
        return m?.group(0);
      }

      final allowedSources = refItems
          .map((it) =>
              '- ${it.code}: ${citeName(it)} (${citeYear(it) ?? 'n/a'})')
          .join('\n');

      final prompt = AppL10n.isEnglish
          ? '''
You are a personal physiological AI fitness coach named SEHATI-AI.
Your task is to design a safe, structured, and effective PERSONALIZED WORKOUT PROGRAM.

USER HEALTH PROFILE:
- Age: $age years | Gender: $gender
- Height: ${height.toStringAsFixed(0)} cm | Weight: ${weight.toStringAsFixed(1)} kg
- BMI: ${bmi.toStringAsFixed(1)} (${isJointFriendly ? 'Overweight/Obese - MUST BE JOINT-FRIENDLY' : (isUnderweight ? 'Underweight - MUSCLE MASS STRENGTHENING' : 'Ideal/Normal - BALANCED')})
- Primary Goal: $goals
- Focus Area: $muscles
- Equipment: $equipment

RELATED MEDICAL SOURCES:
$allowedSources

TODAY'S ACTIVITY & DEFICIT:
- Running Status: ${hasRunToday ? 'Ran ${runningKm.toStringAsFixed(1)} km today' : 'NO RUNNING YET TODAY'}
- Daily Steps: $steps steps
- Calories Burned Today: $caloriesBurned kcal of $calorieTarget kcal target
- Session Target Burn: ~$targetBurn kcal (${hasRunToday ? 'Recovery & supporting muscle strength' : 'Compensating for unfulfilled running calorie burn'})

MANDATORY WORKOUT STRUCTURE RULES (PHYSIOLOGICAL ORDER):
The program MUST consist of 5-7 sequential exercises strictly divided into 3 PHASES:
1. WARM-UP PHASE ("phase": "warmup"): EXACTLY 1-2 joint mobility & light cardio activation movements (e.g., arm circles, marching in place). Duration 30-45 seconds each.
2. MAIN WORKOUT PHASE ("phase": "main"): EXACTLY 3-4 main exercises for calorie burn and muscle strengthening.
   - IMPORTANT FOR BMI: ${isJointFriendly ? 'Since BMI >= 25.0, YOU MUST choose LOW-IMPACT / KNEE- & ANKLE-FRIENDLY exercises (e.g., controlled bodyweight squat, incline/wall push-up, plank, glute bridge). DO NOT include jump squats or high-impact burpees that strain the joints!' : 'Dynamic combination of cardio calorie burn and muscle strength.'}
3. COOL-DOWN PHASE ("phase": "cooldown"): EXACTLY 1-2 static stretches & relaxation movements (e.g., child pose, cobra stretch). Duration 40-60 seconds.

${AppL10n.aiLanguageDirective()}

RETURN ONLY valid JSON without markdown formatting (no ```json):
{
  "title": "${isJointFriendly ? 'Joint-Friendly & Compensation Program' : (hasRunToday ? 'Muscle Strength & Recovery' : 'Cardio Compensation & Fitness')}",
  "totalDurationMinutes": ${isJointFriendly ? 20 : 25},
  "caloriesBurned": $targetBurn,
  "focus": "$muscles",
  "bmiStatus": "${isJointFriendly ? 'BMI ${bmi.toStringAsFixed(1)} • Joint-Friendly' : 'BMI ${bmi.toStringAsFixed(1)} • Active Fitness'}",
  "bmiAdvice": "${isJointFriendly ? 'Movements are calibrated with minimal impact to protect your knee and hip joints.' : 'Balanced combination of calorie burn and full-body muscle toning.'}",
  "activityStatus": "${hasRunToday ? 'Ran ${runningKm.toStringAsFixed(1)} km' : 'No Run Today'}",
  "activityAdvice": "${hasRunToday ? 'Workout focuses on core strength and stability.' : 'Intensive ~$targetBurn kcal compensation to keep your daily energy deficit on track.'}",
  "exercises": [
    {
      "phase": "warmup",
      "name": "arm circles",
      "name_id": "Dynamic Arm Circles",
      "muscleGroup": "Shoulders",
      "durationSeconds": 30,
      "sets": 0,
      "reps": 0,
      "instruction": "Extend both arms and rotate slowly to lubricate the shoulder joints."
    },
    {
      "phase": "main",
      "name": "bodyweight squat",
      "name_id": "Controlled Air Squat",
      "muscleGroup": "Legs & Glutes",
      "durationSeconds": 0,
      "sets": 3,
      "reps": 12,
      "instruction": "Lower your hips with control, keeping chest upright and knees aligned with toes."
    },
    {
      "phase": "cooldown",
      "name": "child pose",
      "name_id": "Child Pose Stretch",
      "muscleGroup": "Back",
      "durationSeconds": 45,
      "sets": 0,
      "reps": 0,
      "instruction": "Sit back onto your heels and fold forward onto the floor while breathing deeply."
    }
  ]
}
'''
          : '''
Anda adalah pelatih kebugaran AI fisiologis dan personal bernama SEHATI-AI.
Tugas Anda adalah merancang PROGRAM LATIHAN FISIK PERSONAL yang aman, terstruktur, dan efektif.

PROFIL KESEHATAN PENGGUNA:
- Usia: $age tahun | Gender: $gender
- Tinggi: ${height.toStringAsFixed(0)} cm | Berat: ${weight.toStringAsFixed(1)} kg
- BMI: ${bmi.toStringAsFixed(1)} (${isJointFriendly ? 'Overweight/Obesitas - WAJIB RAMAH PERSENDIAN' : (isUnderweight ? 'Underweight - PENGUATAN MASSA OTOT' : 'Ideal/Normal - SEIMBANG')})
- Tujuan Utama: $goals
- Area Fokus: $muscles
- Peralatan: $equipment

SUMBER MEDIS TERKAIT:
$allowedSources

AKTIVITAS & DEFISIT HARI INI:
- Status Lari: ${hasRunToday ? 'Sudah lari ${runningKm.toStringAsFixed(1)} km hari ini' : 'BELUM LARI SAMA SEKALI HARI INI'}
- Total Langkah Harian: $steps langkah
- Kalori Terbakar Saat Ini: $caloriesBurned kkal dari target $calorieTarget kkal
- Target Pembakaran Sesi Ini: ~$targetBurn kkal (${hasRunToday ? 'Pemulihan & penguatan otot penunjang' : 'Kompensasi pembakaran kalori lari yang belum terpenuhi'})

ATURAN STRUKTUR LATIHAN WAJIB (URUTAN FISIOLOGIS):
Program HARUS terdiri dari 5-7 gerakan latihan yang berurutan dan dibagi tegas menjadi 3 FASE:
1. FASE PEMANASAN ("phase": "warmup"): TEPAT 1-2 gerakan mobilitas sendi & aktivasi kardio ringan (contoh: arm circles, marching in place). Durasi 30-45 detik per gerakan.
2. FASE LATIHAN INTI ("phase": "main"): TEPAT 3-4 gerakan latihan utama untuk pembakaran kalori dan penguatan otot.
   - PENTING UNTUK BMI: ${isJointFriendly ? 'Karena BMI >= 25.0, WAJIB pilih gerakan LOW-IMPACT / RAMAH PERSENDIAN LUTUT & ENGKEL (contoh: controlled bodyweight squat, incline/wall push-up, plank, glute bridge). DILARANG memberikan jump squat atau burpee tinggi yang membebani sendi!' : 'Kombinasi dinamis pembakar kalori kardio dan kekuatan otot.'}
3. FASE PENDINGINAN ("phase": "cooldown"): TEPAT 1-2 gerakan peregangan statis & relaksasi (contoh: child pose, cobra stretch). Durasi 40-60 detik.

${AppL10n.aiLanguageDirective()}

HANYA kembalikan JSON valid tanpa markdown formatting (tanpa ```json):
{
  "title": "${isJointFriendly ? 'Program Ramah Sendi & Kompensasi' : (hasRunToday ? 'Penguatan Otot & Pemulihan' : 'Kompensasi Kardio & Kebugaran')}",
  "totalDurationMinutes": ${isJointFriendly ? 20 : 25},
  "caloriesBurned": $targetBurn,
  "focus": "$muscles",
  "bmiStatus": "${isJointFriendly ? 'BMI ${bmi.toStringAsFixed(1)} • Ramah Sendi' : 'BMI ${bmi.toStringAsFixed(1)} • Kebugaran Aktif'}",
  "bmiAdvice": "${isJointFriendly ? 'Gerakan disesuaikan dengan benturan minimal guna melindungi persendian lutut & pinggul.' : 'Kombinasi pembakaran kalori dan pengencangan otot seluruh tubuh.'}",
  "activityStatus": "${hasRunToday ? 'Sudah Lari ${runningKm.toStringAsFixed(1)} km' : 'Belum Lari Hari Ini'}",
  "activityAdvice": "${hasRunToday ? 'Latihan berfokus pada penguatan core dan stabilitas.' : 'Kompensasi kalori intensif ~$targetBurn kkal untuk menjaga defisit energi harianmu.'}",
  "exercises": [
    {
      "phase": "warmup",
      "name": "arm circles",
      "name_id": "Putaran Lengan Dinamis",
      "muscleGroup": "Bahu",
      "durationSeconds": 30,
      "sets": 0,
      "reps": 0,
      "instruction": "Rentangkan kedua lengan dan putar perlahan untuk melumasi persendian bahu."
    },
    {
      "phase": "main",
      "name": "bodyweight squat",
      "name_id": "Air Squat Terkontrol",
      "muscleGroup": "Kaki & Glutes",
      "durationSeconds": 0,
      "sets": 3,
      "reps": 12,
      "instruction": "Turunkan pinggul terkontrol dengan dada tegak dan lutut aman."
    },
    {
      "phase": "cooldown",
      "name": "child pose",
      "name_id": "Peregangan Child Pose",
      "muscleGroup": "Punggung",
      "durationSeconds": 45,
      "sets": 0,
      "reps": 0,
      "instruction": "Duduk di atas tumit dan bungkukkan tubuh ke lantai sambil menarik napas dalam."
    }
  ]
}
''';

      final responseText = await GeminiService.instance.generateText(prompt);

      if (responseText != null) {
        final match = RegExp(r'\{[\s\S]*\}').firstMatch(responseText);
        if (match == null) throw Exception('No JSON found');
        final Map<String, dynamic> parsed = jsonDecode(match.group(0)!);

        final mediaService = ExerciseMediaService();
        final List<dynamic> exercises = parsed['exercises'] ?? [];

        for (int i = 0; i < exercises.length; i++) {
          final ex = exercises[i] as Map<String, dynamic>;
          if (ex['phase'] == null) {
            ex['phase'] = i == 0
                ? 'warmup'
                : (i == exercises.length - 1 ? 'cooldown' : 'main');
          }

          final localEx = LocalExerciseDatabase.findByName(ex['name'] ?? '');
          if (localEx != null) {
            ex['muscleGroup'] ??=
                WorkoutExerciseSession.localizeMuscleGroup(localEx.target);
            ex['instruction'] ??= localEx.displayInstructions.join(' ');
          }
        }

        // Ambil media seluruh latihan secara paralel agar cepat
        await Future.wait(
          exercises.map((raw) async {
            if (raw is! Map<String, dynamic>) return;
            try {
              final mediaUrl =
                  await mediaService.fetchMediaUrl(raw['name']?.toString() ?? '');
              raw['mediaUrl'] = mediaUrl;
            } catch (_) {}
          }),
        );

        parsed['isFallback'] = false;
        if (mounted) {
          setState(() {
            _aiWorkoutData = parsed;
            _isLoadingAI = false;
          });
          await _saveAIWorkoutToPrefs(parsed);
        }
        return;
      }
    } catch (e) {
      debugPrint('AI Workout fetch error: $e');
    }

    // Fallback sementara bila offline/API gagal — JANGAN simpan permanen agar otomatis coba AI lagi saat online
    if (mounted) {
      final fallback = _getSafeFallbackWorkout()..['isFallback'] = true;
      setState(() {
        _aiWorkoutData = fallback;
        _isLoadingAI = false;
      });
    }
  }

  Map<String, dynamic> _getSafeFallbackWorkout() {
    return {
      'title': trPair(
          'Kebugaran Adaptif SEHATI-AI', 'SEHATI-AI Adaptive Fitness'),
      'totalDurationMinutes': 20,
      'caloriesBurned': 210,
      'focus': trPair('Seluruh Tubuh', 'Full Body'),
      'bmiStatus': trPair('Kebugaran Terjadwal', 'Calibrated Fitness'),
      'bmiAdvice': trPair(
          'Gerakan terkalibrasi aman untuk menjaga mobilitas dan pembakaran kalori.',
          'Safely calibrated movements to maintain mobility and calorie burn.'),
      'activityStatus': trPair('Rutinitas Harian', 'Daily Routine'),
      'activityAdvice': trPair(
          'Pertahankan konsistensi latihan untuk menjaga metabolisme tubuh prima.',
          'Stay consistent with your workouts to keep your metabolism strong.'),
      'exercises': [
        {
          'phase': 'warmup',
          'name': 'arm circles',
          'name_id': trPair('Putaran Lengan Dinamis', 'Dynamic Arm Circles'),
          'muscleGroup': trPair('Bahu', 'Shoulders'),
          'durationSeconds': 30,
          'sets': 0,
          'reps': 0,
          'instruction': trPair(
              'Putar lengan perlahan untuk mempersiapkan bahu dan denyut nadi.',
              'Rotate your arms slowly to warm up your shoulders and heart rate.'),
        },
        {
          'phase': 'main',
          'name': 'push up',
          'name_id':
              trPair('Push Up / Incline Push Up', 'Push Up / Incline Push Up'),
          'muscleGroup': trPair('Dada & Lengan', 'Chest & Arms'),
          'durationSeconds': 0,
          'sets': 3,
          'reps': 12,
          'instruction': trPair(
              'Dorong tubuh ke atas dengan kekuatan dada dan otot inti stabil.',
              'Press your body up using chest strength with a braced core.'),
        },
        {
          'phase': 'main',
          'name': 'bodyweight squat',
          'name_id': trPair('Air Squat Terkontrol', 'Controlled Air Squat'),
          'muscleGroup': trPair('Kaki & Glutes', 'Legs & Glutes'),
          'durationSeconds': 0,
          'sets': 3,
          'reps': 15,
          'instruction': trPair(
              'Turunkan pinggul terkontrol dengan dada tegak dan lutut aman.',
              'Lower your hips with control, keeping your chest upright and knees aligned.'),
        },
        {
          'phase': 'main',
          'name': 'plank',
          'name_id': trPair('Isometric Plank', 'Isometric Plank'),
          'muscleGroup': trPair('Core', 'Core'),
          'durationSeconds': 40,
          'sets': 0,
          'reps': 0,
          'instruction': trPair(
              'Tahan tubuh lurus sempurna, kencangkan seluruh otot perut.',
              'Hold your body in a straight line and brace your entire core.'),
        },
        {
          'phase': 'cooldown',
          'name': 'child pose',
          'name_id': trPair(
              'Peregangan Punggung & Pinggul', 'Back & Hip Stretch'),
          'muscleGroup': trPair('Punggung', 'Back'),
          'durationSeconds': 45,
          'sets': 0,
          'reps': 0,
          'instruction': trPair(
              'Duduk di atas tumit, rilekskan punggung dan atur napas perlahan.',
              'Sit back onto your heels, relax your back, and breathe slowly.'),
        },
      ],
    };
  }

  // ─── Launch Workout Tracker ────────────────────────────────────────────────
  void _startRoutine(WorkoutRoutine routine) {
    final provider = context.read<ActivityProvider>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ActiveWorkoutScreen(
          routine: routine,
          userWeightKg: provider.weight,
        ),
      ),
    ).then((_) => _loadOpenGymData());
  }

  void _startAIWorkout() {
    if (_aiWorkoutData != null) {
      final routine = OpenGymWorkoutService.instance
          .convertAiDataToRoutine(_aiWorkoutData!);
      _startRoutine(routine);
    }
  }

  void _startBlankWorkout() {
    final emptyRoutine = WorkoutRoutine(
      id: 'blank_${DateTime.now().millisecondsSinceEpoch}',
      title: trPair(
          'Sesi Latihan Mandiri / Bebas', 'Free / Solo Workout Session'),
      description: trPair('Pencatatan beban & set mandiri secara fleksibel',
          'Flexible weight & set tracking on your own'),
      targetMuscles: trPair('Bebas / Kustom', 'Free / Custom'),
      exercises: [],
    );
    _startRoutine(emptyRoutine);
  }

  // ─── Create Custom Routine Dialog ──────────────────────────────────────────
  void _showCreateRoutineSheet() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final List<LocalExercise> selected = [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final _ = ctx.isEn;
          const allList = LocalExerciseDatabase.all;

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, scrollCtrl) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const TrText('Buat Rutinitas Kustom',
                      enText: 'Create Custom Routine',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.trPair(
                          'Nama Rutinitas (contoh: Dada & Triceps)',
                          'Routine Name (e.g., Chest & Triceps)'),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF1F5F9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const TrText('Pilih Gerakan Latihan:',
                          enText: 'Select Exercises:',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                      const Spacer(),
                      Text(
                          '${selected.length} ${ctx.trPair('dipilih', 'selected')}',
                          style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollCtrl,
                      itemCount: allList.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (_, i) {
                        final ex = allList[i];
                        final isSel = selected.contains(ex);
                        return CheckboxListTile(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          tileColor: isSel
                              ? theme.colorScheme.primary.withValues(alpha: 0.1)
                              : (isDark
                                  ? const Color(0xFF1E293B)
                                  : Colors.white),
                          title: Text(ex.displayName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${ex.displayBodyPart.toUpperCase()} • ${ex.displayEquipment}'),
                          value: isSel,
                          activeColor: theme.colorScheme.primary,
                          onChanged: (val) {
                            setSheetState(() {
                              if (val == true) {
                                selected.add(ex);
                              } else {
                                selected.remove(ex);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: () async {
                        final title = titleCtrl.text.trim();
                        if (title.isEmpty || selected.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(trPair(
                                  'Harap isi nama rutinitas dan pilih minimal 1 gerakan!',
                                  'Please enter a routine name and select at least 1 exercise!')),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }

                        final newRoutine = WorkoutRoutine(
                          id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                          title: title,
                          description: descCtrl.text.trim().isEmpty
                              ? trPair('Rutinitas kustom buatan Anda',
                                  'Your custom workout routine')
                              : descCtrl.text.trim(),
                          targetMuscles: selected
                              .map((e) => e.bodyPart)
                              .toSet()
                              .join(', '),
                          isCustom: true,
                          exercises: selected
                              .map((ex) => WorkoutExerciseSession(
                                    id: '${ex.id}_${DateTime.now().microsecondsSinceEpoch}',
                                    exerciseId: ex.id,
                                    name: ex.name,
                                    nameId: ex.nameId,
                                    bodyPart: ex.bodyPart,
                                    targetMuscle: ex.target,
                                    equipment: ex.equipment,
                                    gifUrl: ex.gifUrl,
                                    assetPath: ex.assetPath,
                                    sets: List.generate(
                                      3,
                                      (idx) => WorkoutSet(
                                        setNumber: idx + 1,
                                        type: WorkoutSetType.normal,
                                        weightKg: 10.0,
                                        reps: ex.defaultReps > 0
                                            ? ex.defaultReps
                                            : 10,
                                      ),
                                    ),
                                  ))
                              .toList(),
                        );

                        final provider = context.read<ActivityProvider>();
                        final scaffoldMessenger = ScaffoldMessenger.of(context);
                        final navigator = Navigator.of(ctx);
                        await OpenGymWorkoutService.instance.saveCustomRoutine(
                            provider.userEmail, newRoutine);
                        if (mounted) {
                          navigator.pop();
                          _loadOpenGymData();
                          scaffoldMessenger.showSnackBar(
                            SnackBar(
                                content: Text(trPair(
                                    '✅ Rutinitas "$title" berhasil dibuat!',
                                    '✅ Routine "$title" created!'))),
                          );
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const TrText('Simpan Rutinitas',
                          enText: 'Save Routine',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── BUILD ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final _ = context.isEn;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SEHATI-AI Workout',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
            const SizedBox(height: 2),
            TrText(
              'Program Cerdas • Pelacak Beban • Pemulihan Otot',
              enText: 'Smart Program • Weight Tracker • Muscle Recovery',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: context.trPair('Preferensi Latihan', 'Workout Preferences'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const WorkoutPreferencesScreen()),
              ).then((_) => _loadAIWorkout());
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: primary,
          indicatorWeight: 3,
          labelColor: primary,
          unselectedLabelColor:
              theme.colorScheme.onSurface.withValues(alpha: 0.6),
          labelStyle:
              const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          tabs: [
            Tab(text: context.trPair('Rutinitas', 'Routines')),
            Tab(text: context.trPair('Distribusi Otot', 'Muscle Split')),
            Tab(text: context.trPair('Riwayat & PR', 'History & PRs')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Rutinitas (Workouts & Routines)
          _buildRoutinesTab(theme, isDark, primary),

          // Tab 2: Distribusi & Pemulihan Otot (Muscle Heatmap)
          _buildMuscleRecoveryTab(theme, isDark, primary),

          // Tab 3: Riwayat & Kemajuan (History & Analytics)
          _buildAnalyticsTab(theme, isDark, primary),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  TAB 1: RUTINITAS & SESI LATIHAN
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildRoutinesTab(ThemeData theme, bool isDark, Color primary) {
    return RefreshIndicator(
      onRefresh: _initData,
      color: primary,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          // ── Quick Start Empty Workout ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF14B8A6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0D9488).withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    onTap: _startBlankWorkout,
                    borderRadius: BorderRadius.circular(22),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(Icons.flash_on_rounded,
                                    color: Colors.amberAccent, size: 24),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const TrText(
                                        'LATIHAN BEBAS / MANDIRI',
                                        enText: 'FREE / SOLO WORKOUT',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const TrText(
                                      'Mulai Sesi Kosong Baru',
                                      enText: 'Start New Empty Session',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.1),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Color(0xFF4F46E5),
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const TrText(
                            'Catat beban (kg), set, & repetisi secara fleksibel tanpa rutinitas kaku. Cocok untuk latihan langsung di gym.',
                            enText:
                                'Log weight (kg), sets, & reps flexibly without a rigid routine. Ideal for live gym sessions.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── SEHATI-AI Personalized Smart Program Card ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _buildAISmartRoutineCard(theme, isDark, primary),
            ),
          ),

          // ── Header Rutinitas ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: Row(
                children: [
                  const TrText(
                    'Koleksi Program Latihan',
                    enText: 'Workout Program Library',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _showCreateRoutineSheet,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const TrText('Buat Kustom',
                        enText: 'Create Custom',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),

          // ── List of Routines ──
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              28 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverList.separated(
              itemCount: _allRoutines.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (ctx, i) {
                final r = _allRoutines[i];
                return _buildRoutineCard(r, theme, isDark, primary);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAISmartRoutineCard(
      ThemeData theme, bool isDark, Color primary) {
    if (_isLoadingAI) {
      return Container(
        height: 180,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color:
                  isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(strokeWidth: 3, color: primary),
            const SizedBox(height: 12),
            const TrText(
              '🧠 SEHATI-AI sedang mengkalibrasi program sesuai BMI & aktivitas...',
              enText:
                  '🧠 SEHATI-AI is calibrating your program based on BMI & activity...',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    final data = _aiWorkoutData ?? {};
    final exercises = data['exercises'] as List<dynamic>? ?? [];

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Top
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.1),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Row(
              children: [
                const Text('🧠', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SEHATI-AI SMART ADAPTIVE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0D9488),
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        data['title'] ??
                            context.trPair('Program Latihan Personal',
                                'Personalized Workout Program'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  tooltip: context.trPair('Kalibrasi Ulang AI', 'Recalibrate AI'),
                  onPressed: () => _fetchAIWorkout(forceRegenerate: true),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tags
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _buildChip(
                        data['bmiStatus'] ??
                            context.trPair('BMI Terkalibrasi', 'BMI Calibrated'),
                        Icons.monitor_weight_outlined,
                        const Color(0xFF10B981)),
                    _buildChip(
                        data['activityStatus'] ??
                            context.trPair(
                                'Kompensasi Kalori', 'Calorie Compensation'),
                        Icons.directions_run_rounded,
                        const Color(0xFF0EA5E9)),
                    _buildChip(
                        '~${data['caloriesBurned'] ?? 200} ${context.trPair('kkal', 'kcal')}',
                        Icons.local_fire_department_rounded,
                        const Color(0xFFF43F5E)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  data['bmiAdvice'] ??
                      context.trPair(
                          'Disesuaikan dengan persendian dan aktivitas harianmu.',
                          'Tailored to your joints and daily activity.'),
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),

                // Preview exercises count
                Text(
                  '${exercises.length} ${context.trPair('Gerakan Latihan (Pemanasan ➔ Inti ➔ Pendinginan):', 'Exercises (Warm-up ➔ Main ➔ Cool-down):')}',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                ...exercises.take(3).map((ex) {
                  final localMatch = LocalExerciseDatabase.findByName(
                      (ex['name'] ?? '').toString());
                  final exTitle = context.isEn
                      ? (localMatch?.displayName ??
                          (ex['name'] ?? ex['name_id'] ?? '').toString())
                      : (ex['name_id'] ?? ex['name'] ?? '').toString();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_rounded,
                            size: 15, color: primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            exTitle,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          ex['durationSeconds'] != null &&
                                  ex['durationSeconds'] > 0
                              ? '${ex['durationSeconds']}s'
                              : '${ex['sets'] ?? 3}x${ex['reps'] ?? 12}',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                if (exercises.length > 3)
                  Text(
                    '+ ${exercises.length - 3} ${context.trPair('gerakan lainnya...', 'more exercises...')}',
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _startAIWorkout,
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: const TrText('Mulai Latihan AI Ini',
                        enText: 'Start This AI Workout',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14)),
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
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

  Widget _buildRoutineCard(WorkoutRoutine routine, ThemeData theme, bool isDark,
      Color primary) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(routine.iconEmoji, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      routine.displayTitle,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${routine.exercises.length} ${context.trPair('Gerakan', 'Exercises')} • ~${routine.estimatedDurationMinutes} ${context.trPair('Menit', 'Min')} • ${routine.displayDifficulty}',
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              if (routine.isCustom)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      size: 20, color: Colors.redAccent),
                  onPressed: () async {
                    final provider = context.read<ActivityProvider>();
                    await OpenGymWorkoutService.instance.deleteCustomRoutine(
                        provider.userEmail, routine.id);
                    _loadOpenGymData();
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            routine.displayDescription,
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  routine.displayTargetMuscles,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _startRoutine(routine),
                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                label: const TrText('Mulai', enText: 'Start'),
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  minimumSize: const Size(0, 36),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  TAB 2: DISTRIBUSI & PEMULIHAN OTOT (HEATMAP)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildMuscleRecoveryTab(
      ThemeData theme, bool isDark, Color primary) {
    if (_isLoadingGymData) {
      return Center(
          child: CircularProgressIndicator(strokeWidth: 3, color: primary));
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Fisiologis Pemulihan
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                    : [const Color(0xFFEEF2FF), const Color(0xFFE0E7FF)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.healing_rounded,
                    color: Color(0xFF0D9488), size: 36),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const TrText(
                        'Status Pemulihan Otot (7 Hari)',
                        enText: 'Muscle Recovery Status (7 Days)',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      TrText(
                        'SEHATI-AI menganalisis akumulasi beban set dan waktu pemulihan jaringan otot untuk mencegah overtraining.',
                        enText:
                            'SEHATI-AI analyzes accumulated set load and muscle tissue recovery time to prevent overtraining.',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const TrText(
            'Beban & Pemulihan per Kelompok Otot:',
            enText: 'Load & Recovery by Muscle Group:',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),

          ..._recoveryStatuses.map((status) {
            final isRecovered = status.recoveryPercentage >= 0.85;
            final isOptimal =
                status.recoveryPercentage >= 0.45 && !isRecovered;
            final statusColor = isRecovered
                ? const Color(0xFF10B981)
                : (isOptimal
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFEF4444));

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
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
                      Text(
                        status.displayMuscleName,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status.statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: status.recoveryPercentage,
                            minHeight: 7,
                            backgroundColor:
                                Colors.grey.withValues(alpha: 0.2),
                            valueColor:
                                AlwaysStoppedAnimation<Color>(statusColor),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${(status.recoveryPercentage * 100).round()}%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${status.setsLast7Days} ${context.trPair('set dilakukan minggu ini', 'sets done this week')} ${status.lastTrained != null ? '• ${context.trPair('Terakhir', 'Last')}: ${_formatDate(status.lastTrained!)}' : '• ${context.trPair('Belum dilatih minggu ini', 'Not trained this week')}'}',
                    style: TextStyle(
                      fontSize: 11,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 20),
          // Physiologist Advice Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lightbulb_outline_rounded,
                        color: Colors.amber, size: 20),
                    SizedBox(width: 8),
                    TrText(
                      'Rekomendasi Pemulihan Hari Ini',
                      enText: "Today's Recovery Recommendation",
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _generateRecoveryAdvice(),
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color:
                        theme.colorScheme.onSurface.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  String _generateRecoveryAdvice() {
    final fatigued = _recoveryStatuses
        .where((s) => s.recoveryPercentage < 0.65)
        .map((s) => s.displayMuscleName)
        .toList();

    if (fatigued.isNotEmpty) {
      return trPair(
          'Otot ${fatigued.join(', ')} Anda sedang berada dalam fase adaptasi hipertrofi. Prioritaskan asupan protein (1.6-2g/kg BB) dan tidur minimal 7-8 jam. Hari ini disarankan melatih otot yang sudah 100% pulih.',
          'Your ${fatigued.join(', ')} muscles are in the hypertrophy adaptation phase. Prioritize protein intake (1.6-2g/kg BW) and 7-8 hours of sleep. Today, focus on muscle groups that are 100% recovered.');
    }
    return trPair(
        'Seluruh kelompok otot Anda siap untuk latihan intensif! Pilih program Push, Pull, atau Legs dari tab Rutinitas untuk memulai.',
        'All your muscle groups are ready for intense training! Choose a Push, Pull, or Legs program from the Routines tab to get started.');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  TAB 3: RIWAYAT & ANALITIK KEMAJUAN (ANALYTICS & PRS)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildAnalyticsTab(ThemeData theme, bool isDark, Color primary) {
    if (_isLoadingGymData) {
      return Center(
          child: CircularProgressIndicator(strokeWidth: 3, color: primary));
    }

    final double totalVolumeAllTime =
        _workoutLogs.fold(0.0, (acc, l) => acc + l.totalVolumeKg);
    final int totalSessions = _workoutLogs.length;
    final double totalCalories =
        _workoutLogs.fold(0.0, (acc, l) => acc + l.totalCalories);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // All time stats
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context.trPair('TOTAL TONASE', 'TOTAL VOLUME'),
                  '${totalVolumeAllTime.toStringAsFixed(0)} kg',
                  Icons.fitness_center_rounded,
                  const Color(0xFF0D9488),
                  isDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  context.trPair('TOTAL SESI', 'TOTAL SESSIONS'),
                  '$totalSessions ${context.trPair('Sesi', 'Sessions')}',
                  Icons.event_available_rounded,
                  const Color(0xFF10B981),
                  isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context.trPair('TOTAL KALORI', 'TOTAL CALORIES'),
                  '${totalCalories.round()} ${context.trPair('kkal', 'kcal')}',
                  Icons.local_fire_department_rounded,
                  const Color(0xFFF43F5E),
                  isDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  context.trPair('REKOR PR', 'PR RECORDS'),
                  '${_personalRecords.length} ${context.trPair('Gerakan', 'Exercises')}',
                  Icons.emoji_events_rounded,
                  const Color(0xFFF59E0B),
                  isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Volume Progression Chart
          if (_workoutLogs.length >= 2) ...[
            const TrText(
              'Perkembangan Volume Beban (Tonase):',
              enText: 'Training Volume Progression:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Container(
              height: 200,
              padding: const EdgeInsets.fromLTRB(12, 18, 18, 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: _buildVolumeLineChart(primary),
            ),
            const SizedBox(height: 20),
          ],

          // Personal Records (PR) Leaderboard
          if (_personalRecords.isNotEmpty) ...[
            const Row(
              children: [
                Text('🏆', style: TextStyle(fontSize: 20)),
                SizedBox(width: 8),
                TrText(
                  'Personal Records (PR Terkuat Anda):',
                  enText: 'Personal Records (Your Best PRs):',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ..._personalRecords.entries.map((e) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: Color(0xFFF59E0B), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        e.key.toUpperCase(),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                    ),
                    Text(
                      '${e.value.toStringAsFixed(1)} kg 1RM',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: primary,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 20),
          ],

          // Past Workout Session Logs
          const TrText(
            'Riwayat Sesi Latihan Selesai:',
            enText: 'Completed Workout History:',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),

          if (_workoutLogs.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: TrText(
                  'Belum ada riwayat sesi latihan.\nMulai sesi latihan dari tab Rutinitas!',
                  enText:
                      'No workout history yet.\nStart a workout session from the Routines tab!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
            )
          else
            ..._workoutLogs.map((log) => _buildSessionLogCard(log, theme, isDark, primary)),

          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildMetricTile(String label, String value, IconData icon,
      Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: Colors.grey.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVolumeLineChart(Color primary) {
    final recent = _workoutLogs.take(7).toList().reversed.toList();
    final spots = <FlSpot>[];
    double maxVol = 0.0;

    for (int i = 0; i < recent.length; i++) {
      final v = recent[i].totalVolumeKg;
      if (v > maxVol) maxVol = v;
      spots.add(FlSpot(i.toDouble(), v));
    }
    final chartMaxY = maxVol <= 10.0 ? 50.0 : maxVol * 1.25;
    final yInterval = ((chartMaxY / 3).ceil()).clamp(10, 100000).toDouble();

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: chartMaxY,
        minX: 0,
        maxX: recent.length <= 1 ? 1.0 : (recent.length - 1).toDouble(),
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: yInterval,
          getDrawingHorizontalLine: (_) => FlLine(
            color: Colors.grey.withValues(alpha: 0.12),
            strokeWidth: 1,
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (items) => items.map((item) {
              return LineTooltipItem(
                'S${item.x.round() + 1}: ${item.y.toStringAsFixed(0)} kg',
                const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12),
              );
            }).toList(),
          ),
        ),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (val, meta) {
                if ((val - val.roundToDouble()).abs() > 0.01) {
                  return const SizedBox.shrink();
                }
                final idx = val.round();
                if (idx >= 0 && idx < recent.length) {
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    space: 5,
                    child: Text(
                      'S${idx + 1}',
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              interval: yInterval,
              getTitlesWidget: (val, meta) {
                if (val <= 0 || val >= meta.max * 0.94) {
                  return const SizedBox.shrink();
                }
                final label = val >= 1000
                    ? '${(val / 1000).toStringAsFixed(1)}t'
                    : '${val.round()}';
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  space: 4,
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: primary,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: primary.withValues(alpha: 0.15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionLogCard(WorkoutSessionLog log, ThemeData theme,
      bool isDark, Color primary) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  log.displayRoutineTitle,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                _formatDate(log.startTime),
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _buildLogBadge(
                  '${log.totalVolumeKg.toStringAsFixed(0)} kg',
                  Icons.fitness_center_rounded,
                  const Color(0xFF0D9488)),
              const SizedBox(width: 8),
              _buildLogBadge(
                  '${log.totalSets} ${context.trPair('Set', 'Sets')}',
                  Icons.check_circle_rounded,
                  const Color(0xFF10B981)),
              const SizedBox(width: 8),
              _buildLogBadge(
                  '${(log.durationSeconds ~/ 60)} ${context.trPair('Menit', 'Min')}',
                  Icons.timer_outlined,
                  const Color(0xFF0EA5E9)),
              const SizedBox(width: 8),
              _buildLogBadge(
                  '${log.totalCalories.round()} ${context.trPair('kkal', 'kcal')}',
                  Icons.local_fire_department_rounded,
                  const Color(0xFFF43F5E)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogBadge(String text, IconData icon, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return trPair('Hari ini', 'Today');
    if (diff.inDays == 1) return trPair('Kemarin', 'Yesterday');
    if (diff.inDays < 7) {
      return trPair('${diff.inDays} hari lalu', '${diff.inDays} days ago');
    }
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
