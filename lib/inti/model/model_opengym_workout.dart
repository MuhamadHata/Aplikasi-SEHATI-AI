// ==========================================
// BAGIAN: MODEL DATA OPENGYM WORKOUT
// Struktur data untuk rutinitas, latihan, set, dan riwayat OpenGym.
// Terintegrasi dengan profil & preferensi pengguna SEHATI-AI.
// ==========================================

import 'package:sehati_ai/inti/l10n/app_l10n.dart';

enum WorkoutSetType {
  normal,
  warmup,
  dropSet,
  failure;

  String get shortCode {
    switch (this) {
      case WorkoutSetType.normal:
        return '';
      case WorkoutSetType.warmup:
        return 'W';
      case WorkoutSetType.dropSet:
        return 'D';
      case WorkoutSetType.failure:
        return 'F';
    }
  }

  String get label {
    switch (this) {
      case WorkoutSetType.normal:
        return trPair('Normal', 'Normal');
      case WorkoutSetType.warmup:
        return trPair('Pemanasan (Warmup)', 'Warm-up');
      case WorkoutSetType.dropSet:
        return trPair('Drop Set', 'Drop Set');
      case WorkoutSetType.failure:
        return trPair('Hingga Gagal (Failure)', 'To Failure');
    }
  }
}

class WorkoutSet {
  int setNumber;
  WorkoutSetType type;
  double weightKg;
  int reps;
  bool isCompleted;
  int rpe; // 1-10 Rate of Perceived Exertion
  int restSeconds;

  WorkoutSet({
    required this.setNumber,
    this.type = WorkoutSetType.normal,
    this.weightKg = 0.0,
    this.reps = 10,
    this.isCompleted = false,
    this.rpe = 7,
    this.restSeconds = 60,
  });

  double get volumeKg => isCompleted ? (weightKg * reps) : 0.0;

  /// Rumus Epley untuk estimasi 1-Rep Max (1RM)
  double get estimated1RM {
    if (weightKg <= 0 || reps <= 0) return 0.0;
    if (reps == 1) return weightKg;
    return weightKg * (1.0 + reps / 30.0);
  }

  WorkoutSet clone() => WorkoutSet(
        setNumber: setNumber,
        type: type,
        weightKg: weightKg,
        reps: reps,
        isCompleted: isCompleted,
        rpe: rpe,
        restSeconds: restSeconds,
      );

  Map<String, dynamic> toJson() => {
        'setNumber': setNumber,
        'type': type.name,
        'weightKg': weightKg,
        'reps': reps,
        'isCompleted': isCompleted,
        'rpe': rpe,
        'restSeconds': restSeconds,
      };

  factory WorkoutSet.fromJson(Map<String, dynamic> json) => WorkoutSet(
        setNumber: json['setNumber'] as int? ?? 1,
        type: WorkoutSetType.values.firstWhere(
          (t) => t.name == (json['type'] as String?),
          orElse: () => WorkoutSetType.normal,
        ),
        weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0.0,
        reps: json['reps'] as int? ?? 10,
        isCompleted: json['isCompleted'] as bool? ?? false,
        rpe: json['rpe'] as int? ?? 7,
        restSeconds: json['restSeconds'] as int? ?? 60,
      );
}

class WorkoutExerciseSession {
  final String id;
  final String exerciseId;
  final String name; // Nama standar gym (EN)
  final String nameId; // Nama komunikatif (ID)
  final String bodyPart; // chest, back, shoulders, arms, legs, abs, glutes, cardio
  final String targetMuscle;
  final List<String> secondaryMuscles;
  final String equipment;
  final String gifUrl;
  final String assetPath;
  final String phase; // warmup | main | cooldown
  List<WorkoutSet> sets;
  String notes;
  int restDurationSeconds;
  String? previousPerformance; // e.g., "50 kg x 10"

  WorkoutExerciseSession({
    required this.id,
    required this.exerciseId,
    required this.name,
    required this.nameId,
    required this.bodyPart,
    required this.targetMuscle,
    this.secondaryMuscles = const [],
    this.equipment = 'bodyweight',
    this.gifUrl = '',
    this.assetPath = '',
    this.phase = 'main',
    List<WorkoutSet>? sets,
    this.notes = '',
    this.restDurationSeconds = 60,
    this.previousPerformance,
  }) : sets = sets ?? [];

  double get totalVolumeKg => sets.fold(0.0, (acc, s) => acc + s.volumeKg);
  int get completedSetsCount => sets.where((s) => s.isCompleted).length;
  bool get isAllCompleted => sets.isNotEmpty && sets.every((s) => s.isCompleted);

