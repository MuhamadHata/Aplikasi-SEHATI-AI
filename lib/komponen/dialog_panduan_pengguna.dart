import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../inti/l10n/app_l10n.dart';

/// Model data untuk setiap langkah panduan interaktif
class PanduanStepItem {
  final String stepBadge;
  final String title;
  final String description;
  final String highlightedFeature;
  final String mascotPose;
  final String emoji;
  final List<Color> accentGradient;
  final Color accentColor;
  final Widget? actionWidget;

  const PanduanStepItem({
    required this.stepBadge,
    required this.title,
    required this.description,
    required this.highlightedFeature,
    required this.emoji,
    required this.accentGradient,
    required this.accentColor,
    this.mascotPose = 'assets/images/maskot_nubi_doctor.webp',
    this.actionWidget,
  });
}

/// Dialog / Modal BottomSheet Panduan Pengguna Baru Interaktif
class PanduanPenggunaSheet extends StatefulWidget {
  final ValueChanged<int>? onStepChanged;
  final VoidCallback? onAddWaterQuick;
  final VoidCallback? onOpenSleepLogger;
  final VoidCallback? onOpenFoodScan;
  final VoidCallback? onOpenManualFood;
  final VoidCallback? onOpenAiChat;

  const PanduanPenggunaSheet({
    super.key,
    this.onStepChanged,
    this.onAddWaterQuick,
    this.onOpenSleepLogger,
    this.onOpenFoodScan,
    this.onOpenManualFood,
    this.onOpenAiChat,
  });

  /// Fungsi utilitas statis untuk menampilkan panduan pengguna
  static Future<void> tampilkan(
    BuildContext context, {
    ValueChanged<int>? onStepChanged,
    VoidCallback? onAddWaterQuick,
    VoidCallback? onOpenSleepLogger,
    VoidCallback? onOpenFoodScan,
    VoidCallback? onOpenManualFood,
    VoidCallback? onOpenAiChat,
  }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      builder: (ctx) => PanduanPenggunaSheet(
        onStepChanged: onStepChanged,
        onAddWaterQuick: onAddWaterQuick,
        onOpenSleepLogger: onOpenSleepLogger,
        onOpenFoodScan: onOpenFoodScan,
        onOpenManualFood: onOpenManualFood,
        onOpenAiChat: onOpenAiChat,
      ),
    );
  }

  @override
  State<PanduanPenggunaSheet> createState() => _PanduanPenggunaSheetState();
}

class _PanduanPenggunaSheetState extends State<PanduanPenggunaSheet> {
  int _currentStep = 0;
  bool _waterAddedLocally = false;

