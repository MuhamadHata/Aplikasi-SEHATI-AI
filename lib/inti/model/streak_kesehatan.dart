// ==========================================
// BAGIAN: MODEL & KALKULATOR STREAK KESEHATAN
// Menghitung konsistensi target harian, tingkatan nyala streak
// (7 hari menyala, 30 hari, 60, 90, 180, 365 hari), serta rincian skor.
// ==========================================

import 'dart:math' as math;

import 'catatan_aktivitas.dart';

class WeeklyDayStatus {
  final DateTime date;
  final String shortLabelId;
  final String shortLabelEn;
  final bool isCompleted;
  final bool isToday;
  final bool isFuture;

  const WeeklyDayStatus({
    required this.date,
    required this.shortLabelId,
    required this.shortLabelEn,
    required this.isCompleted,
    required this.isToday,
    required this.isFuture,
  });

  String label(bool isEn) => isEn ? shortLabelEn : shortLabelId;
}

class PillarStreakHighlights {
  final int hydrationStreakDays;
  final int smokeFreeStreakDays;
  final int idealSleepStreakDays;

  const PillarStreakHighlights({
    this.hydrationStreakDays = 0,
    this.smokeFreeStreakDays = 0,
    this.idealSleepStreakDays = 0,
  });

  bool get hasAny =>
      hydrationStreakDays > 0 || idealSleepStreakDays > 0;
}

class DailyTargetPillar {
  final String id;
  final String emoji;
  final String titleId;
  final String titleEn;
  final String currentLabelId;
  final String currentLabelEn;
  final String targetLabelId;
  final String targetLabelEn;
  final bool achievedForStreak;
  final bool achievedFull;
  final double progress;
  final int scorePoints;
  final int maxScorePoints;

  const DailyTargetPillar({
    required this.id,
    required this.emoji,
    required this.titleId,
    required this.titleEn,
    required this.currentLabelId,
    required this.currentLabelEn,
    required this.targetLabelId,
    required this.targetLabelEn,
    required this.achievedForStreak,
    required this.achievedFull,
    required this.progress,
    required this.scorePoints,
    required this.maxScorePoints,
  });

  String title(bool isEn) => isEn ? titleEn : titleId;
  String currentLabel(bool isEn) => isEn ? currentLabelEn : currentLabelId;
  String targetLabel(bool isEn) => isEn ? targetLabelEn : targetLabelId;
}

class StreakMilestoneInfo {
  final int days;
  final String emoji;
  final String titleId;
  final String titleEn;
  final String badgeId;
  final String badgeEn;
  final String subtitleId;
  final String subtitleEn;
  final int primaryHex;
  final int secondaryHex;
  final bool isLit;

  const StreakMilestoneInfo({
    required this.days,
    required this.emoji,
    required this.titleId,
    required this.titleEn,
    required this.badgeId,
    required this.badgeEn,
    required this.subtitleId,
    required this.subtitleEn,
    required this.primaryHex,
    required this.secondaryHex,
    required this.isLit,
  });

  String title(bool isEn) => isEn ? titleEn : titleId;
  String badge(bool isEn) => isEn ? badgeEn : badgeId;
  String subtitle(bool isEn) => isEn ? subtitleEn : subtitleId;
}

class StreakCelebrationEvent {
  final String date;
  final int newStreak;
  final int previousStreak;
  final bool ignitedSevenDayFlame;
  final int? hitMilestoneDays;
  final StreakMilestoneInfo milestone;

  const StreakCelebrationEvent({
    required this.date,
    required this.newStreak,
    required this.previousStreak,
    required this.ignitedSevenDayFlame,
    required this.hitMilestoneDays,
    required this.milestone,
  });
}

class HealthStreakState {
  final int currentStreak;
  final int longestStreak;
  final bool isTodayQualified;
  final int metPillarsCount;
  final int requiredPillarsCount;
  final int healthScore;
  final String healthScoreLabel;
  final List<DailyTargetPillar> pillars;
  final StreakMilestoneInfo currentTier;
  final StreakMilestoneInfo nextMilestone;
  final double progressToNextMilestone;
  final int daysRemainingToNextMilestone;
  final List<StreakMilestoneInfo> allMilestones;
  final Set<String> qualifiedDates;