  String get displayName {
    if (AppL10n.isEnglish) {
      final clean = name.trim();
      if (clean.isNotEmpty && clean.toLowerCase() != 'exercise') {
        return _titleCase(clean);
      }
      return nameId;
    }
    return nameId.isNotEmpty ? nameId : _titleCase(name);
  }

  String get displayPhase {
    switch (phase.toLowerCase().trim()) {
      case 'warmup':
        return trPair('PEMANASAN', 'WARM-UP');
      case 'cooldown':
        return trPair('PENDINGINAN', 'COOL-DOWN');
      default:
        return trPair('INTI', 'MAIN');
    }
  }

  String get displayBodyPart => localizeMuscleGroup(bodyPart);

  String get displayEquipment {
    final lower = equipment.toLowerCase().trim();
    if (AppL10n.isEnglish) {
      if (lower == 'none' || lower == 'tanpa alat') return 'No Equipment';
      return _titleCase(equipment);
    }
    switch (lower) {
      case 'bodyweight':
      case 'body weight':
      case 'none':
        return 'Tanpa Alat';
      case 'dumbbell':
        return 'Dumbbell';
      case 'barbell':
        return 'Barbel';
      case 'cable':
        return 'Kabel';
      case 'machine':
        return 'Mesin Gym';
      case 'kettlebell':
        return 'Kettlebell';
      default:
        return _titleCase(equipment);
    }
  }

  String get displayTargetMuscle {
    final raw = targetMuscle.isNotEmpty ? targetMuscle : bodyPart;
    return localizeMuscleGroup(raw);
  }

  static String localizeMuscleGroup(String value) {
    final lower = value.toLowerCase().trim();
    if (AppL10n.isEnglish) {
      switch (lower) {
        case 'dada':
          return 'Chest';
        case 'dada & lengan':
          return 'Chest & Arms';
        case 'punggung':
          return 'Back';
        case 'bahu':
          return 'Shoulders';
        case 'lengan':
          return 'Arms';
        case 'kaki':
          return 'Legs';
        case 'kaki & glutes':
          return 'Legs & Glutes';
        case 'perut':
        case 'core (perut)':
          return 'Core (Abs)';
        case 'bokong':
          return 'Glutes';
        case 'kardio':
          return 'Cardio';
        case 'seluruh tubuh':
          return 'Full Body';
        case 'general':
        case 'umum':
          return 'General';
        default:
          return _titleCase(value);
      }
    }
    switch (lower) {
      case 'chest':
      case 'pectorals':
        return 'Dada';
      case 'upper pectorals':
        return 'Dada Atas';
      case 'back':
      case 'lats':
      case 'latissimus dorsi':
        return 'Punggung';
      case 'lower back':
        return 'Punggung Bawah';
      case 'shoulders':
      case 'deltoids':
        return 'Bahu';
      case 'lateral deltoid':
        return 'Bahu Samping';
      case 'anterior deltoid':
        return 'Bahu Depan';
      case 'rear deltoids':
      case 'rear deltoid':
        return 'Bahu Belakang';
      case 'arms':
        return 'Lengan';
      case 'biceps':
      case 'biceps brachii':
        return 'Bisep';
      case 'triceps':
        return 'Trisep';
      case 'brachialis':
        return 'Brakialis';
      case 'legs':
        return 'Kaki';
      case 'quadriceps':
        return 'Paha Depan';
      case 'hamstrings':
        return 'Paha Belakang';
      case 'calves':
        return 'Betis';
      case 'abs':
      case 'core':
      case 'rectus abdominis':
        return 'Perut / Core';
      case 'lower abs':
        return 'Perut Bawah';
      case 'obliques':
        return 'Perut Samping';
      case 'glutes':
      case 'gluteus maximus':
        return 'Glutes';
      case 'cardio':
        return 'Kardio';
      case 'full body':
        return 'Seluruh Tubuh';
      case 'general':
        return 'Umum';
      default:
        return _titleCase(value);
    }
  }

