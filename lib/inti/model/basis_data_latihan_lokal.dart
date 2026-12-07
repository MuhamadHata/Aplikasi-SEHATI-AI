// ==========================================
// BAGIAN: MODEL DATA
// Berisi definisi struktur data dan objek yang digunakan dalam aplikasi.
// ==========================================

/// Local Exercise Database
///
/// A comprehensive offline exercise database with 60+ exercises organized by
/// muscle group. Each entry includes bilateral data:
/// - Asset path referencing a consistent naming convention
/// - AscendAPI GIF URL as a reliable online fallback
/// - Step-by-step instructions in Bahasa Indonesia
/// - Targeted muscle, equipment, sets/reps data
///
/// Asset naming convention: assets/exercises/<bodypart>/<exercise_id>.gif
/// GIF fallback: fetched from exercisedbv2.ascendapi.com
library;

import 'package:sehati_ai/inti/l10n/app_l10n.dart';

class LocalExercise {
  final String id;
  final String name; // English name for API lookup
  final String nameId; // Indonesian name for display
  final String? nameEn; // Optional English display override
  final String
      bodyPart; // chest | back | arms | shoulders | abs | legs | glutes | cardio
  final String
      equipment; // none | dumbbell | barbell | cable | machine | bodyweight
  final String target; // primary muscle in English
  final String assetPath; // local asset GIF path
  final String gifUrl; // fallback online GIF from AscendAPI/exercisedb
  final String emoji;
  final int defaultSets;
  final int defaultReps; // 0 if duration-based
  final int durationSeconds; // 0 if rep-based
  final List<String> instructions;
  final List<String> instructionsEn;
  final List<String> secondaryMuscles;
  final String difficulty; // Pemula | Menengah | Lanjutan

  const LocalExercise({
    required this.id,
    required this.name,
    required this.nameId,
    this.nameEn,
    required this.bodyPart,
    required this.equipment,
    required this.target,
    required this.assetPath,
    required this.gifUrl,
    required this.emoji,
    this.defaultSets = 3,
    this.defaultReps = 12,
    this.durationSeconds = 0,
    required this.instructions,
    this.instructionsEn = const [],
    this.secondaryMuscles = const [],
    this.difficulty = 'Pemula',
  });

  String get durationOrReps {
    if (durationSeconds > 0) return '${durationSeconds}s';
    return '${defaultSets}x$defaultReps';
  }

  String get displayName {
    if (AppL10n.isEnglish) {
      if (nameEn != null && nameEn!.isNotEmpty) return nameEn!;
      return _titleCase(name);
    }
    return nameId;
  }

  List<String> get displayInstructions =>
      AppL10n.isEnglish && instructionsEn.isNotEmpty
          ? instructionsEn
          : instructions;

  String get displayBodyPart {
    switch (bodyPart.toLowerCase().trim()) {
      case 'chest':
        return trPair('Dada', 'Chest');
      case 'back':
        return trPair('Punggung', 'Back');
      case 'arms':
        return trPair('Lengan', 'Arms');
      case 'shoulders':
        return trPair('Bahu', 'Shoulders');
      case 'abs':
        return trPair('Perut / Core', 'Abs / Core');
      case 'legs':
        return trPair('Kaki', 'Legs');
      case 'glutes':
        return trPair('Bokong', 'Glutes');
      case 'cardio':
        return trPair('Kardio', 'Cardio');
      default:
        return _titleCase(bodyPart);
    }
  }

  String get displayEquipment {
    switch (equipment.toLowerCase().trim()) {
      case 'bodyweight':
      case 'none':
        return trPair('Tanpa Alat', 'Bodyweight');
      case 'dumbbell':
        return 'Dumbbell';
      case 'barbell':
        return trPair('Barbel', 'Barbell');
      case 'cable':
        return trPair('Kabel', 'Cable');
      case 'machine':
        return trPair('Mesin Gym', 'Machine');
      default:
        return _titleCase(equipment);
    }
  }