  const HealthStreakState({
    required this.currentStreak,
    required this.longestStreak,
    required this.isTodayQualified,
    required this.metPillarsCount,
    required this.requiredPillarsCount,
    required this.healthScore,
    required this.healthScoreLabel,
    required this.pillars,
    required this.currentTier,
    required this.nextMilestone,
    required this.progressToNextMilestone,
    required this.daysRemainingToNextMilestone,
    required this.allMilestones,
    required this.qualifiedDates,
  });

  /// Api streak menyala permanen setelah konsisten 7 hari atau lebih.
  bool get isFlameLit => currentStreak >= 7;

  /// Masih tahap pemanasan menuju 7 hari pertama.
  bool get isWarmingUp => currentStreak > 0 && currentStreak < 7;

  String buildShareSummary({
    required String userName,
    required bool isEn,
    required String smokingStatusLabel,
    required int smokingPoints,
  }) {
    final safeName = userName.trim().isEmpty || userName.toLowerCase() == 'user'
        ? (isEn ? 'Healthy Warrior' : 'Pejuang Sehat')
        : userName.trim();

    final statusLine = isFlameLit
        ? (isEn
            ? '🔥 $currentStreak-DAY STREAK LIT! (${currentTier.badge(true)})'
            : '🔥 STREAK $currentStreak HARI MENYALA! (${currentTier.badge(false)})')
        : currentStreak > 0
            ? (isEn
                ? '⚡ $currentStreak/7 Days Streak Progress'
                : '⚡ Progres Streak $currentStreak/7 Hari Menuju Api Menyala')
            : (isEn
                ? '🌱 Starting My Healthy Habit Today'
                : '🌱 Memulai Kebiasaan Sehat Hari Ini');

    final lines = <String>[
      '✨ SEHATI-AI • $safeName',
      statusLine,
      isEn
          ? '🏅 Health Score: $healthScore / 100 ($healthScoreLabel)'
          : '🏅 Skor Kesehatan: $healthScore / 100 ($healthScoreLabel)',
      '',
      isEn ? '📊 Today\'s Score Breakdown:' : '📊 Rincian Pencapaian Hari Ini:',
      for (final p in pillars)
        '${p.achievedFull ? '✅' : (p.achievedForStreak ? '🔹' : '⏳')} ${p.emoji} ${p.title(isEn)}: ${p.currentLabel(isEn)} / ${p.targetLabel(isEn)}${p.maxScorePoints > 0 ? ' (+${p.scorePoints}/${p.maxScorePoints} ${isEn ? 'pts' : 'poin'})' : ''}',
      '🚭 ${isEn ? 'Smoke-Free' : 'Bebas Rokok'}: $smokingStatusLabel (+$smokingPoints/25 ${isEn ? 'pts' : 'poin'})',
      '',
      isEn
          ? '🎯 Next Streak Target: ${nextMilestone.days} Days (${nextMilestone.title(true)})'
          : '🎯 Target Streak Berikutnya: ${nextMilestone.days} Hari (${nextMilestone.title(false)})',
      isEn
          ? 'Let\'s stay consistent & live healthier together with SEHATI-AI!'
          : 'Yuk jaga konsistensi & hidup lebih sehat bareng SEHATI-AI!',
    ];

    return lines.join('\n');
  }
}

class HealthStreakCalculator {
  static const int requiredPillarsForDailyStreak = 3;

