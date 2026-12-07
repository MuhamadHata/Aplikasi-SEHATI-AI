import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

const Map<String, String> kLocalExerciseVideos = {
  // Push Up & Dada
  'push up': 'assets/exercises/videos/push_up.mp4',
  'push_up': 'assets/exercises/videos/push_up.mp4',
  'pushup': 'assets/exercises/videos/push_up.mp4',
  'push up standar': 'assets/exercises/videos/push_up.mp4',
  'incline push up': 'assets/exercises/videos/push_up.mp4',
  'push up incline': 'assets/exercises/videos/push_up.mp4',
  'push up / incline push up': 'assets/exercises/videos/push_up.mp4',

  // Plank & Otot Inti
  'plank': 'assets/exercises/videos/plank.mp4',
  'isometric plank': 'assets/exercises/videos/plank.mp4',
  'isometric plank inti': 'assets/exercises/videos/plank.mp4',
  'plank penguat inti': 'assets/exercises/videos/plank.mp4',

  // Child Pose & Peregangan Punggung
  'child pose': 'assets/exercises/videos/child_pose.mp4',
  'child_pose': 'assets/exercises/videos/child_pose.mp4',
  'childs pose': 'assets/exercises/videos/child_pose.mp4',
  'peregangan punggung': 'assets/exercises/videos/child_pose.mp4',
  'peregangan punggung & pinggul': 'assets/exercises/videos/child_pose.mp4',
  'stretch': 'assets/exercises/videos/child_pose.mp4',
  'peregangan': 'assets/exercises/videos/child_pose.mp4',

  // Arm Circles & Putaran Lengan
  'arm circles': 'assets/exercises/videos/arm_circles.mp4',
  'arm circle': 'assets/exercises/videos/arm_circles.mp4',
  'putaran lengan': 'assets/exercises/videos/arm_circles.mp4',
  'putaran lengan dinamis': 'assets/exercises/videos/arm_circles.mp4',

  // Squat & Kaki
  'squat': 'assets/exercises/videos/squat.mp4',
  'air squat': 'assets/exercises/videos/squat.mp4',
  'bodyweight squat': 'assets/exercises/videos/squat.mp4',
  'air squat kaki': 'assets/exercises/videos/squat.mp4',
  'goblet squat': 'assets/exercises/videos/squat.mp4',
  'goblet squat paha': 'assets/exercises/videos/squat.mp4',
  'calf raise': 'assets/exercises/videos/squat.mp4',
  'standing calf raise': 'assets/exercises/videos/squat.mp4',
  'romanian deadlift': 'assets/exercises/videos/squat.mp4',
  'dumbbell romanian deadlift': 'assets/exercises/videos/squat.mp4',

  // Jumping Jack & Kardio
  'jumping jack': 'assets/exercises/videos/jumping_jack.mp4',
  'jumping jacks': 'assets/exercises/videos/jumping_jack.mp4',
  'jumping_jack': 'assets/exercises/videos/jumping_jack.mp4',
  'loncat bintang': 'assets/exercises/videos/jumping_jack.mp4',

  // Lunge
  'lunge': 'assets/exercises/videos/lunge.mp4',
  'lunges': 'assets/exercises/videos/lunge.mp4',
  'walking lunge': 'assets/exercises/videos/lunge.mp4',
  'walking lunge kaki': 'assets/exercises/videos/lunge.mp4',

  // Bicep & Lengan
  'bicep curl': 'assets/exercises/videos/bicep_curl.mp4',
  'bicep curls': 'assets/exercises/videos/bicep_curl.mp4',
  'bicep curl dumbbell': 'assets/exercises/videos/bicep_curl.mp4',
  'hammer curl': 'assets/exercises/videos/bicep_curl.mp4',
  'hammer curl lengan': 'assets/exercises/videos/bicep_curl.mp4',

  // Shoulder & Bahu
  'overhead shoulder press': 'assets/exercises/videos/shoulder_press.mp4',
  'shoulder press': 'assets/exercises/videos/shoulder_press.mp4',
  'arnold / shoulder press': 'assets/exercises/videos/shoulder_press.mp4',
  'arnold press': 'assets/exercises/videos/shoulder_press.mp4',
  'military press': 'assets/exercises/videos/shoulder_press.mp4',
  'lateral raise': 'assets/exercises/videos/lateral_raise.mp4',
  'lateral raise samping': 'assets/exercises/videos/lateral_raise.mp4',

  // Perut & Crunch
  'crunch': 'assets/exercises/videos/crunch.mp4',
  'crunches': 'assets/exercises/videos/crunch.mp4',
  'abdominal crunch': 'assets/exercises/videos/crunch.mp4',
  'sit up': 'assets/exercises/videos/crunch.mp4',

  // Glute Bridge & Pinggul
  'glute bridge': 'assets/exercises/videos/glute_bridge.mp4',
  'glute bridge pinggul': 'assets/exercises/videos/glute_bridge.mp4',
  'bridge': 'assets/exercises/videos/glute_bridge.mp4',

  // Bench Press
  'bench press': 'assets/exercises/videos/bench_press.mp4',
  'dumbbell bench press': 'assets/exercises/videos/bench_press.mp4',
  'incline dumbbell press': 'assets/exercises/videos/bench_press.mp4',
  'dumbbell fly': 'assets/exercises/videos/bench_press.mp4',
  'dumbbell chest fly': 'assets/exercises/videos/bench_press.mp4',

  // Back & Row
  'dumbbell row': 'assets/exercises/videos/dumbbell_row.mp4',
  'one-arm dumbbell row': 'assets/exercises/videos/dumbbell_row.mp4',
  'dumbbell bent-over row': 'assets/exercises/videos/dumbbell_row.mp4',
  'bent over row': 'assets/exercises/videos/dumbbell_row.mp4',
  'face pull': 'assets/exercises/videos/dumbbell_row.mp4',
  'face pull bahu belakang': 'assets/exercises/videos/dumbbell_row.mp4',
  'pull up': 'assets/exercises/videos/dumbbell_row.mp4',
  'pull up / chin up': 'assets/exercises/videos/dumbbell_row.mp4',

  // Kardio Inti
  'mountain climber': 'assets/exercises/videos/mountain_climber.mp4',
  'mountain climber kardio': 'assets/exercises/videos/mountain_climber.mp4',
  'mountain climbers': 'assets/exercises/videos/mountain_climber.mp4',

  // Tricep Dips
  'tricep dips': 'assets/exercises/videos/tricep_dips.mp4',
  'triceps dips': 'assets/exercises/videos/tricep_dips.mp4',
  'dips': 'assets/exercises/videos/tricep_dips.mp4',

  // Kardio, Lari, Jalan, Pemanasan
  'cardio': 'assets/exercises/videos/run.mp4',
  'lari': 'assets/exercises/videos/run.mp4',
  'jalan': 'assets/exercises/videos/walk.mp4',
  'jogging': 'assets/exercises/videos/run.mp4',
  'warmup': 'assets/exercises/videos/arm_circles.mp4',
  'pemanasan': 'assets/exercises/videos/arm_circles.mp4',
  'default': 'assets/exercises/videos/jumping_jack.mp4',
};

