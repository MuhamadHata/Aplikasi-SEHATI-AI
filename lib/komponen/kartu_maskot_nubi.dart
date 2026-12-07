import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../inti/l10n/app_l10n.dart';
import '../inti/tema/design_tokens.dart';
import '../inti/tema/ui_komponen.dart';
import '../penyedia/penyedia_aktivitas.dart';
import '../widget/nubi_mascot.dart';

/// Kartu asisten Nubi — mendeteksi kemajuan langkah, air, kalori, tidur, dan tren
/// serta berganti otomatis (auto-rotating carousel) dengan animasi halus.
class NubiMascotCard extends StatefulWidget {
  const NubiMascotCard({super.key});

  @override
  State<NubiMascotCard> createState() => _NubiMascotCardState();
}

class _NubiMascotCardState extends State<NubiMascotCard>
    with SingleTickerProviderStateMixin {
  Timer? _cycleTimer;
  int _currentIndex = 0;
  late AnimationController _floatController;
  late Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();
    // Animasi mengambang lembut untuk maskot Nubi
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _floatAnimation = Tween<double>(begin: -4, end: 4).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    // Otomatis berganti setiap 5 detik
    _startCycleTimer();
  }

  void _startCycleTimer() {
    _cycleTimer?.cancel();
    _cycleTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        setState(() {
          _currentIndex++;
        });
      }
    });
  }

  void _nextCard(int total) {
    _startCycleTimer();
    setState(() {
      _currentIndex = (_currentIndex + 1) % total;
    });
  }

  void _prevCard(int total) {
    _startCycleTimer();
    setState(() {
      _currentIndex = (_currentIndex - 1 + total) % total;
    });
  }

  @override
  void dispose() {
    _cycleTimer?.cancel();
    _floatController.dispose();
    super.dispose();
  }

  /// Membuat daftar lengkap pengingat kesehatan yang dinamis dan berotasi
  List<_MascotReminder> _buildReminders(
      BuildContext context, ActivityProvider provider) {
    final steps = provider.steps;
    final stepTarget = provider.stepTarget > 0 ? provider.stepTarget : 10000;
    final water = provider.waterGlasses;
    final waterTarget = provider.waterTarget > 0 ? provider.waterTarget : 8;
    final calorieConsumed = provider.calorieConsumed;
    final calorieTarget = provider.calorieTarget > 0 ? provider.calorieTarget : 2000;
    final compositeScore = provider.currentCompositeScore;
    final sleep = provider.todaySleepRecord;
    final sleepDuration = sleep?.durationHours ?? 0.0;

    final stepProgress = (steps / stepTarget).clamp(0.0, 1.0);
    final waterProgress = (water / waterTarget).clamp(0.0, 1.0);
    final calorieProgress = (calorieConsumed / calorieTarget).clamp(0.0, 1.0);
    final sleepProgress = (sleepDuration / 8.0).clamp(0.0, 1.0);
    final compositeProgress = (compositeScore / 100.0).clamp(0.0, 1.0);

    return [
      // 1. Air Minum (Hidrasi)
      _MascotReminder(
        category: context.trPair('Air Minum', 'Drinking Water'),
        text: water < waterTarget
            ? context.trPair(
                'Nubi ingatkan: jangan lupa minum air! Baru $water dari $waterTarget gelas. Tubuh butuh hidrasi agar segar! 💧',
                'Nubi reminds you: don\'t forget to drink water! Only $water of $waterTarget glasses so far. Your body needs hydration to stay fresh! 💧')
            : context.trPair(
                'Hebat! Target hidrasimu ($water/$waterTarget gelas) tercapai hari ini. Tubuhmu sangat terhidrasi! 🌊',
                'Awesome! Your hydration goal ($water/$waterTarget glasses) is reached today. Your body is well hydrated! 🌊'),
        pose: 'assets/images/maskot_nubi_drink.webp',
        color: const Color(0xFF0284C7), // Sky Blue
        icon: Icons.water_drop_rounded,
        progress: waterProgress,
        progressLabel: context.trPair(
            '$water / $waterTarget gelas', '$water / $waterTarget glasses'),
        percentage: '${(waterProgress * 100).round()}%',
        nubiPose: NubiPose.drink,
      ),

      // 2. Langkah Kaki (Aktivitas)
      _MascotReminder(
        category: context.trPair('Langkah Kaki', 'Steps'),
        text: steps < stepTarget
            ? context.trPair(
                'Yuk melangkah lagi! Baru $steps dari $stepTarget langkah nih. Sedikit lagi capai target harian! 🏃',
                'Let\'s keep walking! $steps of $stepTarget steps so far. Almost at your daily goal! 🏃')
            : context.trPair(
                'Luar biasa! Target langkah harian tercapai ($steps langkah). Pertahankan kebiasaan aktif ini! 🎉',
                'Amazing! Daily step goal reached ($steps steps). Keep up this active habit! 🎉'),
        pose: 'assets/images/maskot_nubi_run.webp',
        color: const Color(0xFFF43F5E), // Rose 500
        icon: Icons.directions_walk_rounded,
        progress: stepProgress,
        progressLabel: context.trPair(
            '$steps / $stepTarget langkah', '$steps / $stepTarget steps'),
        percentage: '${(stepProgress * 100).round()}%',
        nubiPose: NubiPose.run,
      ),

      // 3. Nutrisi & Kalori
      _MascotReminder(
        category: context.trPair('Nutrisi & Makanan', 'Nutrition & Food'),
        text: calorieConsumed == 0
            ? context.trPair(
                'Belum ada makanan tercatat hari ini. Jangan lupa catat sarapan atau makan siangmu ya! 🍱',
                'No meals logged today yet. Don\'t forget to log your breakfast or lunch! 🍱')
            : (calorieConsumed <= calorieTarget
                ? context.trPair(
                    'Asupan kalorimu ($calorieConsumed kkal) terkontrol dengan baik hari ini. Mantap! 🥗',
                    'Your calorie intake ($calorieConsumed kcal) is well-controlled today. Great job! 🥗')
                : context.trPair(
                    'Asupan kalori ($calorieConsumed kkal) melebihi target ($calorieTarget kkal). Imbangi dengan olahraga ya! 🚴',
                    'Calorie intake ($calorieConsumed kcal) exceeded your target ($calorieTarget kcal). Balance it with exercise! 🚴')),
        pose: 'assets/images/maskot_nubi_eat.webp',
        color: const Color(0xFFF59E0B), // Amber 500
        icon: Icons.restaurant_rounded,
        progress: calorieProgress,
        progressLabel: context.trPair(
            '$calorieConsumed / $calorieTarget kkal',
            '$calorieConsumed / $calorieTarget kcal'),
        percentage: '${(calorieProgress * 100).round()}%',
        nubiPose: NubiPose.eat,
      ),

      // 4. Jam Tidur & Istirahat
      _MascotReminder(
        category: context.trPair('Jam Tidur', 'Sleep Hours'),
        text: sleep == null
            ? context.trPair(
                'Belum ada catatan tidur semalam. Yuk catat jam tidurmu untuk evaluasi pemulihan sel tubuh! 🌙',
                'No sleep record from last night yet. Log your sleep hours to evaluate body cell recovery! 🌙')
            : (sleep.durationHours >= 7.0
                ? context.trPair(
                    'Kualitas tidur semalam (${sleep.durationHours.toStringAsFixed(1)} jam) sangat baik! Sel tubuhmu beregenerasi optimal. ✨',
                    'Last night\'s sleep quality (${sleep.durationHours.toStringAsFixed(1)} hrs) was great! Your body cells regenerated optimally. ✨')
                : context.trPair(
                    'Tidur semalam (${sleep.durationHours.toStringAsFixed(1)} jam) kurang dari 7 jam. Yuk tidur lebih awal malam ini! 😴',
                    'Last night\'s sleep (${sleep.durationHours.toStringAsFixed(1)} hrs) was under 7 hours. Try sleeping earlier tonight! 😴')),
        pose: 'assets/images/maskot_nubi_sleep.webp',
        color: AppColors.sleep,
        icon: Icons.bedtime_rounded,
        progress: sleepProgress,
        progressLabel: sleep == null
            ? context.trPair(
                'Belum diisi (Target 8.0 jam)', 'Not logged (Target 8.0 hrs)')
            : context.trPair(
                '${sleepDuration.toStringAsFixed(1)} / 8.0 jam tidur',
                '${sleepDuration.toStringAsFixed(1)} / 8.0 hrs sleep'),
        percentage: '${(sleepProgress * 100).round()}%',
        nubiPose: NubiPose.sleep,
      ),

      // 5. Tren Kesehatan Komposit & AI
      _MascotReminder(
        category: context.trPair('Tren Kesehatan', 'Health Trends'),
        text: context.trPair(
            'Skor kesehatan kompositmu berada di ${compositeScore.round()}/100. Ketuk kartu di atas untuk melihat proyeksi tren 31 hari! 📊',
            'Your composite health score is ${compositeScore.round()}/100. Tap the card above to view the 31-day trend projection! 📊'),
        pose: 'assets/images/maskot_nubi_doctor.webp',
        color: AppColors.primary,
        icon: Icons.insights_rounded,
        progress: compositeProgress,
        progressLabel: context.trPair(
            'Skor Komposit ${compositeScore.round()}/100',
            'Composite Score ${compositeScore.round()}/100'),
        percentage: '${(compositeProgress * 100).round()}%',
        nubiPose: NubiPose.doctor,
      ),

      // 6. Relaksasi & Kelola Stres CERDIK
      _MascotReminder(
        category: context.trPair('Kelola Stres', 'Stress Management'),
        text: context.trPair(
            'Tarik napas dalam 4 detik, tahan 7 detik, dan hembuskan perlahan 8 detik. Pikiran tenang membuat tubuh lebih bugar! 🧘',
            'Breathe in deeply for 4 seconds, hold for 7 seconds, and exhale slowly for 8 seconds. A calm mind makes a healthier body! 🧘'),
        pose: 'assets/images/maskot_nubi_meditate.webp',
        color: const Color(0xFF10B981), // Emerald 500
        icon: Icons.spa_rounded,
        progress: 1.0,
        progressLabel:
            context.trPair('Metode 4-7-8 Relaks', '4-7-8 Relaxation Method'),
        percentage: '100%',
        nubiPose: NubiPose.meditate,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ActivityProvider>(
      builder: (context, provider, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final reminders = _buildReminders(context, provider);
        final activeIndex = _currentIndex % reminders.length;
        final reminder = reminders[activeIndex];

        return GestureDetector(
          onTap: () => _nextCard(reminders.length),
          onHorizontalDragEnd: (details) {
            if (details.primaryVelocity != null) {
              if (details.primaryVelocity! < -100) {
                _nextCard(reminders.length);
              } else if (details.primaryVelocity! > 100) {
                _prevCard(reminders.length);
              }
            }
          },
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
            child: Container(
              key: ValueKey<int>(activeIndex),
              margin: const EdgeInsets.only(bottom: AppTokens.medium),
              padding: const EdgeInsets.all(AppTokens.medium),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(
                  color: AppColors.borderColor(context),
                  width: 1,
                ),
                boxShadow: AppColors.subtleShadow(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header Chips & Carousel Dots (Flex Row — Zero Overlay)
                  Row(
                    children: [
                      WarmClinicalStatusPill(
                        label: 'Nubi',
                        textColor: reminder.color,
                        backgroundColor: reminder.color.withValues(alpha: 0.14),
                        icon: reminder.icon,
                      ),
                      const SizedBox(width: AppTokens.small),
                      Expanded(
                        child: Text(
                          context.trPair(
                              'Asisten SEHATI-AI', 'SEHATI-AI Assistant'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? AppColors.darkTextMuted
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTokens.small),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(reminders.length, (dotIdx) {
                          final isActive = dotIdx == activeIndex;
                          return AnimatedContainer(
                            duration: AppTokens.smallAnim,
                            curve: AppTokens.easeState,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            width: isActive ? 14 : 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.primary
                                  : AppColors.borderColor(context),
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusPill),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.rowGap),
                  // Content + Mascot Row (Zero position: absolute collision)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              reminder.text,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: AppTokens.rowGap),
                            WarmClinicalProgressBar(
                              value: reminder.progress,
                              color: reminder.color,
                              height: 6,
                            ),
                            const SizedBox(height: AppTokens.small),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    reminder.progressLabel,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppTokens.small),
                                Text(
                                  reminder.percentage,
                                  style: AppTypography.tabular(
                                    TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? AppColors.darkPrimaryBright
                                          : AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppTokens.rowGap),
                      SizedBox(
                        width: 84,
                        height: 92,
                        child: AnimatedBuilder(
                          animation: _floatAnimation,
                          builder: (_, child) {
                            if (MediaQuery.disableAnimationsOf(context)) {
                              return child!;
                            }
                            return Transform.translate(
                              offset: Offset(0, _floatAnimation.value * 0.5),
                              child: child,
                            );
                          },
                          child: Image.asset(
                            reminder.pose,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => NubiMascot(
                              pose: reminder.nubiPose,
                              size: 76,
                              autoPlay: true,
                              showEffects: false,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Versi mini Nubi untuk dipakai di chatbot header
class NubiChatAvatar extends StatelessWidget {
  final double size;
  final Color? backgroundColor;
  final bool animated;

  const NubiChatAvatar({
    super.key,
    this.size = 48,
    this.backgroundColor,
    this.animated = false,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (backgroundColor ?? primary).withValues(alpha: 0.2),
            (backgroundColor ?? primary).withValues(alpha: 0.05),
          ],
        ),
        border: Border.all(
          color: (backgroundColor ?? primary).withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: ClipOval(
        child: animated
            ? OverflowBox(
                minWidth: size * 1.5,
                maxWidth: size * 1.5,
                minHeight: size * 1.5,
                maxHeight: size * 1.5,
                child: NubiMascot(
                  pose: NubiPose.doctor,
                  size: size,
                  autoPlay: true,
                  showEffects: false,
                ),
              )
            : Image.asset(
                'assets/images/maskot_nubi_doctor.webp',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Center(
                  child: Icon(Icons.smart_toy_rounded,
                      size: size * 0.5, color: primary),
                ),
              ),
      ),
    );
  }
}

/// Widget Nubi "floating button" yang dapat ditampilkan di layar chatbot (Static Version)
class NubiFloatingHint extends StatelessWidget {
  final String message;
  final VoidCallback? onTap;
  const NubiFloatingHint({super.key, required this.message, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primary.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NubiChatAvatar(size: 32, animated: false),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                context.tr(message),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MascotReminder {
  final String category;
  final String text;
  final String pose;
  final Color color;
  final IconData icon;
  final double progress;
  final String progressLabel;
  final String percentage;
  final NubiPose nubiPose;

  const _MascotReminder({
    required this.category,
    required this.text,
    required this.pose,
    required this.color,
    required this.icon,
    required this.progress,
    required this.progressLabel,
    required this.percentage,
    required this.nubiPose,
  });
}