  static const List<StreakMilestoneInfo> tiers = [
    StreakMilestoneInfo(
      days: 7,
      emoji: '🔥',
      titleId: 'Api Menyala (7 Hari)',
      titleEn: 'Flame Ignited (7 Days)',
      badgeId: 'Streak 7 Hari',
      badgeEn: '7-Day Ignited',
      subtitleId: '7 hari konsisten! Api streak resmimenyala.',
      subtitleEn: '7 consistent days! Your streak flame is officially lit.',
      primaryHex: 0xFFF97316,
      secondaryHex: 0xFFEF4444,
      isLit: true,
    ),
    StreakMilestoneInfo(
      days: 14,
      emoji: '💥',
      titleId: 'Api Membara (14 Hari)',
      titleEn: 'Blazing Streak (14 Days)',
      badgeId: '2 Minggu Konsisten',
      badgeEn: '14-Day Blazing',
      subtitleId: '2 minggu penuh disiplin menjaga gaya hidup sehat.',
      subtitleEn: '2 full weeks of disciplined healthy habits.',
      primaryHex: 0xFFEA580C,
      secondaryHex: 0xFFF59E0B,
      isLit: true,
    ),
    StreakMilestoneInfo(
      days: 30,
      emoji: '👑',
      titleId: 'Api Emas (30 Hari)',
      titleEn: 'Golden Flame (30 Days)',
      badgeId: 'Juara 30 Hari',
      badgeEn: '30-Day Champion',
      subtitleId: '1 bulan konsisten tanpa putus! Kebiasaan sehat sudah terbentuk.',
      subtitleEn: '30 straight days! Your healthy routine is now a lifestyle.',
      primaryHex: 0xFFD97706,
      secondaryHex: 0xFFFBBF24,
      isLit: true,
    ),
    StreakMilestoneInfo(
      days: 60,
      emoji: '🌟',
      titleId: 'Supernova (60 Hari)',
      titleEn: 'Supernova (60 Days)',
      badgeId: 'Supernova 60H',
      badgeEn: '60-Day Supernova',
      subtitleId: '2 bulan luar biasa! Energi & kesehatanmu terus meningkat.',
      subtitleEn: '2 incredible months! Your vitality keeps soaring.',
      primaryHex: 0xFF8B5CF6,
      secondaryHex: 0xFFEC4899,
      isLit: true,
    ),
    StreakMilestoneInfo(
      days: 90,
      emoji: '🏆',
      titleId: 'Kuartal Elit (90 Hari)',
      titleEn: 'Quarter Elite (90 Days)',
      badgeId: 'Elit 90 Hari',
      badgeEn: '90-Day Elite',
      subtitleId: '3 bulan penuh konsistensi tingkat tinggi!',
      subtitleEn: '3 full months of elite health consistency!',
      primaryHex: 0xFF0EA5E9,
      secondaryHex: 0xFF6366F1,
      isLit: true,
    ),
    StreakMilestoneInfo(
      days: 180,
      emoji: '🦅',
      titleId: 'Phoenix (180 Hari)',
      titleEn: 'Phoenix (180 Days)',
      badgeId: 'Phoenix 180H',
      badgeEn: '180-Day Phoenix',
      subtitleId: 'Setengah tahun menjaga raga & nutrisi dengan luar biasa.',
      subtitleEn: 'Half a year honoring your body and nutrition.',
      primaryHex: 0xFF10B981,
      secondaryHex: 0xFF0EA5E9,
      isLit: true,
    ),
    StreakMilestoneInfo(
      days: 365,
      emoji: '💎',
      titleId: 'Legenda 1 Tahun (365 Hari)',
      titleEn: 'Year Legend (365 Days)',
      badgeId: 'Legenda 365H',
      badgeEn: '365-Day Legend',
      subtitleId: 'Setahun penuh hidup sehat konsisten! Inspirasi sejati.',
      subtitleEn: 'A full year of healthy consistency! True inspiration.',
      primaryHex: 0xFF6366F1,
      secondaryHex: 0xFF14B8A6,
      isLit: true,
    ),
  ];

  static const StreakMilestoneInfo unlitTier = StreakMilestoneInfo(
    days: 0,
    emoji: '🔥',
    titleId: 'Mulai Hari Pertama',
    titleEn: 'Start Day One',
    badgeId: 'Api Padam',
    badgeEn: 'Flame Out',
    subtitleId:
        'Isi minimal 3 bagian harian untuk menyalakan api streakmu (meski belum sesuai target).',
    subtitleEn:
        'Fill in at least 3 daily sections to ignite your streak flame (even if below target).',
    primaryHex: 0xFF1E293B,
    secondaryHex: 0xFF475569,
    isLit: false,
  );

  static StreakMilestoneInfo sparkTier(int streak) => StreakMilestoneInfo(
        days: streak,
        emoji: '🔥',
        titleId: '$streak Hari Beruntun ($streak/7)',
        titleEn: '$streak-Day Streak ($streak/7)',
        badgeId: '$streak/7 Menuju Target',
        badgeEn: '$streak/7 To Goal',
        subtitleId:
            '${7 - streak} hari konsisten lagi untuk mencapai target 7 hari beruntun!',
        subtitleEn:
            '${7 - streak} more consistent days to reach your 7-day streak goal!',
        primaryHex: 0xFFEA580C,
        secondaryHex: 0xFFF59E0B,
        isLit: false,
      );