String? getLocalVideoPath(String exerciseName, [String? secondaryName]) {
  final keysToTry = <String>[
    exerciseName.toLowerCase().trim(),
    if (secondaryName != null && secondaryName.isNotEmpty)
      secondaryName.toLowerCase().trim(),
  ];

  for (final rawKey in keysToTry) {
    if (rawKey.isEmpty) continue;
    // 1. Direct match
    if (kLocalExerciseVideos.containsKey(rawKey)) {
      return kLocalExerciseVideos[rawKey];
    }
    // 2. Cleaned without punctuation
    final cleanKey = rawKey.replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), ' ').trim();
    if (kLocalExerciseVideos.containsKey(cleanKey)) {
      return kLocalExerciseVideos[cleanKey];
    }
    // 3. Substring match
    for (final entry in kLocalExerciseVideos.entries) {
      if (rawKey.contains(entry.key) || entry.key.contains(rawKey)) {
        return entry.value;
      }
      if (cleanKey.contains(entry.key)) {
        return entry.value;
      }
    }
  }
  return null;
}

const Map<String, String> kLocalExerciseGifs = {
  // Push Up & Dada
  'push up': 'assets/exercises/gifs/push_up.webp',
  'push_up': 'assets/exercises/gifs/push_up.webp',
  'pushup': 'assets/exercises/gifs/push_up.webp',
  'push up standar': 'assets/exercises/gifs/push_up.webp',
  'incline push up': 'assets/exercises/gifs/push_up.webp',
  'push up incline': 'assets/exercises/gifs/push_up.webp',
  'push up / incline push up': 'assets/exercises/gifs/push_up.webp',

  // Plank & Otot Inti
  'plank': 'assets/exercises/gifs/plank.webp',
  'isometric plank': 'assets/exercises/gifs/plank.webp',
  'isometric plank inti': 'assets/exercises/gifs/plank.webp',
  'plank penguat inti': 'assets/exercises/gifs/plank.webp',

  // Child Pose & Peregangan Punggung
  'child pose': 'assets/exercises/gifs/child_pose.webp',
  'child_pose': 'assets/exercises/gifs/child_pose.webp',
  'childs pose': 'assets/exercises/gifs/child_pose.webp',
  'peregangan punggung': 'assets/exercises/gifs/child_pose.webp',
  'peregangan punggung & pinggul': 'assets/exercises/gifs/child_pose.webp',
  'stretch': 'assets/exercises/gifs/child_pose.webp',
  'peregangan': 'assets/exercises/gifs/child_pose.webp',

  // Arm Circles & Putaran Lengan (using clean 3D white-bg animation)
  'arm circles': 'assets/exercises/gifs/lateral_raise.webp',
  'arm circle': 'assets/exercises/gifs/lateral_raise.webp',
  'putaran lengan': 'assets/exercises/gifs/lateral_raise.webp',
  'putaran lengan dinamis': 'assets/exercises/gifs/lateral_raise.webp',

  // Squat & Kaki
  'squat': 'assets/exercises/gifs/squat.webp',
  'air squat': 'assets/exercises/gifs/squat.webp',
  'bodyweight squat': 'assets/exercises/gifs/squat.webp',
  'air squat kaki': 'assets/exercises/gifs/squat.webp',
  'goblet squat': 'assets/exercises/gifs/squat.webp',
  'goblet squat paha': 'assets/exercises/gifs/squat.webp',
  'calf raise': 'assets/exercises/gifs/squat.webp',
  'standing calf raise': 'assets/exercises/gifs/squat.webp',
  'romanian deadlift': 'assets/exercises/gifs/squat.webp',
  'dumbbell romanian deadlift': 'assets/exercises/gifs/squat.webp',

  // Jumping Jack & Kardio
  'jumping jack': 'assets/exercises/gifs/jumping_jack.webp',
  'jumping jacks': 'assets/exercises/gifs/jumping_jack.webp',
  'jumping_jack': 'assets/exercises/gifs/jumping_jack.webp',
  'jump': 'assets/exercises/gifs/jumping_jack.webp',
  'loncat bintang': 'assets/exercises/gifs/jumping_jack.webp',

  // Lunge
  'lunge': 'assets/exercises/gifs/lunge.webp',
  'lunges': 'assets/exercises/gifs/lunge.webp',
  'walking lunge': 'assets/exercises/gifs/walking_lunge.webp',
  'walking lunge kaki': 'assets/exercises/gifs/walking_lunge.webp',

  // Bicep & Lengan
  'bicep curl': 'assets/exercises/gifs/bicep_curl.webp',
  'bicep curls': 'assets/exercises/gifs/bicep_curl.webp',
  'bicep curl dumbbell': 'assets/exercises/gifs/bicep_curl.webp',
  'hammer curl': 'assets/exercises/gifs/bicep_curl.webp',
  'hammer curl lengan': 'assets/exercises/gifs/bicep_curl.webp',

  // Shoulder & Bahu
  'overhead shoulder press': 'assets/exercises/gifs/shoulder_press.webp',
  'shoulder press': 'assets/exercises/gifs/shoulder_press.webp',
  'arnold / shoulder press': 'assets/exercises/gifs/shoulder_press.webp',
  'arnold press': 'assets/exercises/gifs/shoulder_press.webp',
  'military press': 'assets/exercises/gifs/shoulder_press.webp',
  'lateral raise': 'assets/exercises/gifs/lateral_raise.webp',
  'lateral raise samping': 'assets/exercises/gifs/lateral_raise.webp',

  // Perut & Crunch
  'crunch': 'assets/exercises/gifs/crunch.webp',
  'crunches': 'assets/exercises/gifs/crunch.webp',
  'abdominal crunch': 'assets/exercises/gifs/crunch.webp',
  'sit up': 'assets/exercises/gifs/crunch.webp',
  'bicycle crunch': 'assets/exercises/gifs/bicycle_crunch.webp',

  // Glute Bridge & Pinggul
  'glute bridge': 'assets/exercises/gifs/glute_bridge.webp',
  'glute bridge pinggul': 'assets/exercises/gifs/glute_bridge.webp',
  'bridge': 'assets/exercises/gifs/glute_bridge.webp',

  // Bench Press
  'bench press': 'assets/exercises/gifs/bench_press.webp',
  'dumbbell bench press': 'assets/exercises/gifs/bench_press.webp',
  'incline dumbbell press': 'assets/exercises/gifs/bench_press.webp',
  'dumbbell fly': 'assets/exercises/gifs/bench_press.webp',
  'dumbbell chest fly': 'assets/exercises/gifs/bench_press.webp',

  // Back & Row
  'dumbbell row': 'assets/exercises/gifs/dumbbell_row.webp',
  'one-arm dumbbell row': 'assets/exercises/gifs/dumbbell_row.webp',
  'dumbbell bent-over row': 'assets/exercises/gifs/dumbbell_row.webp',
  'bent over row': 'assets/exercises/gifs/dumbbell_row.webp',
  'face pull': 'assets/exercises/gifs/dumbbell_row.webp',
  'face pull bahu belakang': 'assets/exercises/gifs/dumbbell_row.webp',
  'pull up': 'assets/exercises/gifs/pullup.webp',
  'pull up / chin up': 'assets/exercises/gifs/pullup.webp',

  // Kardio Inti
  'mountain climber': 'assets/exercises/gifs/mountain_climber.webp',
  'mountain climber kardio': 'assets/exercises/gifs/mountain_climber.webp',
  'mountain climbers': 'assets/exercises/gifs/mountain_climber.webp',
  'burpee': 'assets/exercises/gifs/burpee.webp',
  'high knee': 'assets/exercises/gifs/high_knee.webp',
  'high knees': 'assets/exercises/gifs/high_knee.webp',
  'deadlift': 'assets/exercises/gifs/deadlift.webp',

  // Tricep Dips
  'tricep dips': 'assets/exercises/gifs/dips.webp',
  'triceps dips': 'assets/exercises/gifs/dips.webp',
  'dips': 'assets/exercises/gifs/dips.webp',

  // Lari & Jalan
  'cardio': 'assets/exercises/gifs/run.webp',
  'lari': 'assets/exercises/gifs/run.webp',
  'jalan': 'assets/exercises/gifs/walk.webp',
  'jogging': 'assets/exercises/gifs/run.webp',
  'warmup': 'assets/exercises/gifs/arm_circles.webp',
  'pemanasan': 'assets/exercises/gifs/arm_circles.webp',

  'default': 'assets/exercises/gifs/jumping_jack.webp',
};