  static String _titleCase(String text) {
    if (text.trim().isEmpty) return text;
    return text
        .trim()
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  double get best1RM {
    double best = 0.0;
    for (final s in sets) {
      if (s.isCompleted && s.estimated1RM > best) {
        best = s.estimated1RM;
      }
    }
    return best;
  }

  WorkoutExerciseSession clone() => WorkoutExerciseSession(
        id: id,
        exerciseId: exerciseId,
        name: name,
        nameId: nameId,
        bodyPart: bodyPart,
        targetMuscle: targetMuscle,
        secondaryMuscles: List.from(secondaryMuscles),
        equipment: equipment,
        gifUrl: gifUrl,
        assetPath: assetPath,
        phase: phase,
        sets: sets.map((s) => s.clone()).toList(),
        notes: notes,
        restDurationSeconds: restDurationSeconds,
        previousPerformance: previousPerformance,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'exerciseId': exerciseId,
        'name': name,
        'nameId': nameId,
        'bodyPart': bodyPart,
        'targetMuscle': targetMuscle,
        'secondaryMuscles': secondaryMuscles,
        'equipment': equipment,
        'gifUrl': gifUrl,
        'assetPath': assetPath,
        'phase': phase,
        'sets': sets.map((s) => s.toJson()).toList(),
        'notes': notes,
        'restDurationSeconds': restDurationSeconds,
        'previousPerformance': previousPerformance,
      };

  factory WorkoutExerciseSession.fromJson(Map<String, dynamic> json) =>
      WorkoutExerciseSession(
        id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
        exerciseId: json['exerciseId'] as String? ?? '',
        name: json['name'] as String? ?? 'Exercise',
        nameId: json['nameId'] as String? ?? (json['name_id'] as String?) ?? json['name'] ?? 'Latihan',
        bodyPart: json['bodyPart'] as String? ?? (json['muscleGroup'] as String?) ?? 'general',
        targetMuscle: json['targetMuscle'] as String? ?? (json['target'] as String?) ?? '',
        secondaryMuscles: (json['secondaryMuscles'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        equipment: json['equipment'] as String? ?? 'bodyweight',
        gifUrl: json['gifUrl'] as String? ?? (json['mediaUrl'] as String?) ?? '',
        assetPath: json['assetPath'] as String? ?? '',
        phase: json['phase'] as String? ?? 'main',
        sets: (json['sets'] as List<dynamic>?)
                ?.map((s) => WorkoutSet.fromJson(Map<String, dynamic>.from(s as Map)))
                .toList() ??
            [],
        notes: json['notes'] as String? ?? '',
        restDurationSeconds: json['restDurationSeconds'] as int? ?? 60,
        previousPerformance: json['previousPerformance'] as String?,
      );
}

class WorkoutRoutine {
  final String id;
  final String title;
  final String description;
  final String targetMuscles;
  final String difficulty; // Pemula, Menengah, Lanjutan
  final String iconEmoji;
  final List<WorkoutExerciseSession> exercises;
  final bool isAiGenerated;
  final bool isCustom;
  final DateTime? lastPerformed;

  WorkoutRoutine({
    required this.id,
    required this.title,
    required this.description,
    required this.targetMuscles,
    this.difficulty = 'Menengah',
    this.iconEmoji = '🏋️',
    required this.exercises,
    this.isAiGenerated = false,
    this.isCustom = false,
    this.lastPerformed,
  });

  int get totalSets => exercises.fold(0, (acc, e) => acc + e.sets.length);
  int get estimatedDurationMinutes => (totalSets * 2.5).round().clamp(15, 90);

  String get displayTitle => localizeTitle(title);
  String get displayDescription => localizeDescription(description);
  String get displayTargetMuscles => localizeTargetMuscles(targetMuscles);
  String get displayDifficulty => localizeDifficulty(difficulty);

  static String localizeTitle(String raw) {
    if (!AppL10n.isEnglish) return raw;
    switch (raw) {
      case 'Push Day (Dada, Bahu, Triceps)':
        return 'Push Day (Chest, Shoulders, Triceps)';
      case 'Pull Day (Punggung, Biceps)':
        return 'Pull Day (Back, Biceps)';
      case 'Legs & Core Day (Kaki & Perut)':
        return 'Legs & Core Day';
      case 'Full Body Calisthenics (Tanpa Alat)':
        return 'Full Body Calisthenics (No Equipment)';
      case 'Latihan Personal SEHATI':
        return 'SEHATI Personalized Workout';
      case 'Sesi Latihan Mandiri / Bebas':
        return 'Free / Solo Workout Session';
      case 'Sesi Latihan Mandiri':
        return 'Solo Workout Session';
      case 'Rutinitas':
        return 'Routine';
      default:
        return raw;
    }
  }

  static String localizeDescription(String raw) {
    if (!AppL10n.isEnglish) return raw;
    switch (raw) {
      case 'Latihan dorong intensif untuk kekuatan dan hipertrofi dada, deltoid depan/samping, dan triceps.':
        return 'Intensive push training for chest, front/lateral deltoid, and triceps strength and hypertrophy.';
      case 'Latihan tarik komprehensif untuk ketebalan punggung, lats, deltoid belakang, dan pembentukan biceps.':
        return 'Comprehensive pull training for back thickness, lats, rear delts, and biceps development.';
      case 'Fondasi kekuatan tubuh bagian bawah meliputi paha depan (quads), paha belakang (hamstrings), glutes, dan otot inti.':
        return 'Lower-body strength foundation targeting quads, hamstrings, glutes, and core.';
      case 'Program kebugaran seluruh tubuh menggunakan berat badan sendiri. Sangat fleksibel dilakukan di rumah atau saat bepergian.':
        return 'Full-body bodyweight fitness program. Easy to perform at home or while traveling.';
      case 'Fokus intensif pada postur tubuh atas: dada tegap, punggung berbentuk V, dan bahu simetris.':
        return 'Intensive upper-body focus for a strong chest, V-taper back, and balanced shoulders.';
      case 'Program pintar terkalibrasi BMI dan pembakaran kalori harian.':
        return 'Smart program calibrated to your BMI and daily calorie burn.';
      case 'Pencatatan beban & set mandiri secara fleksibel':
        return 'Flexible weight & set tracking on your own';
      case 'Latihan fleksibel dengan pencatatan beban & set':
        return 'Flexible workout with weight & set logging';
      case 'Rutinitas kustom buatan Anda':
        return 'Your custom workout routine';
      default:
        return raw;
    }
  }

  static String localizeTargetMuscles(String raw) {
    switch (raw) {
      case 'Dada, Bahu, Triceps':
        return trPair(raw, 'Chest, Shoulders, Triceps');
      case 'Punggung, Biceps, Forearms':
        return trPair(raw, 'Back, Biceps, Forearms');
      case 'Dada, Punggung, Bahu, Lengan':
        return trPair(raw, 'Chest, Back, Shoulders, Arms');
      case 'Seluruh Tubuh':
        return trPair(raw, 'Full Body');
      case 'Adaptif Seluruh Tubuh':
        return trPair(raw, 'Adaptive Full Body');
      case 'Bebas / Kustom':
        return trPair(raw, 'Free / Custom');
      default:
        if (raw.contains(',')) {
          return raw
              .split(',')
              .map((part) => WorkoutExerciseSession.localizeMuscleGroup(part.trim()))
              .join(', ');
        }
        return WorkoutExerciseSession.localizeMuscleGroup(raw);
    }
  }

  static String localizeDifficulty(String raw) {
    switch (raw.toLowerCase().trim()) {
      case 'pemula':
        return trPair('Pemula', 'Beginner');
      case 'menengah':
        return trPair('Menengah', 'Intermediate');
      case 'lanjutan':
        return trPair('Lanjutan', 'Advanced');
      case 'adaptif':
        return trPair('Adaptif', 'Adaptive');
      default:
        return raw;
    }
  }

  WorkoutRoutine clone() => WorkoutRoutine(
        id: id,
        title: title,
        description: description,
        targetMuscles: targetMuscles,
        difficulty: difficulty,
        iconEmoji: iconEmoji,
        exercises: exercises.map((e) => e.clone()).toList(),
        isAiGenerated: isAiGenerated,
        isCustom: isCustom,
        lastPerformed: lastPerformed,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'targetMuscles': targetMuscles,
        'difficulty': difficulty,
        'iconEmoji': iconEmoji,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        'isAiGenerated': isAiGenerated,
        'isCustom': isCustom,
        'lastPerformed': lastPerformed?.toIso8601String(),
      };

  factory WorkoutRoutine.fromJson(Map<String, dynamic> json) => WorkoutRoutine(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? 'Rutinitas',
        description: json['description'] as String? ?? '',
        targetMuscles: json['targetMuscles'] as String? ?? 'Seluruh Tubuh',
        difficulty: json['difficulty'] as String? ?? 'Menengah',
        iconEmoji: json['iconEmoji'] as String? ?? '🏋️',
        exercises: (json['exercises'] as List<dynamic>?)
                ?.map((e) => WorkoutExerciseSession.fromJson(
                    Map<String, dynamic>.from(e as Map)))
                .toList() ??
            [],
        isAiGenerated: json['isAiGenerated'] as bool? ?? false,
        isCustom: json['isCustom'] as bool? ?? false,
        lastPerformed: json['lastPerformed'] != null
            ? DateTime.tryParse(json['lastPerformed'] as String)
            : null,
      );
}

class WorkoutSessionLog {
  final String id;
  final String routineTitle;
  final DateTime startTime;
  final DateTime endTime;
  final int durationSeconds;
  final double totalVolumeKg;
  final int totalSets;
  final int totalReps;
  final double totalCalories;
  final List<WorkoutExerciseSession> exercises;
  final Map<String, int> muscleSetsMap; // e.g. {'Dada': 9, 'Triceps': 6}
  final Map<String, double> prRecords; // Best 1RM by exercise name
  final String feeling; // 'Mudah', 'Pas', 'Keras', 'Maksimal'
  final String notes;

  WorkoutSessionLog({
    required this.id,
    required this.routineTitle,
    required this.startTime,
    required this.endTime,
    required this.durationSeconds,
    required this.totalVolumeKg,
    required this.totalSets,
    required this.totalReps,
    required this.totalCalories,
    required this.exercises,
    required this.muscleSetsMap,
    this.prRecords = const {},
    this.feeling = 'Pas',
    this.notes = '',
  });

  String get displayRoutineTitle => WorkoutRoutine.localizeTitle(routineTitle);

  Map<String, dynamic> toJson() => {
        'id': id,
        'routineTitle': routineTitle,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'durationSeconds': durationSeconds,
        'totalVolumeKg': totalVolumeKg,
        'totalSets': totalSets,
        'totalReps': totalReps,
        'totalCalories': totalCalories,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        'muscleSetsMap': muscleSetsMap,
        'prRecords': prRecords,
        'feeling': feeling,
        'notes': notes,
      };

  factory WorkoutSessionLog.fromJson(Map<String, dynamic> json) =>
      WorkoutSessionLog(
        id: json['id'] as String? ?? '',
        routineTitle: json['routineTitle'] as String? ?? 'Latihan Mandiri',
        startTime: DateTime.tryParse(json['startTime'] as String? ?? '') ??
            DateTime.now(),
        endTime: DateTime.tryParse(json['endTime'] as String? ?? '') ??
            DateTime.now(),
        durationSeconds: json['durationSeconds'] as int? ?? 0,
        totalVolumeKg: (json['totalVolumeKg'] as num?)?.toDouble() ?? 0.0,
        totalSets: json['totalSets'] as int? ?? 0,
        totalReps: json['totalReps'] as int? ?? 0,
        totalCalories: (json['totalCalories'] as num?)?.toDouble() ?? 0.0,
        exercises: (json['exercises'] as List<dynamic>?)
                ?.map((e) => WorkoutExerciseSession.fromJson(
                    Map<String, dynamic>.from(e as Map)))
                .toList() ??
            [],
        muscleSetsMap: (json['muscleSetsMap'] as Map<String, dynamic>?)?.map(
                (k, v) => MapEntry(k, (v as num).toInt())) ??
            {},
        prRecords: (json['prRecords'] as Map<String, dynamic>?)?.map(
                (k, v) => MapEntry(k, (v as num).toDouble())) ??
            {},
        feeling: json['feeling'] as String? ?? 'Pas',
        notes: json['notes'] as String? ?? '',
      );
}

/// Status Kelelahan & Pemulihan Otot (OpenGym Heatmap Model)
class MuscleRecoveryStatus {
  final String muscleName; // Dada, Punggung, Bahu, Lengan, Kaki, Core, Glutes
  final String bodyPartKey;
  final int setsLast7Days;
  final DateTime? lastTrained;
  final double recoveryPercentage; // 0.0 to 1.0 (1.0 = fully recovered)

  const MuscleRecoveryStatus({
    required this.muscleName,
    required this.bodyPartKey,
    required this.setsLast7Days,
    this.lastTrained,
    required this.recoveryPercentage,
  });

  /// Status badge label: 'Siap', 'Optimal', 'Kelelahan'
  String get statusLabel {
    if (recoveryPercentage >= 0.85) {
      return trPair('Siap Latihan', 'Ready to Train');
    }
    if (recoveryPercentage >= 0.45) return trPair('Optimal', 'Optimal');
    return trPair('Pemulihan', 'Recovering');
  }

  String get displayMuscleName {
    switch (bodyPartKey.toLowerCase()) {
      case 'chest':
        return trPair('Dada', 'Chest');
      case 'back':
        return trPair('Punggung', 'Back');
      case 'shoulders':
        return trPair('Bahu', 'Shoulders');
      case 'arms':
        return trPair('Lengan', 'Arms');
      case 'legs':
        return trPair('Kaki', 'Legs');
      case 'abs':
        return trPair('Core (Perut)', 'Core (Abs)');
      case 'glutes':
        return 'Glutes';
      default:
        return WorkoutExerciseSession.localizeMuscleGroup(muscleName);
    }
  }
}