  static int streakStepsThreshold(int stepTarget) {
    final safeTarget = stepTarget > 0 ? stepTarget : 10000;
    final minFloor = math.min(3000, safeTarget);
    return (safeTarget * 0.6).round().clamp(minFloor, safeTarget);
  }

  static int streakWaterThreshold(int waterTarget) {
    final safeTarget = waterTarget > 0 ? waterTarget : 8;
    final minFloor = math.min(4, safeTarget);
    return (safeTarget * 0.7).ceil().clamp(minFloor, safeTarget);
  }

  static int streakBurnThreshold() => 80;

  static int countMetPillars({
    required int caloriesConsumed,
    required int steps,
    required int stepTarget,
    required int waterGlasses,
    required int waterTarget,
    required int caloriesBurned,
    required double sleepHours,
  }) {
    var count = 0;
    if (caloriesConsumed > 0) count++;
    if (steps > 0) count++;
    if (waterGlasses > 0) count++;
    if (caloriesBurned > 0) count++;
    if (sleepHours > 0) count++;
    return count;
  }

  static bool isDayQualified({
    required int caloriesConsumed,
    required int steps,
    required int stepTarget,
    required int waterGlasses,
    required int waterTarget,
    required int caloriesBurned,
    required double sleepHours,
  }) {
    final met = countMetPillars(
      caloriesConsumed: caloriesConsumed,
      steps: steps,
      stepTarget: stepTarget,
      waterGlasses: waterGlasses,
      waterTarget: waterTarget,
      caloriesBurned: caloriesBurned,
      sleepHours: sleepHours,
    );
    return met >= requiredPillarsForDailyStreak;
  }

  static bool isSummaryQualified(
    DailySummary s, {
    int stepTarget = 10000,
    int waterTarget = 8,
    double sleepHoursOverride = 0.0,
  }) {
    final effectiveSleep = s.sleepHours > 0 ? s.sleepHours : sleepHoursOverride;
    return isDayQualified(
      caloriesConsumed: s.caloriesConsumed,
      steps: s.steps,
      stepTarget: stepTarget,
      waterGlasses: s.waterGlasses,
      waterTarget: waterTarget,
      caloriesBurned: s.caloriesBurned,
      sleepHours: effectiveSleep,
    );
  }