/// Returns the local GIF asset path for the given exercise, or null.
String? getLocalGifPath(String exerciseName, [String? secondaryName]) {
  final keysToTry = <String>[
    exerciseName.toLowerCase().trim(),
    if (secondaryName != null && secondaryName.isNotEmpty)
      secondaryName.toLowerCase().trim(),
  ];

  for (final rawKey in keysToTry) {
    if (rawKey.isEmpty) continue;
    // 1. Direct local map match
    if (kLocalExerciseGifs.containsKey(rawKey)) {
      return kLocalExerciseGifs[rawKey];
    }
    // 2. Cleaned without punctuation
    final cleanKey = rawKey.replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), ' ').trim();
    if (kLocalExerciseGifs.containsKey(cleanKey)) {
      return kLocalExerciseGifs[cleanKey];
    }
    // 3. Substring match
    for (final entry in kLocalExerciseGifs.entries) {
      if (entry.key == 'default') continue;
      if (rawKey.contains(entry.key) || entry.key.contains(rawKey)) {
        return entry.value;
      }
      if (cleanKey.contains(entry.key)) {
        return entry.value;
      }
    }
  }

  // Fallback to network GIF map
  for (final rawKey in keysToTry) {
    if (rawKey.isEmpty) continue;
    if (kNetworkExerciseGifs.containsKey(rawKey)) {
      return 'networkGif:${kNetworkExerciseGifs[rawKey]}';
    }
    for (final k in kNetworkExerciseGifs.keys) {
      if (rawKey.contains(k) || k.contains(rawKey)) {
        return 'networkGif:${kNetworkExerciseGifs[k]}';
      }
    }
  }

  return kLocalExerciseGifs['default'];
}