  @override
  void initState() {
    super.initState();
    // Sinkronisasi posisi scroll untuk langkah pertama
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onStepChanged?.call(0);
    });
  }

  Future<void> _completeGuidance() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_home_guidance', true);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _nextStep(int totalSteps) {
    if (_currentStep < totalSteps - 1) {
      setState(() {
        _currentStep++;
      });
      widget.onStepChanged?.call(_currentStep);
    } else {
      _completeGuidance();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
      widget.onStepChanged?.call(_currentStep);
    }
  }

  List<PanduanStepItem> _buildSteps(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return [
      // ── Step 0: Sambutan Awal & Pengenalan Nubi ─────────────────────────────
      PanduanStepItem(
        stepBadge: context.trPair('LANGKAH 1 DARI 7', 'STEP 1 OF 7'),
        emoji: '👋',
        title: context.trPair('Halo, Selamat Datang di SEHATI-AI!',
            'Hello, Welcome to SEHATI-AI!'),
        description: context.trPair(
            'Saya Dr. Nubi, asisten kesehatan AI pribadimu. SEHATI-AI dirancang untuk memantau kalori, hidrasi, langkah kaki, tidur, dan memberikan analisis kesehatan cerdas setiap hari.',
            'I am Dr. Nubi, your personal AI health assistant. SEHATI-AI is designed to track calories, hydration, steps, sleep, and provide smart health analysis every day.'),
        highlightedFeature: context.trPair(
            'Pengenalan & Dashboard Utama', 'Introduction & Main Dashboard'),
        accentGradient: const [Color(0xFF0D9488), Color(0xFF14B8A6)],
        accentColor: const Color(0xFF0D9488),
        actionWidget: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            children: [
              const Text('💡', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.trPair(
                      'Ikuti tur singkat ini untuk mengetahui apa saja yang perlu kamu isi setiap harinya.',
                      'Take this quick tour to learn what you need to track every day.'),
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),

      // ── Step 1: Cincin Kalori & Catat Makanan ───────────────────────────────
      PanduanStepItem(
        stepBadge: context.trPair('LANGKAH 2 DARI 7', 'STEP 2 OF 7'),
        emoji: '🍱',
        title: context.trPair('Cincin Kalori & Catat Makananmu',
            'Calorie Ring & Log Your Meals'),
        description: context.trPair(
            'Di bagian atas Beranda terdapat Cincin Kalori. Target kalorimu dihitung otomatis dari tinggi dan berat badanmu. Masukkan makananmu lewat 2 cara praktis:',
            'At the top of Home is the Calorie Ring. Your calorie target is automatically calculated from your height and weight. Log your meals in 2 easy ways:'),
        highlightedFeature: context.trPair('Cincin Kalori & SEHATI-AI Food',
            'Calorie Ring & SEHATI-AI Food'),
        accentGradient: const [Color(0xFFF59E0B), Color(0xFFD97706)],
        accentColor: const Color(0xFFF59E0B),
        actionWidget: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onOpenFoodScan?.call();
                    },
                    icon: const Icon(Icons.camera_alt_rounded, size: 16),
                    label: Text(
                      context.trPair('Scan Makanan AI', 'AI Food Scan'),
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                      side: BorderSide(
                        color: Theme.of(context)
                            .dividerColor
                            .withValues(alpha: 0.3),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onOpenManualFood?.call();
                    },
                    icon: const Icon(Icons.search_rounded, size: 16),
                    label: Text(
                      context.trPair(
                          'Input / Cari 1000+', 'Input / Search 1000+'),
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.trPair(
                  'Tips: Cukup foto piring makanan, AI otomatis mendeteksi kalori & makronutrisi!',
                  'Tip: Simply snap a photo of your plate, and AI automatically detects calories & macronutrients!'),
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.color
                    ?.withValues(alpha: 0.8),
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),

      // ── Step 2: Pencatatan Air Minum ────────────────────────────────────────
      PanduanStepItem(
        stepBadge: context.trPair('LANGKAH 3 DARI 7', 'STEP 3 OF 7'),
        emoji: '💧',
        title: context.trPair(
            'Target Hidrasi & Tambah Air', 'Hydration Goal & Add Water'),
        description: context.trPair(
            'Tubuh membutuhkan rata-rata 8 gelas air per hari (2 liter). Di kartu "Konsumsi Air", tekan tombol (+) setiap kali selesai minum satu gelas air.',
            'Your body needs an average of 8 glasses of water per day (2 liters). On the "Water Intake" card, tap the (+) button every time you finish a glass of water.'),
        highlightedFeature: context.trPair(
            'Tombol Tambah Minum Air (+)', 'Add Water Button (+)'),
        accentGradient: const [Color(0xFF0284C7), Color(0xFF0EA5E9)],
        accentColor: const Color(0xFF0284C7),
        actionWidget: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF0284C7).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF0284C7).withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFF0284C7),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(Icons.water_drop_rounded,
                      color: Colors.white, size: 22),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.trPair('Uji Coba Sekarang:', 'Try It Now:'),
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      _waterAddedLocally
                          ? context.trPair('✅ 1 Gelas tercatat di Beranda!',
                              '✅ 1 Glass logged on Home!')
                          : context.trPair(
                              'Tekan tombol di samping untuk coba tambah 1 gelas.',
                              'Tap the button beside to try adding 1 glass.'),
                      style: TextStyle(
                        fontSize: 11,
                        color: _waterAddedLocally
                            ? const Color(0xFF10B981)
                            : Theme.of(context).textTheme.bodySmall?.color,
                        fontWeight: _waterAddedLocally
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  widget.onAddWaterQuick?.call();
                  setState(() => _waterAddedLocally = true);
                },
                icon: const Icon(Icons.add, size: 20),
                tooltip:
                    context.trPair('Tambah 1 Gelas Air', 'Add 1 Glass of Water'),
              ),
            ],
          ),
        ),
      ),

      // ── Step 3: Langkah Kaki & Pedometer ────────────────────────────────────
      PanduanStepItem(
        stepBadge: context.trPair('LANGKAH 4 DARI 7', 'STEP 4 OF 7'),
        emoji: '👟',
        title: context.trPair(
            'Langkah Kaki Otomatis', 'Automatic Step Tracking'),
        description: context.trPair(
            'SEHATI-AI otomatis menghitung langkah kakimu saat membawa ponsel. Target standarmu adalah 6.000–10.000 langkah/hari. Kalori yang terbakar otomatis menambah kuota kalori harianmu.',
            'SEHATI-AI automatically counts your steps while you carry your phone. Your standard goal is 6,000–10,000 steps/day. Calories burned automatically add to your daily calorie allowance.'),
        highlightedFeature: context.trPair(
            'Pedometer & Kalori Terbakar', 'Pedometer & Calories Burned'),
        accentGradient: const [Color(0xFF0284C7), Color(0xFF0EA5E9)],
        accentColor: const Color(0xFF0284C7),
        actionWidget: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.directions_walk_rounded,
                  color: Color(0xFF0284C7), size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.trPair(
                      'Pastikan izin aktivitas fisik aktif agar langkah tetap terhitung saat layar mati.',
                      'Make sure physical activity permission is enabled so steps keep counting while the screen is off.'),
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),

      // ── Step 4: Catat Jam Tidur ─────────────────────────────────────────────
      PanduanStepItem(
        stepBadge: context.trPair('LANGKAH 5 DARI 7', 'STEP 5 OF 7'),
        emoji: '🌙',
        title: context.trPair('Evaluasi Kualitas & Jam Tidur',
            'Sleep Quality & Duration Evaluation'),
        description: context.trPair(
            'Tidur cukup adalah kunci pemulihan sel tubuh dan penyeimbang hormon metabolik. Di kartu "Catat Jam Tidur", atur jam tidur malam dan jam bangunmu setiap pagi (target ≥ 7 jam).',
            'Adequate sleep is key to cell recovery and metabolic hormone balance. On the "Log Sleep Hours" card, set your bedtime and wake time every morning (target ≥ 7 hrs).'),
        highlightedFeature:
            context.trPair('Catat Jam Tidur', 'Log Sleep Hours'),
        accentGradient: const [Color(0xFF059669), Color(0xFF10B981)],
        accentColor: const Color(0xFF059669),
        actionWidget: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            onPressed: () {
              Navigator.pop(context);
              widget.onOpenSleepLogger?.call();
            },
            icon: const Icon(Icons.bedtime_rounded, size: 16),
            label: Text(
              context.trPair(
                  'Buka Form Catat Jam Tidur', 'Open Sleep Logger'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),

      // ── Step 5: Pusat Fitur AI Cerdas ──────────────────────────────────────
      PanduanStepItem(
        stepBadge: context.trPair('LANGKAH 6 DARI 7', 'STEP 6 OF 7'),
        emoji: '✨',
        title: context.trPair(
            'Eksplorasi Fitur SEHATI-AI', 'Explore SEHATI-AI Features'),
        description: context.trPair(
            'Gunakan berbagai modul AI canggih di baris akses cepat atau tab SEHATI-AI Hub:',
            'Use various advanced AI modules in the quick access row or the SEHATI-AI Hub tab:'),
        highlightedFeature:
            context.trPair('Akses Cepat SEHATI-AI', 'SEHATI-AI Quick Access'),
        accentGradient: const [Color(0xFF9333EA), Color(0xFF7E22CE)],
        accentColor: const Color(0xFF9333EA),
        actionWidget: Column(
          children: [
            _buildAiFeatureBullet(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'SEHATI-AI Care Chatbot',
              subtitle: context.trPair(
                  'Konsultasi gejala & keluhan medis awal 24/7',
                  '24/7 initial symptoms & medical consultation'),
              color: const Color(0xFF0D9488),
            ),
            const SizedBox(height: 6),
            _buildAiFeatureBullet(
              icon: Icons.face_retouching_natural_rounded,
              title: 'Beauty & Skin Scan',
              subtitle: context.trPair(
                  'Deteksi hidrasi, kelelahan, dan kerutan wajah',
                  'Detect hydration, fatigue, and facial wrinkles'),
              color: const Color(0xFFEC4899),
            ),
            const SizedBox(height: 6),
            _buildAiFeatureBullet(
              icon: Icons.fitness_center_rounded,
              title: 'AI Workout Planner',
              subtitle: context.trPair(
                  'Latihan fisik terstruktur dengan timer & animasi',
                  'Structured workouts with timer & animations'),
              color: const Color(0xFF10B981),
            ),
            const SizedBox(height: 6),
            _buildAiFeatureBullet(
              icon: Icons.bloodtype_outlined,
              title: context.trPair('Monitoring Gula Darah & Diabetes',
                  'Blood Sugar & Diabetes Monitoring'),
              subtitle: context.trPair('Catat glukosa & evaluasi faktor risiko',
                  'Log glucose & evaluate risk factors'),
              color: const Color(0xFFEF4444),
            ),
          ],
        ),
      ),

      // ── Step 6: 5 Menu Navigasi & Siap Memulai! ────────────────────────────
      PanduanStepItem(
        stepBadge: context.trPair('LANGKAH 7 DARI 7', 'STEP 7 OF 7'),
        emoji: '🚀',
        title: context.trPair('Kamu Siap Memulai Hidup Sehat!',
            'You Are Ready to Start a Healthy Life!'),
        description: context.trPair(
            'Manfaatkan 5 menu navigasi di bagian bawah:\n'
                '• 🏠 Beranda: Ringkasan & target harian.\n'
                '• 🏃 Aktivitas: Pelacak lari & stopwatch GPS.\n'
                '• 🤖 SEHATI-AI: Pusat seluruh modul AI.\n'
                '• 🚩 Program: Program diet & kebugaran terarah.\n'
                '• 👤 Profil: Pengaturan puasa (intermittent), MBTI, & akun.\n\n'
                'Panduan ini bisa kamu buka lagi kapan saja lewat ikon bantuan (?) di header Beranda atau menu Profil!',
            'Use the 5 navigation tabs at the bottom:\n'
                '• 🏠 Home: Daily summary & targets.\n'
                '• 🏃 Activity: Run tracker & GPS stopwatch.\n'
                '• 🤖 SEHATI-AI: Hub for all AI modules.\n'
                '• 🚩 Programs: Guided diet & fitness programs.\n'
                '• 👤 Profile: Fasting (intermittent), MBTI, & account settings.\n\n'
                'You can reopen this guide anytime via the help (?) icon in the Home header or Profile menu!'),
        highlightedFeature:
            context.trPair('Navigasi Menu Lengkap', 'Complete Menu Navigation'),
        accentGradient: const [Color(0xFF10B981), Color(0xFF059669)],
        accentColor: const Color(0xFF10B981),
      ),
    ];
  }

  Widget _buildAiFeatureBullet({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    color: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.color
                        ?.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = _buildSteps(context);
    final current = steps[_currentStep];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          // Tandai sudah melihat agar tidak mengganggu jika pengguna menekan tombol back
          SharedPreferences.getInstance()
              .then((p) => p.setBool('has_seen_home_guidance', true));
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 30,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        padding: EdgeInsets.only(
          top: 14,
          left: 20,
          right: 20,
          bottom: MediaQuery.paddingOf(context).bottom + 16,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // Handle bar drag
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Top Header: Badge & Skip Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: current.accentGradient),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          current.emoji,
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            current.stepBadge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  onPressed: _completeGuidance,
                  child: Text(
                    context.trPair('Lewati Panduan', 'Skip Guide'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.color
                          ?.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Content Header: Title & Mascot
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Poppins',
                          color: Theme.of(context).colorScheme.onSurface,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: current.accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          context.trPair(
                              'Fokus: ${current.highlightedFeature}',
                              'Focus: ${current.highlightedFeature}'),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: current.accentColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Mascot Thumbnail
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: current.accentColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: current.accentColor.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      current.mascotPose,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Center(
                        child: Text(
                          current.emoji,
                          style: const TextStyle(fontSize: 26),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Description Body
            Text(
              current.description,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.color
                    ?.withValues(alpha: 0.9),
              ),
            ),

            if (current.actionWidget != null) ...[
              const SizedBox(height: 14),
              current.actionWidget!,
            ],

            const SizedBox(height: 18),

            // Progress Indicators (Dots)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(steps.length, (index) {
                final isActive = index == _currentStep;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: isActive ? 22 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isActive
                        ? current.accentColor
                        : (isDark ? Colors.white24 : Colors.black12),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),

            const SizedBox(height: 16),

            // Navigation Buttons (Kembali & Lanjut)
            Row(
              children: [
                if (_currentStep > 0) ...[
                  Expanded(
                    flex: 1,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(
                          color: Theme.of(context)
                              .dividerColor
                              .withValues(alpha: 0.25),
                        ),
                      ),
                      onPressed: _prevStep,
                      child: Text(
                        context.trPair('Kembali', 'Back'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: 2,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: current.accentGradient,
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: current.accentColor.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _nextStep(steps.length),
                      child: Text(
                        _currentStep == steps.length - 1
                            ? context.trPair(
                                'Mulai Sekarang 🚀', 'Get Started 🚀')
                            : context.trPair('Lanjut →', 'Next →'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          fontFamily: 'Poppins',
                        ),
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
      ),
    );
  }
}