  static String formatDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static List<DailyTargetPillar> buildTodayPillars({
    required int caloriesConsumed,
    required int calorieTarget,
    required int steps,
    required int stepTarget,
    required int waterGlasses,
    required int waterTarget,
    required int caloriesBurned,
    required double sleepHours,
    required int smokingPoints,
  }) {
    final safeCalTarget = calorieTarget > 0 ? calorieTarget : 2100;
    final safeStepTarget = stepTarget > 0 ? stepTarget : 10000;
    final safeWaterTarget = waterTarget > 0 ? waterTarget : 8;

    final stepRatio = (steps / safeStepTarget).clamp(0.0, 1.0);
    final stepPoints = (stepRatio * 20).round();

    final waterRatio = (waterGlasses / safeWaterTarget).clamp(0.0, 1.0);
    final waterPoints = (waterRatio * 20).round();

    final sleepPoints = sleepHours >= 7.0
        ? 20
        : (sleepHours > 0
            ? ((sleepHours / 7.0) * 20).round().clamp(0, 20)
            : 0);

    final burnPoints = caloriesBurned > 0 ? 15 : 0;

    return [
      DailyTargetPillar(
        id: 'calories',
        emoji: '🍽️',
        titleId: 'Asupan Kalori',
        titleEn: 'Food & Calories',
        currentLabelId: '$caloriesConsumed kkal',
        currentLabelEn: '$caloriesConsumed kcal',
        targetLabelId: '$safeCalTarget kkal',
        targetLabelEn: '$safeCalTarget kcal',
        achievedForStreak: caloriesConsumed > 0,
        achievedFull: caloriesConsumed >= (safeCalTarget * 0.5).round(),
        progress: (caloriesConsumed / safeCalTarget).clamp(0.0, 1.0),
        scorePoints: 0,
        maxScorePoints: 0,
      ),
      DailyTargetPillar(
        id: 'steps',
        emoji: '👣',
        titleId: 'Langkah Harian',
        titleEn: 'Daily Steps',
        currentLabelId: '$steps langkah',
        currentLabelEn: '$steps steps',
        targetLabelId: '$safeStepTarget langkah',
        targetLabelEn: '$safeStepTarget steps',
        achievedForStreak: steps > 0,
        achievedFull: steps >= safeStepTarget,
        progress: stepRatio,
        scorePoints: stepPoints,
        maxScorePoints: 20,
      ),
      DailyTargetPillar(
        id: 'water',
        emoji: '💧',
        titleId: 'Minum Air',
        titleEn: 'Hydration',
        currentLabelId: '$waterGlasses gelas',
        currentLabelEn: '$waterGlasses glasses',
        targetLabelId: '$safeWaterTarget gelas',
        targetLabelEn: '$safeWaterTarget glasses',
        achievedForStreak: waterGlasses > 0,
        achievedFull: waterGlasses >= safeWaterTarget,
        progress: waterRatio,
        scorePoints: waterPoints,
        maxScorePoints: 20,
      ),
      DailyTargetPillar(
        id: 'workout',
        emoji: '🔥',
        titleId: 'Kalori yang Terbakar',
        titleEn: 'Calories Burned',
        currentLabelId: '$caloriesBurned kkal',
        currentLabelEn: '$caloriesBurned kcal',
        targetLabelId: '150 kkal',
        targetLabelEn: '150 kcal',
        achievedForStreak: caloriesBurned > 0,
        achievedFull: caloriesBurned >= 150,
        progress: (caloriesBurned / 150.0).clamp(0.0, 1.0),
        scorePoints: burnPoints,
        maxScorePoints: 15,
      ),
      DailyTargetPillar(
        id: 'sleep',
        emoji: '😴',
        titleId: 'Tidur Cukup',
        titleEn: 'Quality Sleep',
        currentLabelId: sleepHours > 0
            ? '${sleepHours.toStringAsFixed(1)} jam'
            : 'Belum dicatat',
        currentLabelEn: sleepHours > 0
            ? '${sleepHours.toStringAsFixed(1)} hrs'
            : 'Not logged',
        targetLabelId: '7.0 jam',
        targetLabelEn: '7.0 hrs',
        achievedForStreak: sleepHours > 0,
        achievedFull: sleepHours >= 7.0,
        progress: (sleepHours / 7.0).clamp(0.0, 1.0),
        scorePoints: sleepPoints,
        maxScorePoints: 20,
      ),
    ];
  }

  static StreakMilestoneInfo tierForStreak(int streak) {
    if (streak <= 0) return unlitTier;
    if (streak < 7) return sparkTier(streak);
    StreakMilestoneInfo matched = tiers.first;
    for (final t in tiers) {
      if (streak >= t.days) matched = t;
    }
    return matched;
  }

  static StreakMilestoneInfo nextMilestoneForStreak(int streak) {
    for (final t in tiers) {
      if (streak < t.days) return t;
    }
    final nextHundred = ((streak ~/ 100) + 1) * 100;
    return StreakMilestoneInfo(
      days: nextHundred,
      emoji: '♾️',
      titleId: 'Legenda $nextHundred Hari',
      titleEn: '$nextHundred-Day Legend',
      badgeId: '$nextHundred Hari',
      badgeEn: '$nextHundred Days',
      subtitleId: 'Teruskan rekor tak terkalahkan hingga $nextHundred hari!',
      subtitleEn: 'Keep your unstoppable streak going to $nextHundred days!',
      primaryHex: 0xFF6366F1,
      secondaryHex: 0xFFEC4899,
      isLit: true,
    );
  }