/// Map of exercise/category name (lowercase) → local JPG/PNG asset path.
const Map<String, String> kLocalExerciseImages = {
  // Specific exercise covers
  'push up': 'assets/exercises/images/push_up.jpg',
  'push_up': 'assets/exercises/images/push_up.jpg',
  'pushup': 'assets/exercises/images/push_up.jpg',
  'incline push up': 'assets/exercises/images/push_up.jpg',
  'plank': 'assets/exercises/images/plank.jpg',
  'isometric plank': 'assets/exercises/images/plank.jpg',
  'child pose': 'assets/exercises/images/child_pose.jpg',
  'child_pose': 'assets/exercises/images/child_pose.jpg',
  'peregangan punggung': 'assets/exercises/images/child_pose.jpg',
  'peregangan punggung & pinggul': 'assets/exercises/images/child_pose.jpg',
  'stretch': 'assets/exercises/images/child_pose.jpg',
  'peregangan': 'assets/exercises/images/child_pose.jpg',
  'arm circles': 'assets/exercises/images/lateral_raise.jpg',
  'putaran lengan': 'assets/exercises/images/lateral_raise.jpg',
  'putaran lengan dinamis': 'assets/exercises/images/lateral_raise.jpg',
  'squat': 'assets/exercises/images/squat.jpg',
  'air squat': 'assets/exercises/images/squat.jpg',
  'bodyweight squat': 'assets/exercises/images/squat.jpg',
  'goblet squat': 'assets/exercises/images/squat.jpg',
  'jumping jack': 'assets/exercises/images/jumping_jack.jpg',
  'jumping jacks': 'assets/exercises/images/jumping_jack.jpg',
  'jump': 'assets/exercises/images/jumping_jack.jpg',
  'lunge': 'assets/exercises/images/lunge.jpg',
  'lunges': 'assets/exercises/images/lunge.jpg',
  'walking lunge': 'assets/exercises/images/lunge.jpg',
  'bicep curl': 'assets/exercises/images/bicep_curl.jpg',
  'hammer curl': 'assets/exercises/images/bicep_curl.jpg',
  'shoulder press': 'assets/exercises/images/shoulder_press.jpg',
  'overhead shoulder press': 'assets/exercises/images/shoulder_press.jpg',
  'lateral raise': 'assets/exercises/images/lateral_raise.jpg',
  'crunch': 'assets/exercises/images/crunch.jpg',
  'abdominal crunch': 'assets/exercises/images/crunch.jpg',
  'glute bridge': 'assets/exercises/images/glute_bridge.jpg',
  'bench press': 'assets/exercises/images/bench_press.jpg',
  'dumbbell bench press': 'assets/exercises/images/bench_press.jpg',
  'dumbbell row': 'assets/exercises/images/dumbbell_row.jpg',
  'mountain climber': 'assets/exercises/images/mountain_climber.jpg',
  'tricep dips': 'assets/exercises/images/tricep_dips.jpg',
  'dips': 'assets/exercises/images/tricep_dips.jpg',

  // Workout category covers (from AI-generated images)
  'kardio': 'assets/exercises/images/cover_kardio.jpg',
  'cardio': 'assets/exercises/images/cover_kardio.jpg',
  'hiit': 'assets/exercises/images/cover_hiit.jpg',
  'kekuatan': 'assets/exercises/images/cover_kekuatan.jpg',
  'kekuatan otot': 'assets/exercises/images/cover_kekuatan.jpg',
  'strength': 'assets/exercises/images/cover_kekuatan.jpg',
  'yoga': 'assets/exercises/images/cover_yoga.jpg',
  'fleksibilitas': 'assets/exercises/images/cover_yoga.jpg',
  'flexibility': 'assets/exercises/images/cover_yoga.jpg',
  'kalistenik': 'assets/exercises/images/cover_kalistenik.jpg',
  'calisthenics': 'assets/exercises/images/cover_kalistenik.jpg',
  'isometrik': 'assets/exercises/images/cover_isometrik.jpg',
  'isometric': 'assets/exercises/images/cover_isometrik.jpg',
  'pliometrik': 'assets/exercises/images/cover_pliometrik.jpg',
  'plyometric': 'assets/exercises/images/cover_pliometrik.jpg',

  'default': 'assets/exercises/images/default.jpg',
};