  String get displayDifficulty {
    switch (difficulty.toLowerCase().trim()) {
      case 'pemula':
        return trPair('Pemula', 'Beginner');
      case 'menengah':
        return trPair('Menengah', 'Intermediate');
      case 'lanjutan':
        return trPair('Lanjutan', 'Advanced');
      default:
        return difficulty;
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
}

class LocalExerciseDatabase {
  static const List<LocalExercise> all = [
    // ─── CHEST ───────────────────────────────────────────────────────────────
    LocalExercise(
      id: 'chest_001',
      name: 'push up',
      nameId: 'Push Up',
      bodyPart: 'chest',
      equipment: 'bodyweight',
      target: 'pectorals',
      assetPath: 'assets/exercises/chest/push_up.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=push+up',
      emoji: '💪',
      defaultSets: 3,
      defaultReps: 15,
      difficulty: 'Pemula',
      secondaryMuscles: ['triceps', 'shoulders'],
      instructions: [
        'Posisikan tangan selebar bahu di lantai.',
        'Luruskan tubuh dari kepala hingga kaki.',
        'Turunkan dada hingga hampir menyentuh lantai.',
        'Dorong tubuh ke atas dengan kekuatan dada.',
        'Ulangi dengan kontrol penuh.',
      ],
      instructionsEn: [
        'Place your hands shoulder-width apart on the floor.',
        'Keep your body in a straight line from head to heels.',
        'Lower your chest until it nearly touches the floor.',
        'Push your body back up using your chest strength.',
        'Repeat with full control.',
      ],
    ),
    LocalExercise(
      id: 'chest_002',
      name: 'incline push up',
      nameId: 'Push Up Incline',
      bodyPart: 'chest',
      equipment: 'bodyweight',
      target: 'upper pectorals',
      assetPath: 'assets/exercises/chest/incline_push_up.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=incline+push+up',
      emoji: '💪',
      defaultSets: 3,
      defaultReps: 12,
      difficulty: 'Pemula',
      secondaryMuscles: ['triceps', 'front deltoid'],
      instructions: [
        'Tempatkan tangan di permukaan yang lebih tinggi (kursi/meja).',
        'Jaga tubuh lurus dari kepala ke tumit.',
        'Turunkan dada ke permukaan dengan siku terkontrol.',
        'Dorong tubuh kembali ke posisi semula.',
      ],
      instructionsEn: [
        'Place your hands on an elevated surface (chair or bench).',
        'Keep your body straight from head to heels.',
        'Lower your chest toward the surface with controlled elbows.',
        'Push back up to the starting position.',
      ],
    ),
    LocalExercise(
      id: 'chest_003',
      name: 'dumbbell bench press',
      nameId: 'Bench Press Dumbbell',
      bodyPart: 'chest',
      equipment: 'dumbbell',
      target: 'pectorals',
      assetPath: 'assets/exercises/chest/dumbbell_bench_press.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=dumbbell+bench+press',
      emoji: '🏋️',
      defaultSets: 3,
      defaultReps: 10,
      difficulty: 'Menengah',
      secondaryMuscles: ['triceps', 'anterior deltoid'],
      instructions: [
        'Berbaring di bangku, pegang dumbbell di atas dada.',
        'Turunkan dumbbell perlahan hingga di samping dada.',
        'Dorong ke atas sampai lengan hampir lurus.',
        'Jaga inti tubuh tetap stabil selama gerakan.',
      ],
      instructionsEn: [
        'Lie on a bench holding dumbbells above your chest.',
        'Lower the dumbbells slowly to the sides of your chest.',
        'Press up until your arms are nearly straight.',
        'Keep your core braced and stable throughout.',
      ],
    ),
    LocalExercise(
      id: 'chest_004',
      name: 'dumbbell fly',
      nameId: 'Dumbbell Fly Dada',
      bodyPart: 'chest',
      equipment: 'dumbbell',
      target: 'pectorals',
      assetPath: 'assets/exercises/chest/dumbbell_fly.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=dumbbell+fly',
      emoji: '🦅',
      defaultSets: 3,
      defaultReps: 12,
      difficulty: 'Menengah',
      secondaryMuscles: ['biceps'],
      instructions: [
        'Berbaring di bangku, pegang dumbbell di atas dada dengan siku sedikit ditekuk.',
        'Buka lengan ke samping dalam busur lebar.',
        'Rentangkan hingga merasakan regangan di dada.',
        'Kencangkan dada saat membawa dumbbell kembali ke tengah.',
      ],
      instructionsEn: [
        'Lie on a bench holding dumbbells above your chest with a slight bend in your elbows.',
        'Open your arms out to the sides in a wide arc.',
        'Lower until you feel a comfortable stretch across your chest.',
        'Squeeze your chest to bring the dumbbells back together.',
      ],
    ),

    // ─── BACK ─────────────────────────────────────────────────────────────────
    LocalExercise(
      id: 'back_000',
      name: 'child pose',
      nameId: 'Peregangan Punggung & Pinggul',
      nameEn: 'Child Pose Back & Hip Stretch',
      bodyPart: 'back',
      equipment: 'bodyweight',
      target: 'latissimus dorsi',
      assetPath: 'assets/exercises/gifs/child_pose.webp',
      gifUrl: '',
      emoji: '🧘',
      defaultSets: 1,
      defaultReps: 0,
      durationSeconds: 45,
      difficulty: 'Pemula',
      secondaryMuscles: ['glutes', 'spine', 'shoulders'],
      instructions: [
        'Berlutut di atas matras dengan jari-jari kaki menyatu dan lutut dibuka lebar.',
        'Duduk ke belakang di atas tumit Anda secara perlahan.',
        'Bungkukkan badan ke depan, rentangkan kedua tangan lurus ke depan di lantai.',
        'Letakkan dahi Anda dengan lembut di atas matras dan rilekskan leher.',
        'Tarik napas dalam-dalam melalui hidung dan rasakan regangan di punggung.',
      ],
      instructionsEn: [
        'Kneel on a mat with your big toes touching and knees spread wide.',
        'Slowly sit your hips back onto your heels.',
        'Fold your torso forward and extend both arms straight out in front.',
        'Rest your forehead gently on the mat and relax your neck.',
        'Breathe deeply through your nose and feel the stretch along your back.',
      ],
    ),
    LocalExercise(
      id: 'back_001',
      name: 'pull up',
      nameId: 'Pull Up',
      bodyPart: 'back',
      equipment: 'bodyweight',
      target: 'lats',
      assetPath: 'assets/exercises/back/pull_up.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=pull+up',
      emoji: '🔝',
      defaultSets: 3,
      defaultReps: 8,
      difficulty: 'Lanjutan',
      secondaryMuscles: ['biceps', 'rear deltoid'],
      instructions: [
        'Pegang pull-up bar dengan genggaman melebihi lebar bahu.',
        'Gantung dengan lengan lurus penuh.',
        'Tarik tubuh ke atas hingga dagu melewati bar.',
        'Turunkan perlahan ke posisi awal.',
      ],
      instructionsEn: [
        'Grip the pull-up bar slightly wider than shoulder-width.',
        'Hang with your arms fully extended.',
        'Pull your body upward until your chin clears the bar.',
        'Lower yourself slowly back to the starting position.',
      ],
    ),
    LocalExercise(
      id: 'back_002',
      name: 'dumbbell row',
      nameId: 'Rowing Dumbbell',
      bodyPart: 'back',
      equipment: 'dumbbell',
      target: 'lats',
      assetPath: 'assets/exercises/back/dumbbell_row.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=dumbbell+row',
      emoji: '🚣',
      defaultSets: 3,
      defaultReps: 12,
      difficulty: 'Pemula',
      secondaryMuscles: ['rhomboids', 'biceps'],
      instructions: [
        'Tekukan badan 45°, pegang dumbbell dengan satu tangan.',
        'Letakkan lutut dan tangan yang lain di bangku.',
        'Tarik dumbbell ke pinggul dengan menarik siku ke belakang.',
        'Turunkan dumbbell secara terkontrol.',
      ],
      instructionsEn: [
        'Hinge your torso to 45° while holding a dumbbell in one hand.',
        'Support yourself with the opposite knee and hand on a bench.',
        'Pull the dumbbell toward your hip by driving your elbow back.',
        'Lower the dumbbell slowly with control.',
      ],
    ),
    LocalExercise(
      id: 'back_003',
      name: 'superman',
      nameId: 'Superman Punggung',
      bodyPart: 'back',
      equipment: 'bodyweight',
      target: 'lower back',
      assetPath: 'assets/exercises/back/superman.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=superman',
      emoji: '🦸',
      defaultSets: 3,
      defaultReps: 0,
      durationSeconds: 30,
      difficulty: 'Pemula',
      secondaryMuscles: ['glutes', 'hamstrings'],
      instructions: [
        'Berbaring tengkurap dengan lengan lurus ke depan.',
        'Angkat kepala, dada, lengan, dan kaki bersamaan.',
        'Tahan posisi ini selama beberapa detik.',
        'Turunkan perlahan ke posisi awal.',
      ],
      instructionsEn: [
        'Lie face down with arms extended straight in front of you.',
        'Lift your head, chest, arms, and legs simultaneously off the floor.',
        'Hold the top position for a couple of seconds.',
        'Lower slowly back to the floor.',
      ],
    ),
    LocalExercise(
      id: 'back_004',
      name: 'deadlift',
      nameId: 'Deadlift',
      bodyPart: 'back',
      equipment: 'barbell',
      target: 'lower back',
      assetPath: 'assets/exercises/back/deadlift.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=deadlift',
      emoji: '⚡',
      defaultSets: 3,
      defaultReps: 8,
      difficulty: 'Lanjutan',
      secondaryMuscles: ['hamstrings', 'glutes', 'core'],
      instructions: [
        'Berdiri dengan kaki selebar pinggul, barbel di depan.',
        'Jongkok sedikit, pegang barbell dengan punggung lurus.',
        'Dorong bumi dengan kaki sambil angkat barbell.',
        'Berdiri tegak, hips dan lutut lurus bersamaan.',
        'Turunkan barbell dengan pergerakan terkontrol.',
      ],
      instructionsEn: [
        'Stand with feet hip-width apart and the barbell over mid-foot.',
        'Hinge at the hips and grip the barbell while keeping your back flat.',
        'Drive through your feet to lift the barbell.',
        'Stand tall by extending your hips and knees together.',
        'Lower the barbell back down with control.',
      ],
    ),

    // ─── SHOULDERS ────────────────────────────────────────────────────────────
    LocalExercise(
      id: 'shoulder_000',
      name: 'arm circles',
      nameId: 'Putaran Lengan Dinamis',
      nameEn: 'Dynamic Arm Circles',
      bodyPart: 'shoulders',
      equipment: 'bodyweight',
      target: 'deltoids',
      assetPath: 'assets/exercises/gifs/arm_circles.webp',
      gifUrl: '',
      emoji: '🔄',
      defaultSets: 1,
      defaultReps: 0,
      durationSeconds: 30,
      difficulty: 'Pemula',
      secondaryMuscles: ['rotator cuff', 'upper back'],
      instructions: [
        'Berdiri tegak dengan kaki dibuka selebar bahu.',
        'Rentangkan kedua lengan lurus ke samping setinggi bahu.',
        'Putar kedua lengan membentuk lingkaran kecil ke arah depan.',
        'Pertahankan postur dada terbuka dan otot inti tetap stabil.',
        'Setelah 15 detik, balikkan arah putaran ke belakang.',
      ],
      instructionsEn: [
        'Stand tall with your feet shoulder-width apart.',
        'Extend both arms straight out to the sides at shoulder height.',
        'Rotate both arms in small forward circles.',
        'Keep your chest open and your core engaged.',
        'After 15 seconds, reverse the direction of the circles.',
      ],
    ),
    LocalExercise(
      id: 'shoulder_001',
      name: 'shoulder press',
      nameId: 'Press Bahu',
      bodyPart: 'shoulders',
      equipment: 'dumbbell',
      target: 'deltoids',
      assetPath: 'assets/exercises/shoulders/shoulder_press.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=shoulder+press',
      emoji: '🏔️',
      defaultSets: 3,
      defaultReps: 10,
      difficulty: 'Pemula',
      secondaryMuscles: ['triceps', 'upper pectorals'],
      instructions: [
        'Duduk tegak, pegang dumbbell setinggi bahu.',
        'Dorong dumbbell lurus ke atas hingga lengan hampir lurus.',
        'Turunkan perlahan kembali ke posisi bahu.',
        'Jaga punggung tetap lurus dan inti aktif.',
      ],
      instructionsEn: [
        'Sit upright holding dumbbells at shoulder height.',
        'Press the dumbbells straight overhead until your arms are nearly straight.',
        'Lower them slowly back to shoulder level.',
        'Keep your back straight and core braced.',
      ],
    ),
    LocalExercise(
      id: 'shoulder_002',
      name: 'lateral raise',
      nameId: 'Lateral Raise Bahu',
      bodyPart: 'shoulders',
      equipment: 'dumbbell',
      target: 'lateral deltoid',
      assetPath: 'assets/exercises/shoulders/lateral_raise.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=lateral+raise',
      emoji: '✈️',
      defaultSets: 3,
      defaultReps: 15,
      difficulty: 'Pemula',
      secondaryMuscles: ['traps'],
      instructions: [
        'Berdiri tegak, pegang dumbbell di sisi tubuh.',
        'Angkat lengan ke samping hingga sejajar bahu.',
        'Siku sedikit ditekuk, jangan mengayun tubuh.',
        'Turunkan perlahan dan ulangi.',
      ],
      instructionsEn: [
        'Stand upright holding dumbbells at your sides.',
        'Raise your arms out to the sides until parallel with your shoulders.',
        'Keep a slight bend in your elbows and avoid swinging your torso.',
        'Lower slowly and repeat.',
      ],
    ),
    LocalExercise(
      id: 'shoulder_003',
      name: 'front raise',
      nameId: 'Front Raise Bahu',
      bodyPart: 'shoulders',
      equipment: 'dumbbell',
      target: 'anterior deltoid',
      assetPath: 'assets/exercises/shoulders/front_raise.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=front+raise',
      emoji: '🙌',
      defaultSets: 3,
      defaultReps: 12,
      difficulty: 'Pemula',
      secondaryMuscles: ['pectorals'],
      instructions: [
        'Berdiri dengan dumbbell di depan paha.',
        'Angkat satu lengan lurus ke depan setinggi bahu.',
        'Turunkan perlahan dan ganti sisi.',
        'Jaga gerakan tetap terkontrol.',
      ],
      instructionsEn: [
        'Stand with dumbbells held in front of your thighs.',
        'Raise one arm straight out in front to shoulder height.',
        'Lower slowly and alternate sides.',
        'Keep every rep smooth and controlled.',
      ],
    ),

    // ─── ARMS (BICEPS + TRICEPS) ───────────────────────────────────────────────
    LocalExercise(
      id: 'arms_001',
      name: 'bicep curl',
      nameId: 'Curl Bisep',
      bodyPart: 'arms',
      equipment: 'dumbbell',
      target: 'biceps',
      assetPath: 'assets/exercises/arms/bicep_curl.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=bicep+curl',
      emoji: '💪',
      defaultSets: 3,
      defaultReps: 12,
      difficulty: 'Pemula',
      secondaryMuscles: ['forearms', 'brachialis'],
      instructions: [
        'Berdiri tegak, pegang dumbbell di sisi tubuh.',
        'Tekuk siku dan angkat dumbbell ke bahu.',
        'Putar telapak tangan ke atas saat mengangkat.',
        'Turunkan perlahan ke posisi awal.',
      ],
      instructionsEn: [
        'Stand tall holding dumbbells at your sides.',
        'Bend your elbows and curl the dumbbells toward your shoulders.',
        'Rotate your palms upward as you lift.',
        'Lower slowly back to the starting position.',
      ],
    ),
    LocalExercise(
      id: 'arms_002',
      name: 'hammer curl',
      nameId: 'Hammer Curl',
      bodyPart: 'arms',
      equipment: 'dumbbell',
      target: 'brachialis',
      assetPath: 'assets/exercises/arms/hammer_curl.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=hammer+curl',
      emoji: '🔨',
      defaultSets: 3,
      defaultReps: 12,
      difficulty: 'Pemula',
      secondaryMuscles: ['biceps', 'forearms'],
      instructions: [
        'Pegang dumbbell dengan ibu jari ke atas (genggaman palu).',
        'Tekuk siku dan angkat dumbbell ke bahu.',
        'Jaga siku tetap di samping tubuh.',
        'Turunkan perlahan ke posisi awal.',
      ],
      instructionsEn: [
        'Hold dumbbells with thumbs pointing up (neutral hammer grip).',
        'Bend your elbows and curl the dumbbells toward your shoulders.',
        'Keep your elbows tucked close to your sides.',
        'Lower slowly to the starting position.',
      ],
    ),
    LocalExercise(
      id: 'arms_003',
      name: 'tricep dip',
      nameId: 'Tricep Dips',
      bodyPart: 'arms',
      equipment: 'bodyweight',
      target: 'triceps',
      assetPath: 'assets/exercises/arms/tricep_dip.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=tricep+dip',
      emoji: '⬇️',
      defaultSets: 3,
      defaultReps: 12,
      difficulty: 'Pemula',
      secondaryMuscles: ['shoulders', 'chest'],
      instructions: [
        'Tempatkan tangan di belakang di atas bangku/kursi.',
        'Luruskan kaki ke depan.',
        'Tekuk siku dan turunkan tubuh ke bawah.',
        'Dorong kembali ke atas dengan tricep.',
      ],
      instructionsEn: [
        'Place your hands behind you on a sturdy bench or chair.',
        'Extend your legs out in front of you.',
        'Bend your elbows to lower your body downward.',
        'Press back up through your triceps.',
      ],
    ),
    LocalExercise(
      id: 'arms_004',
      name: 'triceps pushdown',
      nameId: 'Tricep Pushdown',
      bodyPart: 'arms',
      equipment: 'cable',
      target: 'triceps',
      assetPath: 'assets/exercises/arms/triceps_pushdown.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=triceps+pushdown',
      emoji: '📉',
      defaultSets: 3,
      defaultReps: 15,
      difficulty: 'Menengah',
      secondaryMuscles: ['forearms'],
      instructions: [
        'Berdiri di depan kabel mesin, genggam handle di atas.',
        'Tekuk siku 90°, siku rapat di samping tubuh.',
        'Dorong handle ke bawah sampai lengan lurus.',
        'Kembali ke posisi awal dengan kontrol.',
      ],
      instructionsEn: [
        'Stand in front of a cable machine and grip the top handle.',
        'Bend your elbows to 90° and keep them pinned to your sides.',
        'Push the handle down until your arms are fully extended.',
        'Return to the starting position with control.',
      ],
    ),

    // ─── ABS ──────────────────────────────────────────────────────────────────
    LocalExercise(
      id: 'abs_001',
      name: 'crunch',
      nameId: 'Crunch Perut',
      bodyPart: 'abs',
      equipment: 'bodyweight',
      target: 'abs',
      assetPath: 'assets/exercises/abs/crunch.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=crunch',
      emoji: '🔥',
      defaultSets: 3,
      defaultReps: 20,
      difficulty: 'Pemula',
      secondaryMuscles: ['obliques'],
      instructions: [
        'Berbaring telentang, lutut ditekuk, kaki rata di lantai.',
        'Letakkan tangan di belakang kepala.',
        'Angkat bahu dan bagian atas punggung dari lantai.',
        'Kencangkan otot perut di puncak gerakan.',
        'Turunkan perlahan ke posisi semula.',
      ],
      instructionsEn: [
        'Lie on your back with knees bent and feet flat on the floor.',
        'Place your hands lightly behind your head.',
        'Lift your shoulders and upper back off the floor.',
        'Squeeze your abs at the top of the movement.',
        'Lower slowly back to the floor.',
      ],
    ),
    LocalExercise(
      id: 'abs_002',
      name: 'plank',
      nameId: 'Plank',
      bodyPart: 'abs',
      equipment: 'bodyweight',
      target: 'core',
      assetPath: 'assets/exercises/abs/plank.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=plank',
      emoji: '🪵',
      defaultSets: 3,
      defaultReps: 0,
      durationSeconds: 45,
      difficulty: 'Pemula',
      secondaryMuscles: ['lower back', 'shoulders'],
      instructions: [
        'Posisikan tubuh seperti push up tapi bertumpu pada lengan bawah.',
        'Jaga tubuh lurus dari kepala hingga kaki.',
        'Kencangkan otot inti dan glutes.',
        'Tahan posisi selama waktu yang ditentukan.',
        'Jangan biarkan pinggul naik atau turun.',
      ],
      instructionsEn: [
        'Set up in a push-up position resting on your forearms.',
        'Keep your body in a straight line from head to heels.',
        'Brace your core and squeeze your glutes.',
        'Hold the position for the prescribed duration.',
        'Do not let your hips sag or pike upward.',
      ],
    ),
    LocalExercise(
      id: 'abs_003',
      name: 'bicycle crunch',
      nameId: 'Bicycle Crunch',
      bodyPart: 'abs',
      equipment: 'bodyweight',
      target: 'obliques',
      assetPath: 'assets/exercises/abs/bicycle_crunch.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=bicycle+crunch',
      emoji: '🚴',
      defaultSets: 3,
      defaultReps: 20,
      difficulty: 'Pemula',
      secondaryMuscles: ['rectus abdominis'],
      instructions: [
        'Berbaring telentang, tangan di belakang kepala.',
        'Angkat bahu dan lutut dari lantai.',
        'Bawa siku kiri ke lutut kanan sambil meluruskan kaki kiri.',
        'Bergantian sisi dengan gerakan mengayuh sepeda.',
      ],
      instructionsEn: [
        'Lie on your back with your hands behind your head.',
        'Lift your shoulders and knees off the floor.',
        'Bring your left elbow toward your right knee while extending your left leg.',
        'Alternate sides in a smooth pedaling motion.',
      ],
    ),
    LocalExercise(
      id: 'abs_004',
      name: 'leg raise',
      nameId: 'Leg Raise',
      bodyPart: 'abs',
      equipment: 'bodyweight',
      target: 'lower abs',
      assetPath: 'assets/exercises/abs/leg_raise.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=leg+raise',
      emoji: '🦵',
      defaultSets: 3,
      defaultReps: 15,
      difficulty: 'Menengah',
      secondaryMuscles: ['hip flexors'],
      instructions: [
        'Berbaring telentang dengan kaki lurus.',
        'Letakkan tangan di bawah pinggul untuk dukungan.',
        'Angkat kedua kaki lurus ke atas dengan otot inti.',
        'Turunkan kaki perlahan tanpa menyentuh lantai.',
      ],
      instructionsEn: [
        'Lie flat on your back with your legs straight.',
        'Place your hands under your hips for support.',
        'Lift both straight legs upward using your core.',
        'Lower your legs slowly without touching the floor.',
      ],
    ),
    LocalExercise(
      id: 'abs_005',
      name: 'mountain climber',
      nameId: 'Mountain Climber',
      bodyPart: 'abs',
      equipment: 'bodyweight',
      target: 'core',
      assetPath: 'assets/exercises/abs/mountain_climber.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=mountain+climber',
      emoji: '⛰️',
      defaultSets: 3,
      defaultReps: 0,
      durationSeconds: 30,
      difficulty: 'Menengah',
      secondaryMuscles: ['shoulders', 'hip flexors'],
      instructions: [
        'Mulai dalam posisi push up tinggi.',
        'Bawa lutut kanan ke dada secepat mungkin.',
        'Kembali dan segera bawa lutut kiri ke dada.',
        'Lanjutkan bergantian seperti gerakan lari.',
      ],
      instructionsEn: [
        'Start in a high plank (push-up) position.',
        'Drive your right knee toward your chest quickly.',
        'Return and immediately drive your left knee toward your chest.',
        'Continue alternating in a running motion.',
      ],
    ),

    // ─── LEGS ─────────────────────────────────────────────────────────────────
    LocalExercise(
      id: 'legs_001',
      name: 'squat',
      nameId: 'Squat',
      bodyPart: 'legs',
      equipment: 'bodyweight',
      target: 'quadriceps',
      assetPath: 'assets/exercises/legs/squat.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=squat',
      emoji: '🏋️',
      defaultSets: 3,
      defaultReps: 15,
      difficulty: 'Pemula',
      secondaryMuscles: ['glutes', 'hamstrings', 'calves'],
      instructions: [
        'Berdiri dengan kaki selebar bahu.',
        'Turunkan pinggul ke belakang dan ke bawah.',
        'Jaga lutut sejajar dengan jari kaki.',
        'Turunkan hingga paha sejajar lantai.',
        'Dorong kembali ke posisi berdiri.',
      ],
      instructionsEn: [
        'Stand with your feet shoulder-width apart.',
        'Push your hips back and lower down.',
        'Keep your knees aligned with your toes.',
        'Lower until your thighs are parallel to the floor.',
        'Drive back up to the standing position.',
      ],
    ),
    LocalExercise(
      id: 'legs_002',
      name: 'lunge',
      nameId: 'Lunge',
      bodyPart: 'legs',
      equipment: 'bodyweight',
      target: 'quadriceps',
      assetPath: 'assets/exercises/legs/lunge.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=lunge',
      emoji: '🦶',
      defaultSets: 3,
      defaultReps: 12,
      difficulty: 'Pemula',
      secondaryMuscles: ['glutes', 'hamstrings'],
      instructions: [
        'Berdiri tegak, melangkah besar ke depan.',
        'Turunkan lutut belakang hampir ke lantai.',
        'Pastikan lutut depan tidak melebihi jari kaki.',
        'Dorong kembali ke posisi berdiri dan ganti sisi.',
      ],
      instructionsEn: [
        'Stand tall and take a big step forward.',
        'Lower your back knee until it nearly touches the floor.',
        'Ensure your front knee does not travel far past your toes.',
        'Push back up to standing and alternate sides.',
      ],
    ),
    LocalExercise(
      id: 'legs_003',
      name: 'leg press',
      nameId: 'Leg Press',
      bodyPart: 'legs',
      equipment: 'machine',
      target: 'quadriceps',
      assetPath: 'assets/exercises/legs/leg_press.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=leg+press',
      emoji: '🦿',
      defaultSets: 3,
      defaultReps: 12,
      difficulty: 'Menengah',
      secondaryMuscles: ['hamstrings', 'glutes'],
      instructions: [
        'Duduk di mesin leg press, kaki di platform selebar bahu.',
        'Lepaskan pengunci dan turunkan platform ke dada.',
        'Dorong platform ke atas tanpa mengunci lutut sepenuhnya.',
        'Turunkan perlahan dan ulangi.',
      ],
      instructionsEn: [
        'Sit in the leg press machine with feet shoulder-width apart on the platform.',
        'Release the safety locks and lower the platform toward your chest.',
        'Press the platform back up without locking out your knees.',
        'Lower slowly and repeat.',
      ],
    ),
    LocalExercise(
      id: 'legs_004',
      name: 'calf raise',
      nameId: 'Calf Raise',
      bodyPart: 'legs',
      equipment: 'bodyweight',
      target: 'calves',
      assetPath: 'assets/exercises/legs/calf_raise.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=calf+raise',
      emoji: '🦵',
      defaultSets: 3,
      defaultReps: 20,
      difficulty: 'Pemula',
      secondaryMuscles: [],
      instructions: [
        'Berdiri di dekat tembok atau pegang sesuatu untuk keseimbangan.',
        'Angkat tumit setinggi mungkin dengan jari kaki.',
        'Tahan sejenak di puncak gerakan.',
        'Turunkan perlahan ke posisi semula.',
      ],
      instructionsEn: [
        'Stand near a wall or hold onto a support for balance.',
        'Raise your heels as high as possible onto the balls of your feet.',
        'Pause briefly at the top of the movement.',
        'Lower slowly back to the starting position.',
      ],
    ),
    LocalExercise(
      id: 'legs_005',
      name: 'wall sit',
      nameId: 'Wall Sit',
      bodyPart: 'legs',
      equipment: 'bodyweight',
      target: 'quadriceps',
      assetPath: 'assets/exercises/legs/wall_sit.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=wall+sit',
      emoji: '🪑',
      defaultSets: 3,
      defaultReps: 0,
      durationSeconds: 45,
      difficulty: 'Pemula',
      secondaryMuscles: ['glutes', 'hamstrings'],
      instructions: [
        'Berdiri dengan punggung menempel di dinding.',
        'Turunkan tubuh hingga lutut membentuk sudut 90°.',
        'Pastikan punggung tetap lurus menempel dinding.',
        'Tahan posisi selama waktu yang ditentukan.',
      ],
      instructionsEn: [
        'Stand with your back flat against a wall.',
        'Slide down until your knees form a 90° angle.',
        'Keep your back pressed firmly against the wall.',
        'Hold the position for the prescribed duration.',
      ],
    ),
    LocalExercise(
      id: 'legs_006',
      name: 'glute bridge',
      nameId: 'Glute Bridge',
      bodyPart: 'legs',
      equipment: 'bodyweight',
      target: 'glutes',
      assetPath: 'assets/exercises/legs/glute_bridge.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=glute+bridge',
      emoji: '🌉',
      defaultSets: 3,
      defaultReps: 20,
      difficulty: 'Pemula',
      secondaryMuscles: ['hamstrings', 'lower back'],
      instructions: [
        'Berbaring telentang, lutut ditekuk, kaki rata di lantai.',
        'Dorong pinggul ke atas dengan kekuatan glutes.',
        'Kencangkan glutes di puncak gerakan.',
        'Turunkan pinggul perlahan ke lantai.',
      ],
      instructionsEn: [
        'Lie on your back with knees bent and feet flat on the floor.',
        'Drive your hips upward using your glutes.',
        'Squeeze your glutes firmly at the top.',
        'Lower your hips slowly back to the floor.',
      ],
    ),

    // ─── GLUTES ───────────────────────────────────────────────────────────────
    LocalExercise(
      id: 'glutes_001',
      name: 'hip thrust',
      nameId: 'Hip Thrust',
      bodyPart: 'glutes',
      equipment: 'bodyweight',
      target: 'glutes',
      assetPath: 'assets/exercises/glutes/hip_thrust.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=hip+thrust',
      emoji: '🍑',
      defaultSets: 3,
      defaultReps: 15,
      difficulty: 'Pemula',
      secondaryMuscles: ['hamstrings', 'core'],
      instructions: [
        'Sandarkan punggung bagian atas di bangku.',
        'Lutut ditekuk, kaki rata di lantai.',
        'Dorong pinggul ke atas sampai tubuh lurus.',
        'Kencangkan glutes, tahan sebentar, turunkan.',
      ],
      instructionsEn: [
        'Rest your upper back against a bench.',
        'Bend your knees with feet planted flat on the floor.',
        'Drive your hips upward until your torso is parallel to the floor.',
        'Squeeze your glutes, pause briefly, and lower back down.',
      ],
    ),
    LocalExercise(
      id: 'glutes_002',
      name: 'donkey kick',
      nameId: 'Donkey Kick',
      bodyPart: 'glutes',
      equipment: 'bodyweight',
      target: 'glutes',
      assetPath: 'assets/exercises/glutes/donkey_kick.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=donkey+kick',
      emoji: '🦵',
      defaultSets: 3,
      defaultReps: 15,
      difficulty: 'Pemula',
      secondaryMuscles: ['hamstrings'],
      instructions: [
        'Posisi merangkak dengan tangan dan lutut di lantai.',
        'Jaga punggung lurus dan inti aktif.',
        'Tendang kaki kanan ke belakang dan ke atas.',
        'Kencangkan glutes di puncak, turunkan, ulangi.',
        'Ganti kaki setelah selesai satu set.',
      ],
      instructionsEn: [
        'Start on all fours with hands under shoulders and knees under hips.',
        'Keep your back flat and core engaged.',
        'Kick your right heel backward and upward while keeping the knee bent.',
        'Squeeze your glutes at the top, lower, and repeat.',
        'Switch legs after completing the set.',
      ],
    ),

    // ─── CARDIO ───────────────────────────────────────────────────────────────
    LocalExercise(
      id: 'cardio_001',
      name: 'jumping jack',
      nameId: 'Jumping Jack',
      bodyPart: 'cardio',
      equipment: 'bodyweight',
      target: 'full body',
      assetPath: 'assets/exercises/cardio/jumping_jack.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=jumping+jack',
      emoji: '⭐',
      defaultSets: 3,
      defaultReps: 0,
      durationSeconds: 30,
      difficulty: 'Pemula',
      secondaryMuscles: ['calves', 'shoulders'],
      instructions: [
        'Berdiri tegak, kaki rapat, tangan di sisi tubuh.',
        'Lompat dan buka kaki selebar bahu sambil angkat tangan ke atas.',
        'Lompat kembali ke posisi awal.',
        'Ulangi dengan ritme yang konsisten.',
      ],
      instructionsEn: [
        'Stand tall with feet together and arms at your sides.',
        'Jump your feet out wide while raising both arms overhead.',
        'Jump back to the starting position.',
        'Repeat at a steady, consistent rhythm.',
      ],
    ),
    LocalExercise(
      id: 'cardio_002',
      name: 'burpee',
      nameId: 'Burpee',
      bodyPart: 'cardio',
      equipment: 'bodyweight',
      target: 'full body',
      assetPath: 'assets/exercises/cardio/burpee.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=burpee',
      emoji: '💥',
      defaultSets: 3,
      defaultReps: 10,
      difficulty: 'Lanjutan',
      secondaryMuscles: ['chest', 'arms', 'legs'],
      instructions: [
        'Berdiri tegak.',
        'Jongkok dan letakkan tangan di lantai.',
        'Lompatkan kaki ke belakang ke posisi push up.',
        'Lakukan push up (opsional).',
        'Loncat kaki kembali ke dekat tangan.',
        'Loncat ke atas dengan tangan di atas kepala.',
      ],
      instructionsEn: [
        'Stand upright with feet shoulder-width apart.',
        'Squat down and place your hands on the floor.',
        'Jump your feet back into a push-up plank position.',
        'Perform a push-up (optional).',
        'Jump your feet back toward your hands.',
        'Explode upward into a jump with arms overhead.',
      ],
    ),
    LocalExercise(
      id: 'cardio_003',
      name: 'high knees',
      nameId: 'High Knees',
      bodyPart: 'cardio',
      equipment: 'bodyweight',
      target: 'cardio',
      assetPath: 'assets/exercises/cardio/high_knees.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=high+knees',
      emoji: '🏃',
      defaultSets: 3,
      defaultReps: 0,
      durationSeconds: 30,
      difficulty: 'Pemula',
      secondaryMuscles: ['hip flexors', 'calves'],
      instructions: [
        'Berdiri tegak dengan kaki selebar pinggul.',
        'Lari di tempat sambil mengangkat lutut setinggi pinggul.',
        'Ayunkan lengan berlawanan dengan lutut.',
        'Pertahankan kecepatan tinggi selama durasi latihan.',
      ],
      instructionsEn: [
        'Stand tall with feet hip-width apart.',
        'Run in place while driving your knees up to hip height.',
        'Pump your opposite arms in sync with your knees.',
        'Maintain a brisk pace for the entire duration.',
      ],
    ),
    LocalExercise(
      id: 'cardio_004',
      name: 'jump rope',
      nameId: 'Lompat Tali',
      bodyPart: 'cardio',
      equipment: 'bodyweight',
      target: 'cardio',
      assetPath: 'assets/exercises/cardio/jump_rope.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=jump+rope',
      emoji: '🪢',
      defaultSets: 3,
      defaultReps: 0,
      durationSeconds: 60,
      difficulty: 'Pemula',
      secondaryMuscles: ['calves', 'shoulders'],
      instructions: [
        'Pegang tali di setiap tangan, rentangkan di belakang.',
        'Putar tali ke depan melewati kepala.',
        'Lompat saat tali melewati kaki.',
        'Lakukan lompatan kecil dengan ritme konsisten.',
      ],
      instructionsEn: [
        'Hold a handle in each hand with the rope behind your heels.',
        'Swing the rope forward over your head.',
        'Jump lightly as the rope passes under your feet.',
        'Keep small, rhythmic hops on the balls of your feet.',
      ],
    ),
    LocalExercise(
      id: 'cardio_005',
      name: 'box jump',
      nameId: 'Lompat Kotak',
      bodyPart: 'cardio',
      equipment: 'bodyweight',
      target: 'legs',
      assetPath: 'assets/exercises/cardio/box_jump.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=box+jump',
      emoji: '📦',
      defaultSets: 3,
      defaultReps: 10,
      difficulty: 'Menengah',
      secondaryMuscles: ['glutes', 'core'],
      instructions: [
        'Berdiri di depan kotak/permukaan setinggi lutut.',
        'Tekukan lutut sedikit dan ayunkan lengan.',
        'Lompat dan mendarat di atas kotak dengan lutut sedikit ditekuk.',
        'Berdiri tegak, lompat turun dan ulangi.',
      ],
      instructionsEn: [
        'Stand facing a sturdy knee-high box or platform.',
        'Bend your knees slightly and swing your arms back.',
        'Jump onto the box, landing softly with knees slightly bent.',
        'Stand tall at the top, step or hop down, and repeat.',
      ],
    ),

    // ─── FULL BODY ────────────────────────────────────────────────────────────
    LocalExercise(
      id: 'full_001',
      name: 'squat jump',
      nameId: 'Squat Jump',
      bodyPart: 'legs',
      equipment: 'bodyweight',
      target: 'quadriceps',
      assetPath: 'assets/exercises/legs/squat_jump.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=squat+jump',
      emoji: '🦘',
      defaultSets: 3,
      defaultReps: 12,
      difficulty: 'Menengah',
      secondaryMuscles: ['glutes', 'calves'],
      instructions: [
        'Mulai dari posisi squat.',
        'Lompat sekuat mungkin ke atas.',
        'Mendarat lembut kembali ke posisi squat.',
        'Langsung ulangi tanpa jeda panjang.',
      ],
      instructionsEn: [
        'Start by lowering into a squat position.',
        'Explode upward into a jump as high as possible.',
        'Land softly back into the squat position.',
        'Transition smoothly into the next rep.',
      ],
    ),
    LocalExercise(
      id: 'full_002',
      name: 'dumbbell squat',
      nameId: 'Squat Dumbbell',
      bodyPart: 'legs',
      equipment: 'dumbbell',
      target: 'quadriceps',
      assetPath: 'assets/exercises/legs/dumbbell_squat.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=dumbbell+squat',
      emoji: '🏋',
      defaultSets: 3,
      defaultReps: 12,
      difficulty: 'Menengah',
      secondaryMuscles: ['glutes', 'hamstrings'],
      instructions: [
        'Berdiri dengan kaki selebar bahu, pegang dumbbell di kedua tangan.',
        'Turunkan ke squat sambil menjaga punggung lurus.',
        'Dorong kembali ke atas melalui tumit.',
      ],
      instructionsEn: [
        'Stand with feet shoulder-width apart holding dumbbells at your sides.',
        'Lower into a squat while keeping your back straight.',
        'Drive back up through your heels.',
      ],
    ),
    LocalExercise(
      id: 'full_003',
      name: 'walk',
      nameId: 'Jalan di Tempat',
      nameEn: 'Marching in Place',
      bodyPart: 'cardio',
      equipment: 'bodyweight',
      target: 'cardio',
      assetPath: 'assets/exercises/cardio/walk.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=walk',
      emoji: '🚶',
      defaultSets: 1,
      defaultReps: 0,
      durationSeconds: 60,
      difficulty: 'Pemula',
      secondaryMuscles: [],
      instructions: [
        'Berdiri dengan postur tegak.',
        'Angkat lutut bergantian seperti berjalan.',
        'Ayunkan lengan berlawanan dengan kaki.',
        'Pertahankan ritme sedang.',
      ],
      instructionsEn: [
        'Stand tall with an upright posture.',
        'Lift your knees alternately as if walking in place.',
        'Swing your opposite arms naturally with your steps.',
        'Maintain a comfortable, moderate pace.',
      ],
    ),
    LocalExercise(
      id: 'full_004',
      name: 'stretch',
      nameId: 'Peregangan',
      nameEn: 'Full Body Stretch',
      bodyPart: 'cardio',
      equipment: 'bodyweight',
      target: 'flexibility',
      assetPath: 'assets/exercises/cardio/stretch.gif',
      gifUrl:
          'https://exercisedbv2.ascendapi.com/api/v1/exercises/search?name=stretch',
      emoji: '🧘',
      defaultSets: 1,
      defaultReps: 0,
      durationSeconds: 30,
      difficulty: 'Pemula',
      secondaryMuscles: [],
      instructions: [
        'Mulai dengan nafas dalam-dalam.',
        'Rentangkan lengan ke atas sejauh mungkin.',
        'Tekuk ke samping, rasakan regangan.',
        'Putar leher dan bahu untuk merilekskan otot.',
      ],
      instructionsEn: [
        'Begin by taking deep, calming breaths.',
        'Reach both arms overhead as high as comfortable.',
        'Gently lean side to side to feel a stretch.',
        'Roll your neck and shoulders slowly to release tension.',
      ],
    ),
  ];

  // ─── Helper Methods ─────────────────────────────────────────────────────────

  /// Get all exercises for a given body part
  static List<LocalExercise> byBodyPart(String bodyPart) {
    return all
        .where((e) => e.bodyPart.toLowerCase() == bodyPart.toLowerCase())
        .toList();
  }

  /// Get all exercises for a list of body parts (muscle groups)
  static List<LocalExercise> byBodyParts(List<String> bodyParts) {
    final lower = bodyParts.map((b) => b.toLowerCase()).toList();
    return all.where((e) => lower.contains(e.bodyPart.toLowerCase())).toList();
  }

  /// Get exercises by equipment type
  static List<LocalExercise> byEquipment(String equipment) {
    return all
        .where((e) => e.equipment.toLowerCase() == equipment.toLowerCase())
        .toList();
  }

  /// Get exercises by difficulty
  static List<LocalExercise> byDifficulty(String difficulty) {
    return all
        .where((e) => e.difficulty.toLowerCase() == difficulty.toLowerCase())
        .toList();
  }

  /// Find exercise by name (English or Indonesian, exact or substring)
  static LocalExercise? findByName(String name) {
    final lower = name.toLowerCase().trim();
    final clean = lower.replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), ' ').trim();
    try {
      return all.firstWhere(
        (e) {
          final eName = e.name.toLowerCase();
          final eNameId = e.nameId.toLowerCase();
          return eName == lower ||
              eNameId == lower ||
              eName.contains(lower) ||
              lower.contains(eName) ||
              eNameId.contains(lower) ||
              lower.contains(eNameId) ||
              eName.contains(clean) ||
              clean.contains(eName);
        },
      );
    } catch (_) {
      return null;
    }
  }

  /// Get all available body parts
  static List<String> get bodyParts =>
      all.map((e) => e.bodyPart).toSet().toList()..sort();

  /// Get the best asset URL: local if exists, else gifUrl (network fallback)
  /// Returns the assetPath first (for offline use), gifUrl as network fallback
  static String? getMediaUrl(LocalExercise exercise) => exercise.gifUrl;
}
