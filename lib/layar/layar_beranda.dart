import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../penyedia/penyedia_aktivitas.dart';
import '../../inti/model/data_palsu.dart';
import '../../komponen/progres_lingkaran.dart';
import '../../komponen/kartu_statistik.dart';
import '../../komponen/kartu_artikel.dart';
import '../../komponen/kutipan_sumber.dart';
import '../../inti/model/model.dart';
import '../../inti/model/catatan_aktivitas.dart';
import '../../inti/tema/design_tokens.dart';
import '../../inti/tema/ui_komponen.dart';
import '../../komponen/kartu_maskot_nubi.dart';
import '../../komponen/kartu_streak_dan_pamer.dart';
import '../../komponen/dialog_panduan_pengguna.dart';
import '../../komponen/sheet_mode_puasa.dart';
import '../../inti/model/mode_puasa.dart';
import '../../inti/ml/gait_quality_index.dart';
import '../../inti/layanan/layanan_optimasi_baterai.dart';
import '../../inti/layanan/layanan_notifikasi.dart';
import '../../inti/layanan/layanan_gemini.dart';
import '../../penyedia/penyedia_gula_darah.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../inti/l10n/app_l10n.dart';
import 'layar_chatbot_konsultasi.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  HOME SCREEN — Beranda SEHATI-AI
//  Semua spacing mengikuti grid 8pt, tipografi mengikuti skala, warna pakai token
// ═══════════════════════════════════════════════════════════════════════════════

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  List<Article> get _articles => MockData.articles;
  int _campaignIndex = 0;
  Timer? _campaignTimer;
  final ScrollController _homeScrollController = ScrollController();
  bool _showBatteryBanner = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _campaignTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        setState(() => _campaignIndex = (_campaignIndex + 1) % _campaigns.length);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowFirstTimeGuidance();
      _checkBatteryOptimization();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkBatteryOptimization();
      NotificationService().ensureDailyStepNotificationVisible();
      try {
        final ap = context.read<ActivityProvider>();
        ap.refreshFromNativeSteps();
        NotificationService().checkAndFireMissingDataNudges(
          caloriesConsumed: ap.calorieConsumed,
          steps: ap.steps,
          stepTarget: ap.stepTarget,
          caloriesBurned: ap.caloriesBurned,
          waterGlasses: ap.waterGlasses,
          waterTarget: ap.waterTarget,
          sleepLoggedToday: ap.todaySleepRecord != null,
          streakDays: ap.healthStreak.currentStreak,
          fastingMode: ap.fastingMode,
          isFastingDayToday: ap.isFastingDayToday,
        );
      } catch (_) {}
    }
  }

  Future<void> _checkBatteryOptimization() async {
    try {
      final isIgnoring =
          await BatteryOptimizationService.isIgnoringBatteryOptimizations();
      final isDismissed =
          await BatteryOptimizationService.isBannerDismissed();
      final shouldShow = !isIgnoring && !isDismissed;
      if (mounted && _showBatteryBanner != shouldShow) {
        setState(() => _showBatteryBanner = shouldShow);
      }
    } catch (_) {}
  }

  void _showSleepLoggerModal(BuildContext context, ActivityProvider ap) {
    final last = ap.lastSleepRecord;
    int bedtimeMin = last?.bedtimeMinute ?? (22 * 60);
    int wakeMin = last?.wakeMinute ?? (5 * 60 + 30);

    String fmt(int totalMin) {
      final h = (totalMin ~/ 60).toString().padLeft(2, '0');
      final m = (totalMin % 60).toString().padLeft(2, '0');
      return '$h:$m';
    }

    double calcDur(int bed, int wake) {
      if (wake > bed) return (wake - bed) / 60.0;
      return ((1440 - bed) + wake) / 60.0;
    }

    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setSt) {
          final dur = calcDur(bedtimeMin, wakeMin);
          final durH = dur.floor();
          final durM = ((dur - durH) * 60).round();
          final isOk = dur >= 7.0;

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx2).viewInsets.bottom +
                  MediaQuery.of(ctx2).padding.bottom +
                  24,
              left: 20,
              right: 20,
              top: 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      trPair('Catat Jam Tidur', 'Log Sleep Hours'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  trPair(
                      'Pilih jam mulai tidur dan bangun untuk evaluasi pemulihan sel tubuh.',
                      'Select your bedtime and wake time to evaluate body cell recovery.'),
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(ctx2).textTheme.bodySmall?.color,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final h = bedtimeMin ~/ 60;
                          final m = bedtimeMin % 60;
                          final picked = await showTimePicker(
                            context: ctx2,
                            initialTime: TimeOfDay(hour: h, minute: m),
                            helpText: trPair(
                                'Pilih Waktu Mulai Tidur', 'Select Bedtime'),
                          );
                          if (picked != null) {
                            setSt(() => bedtimeMin = picked.hour * 60 + picked.minute);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  trPair('Mulai Tidur 🌙', 'Bedtime 🌙'),
                                  style: const TextStyle(
                                      fontSize: 11, color: Colors.grey)),
                              const SizedBox(height: 4),
                              Text(
                                fmt(bedtimeMin),
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Poppins'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final h = wakeMin ~/ 60;
                          final m = wakeMin % 60;
                          final picked = await showTimePicker(
                            context: ctx2,
                            initialTime: TimeOfDay(hour: h, minute: m),
                            helpText: trPair(
                                'Pilih Waktu Bangun', 'Select Wake Time'),
                          );
                          if (picked != null) {
                            setSt(() => wakeMin = picked.hour * 60 + picked.minute);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  trPair('Bangun Tidur ☀️', 'Wake Time ☀️'),
                                  style: const TextStyle(
                                      fontSize: 11, color: Colors.grey)),
                              const SizedBox(height: 4),
                              Text(
                                fmt(wakeMin),
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Poppins'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isOk ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(isOk ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded,
                          color: isOk ? Colors.green : Colors.orange, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          trPair(
                              'Total Durasi: $durH jam ${durM > 0 ? '$durM mnt' : ''} • ${isOk ? 'Ideal (≥7 jam) 👍' : 'Kurang (<7 jam) ⚠️'}',
                              'Total Duration: $durH hrs ${durM > 0 ? '$durM min' : ''} • ${isOk ? 'Ideal (≥7 hrs) 👍' : 'Low (<7 hrs) ⚠️'}'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isOk ? Colors.green : Colors.orange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await ap.addSleepRecord(bedtimeMin, wakeMin);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(trPair(
                                'Jam tidur berhasil dicatat: $durH jam $durM mnt!',
                                'Sleep hours logged: $durH hrs $durM min!')),
                            backgroundColor: AppColors.primary,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.save_rounded, size: 18),
                    label: Text(
                        trPair('Simpan Catatan Tidur', 'Save Sleep Log'),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static const _campaigns = [
    _CampaignData(
      icon: Icons.water_drop_outlined,
      title: 'Hidrasi Cukup',
      titleEn: 'Proper Hydration',
      tip: 'Minum 8 gelas air/hari mencegah batu ginjal, menjaga konsentrasi, dan membantu metabolisme tubuh.',
      tipEn: 'Drinking 8 glasses of water/day prevents kidney stones, maintains focus, and supports body metabolism.',
      citations: ['WHO Healthy Diet, 2024', 'Kemenkes RI Germas, 2020'],
      gradientLight: [Color(0xFFBAE6FD), Color(0xFFE0F2FE)],
      gradientDark: [Color(0xFF082F49), Color(0xFF0C4A6E)],
    ),
    _CampaignData(
      icon: Icons.directions_walk_outlined,
      title: 'Gerak Aktif Setiap Hari',
      titleEn: 'Stay Active Every Day',
      tip: '150 menit per minggu aktivitas fisik sedang (jalan cepat, bersepeda) menurunkan risiko penyakit jantung hingga 35%.',
      tipEn: '150 minutes per week of moderate physical activity (brisk walking, cycling) reduces heart disease risk by up to 35%.',
      citations: ['WHO PA Guidelines, 2020', 'Kemenkes RI Pedoman AktFisik, 2020'],
      gradientLight: [Color(0xFFA7F3D0), Color(0xFFD1FAE5)],
      gradientDark: [Color(0xFF064E3B), Color(0xFF065F46)],
    ),
    _CampaignData(
      icon: Icons.dark_mode_outlined,
      title: 'Tidur Berkualitas',
      titleEn: 'Quality Sleep',
      tip: '7–9 jam tidur per malam menjaga imunitas, kesehatan mental, dan mencegah risiko diabetes tipe 2 & hipertensi.',
      tipEn: '7–9 hours of sleep per night maintains immunity, mental health, and helps prevent type 2 diabetes & hypertension.',
      citations: ['WHO Mental Health, 2021', 'Kemenkes RI Germas Tidur, 2021'],
      gradientLight: [Color(0xFFDDD6FE), Color(0xFFEDE9FE)],
      gradientDark: [Color(0xFF2E1065), Color(0xFF4C1D95)],
    ),
    _CampaignData(
      icon: Icons.restaurant_outlined,
      title: 'Makan Seimbang',
      titleEn: 'Balanced Nutrition',
      tip: 'Konsumsi sayur dan buah ≥400g per hari. Ikuti panduan Isi Piringku: ½ piring sayur-buah, ¼ protein, ¼ karbohidrat.',
      tipEn: 'Consume ≥400g of vegetables and fruits per day. Follow My Plate guide: ½ plate veggies & fruits, ¼ protein, ¼ carbs.',
      citations: ['Kemenkes RI Isi Piringku, 2020', 'WHO Healthy Diet, 2023'],
      gradientLight: [Color(0xFFFDE68A), Color(0xFFFEF3C7)],
      gradientDark: [Color(0xFF451A03), Color(0xFF78350F)],
    ),
    _CampaignData(
      icon: Icons.medication,
      title: 'Bebas Rokok & Asap',
      titleEn: 'Smoke-Free Life',
      tip: 'Merokok meningkatkan risiko kanker paru 15–30×. Berhenti merokok memperbaiki kondisi paru hanya dalam 12 jam.',
      tipEn: 'Smoking increases lung cancer risk 15–30×. Quitting smoking begins improving lung function in just 12 hours.',
      citations: ['Kemenkes RI Tobacco Control, 2023', 'WHO Tobacco Fact Sheet, 2023'],
      gradientLight: [Color(0xFFFECDD3), Color(0xFFFFE4E6)],
      gradientDark: [Color(0xFF4C0519), Color(0xFF881337)],
    ),
  ];

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _campaignTimer?.cancel();
    _campaignTimer = null;
    _homeScrollController.dispose();
    super.dispose();
  }

  Future<void> _checkAndShowFirstTimeGuidance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasSeen = prefs.getBool('has_seen_home_guidance') ?? false;
      if (!hasSeen && mounted) {
        // Berikan jeda 700ms agar rendering frame awal selesai dan nyaman bagi mata user
        await Future.delayed(const Duration(milliseconds: 700));
        if (mounted) {
          _showGuidanceSheet();
        }
      }
    } catch (e) {
      debugPrint('Error checking first time guidance: $e');
    }
  }

  void _showGuidanceSheet() {
    final activity = context.read<ActivityProvider>();

    PanduanPenggunaSheet.tampilkan(
      context,
      onStepChanged: (step) {
        if (!_homeScrollController.hasClients) return;
        double targetOffset = 0.0;
        switch (step) {
          case 0:
            targetOffset = 0.0; // Puncak layar (Sambutan Nubi)
            break;
          case 1:
            targetOffset = 70.0; // Cincin Kalori & Catat Makanan
            break;
          case 2:
            targetOffset = 280.0; // Konsumsi Air Minum & Tombol (+)
            break;
          case 3:
            targetOffset = 390.0; // Langkah Kaki & Pedometer
            break;
          case 4:
            targetOffset = 520.0; // Catat Jam Tidur
            break;
          case 5:
            targetOffset = 650.0; // Artikel Kesehatan & Wawasan
            break;
          case 6:
            targetOffset = 0.0; // Kembali ke atas / Penutup
            break;
        }

        final maxScroll = _homeScrollController.position.maxScrollExtent;
        final clampedOffset = targetOffset.clamp(0.0, maxScroll);

        _homeScrollController.animateTo(
          clampedOffset,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOutCubic,
        );
      },
      onAddWaterQuick: () {
        if (!activity.addWater()) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(trPair(
                  'Batas minum tercapai atau sedang waktu puasa',
                  'Water limit reached or currently fasting')),
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(trPair(
                  '💧 1 Gelas air berhasil ditambahkan! (+250 ml)',
                  '💧 1 Glass of water added! (+250 ml)')),
              backgroundColor: const Color(0xFF0284C7),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      onOpenSleepLogger: () {
        _showSleepLoggerModal(context, activity);
      },
      onOpenFoodScan: () {
        Navigator.pushNamed(context, '/food-scan');
      },
      onOpenManualFood: () {
        _showManualFoodDialog(context);
      },
      onOpenAiChat: () {
        Navigator.pushNamed(context, '/ai-chat');
      },
    );
  }

  String _greetingText(BuildContext context) {
    final hour = DateTime.now().hour;
    if (hour < 12) return context.trPair('Selamat Pagi', 'Good Morning');
    if (hour < 17) return context.trPair('Selamat Siang', 'Good Afternoon');
    return context.trPair('Selamat Malam', 'Good Evening');
  }

  void _showManualFoodDialog(BuildContext context) {
    final activity = context.read<ActivityProvider>();
    final nameController = TextEditingController();
    final calController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(trPair('Catat Makanan', 'Log Meal'),
            style: const TextStyle(
                fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, '/input-manual-makanan');
              },
              icon: const Icon(Icons.restaurant_rounded, size: 18),
              label: Text(
                trPair(
                  'Rakit Piring, Gelas & Jajan Nusantara/Dunia',
                  'Visual Plate, Glass & Global Food Log',
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(trPair('atau input cepat', 'or quick entry'),
                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: trPair('Nama Makanan/Minuman', 'Food/Drink Name'),
                hintText: trPair('Misal: Nasi Goreng', 'e.g. Fried Rice'),
              ),
            ),
            const SizedBox(height: AppTokens.small),
            TextField(
              controller: calController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: trPair('Kalori (kkal)', 'Calories (kcal)'),
                hintText: trPair('Misal: 450', 'e.g. 450'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(trPair('Batal', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              final name = nameController.text.trim();
              final cal = int.tryParse(calController.text) ?? 0;
              if (name.isNotEmpty && cal > 0) {
                final success = activity.addFoodLog(name, cal);
                Navigator.pop(ctx);
                if (!success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(trPair(
                            'Gagal mencatat (sedang waktu puasa)',
                            'Failed to log (currently fasting)'))),
                  );
                }
              }
            },
            child: Text(trPair('Simpan', 'Save')),
          ),
        ],
      ),
    );
  }

  void _showCalorieDetails(
    BuildContext context,
    double bmi,
    int consumed,
    int burned,
    int targetBmr,
    int remaining,
  ) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return Consumer<ActivityProvider>(
          builder: (ctx, activity, child) {
            final foodLogs = activity.foodLogs;
            final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
            final exerciseLogs = activity.history
                .where(
                    (r) => DateFormat('yyyy-MM-dd').format(r.date) == todayStr)
                .toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.75,
              maxChildSize: 0.95,
              minChildSize: 0.5,
              builder: (sheetCtx, scrollController) {
                return Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 20,
                        spreadRadius: 5,
                      )
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(top: 12, bottom: 8),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .dividerColor
                              .withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
                          children: [
                            Text(
                              DateFormat('EEEE, d MMMM yyyy',
                                      AppL10n.isEnglish ? 'en_US' : 'id_ID')
                                  .format(DateTime.now()),
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: AppTypography.h2Weight,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                            ),
                            const SizedBox(height: AppTokens.large),
                            // Health Score Card
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: 0.1),
                                    Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: 0.05),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(ComponentSpec.cardRadius),
                                border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.1),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        width: 80,
                                        height: 80,
                                        child: CircularProgressIndicator(
                                          value: activity.healthScore / 100,
                                          strokeWidth: 8,
                                          backgroundColor: Theme.of(context)
                                              .colorScheme
                                              .primary
                                              .withValues(alpha: 0.1),
                                          valueColor: AlwaysStoppedAnimation(
                                              Theme.of(context).colorScheme.primary),
                                        ),
                                      ),
                                      Text(
                                        '${activity.healthScore}',
                                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                              fontWeight: FontWeight.w900,
                                              color: Theme.of(context).colorScheme.primary,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          trPair('/100 Poin', '/100 Points'),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: Theme.of(context).hintColor,
                                          ),
                                        ),
                                        Text(
                                          tr(activity.healthScoreLabel),
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        FilledButton.icon(
                                          onPressed: () {
                                            Navigator.pop(sheetCtx);
                                            HealthShowcaseShareModal.show(
                                                context, activity);
                                          },
                                          style: FilledButton.styleFrom(
                                            visualDensity: VisualDensity.compact,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 6),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                          icon: const Icon(Icons.share_rounded,
                                              size: 14),
                                          label: Text(
                                            trPair('Pamerkan Skor',
                                                'Showcase Score'),
                                            style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppTokens.large),
                            _SectionHeader(
                              title: trPair(
                                  'Statistik & Target', 'Stats & Targets'),
                              icon: Icons.analytics_outlined,
                            ),
                            const SizedBox(height: AppTokens.medium),
                            _TargetRow(
                              label: trPair('Kalori Masuk', 'Calories In'),
                              icon: Icons.restaurant,
                              achieved: activity.calorieConsumed,
                              target: activity.calorieTarget,
                              unit: trPair('kkal', 'kcal'),
                              color: Colors.orange,
                            ),
                            _TargetRow(
                              label:
                                  trPair('Kalori Terbakar', 'Calories Burned'),
                              icon: Icons.local_fire_department,
                              achieved: activity.caloriesBurned,
                              target: 300,
                              unit: trPair('kkal', 'kcal'),
                              color: Colors.red,
                            ),
                            _TargetRow(
                              label: trPair('Langkah Kaki', 'Steps'),
                              icon: Icons.directions_walk,
                              achieved: activity.steps,
                              target: activity.stepTarget,
                              unit: trPair('langkah', 'steps'),
                              color: Colors.blue,
                            ),
                            _TargetRow(
                              label: trPair('Air Minum', 'Water Intake'),
                              icon: Icons.water_drop,
                              achieved: activity.waterGlasses,
                              target: activity.waterTarget,
                              unit: trPair('gelas', 'glasses'),
                              color: Colors.cyan,
                            ),
                            const SizedBox(height: AppTokens.large),
                            _SectionHeader(
                              title: trPair(
                                  'Olahraga Hari Ini', "Today's Workouts"),
                              icon: Icons.fitness_center_outlined,
                            ),
                            const SizedBox(height: AppTokens.small),
                            if (exerciseLogs.isEmpty)
                              _EmptyState(
                                  text: trPair('Belum ada olahraga hari ini',
                                      'No workouts recorded today'),
                                  icon: Icons.directions_walk)
                            else
                              ...exerciseLogs.map((r) => _ActivityListTile(
                                    title: tr(r.type),
                                    subtitle:
                                        '${(r.durationSeconds / 60).round()} min • ${r.distanceKm > 0 ? '${r.distanceKm.toStringAsFixed(2)} km' : trPair('${r.steps} langkah', '${r.steps} steps')}',
                                    value: trPair(
                                        '${r.calories} kkal', '${r.calories} kcal'),
                                    icon: r.type.contains('Lari')
                                        ? Icons.directions_run
                                        : (r.type.contains('Jalan')
                                            ? Icons.directions_walk
                                            : Icons.fitness_center),
                                  )),
                            const SizedBox(height: AppTokens.large),
                            _SectionHeader(
                              title: trPair(
                                  'Makanan & Minuman', 'Food & Drinks'),
                              icon: Icons.restaurant_menu_outlined,
                            ),
                            const SizedBox(height: AppTokens.small),
                            if (foodLogs.isEmpty)
                              _EmptyState(
                                  text: trPair('Belum ada makanan tercatat',
                                      'No meals logged yet'),
                                  icon: Icons.restaurant_menu)
                            else
                              ...foodLogs.map((f) => _ActivityListTile(
                                    title: f.foodName,
                                    subtitle: f.time,
                                    value: trPair(
                                        '${f.calories} kkal', '${f.calories} kcal'),
                                    icon: Icons.restaurant,
                                  )),
                            const SizedBox(height: AppTokens.large),
                            ElevatedButton(
                              onPressed: () {
                                if (mounted) {
                                  Navigator.pop(context);
                                  Navigator.pushNamed(context, '/monthly-health');
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, ComponentSpec.btnHeight),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(ComponentSpec.btnRadiusClean)),
                                elevation: 0,
                              ),
                              child: Text(
                                trPair('Lihat Laporan Bulanan',
                                    'View Monthly Report'),
                                style: const TextStyle(
                                    fontSize: AppTypography.buttonSize,
                                    fontWeight: AppTypography.buttonWeight),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _showNotifications(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Consumer<ActivityProvider>(
          builder: (context, activity, child) {
            final now = DateTime.now();
            List<Widget> messages = [];

            // Evaluasi Kalori Harian Masuk
            if (activity.calorieConsumed == 0) {
              messages.add(_buildNotificationTile(
                context,
                trPair('Belum Ada Kalori Harian Masuk',
                    'No Daily Calories Logged Yet'),
                trPair(
                    'Hari ini belum ada makanan atau kalori yang masuk (0 kkal). Yuk catat makananmu lewat Scan Makanan atau Input Manual.',
                    'No food or calories have been logged today (0 kcal). Log a meal via Food Scan or Manual Input.'),
                AppColors.accent,
              ));
            }

            // Evaluasi Langkah Harian
            if (activity.steps == 0 && now.hour >= 9) {
              messages.add(_buildNotificationTile(
                context,
                trPair('Belum Ada Langkah Kaki Hari Ini',
                    'No Steps Recorded Today'),
                trPair(
                    'Langkahmu masih 0 dari target ${activity.stepTarget} langkah. Jalan santai 5–10 menit untuk mulai menyalakan streak!',
                    'Your steps are still 0 of ${activity.stepTarget} target. Take a 5–10 min walk to kick off your daily streak!'),
                const Color(0xFF0EA5E9),
              ));
            } else if (now.hour >= 17 &&
                activity.steps < (activity.stepTarget * 0.4).round()) {
              messages.add(_buildNotificationTile(
                context,
                trPair('Progres Langkah Masih Rendah', 'Step Goal Needs a Boost'),
                trPair(
                    'Baru ${activity.steps} / ${activity.stepTarget} langkah hari ini. Sempatkan jalan sore biar target harian aman.',
                    'Currently at ${activity.steps} / ${activity.stepTarget} steps today. Add an evening walk to hit your daily goal.'),
                const Color(0xFF0EA5E9),
              ));
            }

            // Evaluasi Air
            final waterMilestones = {9: 1, 12: 3, 15: 5, 18: 7, 21: 8};
            for (var entry in waterMilestones.entries) {
              if (now.hour >= entry.key) {
                final expected =
                    (activity.waterTarget * (entry.value / 8.0)).ceil();
                if (activity.waterGlasses < expected) {
                  messages.add(_buildNotificationTile(
                    context,
                    trPair('Kurang Minum Air', 'Low Water Intake'),
                    trPair(
                        'Waktu sudah jam ${entry.key}:00, tapi kamu baru minum ${activity.waterGlasses} dari $expected gelas.',
                        'It is already ${entry.key}:00, and you have only had ${activity.waterGlasses} of $expected glasses.'),
                    Theme.of(context).extension<AppThemeExtension>()?.info ??
                        AppColors.info,
                  ));
                  break;
                }
              }
            }

            // Evaluasi Tidur
            if (activity.todaySleepRecord == null && now.hour >= 8) {
              messages.add(_buildNotificationTile(
                context,
                trPair('Catatan Tidur Belum Diisi', 'Sleep Log Missing'),
                trPair(
                    'Catat durasi tidurmu semalam agar analisis pemulihan & streak kesehatan harian makin akurat.',
                    'Log last night\'s sleep so your recovery analysis & daily health streak stay accurate.'),
                AppColors.sleep,
              ));
            }

            // Evaluasi Olahraga
            if (activity.caloriesBurned == 0 && now.hour >= 18) {
              messages.add(_buildNotificationTile(
                context,
                trPair('Belum Olahraga Penuh', 'No Workout Yet'),
                trPair(
                    'Hari sudah sore/malam dan kamu belum melakukan aktivitas olahraga hari ini.',
                    'It is already late in the day and you have not logged any workout today.'),
                Theme.of(context).extension<AppThemeExtension>()?.warning ??
                    AppColors.warning,
              ));
            } else if (activity.caloriesBurned == 0 && now.hour >= 9) {
              messages.add(_buildNotificationTile(
                context,
                trPair('Yuk Gerak Sejenak!', "Let's Move a Bit!"),
                trPair(
                    'Belum ada aktivitas tercatat hari ini. Coba sempatkan 10-15 menit untuk badan lebih segar.',
                    'No activity logged today yet. Try taking 10-15 minutes to move for a fresher body.'),
                Theme.of(context).extension<AppThemeExtension>()?.warning ??
                    AppColors.warning,
              ));
            }

            // Evaluasi Streak Harian
            final streak = activity.healthStreak;
            if (!streak.isTodayQualified && now.hour >= 19) {
              messages.add(_buildNotificationTile(
                context,
                trPair('Jaga Streak Harianmu!', 'Protect Your Daily Streak!'),
                trPair(
                    'Baru ${streak.metPillarsCount}/${streak.pillars.length} pilar tercapai hari ini (min. ${streak.requiredPillarsCount} pilar untuk streak ${streak.currentStreak + 1} hari).',
                    'Completed ${streak.metPillarsCount}/${streak.pillars.length} pillars today (min. ${streak.requiredPillarsCount} pillars for a ${streak.currentStreak + 1}-day streak).'),
                const Color(0xFFF97316),
              ));
            }

            return SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.only(
                  left: AppTokens.medium,
                  right: AppTokens.medium,
                  top: AppTokens.medium,
                  bottom: MediaQuery.of(context).padding.bottom + AppTokens.medium,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trPair('Notifikasi', 'Notifications'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: AppTypography.h2Weight,
                          ),
                    ),
                    const SizedBox(height: AppTokens.medium),
                    if (messages.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            trPair(
                                'Kamu Hebat! Semua target tercapai sejauh ini.',
                                'Great Job! All targets are on track so far.'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: AppTypography.body2Weight,
                                ),
                          ),
                        ),
                      )
                    else
                      ...messages,
                    const SizedBox(height: AppTokens.medium),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(ComponentSpec.btnRadiusClean)),
                        ),
                        child: Text(
                          trPair('Tutup', 'Close'),
                          style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: AppTypography.buttonWeight),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildNotificationTile(BuildContext context, String title, String subtitle, Color defaultColor) {
    return Column(
      children: [
        ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: defaultColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(ComponentSpec.cardRadius - 2),
            ),
            child: Icon(
              Icons.warning_amber_outlined,
              size: 22,
              color: defaultColor,
            ),
          ),
          title: Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).textTheme.titleMedium?.color)),
          subtitle: Text(subtitle,
              style: TextStyle(
                  color: Theme.of(context).textTheme.bodyMedium?.color)),
          contentPadding: EdgeInsets.zero,
        ),
        const Divider(height: AppTokens.medium),
      ],
    );
  }

  DateTime _parseSummaryDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return DateTime.now();
    return DateTime.tryParse(trimmed) ?? DateTime.now();
  }

  void _showDailyDetail(
    BuildContext context,
    DailySummary summary,
    ActivityProvider activity,
    NumberFormat formatter,
  ) {
    final dateParse = _parseSummaryDate(summary.date);
    final labelDate = DateFormat(
            'EEEE, d MMMM yyyy', AppL10n.isEnglish ? 'en_US' : 'id_ID')
        .format(dateParse);

    // Health score
    final effectiveTarget = activity.stepTarget > 0 ? activity.stepTarget : 10000;
    final waterScore = (summary.waterGlasses / 8).clamp(0.0, 1.0);
    final stepsScore = (summary.steps / effectiveTarget).clamp(0.0, 1.0);
    final overallScore = ((waterScore + stepsScore) / 2 * 100).round();

    String status;
    Color statusColor;
    if (overallScore >= 75) {
      status = trPair('Hari yang Aktif!', 'Active Day!');
      statusColor = AppColors.success;
    } else if (overallScore >= 50) {
      status = trPair('Cukup Aktif', 'Moderately Active');
      statusColor = AppColors.warning;
    } else {
      status = trPair('Kurang Aktif', 'Less Active');
      statusColor = AppColors.error;
    }

    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        builder: (ctx, scroll) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      labelDate,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: AppTypography.h2Weight,
                            color: Theme.of(context).textTheme.titleLarge?.color,
                          ),
                    ),
                    const SizedBox(height: AppTokens.medium),
                    // Health score banner
                    Container(
                      padding: const EdgeInsets.all(ComponentSpec.cardPadding),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(ComponentSpec.cardRadius),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            '$overallScore',
                            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  color: statusColor,
                                ),
                          ),
                          const SizedBox(width: AppTokens.small),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                trPair('/100 Poin', '/100 Points'),
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: AppTypography.captionSize,
                                ),
                              ),
                              Text(
                                status,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: AppTypography.h3Weight,
                                  fontSize: AppTypography.h3Size,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTokens.medium),
                    Text(
                      trPair('Statistik Harian', 'Daily Statistics'),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: AppTypography.h3Weight,
                          ),
                    ),
                    const SizedBox(height: AppTokens.small),
                    Row(
                      children: [
                        Expanded(
                          child: _buildDailyDetailTile(
                            context: context,
                            icon: Icons.directions_walk_rounded,
                            iconColor: AppColors.sleep,
                            label: trPair('Langkah Kaki', 'Steps'),
                            value: trPair(
                                '${formatter.format(summary.steps)} lgh',
                                '${formatter.format(summary.steps)} steps'),
                            target: trPair(
                                'Target ${formatter.format(effectiveTarget)}',
                                'Target ${formatter.format(effectiveTarget)}'),
                            progress: (summary.steps / effectiveTarget).clamp(0.0, 1.0),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildDailyDetailTile(
                            context: context,
                            icon: Icons.local_fire_department_rounded,
                            iconColor: const Color(0xFFF97316),
                            label: trPair('Kalori Terbakar', 'Calories Burned'),
                            value: trPair(
                                '${formatter.format(summary.caloriesBurned)} kkal',
                                '${formatter.format(summary.caloriesBurned)} kcal'),
                            target: trPair(
                                'Target 300 kkal', 'Target 300 kcal'),
                            progress: (summary.caloriesBurned / 300).clamp(0.0, 1.0),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _buildDailyDetailTile(
                            context: context,
                            icon: Icons.water_drop_rounded,
                            iconColor: const Color(0xFF0EA5E9),
                            label: trPair('Air Minum', 'Water Intake'),
                            value: trPair('${summary.waterGlasses} gelas',
                                '${summary.waterGlasses} glasses'),
                            target: trPair('Target 8 gelas', 'Target 8 glasses'),
                            progress: (summary.waterGlasses / 8).clamp(0.0, 1.0),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildDailyDetailTile(
                            context: context,
                            icon: Icons.restaurant_rounded,
                            iconColor: const Color(0xFF10B981),
                            label: trPair('Kalori Masuk', 'Calories In'),
                            value: trPair(
                                '${formatter.format(summary.caloriesConsumed)} kkal',
                                '${formatter.format(summary.caloriesConsumed)} kcal'),
                            target: trPair(
                                'Target 2.100 kkal', 'Target 2,100 kcal'),
                            progress: (summary.caloriesConsumed / 2100).clamp(0.0, 1.0),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.medium),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/monthly-health');
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Theme.of(context).colorScheme.primary),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(ComponentSpec.btnRadiusClean)),
                        ),
                        child: Text(
                          trPair(
                              'Lihat Laporan Bulanan', 'View Monthly Report'),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: AppTypography.buttonWeight,
                            fontSize: AppTypography.buttonSize,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDailyDetailTile({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String target,
    required double progress,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${(progress * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                fontFamily: 'Poppins',
                color: Theme.of(context).textTheme.titleLarge?.color,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.color
                  ?.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: iconColor.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(iconColor),
              minHeight: 5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            target,
            style: TextStyle(
              fontSize: 9.5,
              color: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.color
                  ?.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyMetricRow({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String unit,
  }) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Icon(icon, size: 11, color: iconColor),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.color
                  ?.withValues(alpha: 0.75),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFamily: 'Poppins',
                color: Theme.of(context).textTheme.titleSmall?.color,
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 2.5),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.color
                      ?.withValues(alpha: 0.65),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final activity = context.watch<ActivityProvider>();
    final formatter = NumberFormat('#,###', isEn ? 'en_US' : 'id_ID');

    final calorieConsumed = activity.calorieConsumed;
    final calorieTarget = activity.calorieTarget;
    final waterConsumed = activity.waterGlasses;
    final waterTarget = activity.waterTarget;
    final stepsToday = activity.steps;
    final stepsTarget = activity.stepTarget;
    final calBurned = activity.caloriesBurned;
    final bmi = activity.bmi;
    final currentDate = activity.currentDateFormatted;

    final totalAllowed = calorieTarget + calBurned;
    final remainingCal = (totalAllowed - calorieConsumed) > 0
        ? (totalAllowed - calorieConsumed)
        : 0;

    final safeTotalAllowed = totalAllowed > 0 ? totalAllowed : 2100;
    final safeWaterTarget = waterTarget > 0 ? waterTarget : 8;
    final safeStepsTarget = stepsTarget > 0 ? stepsTarget : 10000;

    final calProgress = (calorieConsumed / safeTotalAllowed).clamp(0.0, 1.0);
    final waterProgress = (waterConsumed / safeWaterTarget).clamp(0.0, 1.0);
    final stepsProgress = (stepsToday / safeStepsTarget).clamp(0.0, 1.0);

    if (activity.hasPendingStreakCelebration) {
      final event = activity.consumePendingStreakCelebration();
      if (event != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          StreakCelebrationDialog.show(
            context,
            event: event,
            streak: activity.healthStreak,
            activity: activity,
          );
        });
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        onRefresh: () async {
          await context.read<ActivityProvider>().refresh();
        },
        child: CustomScrollView(
          controller: _homeScrollController,
          physics: const ClampingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Container(
                color: Theme.of(context).scaffoldBackgroundColor,
                padding: EdgeInsets.fromLTRB(
                  20,
                  MediaQuery.paddingOf(context).top + 16,
                  20,
                  16,
                ),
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
                              Text(
                                _greetingText(context),
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      fontWeight: AppTypography.body2Weight,
                                      color: Theme.of(context).textTheme.bodyMedium?.color,
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      activity.userName,
                                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                            fontSize: 26,
                                            fontWeight: FontWeight.w800,
                                            fontFamily: 'Poppins',
                                            color: Theme.of(context).textTheme.titleLarge?.color,
                                            letterSpacing: -0.5,
                                            height: 1.2,
                                          ) ??
                                          const TextStyle(
                                            fontSize: 26,
                                            fontWeight: FontWeight.w800,
                                            fontFamily: 'Poppins',
                                            letterSpacing: -0.5,
                                            height: 1.2,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (activity.mbti != null && activity.mbti!.trim().isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () => Navigator.pushNamed(context, '/tes-mbti'),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Theme.of(context).colorScheme.primary,
                                              Theme.of(context).colorScheme.secondary,
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                                  .withValues(alpha: 0.3),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Text(
                                              '🧠 ',
                                              style: TextStyle(fontSize: 10),
                                            ),
                                            Text(
                                              activity.mbti!.toUpperCase(),
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                fontFamily: 'Poppins',
                                                color: Colors.white,
                                                letterSpacing: 0.6,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap: _showGuidanceSheet,
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface,
                                  borderRadius: BorderRadius.circular(ComponentSpec.cardRadius - 2),
                                  border: Border.all(
                                    color: Theme.of(context).dividerColor.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Icon(
                                  Icons.help_outline_rounded,
                                  size: 21,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 44,
                              height: 44,
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(ComponentSpec.cardRadius - 2),
                                border: Border.all(
                                  color: Theme.of(context).dividerColor.withValues(alpha: 0.08),
                                ),
                              ),
                              child: Image.asset(
                                'assets/images/logo_brin.webp',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.health_and_safety_outlined,
                                  size: 20,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => _showNotifications(context),
                              child: Stack(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.surface,
                                      borderRadius: BorderRadius.circular(ComponentSpec.cardRadius - 2),
                                      border: Border.all(
                                        color: AppColors.borderColor(context),
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.notifications_outlined,
                                      size: 22,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).colorScheme.secondary,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Theme.of(context).colorScheme.surface,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.small),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            currentDate,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ),
                        const SizedBox(width: AppTokens.rowGap),
                        WarmClinicalStatusPill.normal(
                          label: 'BMI ${bmi.toStringAsFixed(1)}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (_showBatteryBanner) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.amber.shade700.withValues(alpha: 0.15),
                            Colors.orange.shade800.withValues(alpha: 0.08),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.amber.shade600.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade600.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.bolt_rounded, color: Colors.amber, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  context.trPair('Latar Belakang Dibatasi',
                                      'Background Restricted'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  context.trPair(
                                      'Aktifkan proteksi baterai agar langkah tidak terhenti.',
                                      'Allow background battery usage so step counting keeps running.'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Theme.of(context).textTheme.bodySmall?.color,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () async {
                              await BatteryOptimizationService.showOptimizationDialog(context);
                              _checkBatteryOptimization();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade700,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                context.trPair('Atur', 'Setup'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () async {
                              await BatteryOptimizationService.dismissBanner();
                              if (mounted) setState(() => _showBatteryBanner = false);
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  // Calorie Ring Card
                  GestureDetector(
                    onTap: () => _showCalorieDetails(
                      context,
                      bmi,
                      calorieConsumed,
                      calBurned,
                      calorieTarget,
                      remainingCal,
                    ),
                    child: _GradientCard(
                      colors: Theme.of(context)
                              .extension<AppThemeExtension>()
                              ?.gradientCard ??
                          AppColors.gradientCard,
                      child: Row(
                        children: [
                          RingProgress(
                            size: 130,
                            strokeWidth: 14,
                            progress: calProgress,
                            color: AppColors.primary,
                            gradient: AppColors.gradientPrimary,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '$calorieConsumed',
                                      maxLines: 1,
                                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            fontFeatures: const [FontFeature.tabularFigures()],
                                            color: Theme.of(context).textTheme.titleLarge?.color,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    context.trPair('kkal', 'kcal'),
                                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                          fontWeight: FontWeight.w500,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.trPair(
                                      'Kalori Hari Ini', "Today's Calories"),
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        fontWeight: AppTypography.h3Weight,
                                      ),
                                ),
                                const SizedBox(height: AppTokens.rowGap),
                                _CalStat(
                                  color: Theme.of(context)
                                          .extension<AppThemeExtension>()
                                          ?.success ??
                                      AppColors.success,
                                  label: context.trPair('Tersisa', 'Remaining'),
                                  value: context.trPair(
                                      '$remainingCal kkal', '$remainingCal kcal'),
                                ),
                                Divider(
                                  height: 12,
                                  thickness: 1,
                                  color: AppColors.borderColor(context),
                                ),
                                _CalStat(
                                  color: Theme.of(context).colorScheme.primary,
                                  label: context.trPair('Masuk', 'Consumed'),
                                  value: context.trPair('$calorieConsumed kkal',
                                      '$calorieConsumed kcal'),
                                ),
                                Divider(
                                  height: 12,
                                  thickness: 1,
                                  color: AppColors.borderColor(context),
                                ),
                                _CalStat(
                                  color: Theme.of(context)
                                          .extension<AppThemeExtension>()
                                          ?.warning ??
                                      AppColors.warning,
                                  label: context.trPair('Terbakar', 'Burned'),
                                  value: context.trPair(
                                      '$calBurned kkal', '$calBurned kcal'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.large),
                  // Stats row — auto-fit responsive grid & staggered entrance
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final waterCard = WarmClinicalEntrance(
                        index: 0,
                        child: StatCard(
                          icon: Icons.water_drop_outlined,
                          label: context.trPair('Air Minum', 'Water'),
                          value: '$waterConsumed/$waterTarget',
                          unit: context.trPair('gls', 'gls'),
                          gradientColors: const [AppColors.hydration, AppColors.hydration],
                          wrapExpanded: false,
                        ),
                      );
                      final stepsCard = WarmClinicalEntrance(
                        index: 1,
                        child: StatCard(
                          icon: Icons.directions_walk_outlined,
                          label: context.trPair('Langkah', 'Steps'),
                          value: formatter.format(stepsToday),
                          unit: context.trPair('langkah', 'steps'),
                          gradientColors: const [AppColors.success, AppColors.success],
                          wrapExpanded: false,
                        ),
                      );
                      final burnedCard = WarmClinicalEntrance(
                        index: 2,
                        child: StatCard(
                          icon: Icons.local_fire_department_outlined,
                          label: context.trPair('Terbakar', 'Burned'),
                          value: formatter.format(calBurned),
                          unit: context.trPair('kkal', 'kcal'),
                          gradientColors: const [AppColors.energy, AppColors.energy],
                          wrapExpanded: false,
                        ),
                      );

                      if (constraints.maxWidth < 340) {
                        return Column(
                          children: [
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: waterCard),
                                  const SizedBox(width: AppTokens.small),
                                  Expanded(child: stepsCard),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppTokens.small),
                            burnedCard,
                          ],
                        );
                      }

                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: waterCard),
                            const SizedBox(width: AppTokens.small),
                            Expanded(child: stepsCard),
                            const SizedBox(width: AppTokens.small),
                            Expanded(child: burnedCard),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppTokens.large),

                  // ── 1. Catat Jam Tidur Card ──
                  WarmClinicalEntrance(
                    index: 3,
                    child: _SleepLogQuickCard(
                      onTap: () => _showSleepLoggerModal(context, activity),
                    ),
                  ),
                  const SizedBox(height: AppTokens.rowGap),

                  // ── 2. Kesehatan Komposit Card ──
                  WarmClinicalEntrance(
                    index: 4,
                    child: _CompositeHealthCard(
                      compositeScore: activity.currentCompositeScore,
                      trend: activity.compositeTrend,
                      points: activity.healthTrajectoryPoints,
                      onTap: () => Navigator.pushNamed(context, '/health-trends'),
                    ),
                  ),
                  const SizedBox(height: AppTokens.large),

                  // ── 2B. Streak & Pamer Skor Harian ──
                  StreakOverviewCard(
                    streak: activity.healthStreak,
                    onShowcasePressed: () =>
                        HealthShowcaseShareModal.show(context, activity),
                    onChecklistTap: () => _showCalorieDetails(
                      context,
                      bmi,
                      calorieConsumed,
                      calBurned,
                      calorieTarget,
                      remainingCal,
                    ),
                  ),
                  const SizedBox(height: AppTokens.large),

                  // ── 3. Evaluasi Harian AI (Daily Briefing) ──
                  const _DailyAiHealthBriefingCard(),

                  // ── 4. Widget Asisten SEHATI-AI Nubi (Berganti Otomatis) ──
                  const NubiMascotCard(),
                  const SizedBox(height: AppTokens.medium),

                  // Water section
                  _SectionHeader(
                    title: context.trPair('Konsumsi Air', 'Water Intake'),
                    icon: Icons.water_drop_outlined,
                  ),
                  _GradientCard(
                    colors: Theme.of(context)
                            .extension<AppThemeExtension>()
                            ?.gradientCard ??
                        AppColors.gradientCard,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 2,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        context.trPair('$waterConsumed gelas',
                                            '$waterConsumed glasses'),
                                        style: TextStyle(
                                          fontSize: AppTypography.h1Size,
                                          fontWeight: AppTypography.h1Weight,
                                          color: Theme.of(context)
                                              .extension<AppThemeExtension>()
                                              ?.info ??
                                          AppColors.info,
                                          fontFamily: 'Poppins',
                                        ),
                                      ),
                                      Text(
                                        context.trPair(
                                            'dari $waterTarget gelas/hari',
                                            'of $waterTarget glasses/day'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              fontWeight:
                                                  AppTypography.body2Weight,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppTokens.small),
                                  WarmClinicalProgressBar(
                                    value: waterProgress,
                                    color: AppColors.hydration,
                                    height: 8,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest
                                    .withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(ComponentSpec.cardRadius - 2),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: () => activity.removeWater(),
                                    icon: const Icon(Icons.remove, size: 20),
                                    visualDensity: VisualDensity.compact,
                                    tooltip:
                                        context.trPair('Kurangi', 'Decrease'),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 20,
                                    color: Theme.of(context)
                                        .dividerColor
                                        .withValues(alpha: 0.2),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      if (!activity.addWater()) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(trPair(
                                                'Batas minum tercapai atau sedang waktu puasa',
                                                'Water limit reached or currently fasting')),
                                            duration: const Duration(seconds: 2),
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.add, size: 20),
                                    visualDensity: VisualDensity.compact,
                                    tooltip: context.trPair('Tambah', 'Add'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTokens.small),
                        Text(
                          context.trPair(
                              'Tap + untuk menambah, - untuk mengurangi',
                              'Tap + to add, - to reduce'),
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.medium),
                  // Steps section
                  _SectionHeader(
                    title: context.trPair('Langkah Kaki', 'Steps'),
                    icon: Icons.directions_walk_outlined,
                  ),
                  _GradientCard(
                    colors: Theme.of(context)
                            .extension<AppThemeExtension>()
                            ?.gradientCard ??
                        AppColors.gradientCard,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                formatter.format(stepsToday),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineLarge
                                    ?.copyWith(
                                      fontWeight: AppTypography.h1Weight,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: Theme.of(context)
                                              .extension<AppThemeExtension>()
                                              ?.success ??
                                          AppColors.success,
                                      fontFamily: 'Poppins',
                                    ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                context.trPair(
                                    '/ ${formatter.format(stepsTarget)} langkah',
                                    '/ ${formatter.format(stepsTarget)} steps'),
                                maxLines: 1,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      fontWeight: AppTypography.body2Weight,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppTokens.small),
                        WarmClinicalProgressBar(
                          value: stepsProgress,
                          color: AppColors.success,
                          height: 10,
                        ),
                        const SizedBox(height: AppTokens.small),
                        Text(
                          context.trPair(
                              '${(stepsProgress * 100).round()}% dari target harian',
                              '${(stepsProgress * 100).round()}% of daily goal'),
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              TextButton.icon(
                                onPressed: () {
                                  activity.requestActivityPermissions();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(trPair(
                                          'Pedometer di-refresh',
                                          'Pedometer refreshed')),
                                      duration: const Duration(seconds: 1),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.refresh, size: 18),
                                label: const Text('Refresh'),
                              ),
                              TextButton.icon(
                                onPressed: () => Navigator.pushNamed(
                                    context, '/step-calculator'),
                                icon: const Icon(Icons.calculate, size: 18),
                                label: Text(
                                    context.trPair('Kalkulator', 'Calculator')),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.medium),
                  // Articles
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: _SectionHeader(
                          title: context.trPair(
                              'Artikel Kesehatan', 'Health Articles'),
                          icon: Icons.menu_book_outlined,
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            useSafeArea: true,
                            isScrollControlled: true,
                            backgroundColor:
                                Theme.of(context).scaffoldBackgroundColor,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(20),
                              ),
                            ),
                            builder: (sheetCtx) => DraggableScrollableSheet(
                              initialChildSize: 0.72,
                              minChildSize: 0.45,
                              maxChildSize: 0.92,
                              expand: false,
                              builder: (_, scrollCtrl) => Column(
                                children: [
                                  const SizedBox(height: 10),
                                  Container(
                                    width: 40,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: Theme.of(sheetCtx)
                                          .dividerColor
                                          .withValues(alpha: 0.3),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        20, 14, 20, 10),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            sheetCtx.trPair(
                                              'Semua Artikel Kesehatan',
                                              'All Health Articles',
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              fontFamily: 'Poppins',
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: GridView.builder(
                                      controller: scrollCtrl,
                                      padding: EdgeInsets.fromLTRB(
                                        16,
                                        4,
                                        16,
                                        MediaQuery.paddingOf(sheetCtx).bottom +
                                            24,
                                      ),
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        mainAxisSpacing: 12,
                                        crossAxisSpacing: 10,
                                        mainAxisExtent: 196,
                                      ),
                                      itemCount: _articles.length,
                                      itemBuilder: (_, i) => ArticleCard(
                                        article: _articles[i],
                                        inGrid: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.primary,
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          context.trPair('Lihat Semua', 'See All'),
                          style: TextStyle(
                            fontSize: AppTypography.buttonSize,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: AppTypography.buttonWeight,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.small),
                  SizedBox(
                    height: 180,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _articles.length,
                      itemBuilder: (context, i) =>
                          ArticleCard(article: _articles[i]),
                    ),
                  ),
                  const SizedBox(height: AppTokens.medium),
                  // History section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: _SectionHeader(
                          title: context.trPair('Riwayat Harian', 'Daily History'),
                          icon: Icons.calendar_today_outlined,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(context, '/monthly-health'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                          ),
                          child: Text(
                            context.trPair('Laporan Bulanan', 'Monthly Report'),
                            style: TextStyle(
                              fontSize: AppTypography.captionSize,
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: AppTypography.captionWeight,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.small),
                  activity.dailySummariesWithToday.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppTokens.medium),
                          child: Text(
                            context.trPair('Belum ada riwayat harian.',
                                'No daily history yet.'),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontWeight: AppTypography.body2Weight,
                                ),
                          ),
                        )
                      : SizedBox(
                          height: 195,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: activity.dailySummariesWithToday.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, i) {
                              final summary = activity.dailySummariesWithToday[i];
                              final dateParse = _parseSummaryDate(summary.date);
                              final labelDate = DateFormat(
                                      'dd MMM', isEn ? 'en_US' : 'id_ID')
                                  .format(dateParse);
                              final todayKey =
                                  DateFormat('yyyy-MM-dd').format(DateTime.now());
                              final dayName = summary.date == todayKey
                                  ? context.trPair('Hari Ini', 'Today')
                                  : DateFormat(
                                          'EEEE', isEn ? 'en_US' : 'id_ID')
                                      .format(dateParse);

                              final String statusText;
                              final Color statusColor;
                              if (summary.steps >= 6000 || summary.caloriesBurned >= 200) {
                                statusText = context.trPair('Aktif', 'Active');
                                statusColor = const Color(0xFF10B981);
                              } else if (summary.steps >= 2000 || summary.caloriesBurned >= 80) {
                                statusText = context.trPair('Cukup', 'Fair');
                                statusColor = AppColors.hydration;
                              } else {
                                statusText = context.trPair('Santai', 'Light');
                                statusColor = const Color(0xFFF59E0B);
                              }

                              return GestureDetector(
                                onTap: () => _showDailyDetail(
                                    context, summary, activity, formatter),
                                child: Container(
                                  width: 215,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.03),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                    border: Border.all(
                                      color: Theme.of(context)
                                          .dividerColor
                                          .withValues(alpha: 0.09),
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                labelDate,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                  fontFamily: 'Poppins',
                                                  color: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium
                                                      ?.color,
                                                ),
                                              ),
                                              Text(
                                                dayName,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.color
                                                      ?.withValues(alpha: 0.7),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7, vertical: 2.5),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(
                                                color: statusColor.withValues(alpha: 0.25),
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Text(
                                              statusText,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: statusColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Divider(
                                        height: 1,
                                        color: Theme.of(context)
                                            .dividerColor
                                            .withValues(alpha: 0.07),
                                      ),
                                      const SizedBox(height: 8),
                                      _buildDailyMetricRow(
                                        context: context,
                                        icon: Icons.directions_walk_rounded,
                                        iconColor: AppColors.sleep,
                                        label:
                                            context.trPair('Langkah', 'Steps'),
                                        value: formatter.format(summary.steps),
                                        unit: context.trPair('langkah', 'steps'),
                                      ),
                                      const SizedBox(height: 5),
                                      _buildDailyMetricRow(
                                        context: context,
                                        icon: Icons.local_fire_department_rounded,
                                        iconColor: const Color(0xFFF97316),
                                        label: context.trPair(
                                            'Terbakar', 'Burned'),
                                        value: formatter.format(summary.caloriesBurned),
                                        unit: context.trPair('kkal', 'kcal'),
                                      ),
                                      const SizedBox(height: 5),
                                      _buildDailyMetricRow(
                                        context: context,
                                        icon: Icons.water_drop_rounded,
                                        iconColor: const Color(0xFF0EA5E9),
                                        label: context.trPair(
                                            'Air Minum', 'Water'),
                                        value: '${summary.waterGlasses}',
                                        unit: context.trPair('gelas', 'glasses'),
                                      ),
                                      const SizedBox(height: 5),
                                      _buildDailyMetricRow(
                                        context: context,
                                        icon: Icons.restaurant_rounded,
                                        iconColor: const Color(0xFF10B981),
                                        label:
                                            context.trPair('Asupan', 'Intake'),
                                        value: formatter.format(summary.caloriesConsumed),
                                        unit: context.trPair('kkal', 'kcal'),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                  const SizedBox(height: AppTokens.medium),
                  // Campaign Hidup Sehat
                  _HealthCampaignBanner(
                    campaigns: _campaigns,
                    currentIndex: _campaignIndex,
                    onDotTap: (i) => setState(() => _campaignIndex = i),
                  ),
                  const SizedBox(height: AppTokens.medium),
                  // Fasting Mode Panel
                  if (activity.fastingMode != 'none') ...[
                    _FastingModePanel(activity: activity),
                    const SizedBox(height: AppTokens.medium),
                  ],
                  SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  DATA & WIDGET HELPER
// ═══════════════════════════════════════════════════════════════════════════════

class _CampaignData {
  final IconData icon;
  final String title;
  final String titleEn;
  final String tip;
  final String tipEn;
  final List<String> citations;
  final List<Color> gradientLight;
  final List<Color> gradientDark;

  const _CampaignData({
    required this.icon,
    required this.title,
    required this.titleEn,
    required this.tip,
    required this.tipEn,
    required this.citations,
    required this.gradientLight,
    required this.gradientDark,
  });
}

class _HealthCampaignBanner extends StatelessWidget {
  final List<_CampaignData> campaigns;
  final int currentIndex;
  final void Function(int) onDotTap;

  const _HealthCampaignBanner({
    required this.campaigns,
    required this.currentIndex,
    required this.onDotTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final camp = campaigns[currentIndex];
    final colors = isDark ? camp.gradientDark : camp.gradientLight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: context.trPair(
              'Campaign Hidup Sehat', 'Healthy Living Campaign'),
          icon: Icons.eco_outlined,
        ),
        AnimatedSwitcher(
          duration: AppTokens.smallAnim, // 200ms — sesuai spesifikasi mikro
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween(
                      begin: const Offset(0.05, 0), end: Offset.zero)
                  .animate(anim),
              child: child,
            ),
          ),
          child: Container(
            key: ValueKey(currentIndex),
            padding: const EdgeInsets.all(ComponentSpec.cardPadding),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppTokens.radiusLg),
              border: Border.all(color: colors.first.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(camp.icon, size: 24, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.trPair(camp.title, camp.titleEn),
                        style: TextStyle(
                          fontSize: AppTypography.body1Size,
                          fontWeight: AppTypography.buttonWeight,
                          color: theme.colorScheme.onSurface,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.small),
                Text(
                  context.trPair(camp.tip, camp.tipEn),
                  style: TextStyle(
                    fontSize: AppTypography.body2Size,
                    height: AppTypography.body2Lh,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.82),
                  ),
                ),
                const SizedBox(height: AppTokens.small),
                CitationWidget(sources: camp.citations),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppTokens.small),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            campaigns.length,
            (i) => GestureDetector(
              onTap: () => onDotTap(i),
              child: AnimatedContainer(
                duration: AppTokens.smallAnim,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == currentIndex ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == currentIndex
                      ? theme.colorScheme.primary
                      : theme.dividerColor.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FastingModePanel extends StatefulWidget {
  final ActivityProvider activity;

  const _FastingModePanel({required this.activity});

  @override
  State<_FastingModePanel> createState() => _FastingModePanelState();
}

class _FastingModePanelState extends State<_FastingModePanel> {
  Timer? _tickTimer;

  @override
  void initState() {
    super.initState();
    // Perbarui hitung mundur setiap 30 detik agar selalu akurat
    _tickTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  String _formatCountdown(BuildContext context, Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return context.trPair('$h jam $m mnt', '$h hrs $m min');
    return context.trPair('$m mnt', '$m min');
  }

  DateTime _todayAt(int minuteOfDay) {
    final now = DateTime.now();
    return DateTime(
        now.year, now.month, now.day, minuteOfDay ~/ 60, minuteOfDay % 60);
  }

  Duration _timeToMinute(int targetMinute) {
    final now = DateTime.now();
    var target = _todayAt(targetMinute);
    if (target.isBefore(now)) {
      target = target.add(const Duration(days: 1));
    }
    return target.difference(now);
  }

  @override
  Widget build(BuildContext context) {
    final activity = widget.activity;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final info = activity.fastingInfo;
    final isIslamic = info.isIslamic;
    final isIF = info.isIntermittent;
    final isFastingToday = activity.isFastingDayToday;
    final isFasting = activity.isFastingNow;
    final phaseLabel = activity.fastingPhaseLabel;
    final canDrink = activity.canDrinkWaterNow;
    final hijri = activity.todayHijriDate;

    final headerColor = info.isWajib
        ? (isDark ? AppColors.darkPrimaryBright : const Color(0xFF0F766E))
        : (info.isSunnah
            ? (isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7))
            : (isDark ? const Color(0xFF34D399) : const Color(0xFF059669)));
    final bgColors = info.isWajib
        ? (isDark
            ? [const Color(0xFF0F2924), const Color(0xFF134E4A)]
            : [const Color(0xFFCCFBF1), const Color(0xFFF0FDFA)])
        : (info.isSunnah
            ? (isDark
                ? [const Color(0xFF0C2438), const Color(0xFF0E3A5C)]
                : [const Color(0xFFE0F2FE), const Color(0xFFF0F9FF)])
            : (isDark
                ? [const Color(0xFF022C22), const Color(0xFF064E3B)]
                : [const Color(0xFFD1FAE5), const Color(0xFFECFDF5)]));

    final int nextTargetMinute;
    final String nextLabel;
    if (isIslamic) {
      if (isFasting) {
        nextTargetMinute = activity.ramadanIftarMinute;
        nextLabel = context.trPair('Menuju berbuka puasa', 'Until breaking fast (Iftar)');
      } else {
        nextTargetMinute = activity.ramadanSuhoorEndMinute;
        nextLabel = context.trPair('Batas sahur / imsak', 'Suhoor ends / Imsak');
      }
    } else {
      if (isFasting) {
        nextTargetMinute = activity.ifEatStartMinute;
        nextLabel = context.trPair('Mulai jendela makan', 'Eating window starts');
      } else {
        nextTargetMinute = activity.ifEatEndMinute;
        nextLabel =
            context.trPair('Selesai jendela makan', 'Eating window ends');
      }
    }

    final countdown = _timeToMinute(nextTargetMinute);
    final nextDate = activity.nextFastingDate;
    final int targetDays = activity.fastingTargetDays;
    final int doneDays = activity.fastingCompletedCount;
    final double progressRatio =
        targetDays > 0 ? (doneDays / targetDays).clamp(0.0, 1.0) : 0.0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: bgColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: headerColor.withValues(alpha: 0.28)),
      ),
      padding: const EdgeInsets.all(ComponentSpec.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Icon + Name + Category Badge + Change Button
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: headerColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  isIslamic ? Icons.nights_stay_rounded : Icons.timer_outlined,
                  size: 20,
                  color: headerColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: headerColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            info.categoryLabel,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (isIslamic)
                          Text(
                            hijri.formatted,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: headerColor.withValues(alpha: 0.85),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      info.name,
                      style: TextStyle(
                        fontSize: AppTypography.body1Size,
                        fontWeight: FontWeight.w800,
                        color: headerColor,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    Text(
                      phaseLabel,
                      style: TextStyle(
                        fontSize: AppTypography.captionSize,
                        fontWeight: AppTypography.captionWeight,
                        color: headerColor.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => showFastingModeSheet(context),
                icon: Icon(Icons.tune_rounded, size: 15, color: headerColor),
                label: Text(
                  context.trPair('Atur', 'Edit'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: headerColor,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: headerColor.withValues(alpha: 0.1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.small),

          // Countdown OR Next Scheduled Date (when today is a non-fasting day)
          if (isFastingToday)
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.small, vertical: AppTokens.micro),
              decoration: BoxDecoration(
                color: headerColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: Row(
                children: [
                  Icon(Icons.timer_outlined, size: 18, color: headerColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nextLabel,
                          style: TextStyle(
                            fontSize: AppTypography.captionSize,
                            color: headerColor.withValues(alpha: 0.82),
                          ),
                        ),
                        Text(
                          _formatCountdown(context, countdown),
                          style: TextStyle(
                            fontSize: AppTypography.h2Size,
                            fontWeight: AppTypography.h2Weight,
                            color: headerColor,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: headerColor.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: Row(
                children: [
                  Icon(Icons.event_available_rounded,
                      size: 19, color: headerColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      activity.isForbiddenFastingToday
                          ? (hijri.forbiddenReason ?? '')
                          : (nextDate != null
                              ? context.trPair(
                                  'Hari ini tidak dijadwalkan puasa. Jadwal berikutnya: ${FastingModes.weekdayLabel(nextDate.weekday)}, ${DateFormat('dd MMM yyyy').format(nextDate)}.',
                                  'No fast scheduled today. Next fasting day: ${FastingModes.weekdayLabel(nextDate.weekday)}, ${DateFormat('dd MMM yyyy').format(nextDate)}.',
                                )
                              : context.trPair(
                                  'Hari ini tidak berpuasa. Makan & minum berjalan normal.',
                                  'Not fasting today. Normal eating & drinking apply.',
                                )),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: headerColor,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Progress Tracker untuk puasa bertarget hari (Ramadan, Qadha, Kafarat, Syawal, dll)
          if (isIslamic && info.hasDayTarget && targetDays > 0) ...[
            const SizedBox(height: AppTokens.small),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.trPair(
                            'Progres ${info.nameId}: $doneDays / $targetDays hari',
                            '${info.nameEn} Progress: $doneDays / $targetDays days',
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      if (isFastingToday)
                        InkWell(
                          onTap: () => activity.toggleTodayFastingCompleted(),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: activity.isTodayFastingCompleted
                                  ? AppColors.success
                                  : headerColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  activity.isTodayFastingCompleted
                                      ? Icons.check_rounded
                                      : Icons.add_task_rounded,
                                  size: 14,
                                  color: activity.isTodayFastingCompleted
                                      ? Colors.white
                                      : headerColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  activity.isTodayFastingCompleted
                                      ? context.trPair('Selesai', 'Done')
                                      : context.trPair('Catat Hari Ini', 'Log Today'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: activity.isTodayFastingCompleted
                                        ? Colors.white
                                        : headerColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progressRatio,
                      minHeight: 6,
                      backgroundColor: headerColor.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation<Color>(headerColor),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: AppTokens.small),

          // Hydration status pill
          Container(
            padding: const EdgeInsets.all(ComponentSpec.inputPaddingV),
            decoration: BoxDecoration(
              color: canDrink
                  ? const Color(0xFF0EA5E9).withValues(alpha: 0.1)
                  : Colors.grey.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              border: Border.all(
                color: canDrink
                    ? const Color(0xFF0EA5E9).withValues(alpha: 0.25)
                    : Colors.grey.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  canDrink ? Icons.water_drop : Icons.block,
                  size: 20,
                  color: canDrink ? const Color(0xFF0EA5E9) : theme.hintColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    canDrink
                        ? (isIF
                            ? context.trPair(
                                'Air putih boleh diminum saat puasa IF. Tetap terhidrasi.',
                                'Plain water is allowed during IF fasting. Stay hydrated.')
                            : (!isFastingToday
                                ? context.trPair(
                                    'Hari non-puasa: catat makan & minum berjalan normal.',
                                    'Non-fasting day: food & water logging are open normally.')
                                : context.trPair(
                                    'Waktu berbuka/sahur: manfaatkan untuk hidrasi cukup.',
                                    'Iftar/Suhoor window: hydrate properly while open.')))
                        : context.trPair(
                            'Sedang menjalankan ${info.nameId} – air & makan tersedia saat berbuka.',
                            'Currently observing ${info.nameEn} – drinking & eating resume at Iftar.'),
                    style: TextStyle(
                      fontSize: AppTypography.captionSize,
                      height: AppTypography.captionLh,
                      color:
                          canDrink ? const Color(0xFF0EA5E9) : theme.hintColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Quick toggle Udzur / Puasa Hari Ini (untuk semua puasa syar'i, kecuali hari haram)
          if (isIslamic && !activity.isForbiddenFastingToday) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    isFastingToday
                        ? context.trPair(
                            'Sedang udzur syar\'i / sakit hari ini?',
                            'Exempt / unable to fast today?',
                          )
                        : context.trPair(
                            'Ingin menjalankan puasa hari ini?',
                            'Want to observe a fast today?',
                          ),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      activity.setFastingTodayOverride(!isFastingToday),
                  style: TextButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    isFastingToday
                        ? context.trPair('Tandai Udzur', 'Mark Exempt')
                        : context.trPair('Aktifkan Hari Ini', 'Fast Today'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: headerColor,
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: AppTokens.micro),
          Text(
            isFasting
                ? context.trPair(
                    'Olahraga ringan (30–60 mnt sebelum berbuka) aman & efektif menjaga kebugaran saat puasa.',
                    'Light exercise (30–60 min before breaking fast) is safe & effective while fasting.')
                : context.trPair(
                    'Jendela makan: konsumsi protein, cairan, & serat cukup untuk energi optimal.',
                    'Eating window: consume enough protein, fluids, & fiber for optimal energy.'),
            style: TextStyle(
              fontSize: AppTypography.captionSize,
              height: AppTypography.captionLh,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: AppTokens.micro),
          CitationWidget(
            sources: isIslamic
                ? ['MUI & Kemenkes RI, 2022', 'WHO Nutrition, 2021']
                : ['Kemenkes RI Germas, 2020', 'Patterson et al., 2015'],
          ),
        ],
      ),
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
        Icon(
          icon,
          size: 20,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: AppTypography.h3Weight,
                  letterSpacing: -0.2,
                ),
          ),
        ),
      ],
    );
  }
}

class _GradientCard extends StatelessWidget {
  final List<Color> colors;
  final Widget child;

  const _GradientCard({required this.colors, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(
          color: AppColors.borderColor(context),
          width: 1,
        ),
        boxShadow: AppColors.subtleShadow(context),
      ),
      padding: const EdgeInsets.all(AppTokens.cardPad),
      child: child,
    );
  }
}

class _CalStat extends StatelessWidget {
  final Color color;
  final String label;
  final String value;

  const _CalStat({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppTokens.small),
        Flexible(
          flex: 4,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: AppTypography.captionSize,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          flex: 5,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                maxLines: 1,
                textAlign: TextAlign.end,
                style: AppTypography.tabular(
                  TextStyle(
                    fontSize: AppTypography.body2Size,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}


class _TargetRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final int achieved;
  final int target;
  final String unit;
  final Color color;

  const _TargetRow({
    required this.label,
    required this.icon,
    required this.achieved,
    required this.target,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final safeTarget = target > 0 ? target : 1;
    final progress = (achieved / safeTarget).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.medium),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: AppTokens.small),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: AppTypography.body1Size,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$achieved / $target $unit',
                style: TextStyle(
                  fontSize: AppTypography.body2Size,
                  fontWeight: FontWeight.w700,
                  color: progress >= 1.0 ? AppColors.success : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.small),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: color.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation(
                progress >= 1.0 ? AppColors.success : color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String text;
  final IconData icon;

  const _EmptyState({required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(ComponentSpec.cardPadding),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(ComponentSpec.cardRadius),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 32,
            color: Theme.of(context).hintColor,
          ),
          const SizedBox(height: AppTokens.small),
          Text(
            text,
            style: TextStyle(
              color: Theme.of(context).hintColor,
              fontSize: AppTypography.captionSize,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityListTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String value;
  final IconData icon;

  const _ActivityListTile({
      required this.title,
      required this.subtitle,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.small),
      padding: const EdgeInsets.all(ComponentSpec.cardPadding),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(ComponentSpec.cardRadius),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: Icon(
              icon,
              size: 20,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: AppTypography.body1Size),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                      color: Theme.of(context).hintColor,
                      fontSize: AppTypography.captionSize),
                ),
              ],
            ),
          ),
          Text(
            value,
            style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.primary,
                fontSize: AppTypography.body2Size),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Catat Jam Tidur Quick Card
// ─────────────────────────────────────────────────────────────────────────────
class _SleepLogQuickCard extends StatelessWidget {
  final VoidCallback onTap;
  const _SleepLogQuickCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todaySleep = context.watch<ActivityProvider>().todaySleepRecord;

    return WarmClinicalTapScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTokens.medium),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppColors.borderColor(context)),
          boxShadow: AppColors.subtleShadow(context),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.sleepTint
                    .withValues(alpha: isDark ? 0.18 : 1.0),
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: Center(
                child: Icon(
                  todaySleep != null
                      ? Icons.bedtime_rounded
                      : Icons.bedtime_outlined,
                  size: 22,
                  color: isDark
                      ? Color.lerp(AppColors.sleep, Colors.white, 0.35)
                      : AppColors.sleep,
                ),
              ),
            ),
            const SizedBox(width: AppTokens.rowGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        context.trPair('Catat Jam Tidur', 'Log Sleep Hours'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Poppins',
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                      if (todaySleep == null)
                        WarmClinicalStatusPill.warning(
                          label: context.trPair('Belum Diisi', 'Not Logged'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    todaySleep != null
                        ? context.trPair(
                            '${todaySleep.durationHours.toStringAsFixed(1)} jam tidur • Ketuk untuk perbarui',
                            '${todaySleep.durationHours.toStringAsFixed(1)} hrs sleep • Tap to update')
                        : context.trPair(
                            'Belum diisi • Ketuk untuk mencatat jam tidur semalam',
                            "Not logged • Tap to log last night's sleep"),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? AppColors.darkTextMuted : AppColors.textMuted,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Kesehatan Komposit Card — Warm Clinical
// ─────────────────────────────────────────────────────────────────────────────
class _CompositeHealthCard extends StatelessWidget {
  final double compositeScore;
  final TrajectoryTrend trend;
  final List<HealthTrajectoryPoint> points;
  final VoidCallback onTap;

  const _CompositeHealthCard({
    required this.compositeScore,
    required this.trend,
    required this.points,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final String trendLabel;
    final WarmClinicalStatusPill trendPill;
    switch (trend) {
      case TrajectoryTrend.improving:
        trendLabel = context.trPair('▲ Membaik', '▲ Improving');
        trendPill = WarmClinicalStatusPill.normal(label: trendLabel);
        break;
      case TrajectoryTrend.declining:
        trendLabel = context.trPair('▼ Menurun', '▼ Declining');
        trendPill = WarmClinicalStatusPill.critical(label: trendLabel);
        break;
      default:
        trendLabel = context.trPair('→ Stabil', '→ Stable');
        trendPill = WarmClinicalStatusPill.warning(label: trendLabel);
        break;
    }

    return WarmClinicalTapScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTokens.cardPad),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppColors.borderColor(context)),
          boxShadow: AppColors.subtleShadow(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint
                        .withValues(alpha: isDark ? 0.16 : 1.0),
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.analytics_outlined,
                      size: 22,
                      color: isDark
                          ? AppColors.darkPrimaryBright
                          : AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.rowGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.trPair(
                            'Kesehatan Komposit', 'Composite Health'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Poppins',
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.trPair('Skor Holistik & Tren Regresi Linier',
                            'Holistic Score & Linear Regression Trend'),
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: isDark
                      ? AppColors.darkPrimaryBright
                      : AppColors.primary,
                  size: 22,
                ),
              ],
            ),
            const SizedBox(height: AppTokens.medium),
            Divider(height: 1, thickness: 1, color: AppColors.borderColor(context)),
            const SizedBox(height: AppTokens.medium),

            // Score & Sparkline Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '${compositeScore.round()}',
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Poppins',
                                color: isDark
                                    ? AppColors.darkPrimaryBright
                                    : AppColors.primary,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          TextSpan(
                            text: ' /100',
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                fontFamily: 'Poppins',
                                color: isDark
                                    ? AppColors.darkTextMuted
                                    : AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTokens.small),
                    trendPill,
                  ],
                ),
                const SizedBox(width: AppTokens.medium),

                // Sparkline Chart
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: CustomPaint(
                      painter: _MiniSparklinePainter(
                        points: points,
                        lineColor: isDark
                            ? AppColors.darkPrimaryBright
                            : AppColors.primary,
                        isDark: isDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniSparklinePainter extends CustomPainter {
  final List<HealthTrajectoryPoint> points;
  final Color lineColor;
  final bool isDark;

  const _MiniSparklinePainter({
    required this.points,
    required this.lineColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final values = points.map((p) => p.compositeScore).toList();
    double minV = values.reduce((a, b) => a < b ? a : b);
    double maxV = values.reduce((a, b) => a > b ? a : b);
    if ((maxV - minV) < 5) {
      maxV += 5;
      minV = (minV - 5).clamp(0, 100);
    }
    final range = maxV - minV;

    const double hPad = 6.0;
    final double usableW = (size.width - hPad * 2) > 0 ? (size.width - hPad * 2) : size.width;
    if (usableW <= 0) return;
    final path = Path();
    final fillPath = Path();
    final dx = usableW / (values.length - 1);

    for (int i = 0; i < values.length; i++) {
      final x = hPad + i * dx;
      final normY = 1.0 - ((values[i] - minV) / range);
      final y = (normY * (size.height - 12)) + 6;

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }

      if (i == values.length - 1) {
        fillPath.lineTo(x, size.height);
        fillPath.close();

        // Active point indicator (tetap di dalam batas hPad agar tidak terpotong)
        final dotPaint = Paint()..color = lineColor;
        final glowPaint = Paint()..color = lineColor.withValues(alpha: 0.35);
        canvas.drawCircle(Offset(x, y), 5.5, glowPaint);
        canvas.drawCircle(Offset(x, y), 3, dotPaint);
      }
    }

    // Fill gradient
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.25),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    // Line
    final strokePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _MiniSparklinePainter oldDelegate) => true;
}

// ═══════════════════════════════════════════════════════════════════════════════
// KARTU EVALUASI HARIAN AI (DAILY AI HEALTH BRIEFING)
// Menganalisis langkah, kalori, air, tidur, dan gula darah secara cerdas
// ═══════════════════════════════════════════════════════════════════════════════

class _DailyAiHealthBriefingCard extends StatefulWidget {
  const _DailyAiHealthBriefingCard();

  @override
  State<_DailyAiHealthBriefingCard> createState() =>
      _DailyAiHealthBriefingCardState();
}

class _DailyAiHealthBriefingCardState
    extends State<_DailyAiHealthBriefingCard> {
  String? _briefingText;
  bool _isLoading = false;
  String? _lastSignature;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadOrGenerateBriefing();
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isEn = context.isEn;
    final activity = context.watch<ActivityProvider>();
    final effectiveName = _resolveEffectiveUserName(activity);

    double? latestGlucose;
    try {
      final glucoseProvider = context.watch<BloodGlucoseProvider>();
      if (glucoseProvider.catatanTerbaru != null) {
        latestGlucose = glucoseProvider.catatanTerbaru!.nilai;
      }
    } catch (_) {}

    final sig = _buildSignature(
      langCode: isEn ? 'en' : 'id',
      name: effectiveName,
      steps: activity.steps,
      stepTarget: activity.stepTarget,
      water: activity.waterGlasses,
      waterTarget: activity.waterTarget,
      caloriesConsumed: activity.calorieConsumed,
      caloriesTarget: activity.calorieTarget,
      caloriesBurned: activity.caloriesBurned,
      sleepHours: activity.todaySleepRecord?.durationHours,
      glucose: latestGlucose,
    );

    if (_lastSignature != null && _lastSignature != sig) {
      _lastSignature = sig;

      // Update angka langsung secara instan pada teks yang sedang ditampilkan
      _applyImmediateDataUpdate(
        effectiveName: effectiveName,
        targetSteps: activity.stepTarget,
      );

      // Debounce pemanggilan AI agar real-time dan tidak membebani kuota saat input bertubi-tubi
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 1400), () {
        if (mounted) {
          _loadOrGenerateBriefing(forceRefresh: true);
        }
      });
    } else {
      _lastSignature ??= sig;
    }
  }

  String _buildSignature({
    required String langCode,
    required String name,
    required int steps,
    required int stepTarget,
    required int water,
    required int waterTarget,
    required int caloriesConsumed,
    required int caloriesTarget,
    required int caloriesBurned,
    double? sleepHours,
    double? glucose,
  }) {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    // Kuantisasi langkah per 50 agar pedometer tidak trigger setiap 1 langkah individual
    final quantizedSteps = (steps / 50).floor() * 50;
    return '$langCode|$todayStr|$name|$quantizedSteps|$stepTarget|$water|$waterTarget|$caloriesConsumed|$caloriesTarget|$caloriesBurned|${sleepHours?.toStringAsFixed(1)}|${glucose?.toStringAsFixed(0)}';
  }

  void _applyImmediateDataUpdate({
    required String effectiveName,
    required int targetSteps,
  }) {
    if (_briefingText == null || _briefingText!.isEmpty) return;
    String text = _briefingText!;

    text = text.replaceAll(
        RegExp(r'\bUser\b', caseSensitive: false), effectiveName);

    if (targetSteps > 0 && targetSteps != 10000) {
      final formattedTarget =
          NumberFormat('#,###', AppL10n.isEnglish ? 'en_US' : 'id_ID')
              .format(targetSteps);
      text = text.replaceAllMapped(
        RegExp(r'(target\s+)?10[.,]?000(\s+(?:langkah|steps))?',
            caseSensitive: false),
        (match) {
          final prefix = match.group(1) ?? '';
          final suffix = match.group(2) ?? ' ${trPair('langkah', 'steps')}';
          return '$prefix$formattedTarget$suffix';
        },
      );
    }

    // Bersihkan glitch format regex seperti $12.000$2 (hanya jika benar-benar ada penanda $)
    text = text.replaceAllMapped(
      RegExp(r'\$1([0-9.,]+)\$2'),
      (match) => '${match.group(1)} ${trPair('langkah', 'steps')}',
    );
    text = text.replaceAll(r'$', '');

    _briefingText = text;
  }

  /// Menentukan nama panggilan pengguna yang paling akurat dari profil / auth
  String _resolveEffectiveUserName(ActivityProvider activity) {
    final actName = activity.userName.trim();
    if (actName.isNotEmpty && actName.toLowerCase() != 'user') {
      return actName;
    }
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final metaName = user?.userMetadata?['full_name']?.toString().trim() ??
          user?.userMetadata?['name']?.toString().trim();
      if (metaName != null &&
          metaName.isNotEmpty &&
          metaName.toLowerCase() != 'user') {
        return metaName;
      }
      final email = user?.email;
      if (email != null && email.contains('@')) {
        final prefix = email
            .split('@')
            .first
            .replaceAll(RegExp(r'[^a-zA-Z0-9]'), ' ')
            .trim();
        if (prefix.isNotEmpty && prefix.toLowerCase() != 'user') {
          return prefix
              .split(' ')
              .map((w) => w.isNotEmpty
                  ? w[0].toUpperCase() + w.substring(1)
                  : '')
              .join(' ');
        }
      }
    } catch (_) {}
    return trPair('Sahabat Sehat', 'Healthy Friend');
  }

  /// Membersihkan markdown (** dsb.), menyelaraskan nama, dan memastikan target langkah tepat
  String _sanitizeText(String raw, String effectiveName, int targetSteps) {
    String text = raw;

    // 1. Bersihkan semua tanda markdown (*, **, _, __, #, `, -, •)
    text = text.replaceAllMapped(
        RegExp(r'\*\*([^*]+)\*\*'), (m) => m.group(1) ?? '');
    text = text.replaceAllMapped(
        RegExp(r'\*([^*]+)\*'), (m) => m.group(1) ?? '');
    text = text.replaceAllMapped(
        RegExp(r'__([^_]+)__'), (m) => m.group(1) ?? '');
    text = text.replaceAllMapped(
        RegExp(r'_([^_]+)_'), (m) => m.group(1) ?? '');
    text = text.replaceAll('**', '');
    text = text.replaceAll('*', '');
    text = text.replaceAll('`', '');
    text = text.replaceAll(RegExp(r'^\s*#+\s*', multiLine: true), '');
    text = text.replaceAll(RegExp(r'^\s*[-•]\s*', multiLine: true), '');

    // 2. Koreksi nama User jika masih muncul
    final safeName =
        (effectiveName.isNotEmpty && effectiveName.toLowerCase() != 'user')
            ? effectiveName
            : trPair('Sahabat Sehat', 'Healthy Friend');
    text = text.replaceAll(
        RegExp(r'\bSelamat,?\s*User\b', caseSensitive: false), 'Selamat, $safeName');
    text = text.replaceAll(
        RegExp(r'\bHalo,?\s*User\b', caseSensitive: false), 'Halo, $safeName');
    text = text.replaceAll(
        RegExp(r'\bHai,?\s*User\b', caseSensitive: false), 'Hai, $safeName');
    text = text.replaceAll(
        RegExp(r'\bSemangat,?\s*User\b', caseSensitive: false), 'Semangat, $safeName');
    text = text.replaceAll(RegExp(r',\s*User,', caseSensitive: false), ', $safeName,');
    text = text.replaceAll(RegExp(r'\bUser\b', caseSensitive: false), safeName);

    // 3. Pastikan target langkah sesuai pengaturan pengguna pada menu langkah
    if (targetSteps > 0 && targetSteps != 10000) {
      final formattedTarget =
          NumberFormat('#,###', AppL10n.isEnglish ? 'en_US' : 'id_ID')
              .format(targetSteps);
      text = text.replaceAllMapped(
        RegExp(r'(target\s+)?10[.,]?000(\s+(?:langkah|steps))?',
            caseSensitive: false),
        (match) {
          final prefix = match.group(1) ?? '';
          final suffix = match.group(2) ?? ' ${trPair('langkah', 'steps')}';
          return '$prefix$formattedTarget$suffix';
        },
      );
    }

    // 4. Bersihkan artefak format glitch regex seperti $12.000$2 (hanya jika benar-benar ada penanda $)
    text = text.replaceAllMapped(
      RegExp(r'\$1([0-9.,]+)\$2'),
      (match) => '${match.group(1)} ${trPair('langkah', 'steps')}',
    );
    text = text.replaceAll(r'$', '');

    // 5. Bersihkan spasi ganda
    text = text.replaceAll(RegExp(r'[ \t]+'), ' ');
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    return text.trim();
  }

  Future<void> _loadOrGenerateBriefing({bool forceRefresh = false}) async {
    final activity = context.read<ActivityProvider>();
    final effectiveName = _resolveEffectiveUserName(activity);
    final targetSteps = activity.stepTarget > 0 ? activity.stepTarget : 10000;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final langCode = AppL10n.languageCode;
    final prefs = await SharedPreferences.getInstance();
    final cacheKey =
        'nubi_briefing_${langCode}_${todayStr}_${targetSteps}_${activity.steps}_${activity.waterGlasses}_${activity.calorieConsumed}_$effectiveName';

    if (!forceRefresh) {
      final cached = prefs.getString(cacheKey);
      if (cached != null && cached.isNotEmpty && mounted) {
        final hasGenericUser = RegExp(r'\bUser\b').hasMatch(cached);
        final hasMismatchedTarget = targetSteps != 10000 &&
            RegExp(r'10[.,]?000\s+(?:langkah|steps)').hasMatch(cached);

        if (!hasGenericUser && !hasMismatchedTarget) {
          final sanitized = _sanitizeText(cached, effectiveName, targetSteps);
          await prefs.setString('nubi_latest_daily_briefing', sanitized);
          activity.setLatestDailyBriefing(sanitized);
          setState(() {
            _briefingText = sanitized;
          });
          return;
        }
      }
    }

    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      double? latestGlucose;
      try {
        final glucoseProvider = context.read<BloodGlucoseProvider>();
        if (glucoseProvider.catatanTerbaru != null) {
          latestGlucose = glucoseProvider.catatanTerbaru!.nilai;
        }
      } catch (_) {}

      final result =
          await GeminiService.instance.generateDailyHealthBriefing(
        userName: effectiveName,
        steps: activity.steps,
        stepTarget: targetSteps,
        calorieConsumed: activity.calorieConsumed,
        calorieTarget: activity.calorieTarget,
        caloriesBurned: activity.caloriesBurned,
        waterGlasses: activity.waterGlasses,
        waterTarget: activity.waterTarget,
        sleepHours: activity.todaySleepRecord?.durationHours,
        latestGlucose: latestGlucose,
      );

      if (result != null && result.isNotEmpty) {
        final sanitized = _sanitizeText(result, effectiveName, targetSteps);
        await prefs.setString(cacheKey, sanitized);
        await prefs.setString('nubi_latest_daily_briefing', sanitized);
        activity.setLatestDailyBriefing(sanitized);
        if (mounted) {
          setState(() {
            _briefingText = sanitized;
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading daily AI briefing: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activity = context.watch<ActivityProvider>();
    final effectiveName = _resolveEffectiveUserName(activity);

    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.medium),
      padding: const EdgeInsets.all(AppTokens.cardPad),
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
        children: [
          // Header Row: Avatar Maskot Nubi, Judul, Badge Nubi AI
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryTint
                      .withValues(alpha: isDark ? 0.18 : 1.0),
                  border: Border.all(
                    color: AppColors.borderColor(context),
                    width: 1,
                  ),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/maskot_nubi_doctor.webp',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.medical_services_outlined,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.rowGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          context.trPair(
                              'Evaluasi Harian AI', 'Daily AI Evaluation'),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                        ),
                        const WarmClinicalStatusPill(
                          label: 'Nubi AI',
                          textColor: AppColors.primary,
                          backgroundColor: AppColors.primaryTint,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.trPair(
                          'Saran taktis personal untuk $effectiveName',
                          'Personal tactical advice for $effectiveName'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? AppColors.darkTextMuted
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.rowGap),
          Divider(height: 1, thickness: 1, color: AppColors.borderColor(context)),
          const SizedBox(height: AppTokens.rowGap),

          // Teks Evaluasi atau Warm Clinical Shimmer saat loading
          if (_isLoading)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WarmClinicalShimmer(height: 12),
                const SizedBox(height: AppTokens.small),
                const WarmClinicalShimmer(height: 12),
                const SizedBox(height: AppTokens.small),
                const WarmClinicalShimmer(height: 12, width: 210),
                const SizedBox(height: AppTokens.small),
                Text(
                  context.trPair(
                      'Nubi sedang menganalisis aktivitas, nutrisi, dan target langkahmu...',
                      'Nubi is analyzing your activity, nutrition, and step targets...'),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: isDark
                        ? AppColors.darkTextMuted
                        : AppColors.textMuted,
                  ),
                ),
              ],
            )
          else
            Text(
              _briefingText ??
                  context.trPair(
                      'Nubi sedang menyiapkan evaluasi kesehatan harian untukmu...',
                      'Nubi is preparing your daily health evaluation...'),
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13.5,
                height: 1.55,
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.textPrimary,
              ),
            ),
          const SizedBox(height: AppTokens.medium),

          // Tombol Navigasi ke Konsultasi Nubi
          WarmClinicalTapScale(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ConsultationChatScreen(),
                ),
              );
            },
            minHeight: AppTokens.touchMin,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurfaceAlt
                    : AppColors.primaryTint,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                border: Border.all(
                  color: AppColors.borderColor(context),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 16,
                    color: isDark
                        ? AppColors.darkPrimaryBright
                        : AppColors.primary,
                  ),
                  const SizedBox(width: AppTokens.small),
                  Flexible(
                    child: Text(
                      context.trPair('Konsultasikan di SEHATI Care',
                          'Consult on SEHATI Care'),
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.darkPrimaryBright
                            : AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.micro),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 11,
                    color: isDark
                        ? AppColors.darkPrimaryBright
                        : AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}