/// Returns the local JPG asset path for the given exercise/category, or default.jpg if not available.
String? getLocalImagePath(String exerciseName, [String? secondaryName]) {
  final keysToTry = <String>[
    exerciseName.toLowerCase().trim(),
    if (secondaryName != null && secondaryName.isNotEmpty)
      secondaryName.toLowerCase().trim(),
  ];

  for (final rawKey in keysToTry) {
    if (rawKey.isEmpty) continue;
    if (kLocalExerciseImages.containsKey(rawKey)) {
      return kLocalExerciseImages[rawKey];
    }
    final cleanKey = rawKey.replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), ' ').trim();
    if (kLocalExerciseImages.containsKey(cleanKey)) {
      return kLocalExerciseImages[cleanKey];
    }
    for (final entry in kLocalExerciseImages.entries) {
      if (entry.key == 'default') continue;
      if (rawKey.contains(entry.key) || entry.key.contains(rawKey)) {
        return entry.value;
      }
      if (cleanKey.contains(entry.key)) {
        return entry.value;
      }
    }
  }
  return kLocalExerciseImages['default'];
}

/// Map of exercise name (lowercase) → network GIF URLs from latihanfisik.com.
/// These are used as fallback when no local GIF asset is available.
const Map<String, String> kNetworkExerciseGifs = {
  'arm circles':
      'https://fitnessprogramer.com/wp-content/uploads/2021/04/Arm-Circles.gif',
  'putaran lengan':
      'https://fitnessprogramer.com/wp-content/uploads/2021/04/Arm-Circles.gif',
  'mountain climber':
      'https://latihanfisik.com/wp-content/uploads/2024/09/mountain-climber-animasi.gif',
  'burpee':
      'https://latihanfisik.com/wp-content/uploads/2024/09/burpee-animasi.gif',
  'high knee':
      'https://latihanfisik.com/wp-content/uploads/2024/10/animasi-high-knee.gif',
  'high knees':
      'https://latihanfisik.com/wp-content/uploads/2024/10/animasi-high-knee.gif',
  'bicycle crunch':
      'https://latihanfisik.com/wp-content/uploads/2024/09/bicycle-crunch-animasi.gif',
  'flutter kick':
      'https://latihanfisik.com/wp-content/uploads/2024/09/flutter-kick-animasi.gif',
  'flutter kicks':
      'https://latihanfisik.com/wp-content/uploads/2024/09/flutter-kick-animasi.gif',
  'jumping lunge':
      'https://latihanfisik.com/wp-content/uploads/2024/09/jumping-lunge-animasi.gif',
  'butt kicks':
      'https://latihanfisik.com/wp-content/uploads/2024/12/animasi-butt-kicks.gif',
  'butt kick':
      'https://latihanfisik.com/wp-content/uploads/2024/12/animasi-butt-kicks.gif',
  'lari':
      'https://latihanfisik.com/wp-content/uploads/2024/08/lari-animasi.gif',
  'run': 'https://latihanfisik.com/wp-content/uploads/2024/08/lari-animasi.gif',
  'running':
      'https://latihanfisik.com/wp-content/uploads/2024/08/lari-animasi.gif',
  'jalan kaki':
      'https://latihanfisik.com/wp-content/uploads/2024/08/jalan-kaki-animasi.gif',
  'walk':
      'https://latihanfisik.com/wp-content/uploads/2024/08/jalan-kaki-animasi.gif',
  'walking':
      'https://latihanfisik.com/wp-content/uploads/2024/08/jalan-kaki-animasi.gif',
  'dips':
      'https://latihanfisik.com/wp-content/uploads/2025/02/animasi-dips.gif',
  'tricep dip':
      'https://latihanfisik.com/wp-content/uploads/2025/02/animasi-dips.gif',
  'glute bridge':
      'https://latihanfisik.com/wp-content/uploads/2024/08/glute-bridge-animasi.gif',
  'pull up':
      'https://latihanfisik.com/wp-content/uploads/2024/08/pullup-animasi.gif',
  'pull-up':
      'https://latihanfisik.com/wp-content/uploads/2024/08/pullup-animasi.gif',
  'pullup':
      'https://latihanfisik.com/wp-content/uploads/2024/08/pullup-animasi.gif',
  'squat jump':
      'https://latihanfisik.com/wp-content/uploads/2024/09/squat-jump-animasi.gif',
  'leg raise':
      'https://latihanfisik.com/wp-content/uploads/2024/12/animasi-leg-raise.gif',
  'deadlift':
      'https://latihanfisik.com/wp-content/uploads/2025/02/animasi-deadlift.gif',
  'side bridge':
      'https://latihanfisik.com/wp-content/uploads/2025/08/side-bridge-animasi.gif',
  'plank side':
      'https://latihanfisik.com/wp-content/uploads/2025/08/side-bridge-animasi.gif',
  'bicep curl':
      'https://fitnessprogramer.com/wp-content/uploads/2021/02/Dumbbell-Curl.gif',
  'lateral raise':
      'https://fitnessprogramer.com/wp-content/uploads/2021/02/Dumbbell-Lateral-Raise.gif',
  'shoulder press':
      'https://fitnessprogramer.com/wp-content/uploads/2021/02/Dumbbell-Shoulder-Press.gif',
  'overhead press':
      'https://fitnessprogramer.com/wp-content/uploads/2021/02/Dumbbell-Shoulder-Press.gif',
  'dumbbell bench press':
      'https://fitnessprogramer.com/wp-content/uploads/2021/02/Dumbbell-Press.gif',
  'bench press':
      'https://fitnessprogramer.com/wp-content/uploads/2021/02/Dumbbell-Press.gif',
  'dumbbell fly':
      'https://fitnessprogramer.com/wp-content/uploads/2021/02/Dumbbell-Fly.gif',
  'dumbbell row':
      'https://fitnessprogramer.com/wp-content/uploads/2021/02/Dumbbell-Row.gif',
  'lunge':
      'https://fitnessprogramer.com/wp-content/uploads/2021/02/Dumbbell-Lunge.gif',
  'lunges':
      'https://fitnessprogramer.com/wp-content/uploads/2021/02/Dumbbell-Lunge.gif',
  'child pose':
      'https://fitnessprogramer.com/wp-content/uploads/2021/09/Child-Pose.gif',
  'peregangan child pose':
      'https://fitnessprogramer.com/wp-content/uploads/2021/09/Child-Pose.gif',
};