  static HealthStreakState compute({
    required DateTime now,
    required Set<String> storedQualifiedDates,
    required int storedLongestStreak,
    required int caloriesConsumed,
    required int calorieTarget,
    required int steps,
    required int stepTarget,
    required int waterGlasses,
    required int waterTarget,
    required int caloriesBurned,
    required double sleepHours,
    required int healthScore,
    required String healthScoreLabel,
    required int smokingPoints,
  }) {
    final todayDay = DateTime(now.year, now.month, now.day);
    final todayKey = formatDateKey(todayDay);
    final effectiveDates = Set<String>.from(storedQualifiedDates);

    final isTodayMet = isDayQualified(
      caloriesConsumed: caloriesConsumed,
      steps: steps,
      stepTarget: stepTarget,
      waterGlasses: waterGlasses,
      waterTarget: waterTarget,
      caloriesBurned: caloriesBurned,
      sleepHours: sleepHours,
    );

    if (isTodayMet) {
      effectiveDates.add(todayKey);
    }

    // Hitung streak aktif beruntun: mulai dari hari ini jika sudah tercapai,
    // atau dari kemarin agar streak berjalan tidak hilang di tengah hari sebelum target terisi.
    var cursor = isTodayMet ? todayDay : todayDay.subtract(const Duration(days: 1));
    var currentStreak = 0;
    while (effectiveDates.contains(formatDateKey(cursor))) {
      currentStreak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    // Hitung longest streak sepanjang riwayat tanggal yang tercatat
    var computedLongest = storedLongestStreak;
    if (currentStreak > computedLongest) {
      computedLongest = currentStreak;
    }
    if (effectiveDates.isNotEmpty) {
      final parsedDays = effectiveDates
          .map((s) => DateTime.tryParse(s))
          .whereType<DateTime>()
          .map((d) => DateTime(d.year, d.month, d.day))
          .toSet()
          .toList()
        ..sort();
      var run = 0;
      DateTime? prev;
      for (final day in parsedDays) {
        if (prev != null && day.difference(prev).inDays == 1) {
          run++;
        } else {
          run = 1;
        }
        if (run > computedLongest) computedLongest = run;
        prev = day;
      }
    }

    final metCount = countMetPillars(
      caloriesConsumed: caloriesConsumed,
      steps: steps,
      stepTarget: stepTarget,
      waterGlasses: waterGlasses,
      waterTarget: waterTarget,
      caloriesBurned: caloriesBurned,
      sleepHours: sleepHours,
    );

    final pillars = buildTodayPillars(
      caloriesConsumed: caloriesConsumed,
      calorieTarget: calorieTarget,
      steps: steps,
      stepTarget: stepTarget,
      waterGlasses: waterGlasses,
      waterTarget: waterTarget,
      caloriesBurned: caloriesBurned,
      sleepHours: sleepHours,
      smokingPoints: smokingPoints,
    );

    final currentTier = tierForStreak(currentStreak);
    final nextMilestone = nextMilestoneForStreak(currentStreak);

    int prevMilestoneDays = 0;
    for (final t in tiers) {
      if (t.days < nextMilestone.days && currentStreak >= t.days) {
        prevMilestoneDays = t.days;
      }
    }
    final span = (nextMilestone.days - prevMilestoneDays).clamp(1, 3650);
    final progressToNext =
        ((currentStreak - prevMilestoneDays) / span).clamp(0.0, 1.0);
    final daysRemaining = (nextMilestone.days - currentStreak).clamp(0, 9999);

    return HealthStreakState(
      currentStreak: currentStreak,
      longestStreak: computedLongest,
      isTodayQualified: isTodayMet,
      metPillarsCount: metCount,
      requiredPillarsCount: requiredPillarsForDailyStreak,
      healthScore: healthScore,
      healthScoreLabel: healthScoreLabel,
      pillars: pillars,
      currentTier: currentTier,
      nextMilestone: nextMilestone,
      progressToNextMilestone: progressToNext,
      daysRemainingToNextMilestone: daysRemaining,
      allMilestones: tiers,
      qualifiedDates: effectiveDates,
    );
  }

  /// Indikator mingguan mini 7 titik (Senin..Minggu: S S R K J S M).
  static List<WeeklyDayStatus> buildWeeklyDots({
    required DateTime now,
    required Set<String> qualifiedDates,
  }) {
    const labelsId = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
    const labelsEn = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final todayDay = DateTime(now.year, now.month, now.day);
    final monday = todayDay.subtract(Duration(days: todayDay.weekday - 1));

    return List<WeeklyDayStatus>.generate(7, (index) {
      final day = monday.add(Duration(days: index));
      final key = formatDateKey(day);
      final isToday = day == todayDay;
      final isFuture = day.isAfter(todayDay);
      return WeeklyDayStatus(
        date: day,
        shortLabelId: labelsId[index],
        shortLabelEn: labelsEn[index],
        isCompleted: qualifiedDates.contains(key),
        isToday: isToday,
        isFuture: isFuture,
      );
    });
  }

  /// Highlight streak per pilar (Hidrasi >= 8 gelas, Bebas Rokok +25, Tidur Ideal 7-9 jam).
  static PillarStreakHighlights computePillarHighlights({
    required DateTime now,
    required List<DailySummary> dailySummaries,
    required Map<String, double> sleepByDate,
    required int todayWaterGlasses,
    required double todaySleepHours,
    required int smokingPoints,
    DateTime? smokeFreeSince,
    Set<String> qualifiedDates = const {},
  }) {
    final todayDay = DateTime(now.year, now.month, now.day);
    final todayKey = formatDateKey(todayDay);

    final waterMap = <String, int>{};
    final sleepMap = <String, double>{...sleepByDate};
    DateTime? earliestRecordedDay;

    void considerDateKey(String key) {
      final parsed = DateTime.tryParse(key);
      if (parsed == null) return;
      final d = DateTime(parsed.year, parsed.month, parsed.day);
      if (!d.isAfter(todayDay) &&
          (earliestRecordedDay == null || d.isBefore(earliestRecordedDay!))) {
        earliestRecordedDay = d;
      }
    }

    for (final s in dailySummaries) {
      waterMap[s.date] = math.max(waterMap[s.date] ?? 0, s.waterGlasses);
      if (s.sleepHours > 0) {
        sleepMap[s.date] = math.max(sleepMap[s.date] ?? 0.0, s.sleepHours);
      }
      considerDateKey(s.date);
    }
    for (final k in sleepByDate.keys) {
      considerDateKey(k);
    }
    for (final k in qualifiedDates) {
      considerDateKey(k);
    }

    waterMap[todayKey] = todayWaterGlasses;
    if (todaySleepHours > 0) {
      sleepMap[todayKey] = todaySleepHours;
    }

    // 1. Streak Hidrasi: >= 8 gelas berturut-turut
    final todayHydrated = (waterMap[todayKey] ?? 0) >= 8;
    var waterCursor =
        todayHydrated ? todayDay : todayDay.subtract(const Duration(days: 1));
    var hydrationStreak = 0;
    while ((waterMap[formatDateKey(waterCursor)] ?? 0) >= 8) {
      hydrationStreak++;
      waterCursor = waterCursor.subtract(const Duration(days: 1));
    }

    // 2. Streak Tidur Ideal: 7.0 - 9.0 jam berturut-turut
    bool isIdealSleep(double h) => h >= 7.0 && h <= 9.0;
    final todaySleptWell = isIdealSleep(sleepMap[todayKey] ?? 0.0);
    var sleepCursor =
        todaySleptWell ? todayDay : todayDay.subtract(const Duration(days: 1));
    var sleepStreak = 0;
    while (isIdealSleep(sleepMap[formatDateKey(sleepCursor)] ?? 0.0)) {
      sleepStreak++;
      sleepCursor = sleepCursor.subtract(const Duration(days: 1));
    }

    // 3. Streak Bebas Asap Rokok (jika status tidak merokok / +25 poin)
    int smokeFreeStreak = 0;
    if (smokingPoints >= 25) {
      final candidateStart = smokeFreeSince != null
          ? DateTime(
              smokeFreeSince.year, smokeFreeSince.month, smokeFreeSince.day)
          : (earliestRecordedDay ?? todayDay);
      final effectiveStart = (earliestRecordedDay != null &&
              earliestRecordedDay!.isBefore(candidateStart))
          ? earliestRecordedDay!
          : candidateStart;
      smokeFreeStreak =
          (todayDay.difference(effectiveStart).inDays + 1).clamp(1, 36500);
    }

    return PillarStreakHighlights(
      hydrationStreakDays: hydrationStreak,
      smokeFreeStreakDays: smokeFreeStreak,
      idealSleepStreakDays: sleepStreak,
    );
  }
}