/// Returns just the network GIF URL for an exercise, or null.
String? getNetworkGifUrl(String exerciseName) {
  final key = exerciseName.toLowerCase().trim();
  if (kNetworkExerciseGifs.containsKey(key)) return kNetworkExerciseGifs[key];
  for (final k in kNetworkExerciseGifs.keys) {
    if (key.contains(k) || k.contains(key)) return kNetworkExerciseGifs[k];
  }
  return null;
}

// ─── LocalVideoPlayer ─────────────────────────────────────────────────────────
/// Plays a local asset MP4, looping, auto-play on init.
class LocalVideoPlayer extends StatefulWidget {
  final String assetPath;
  final double height;
  final bool autoPlay;
  final Widget Function(BuildContext) fallbackBuilder;

  const LocalVideoPlayer({
    super.key,
    required this.assetPath,
    this.height = 170,
    this.autoPlay = true,
    required this.fallbackBuilder,
  });

  @override
  State<LocalVideoPlayer> createState() => _LocalVideoPlayerState();
}

class _LocalVideoPlayerState extends State<LocalVideoPlayer> {
  VideoPlayerController? _ctrl;
  bool _initialized = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      // Copy asset to temp file to fix Android ExoPlayer space-in-filename bug
      final byteData = await rootBundle.load(widget.assetPath);
      final filename = widget.assetPath.split('/').last.replaceAll(' ', '_');
      final dir = await getTemporaryDirectory();
      final tempFile = File('${dir.path}/$filename');

      // Write only if it doesn't exist or length mismatch to save time and refresh updates
      if (!await tempFile.exists() ||
          await tempFile.length() != byteData.lengthInBytes) {
        await tempFile.writeAsBytes(byteData.buffer
            .asUint8List(byteData.offsetInBytes, byteData.lengthInBytes));
      }

      final ctrl = VideoPlayerController.file(tempFile);
      await ctrl.initialize();
      await ctrl.setVolume(0.0);
      if (!mounted) {
        ctrl.dispose();
        return;
      }
      if (widget.autoPlay) {
        await ctrl.setLooping(true);
        await ctrl.play();
      }
      setState(() {
        _ctrl = ctrl;
        _initialized = true;
      });
    } catch (e) {
      debugPrint('[LocalVideoPlayer] init failed: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.fallbackBuilder(context);
    if (!_initialized) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    return Center(
      child: AspectRatio(
        aspectRatio: _ctrl!.value.aspectRatio > 0
            ? _ctrl!.value.aspectRatio
            : (16 / 9),
        child: VideoPlayer(_ctrl!),
      ),
    );
  }
}
