import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../inti/tema/design_tokens.dart';
import '../../inti/l10n/app_l10n.dart';
import '../penyedia/penyedia_aktivitas.dart';
import 'layar_detail_program.dart';
import 'layar_meditasi.dart';
import 'widget_kalender_kehamilan.dart';

class ProgramScreen extends StatefulWidget {
  const ProgramScreen({super.key});

  @override
  State<ProgramScreen> createState() => _ProgramScreenState();
}

class _ProgramScreenState extends State<ProgramScreen>
    with TickerProviderStateMixin {
  TabController? _tabCtrl;
  int _lastTabLength = 0;

  void _syncTabController(int length) {
    if (_tabCtrl != null && _lastTabLength == length) return;
    _tabCtrl?.dispose();
    _lastTabLength = length;
    _tabCtrl = TabController(length: length, vsync: this);
    _tabCtrl!.addListener(() {
      if (!_tabCtrl!.indexIsChanging) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tabCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gLower = context.watch<ActivityProvider>().gender.trim().toLowerCase();
    final isFemale =
        gLower == 'wanita' || gLower == 'female' || gLower == 'perempuan' || gLower == 'p';
    final tabCount = isFemale ? 4 : 3;
    _syncTabController(tabCount);
    final ctrl = _tabCtrl!;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        title: Text('Program',
            style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w800,
                color: Theme.of(context).textTheme.titleLarge?.color)),
        actions: [
          Container(
            width: 38,
            height: 38,
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: theme.dividerColor.withValues(alpha: 0.1),
              ),
            ),
            child: Image.asset(
              'assets/images/logo_brin.webp',
              fit: BoxFit.contain,
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: TabBar(
            controller: ctrl,
            dividerColor: Colors.transparent,
            indicatorColor: Colors.transparent,
            indicator: const BoxDecoration(),
            labelColor: Theme.of(context).colorScheme.primary,
            unselectedLabelColor: theme.hintColor,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            isScrollable: false,
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            onTap: (index) {
              setState(() {}); // Trigger rebuild instan saat tap
            },
            tabs: [
              _buildTab(0, '🥗', context.trPair('Diet', 'Diet')),
              _buildTab(1, '🧘', context.trPair('Meditasi', 'Meditation')),
              _buildTab(2, '🏆', context.trPair('Pencapaian', 'Achievements')),
              if (isFemale)
                _buildTab(3, '🌸', context.trPair('Kes. Wanita', 'Women\'s')),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: ctrl,
        children: [
          const _DietTab(),
          const _MeditationTab(),
          const _AchievementTab(),
          if (isFemale) const PregnancyCalendarTab(),
        ],
      ),
    );
  }

  Widget _buildTab(int index, String emoji, String label) {
    final isActive = (_tabCtrl?.index ?? 0) == index;
    return Tab(
      height: 46,
      child: SizedBox(
        width: double.infinity,
        height: 46,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: isActive
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: isActive
                ? [
                    BoxShadow(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.28),
                        blurRadius: 8,
                        offset: const Offset(0, 3))
                  ]
                : [],
            border: Border.all(
              color: isActive
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).dividerColor.withValues(alpha: 0.14),
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 13)),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12.5,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                      color:
                          isActive ? Colors.white : Theme.of(context).hintColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DietTab extends StatelessWidget {
  const _DietTab();
  static List<Map<String, dynamic>> _buildDiets(bool isEn) => [
    {
      'emoji': '🌿',
      'name': 'Mediterranean',
      'cal': 1800,
      'badge': isEn ? 'POPULAR' : 'TERPOPULER',
      'badgeColor': AppColors.success,
      'desc': isEn
          ? 'Rich in vegetables, fish, and olive oil. Optimal heart protection.'
          : 'Kaya sayuran, ikan, minyak zaitun. Proteksi jantung optimal.',
      'longDesc': isEn
          ? 'The Mediterranean diet is based on traditional foods from countries bordering the Mediterranean Sea. It emphasizes vegetables, fruits, whole grains, legumes, fish, and extra virgin olive oil, while limiting red meat and sugar.\n\nGreat for maintaining healthy cholesterol, blood pressure, and long-term heart health.'
          : 'Diet Mediterania didasarkan pada makanan tradisional masyarakat sekitar Laut Mediterania. Diet ini menekankan konsumsi sayuran, buah-buahan, biji-bijian utuh, kacang-kacangan, ikan, dan minyak zaitun ekstra perawan, dengan batasan asupan daging merah dan gula.\n\nSangat baik untuk menjaga kolesterol, tekanan darah, dan kesehatan jantung jangka panjang.',
      'allowed': isEn
          ? 'Fresh vegetables, omega-3 rich seafood, extra virgin olive oil, walnuts, whole fruits.'
          : 'Sayuran segar, ikan laut kaya omega-3, minyak zaitun murni, kacang kenari, buah utuh.',
      'avoid': isEn
          ? 'Added sugars, processed meats, refined carbs, and refined sunflower oil.'
          : 'Gula tambahan, daging olahan, karbohidrat rafinasi, dan minyak bunga matahari olahan.'
    },
    {
      'emoji': '🥑',
      'name': 'Keto Diet',
      'cal': 1600,
      'badge': 'TRENDING',
      'badgeColor': AppColors.warning,
      'desc': isEn
          ? 'Very low carb. Rapid weight loss.'
          : 'Sangat rendah karbohidrat. Penurunan berat badan cepat.',
      'longDesc': isEn
          ? 'The Ketogenic Diet focuses on high fat intake and very low carbohydrates. This puts the body into a metabolic state called "Ketosis", making it highly efficient at burning fat for energy.\n\nSuitable for rapid weight loss, though it requires strict macronutrient discipline.'
          : 'Diet Ketogenik berfokus pada asupan lemak tinggi dan karbohidrat sangat rendah. Hal ini memaksa tubuh masuk ke status metabolik "Ketosis", di mana tubuh menjadi sangat efisien dalam membakar lemak menjadi energi.\n\nCocok untuk penurunan berat badan drastis dalam waktu singkat, namun butuh kedisiplinan makro-nutrien.',
      'allowed': isEn
          ? 'Fresh meat, eggs, pure butter, natural cheese, fatty fish, and avocado.'
          : 'Daging segar, telur, mentega murni, keju murni, ikan berlemak, dan alpukat.',
      'avoid': isEn
          ? 'Rice, bread, pasta, sugar, sweet drinks, and high-sugar fruits.'
          : 'Nasi, roti, pasta, gula, minuman manis, dan buah tinggi gula.'
    },
    {
      'emoji': '🥦',
      'name': 'Intermittent Fasting',
      'cal': 1700,
      'badge': '',
      'badgeColor': Colors.transparent,
      'desc': isEn
          ? '16:8 eating pattern. Focus on eating windows.'
          : 'Pola makan 16:8. Fokus pada jendela makan.',
      'longDesc': isEn
          ? 'Intermittent Fasting (IF) is a time-based eating pattern where you restrict eating to a specific window. A popular method is 16:8 (fast 16 hours, eat within 8 hours).\n\nNote: IF benefits strongly depend on food quality, portions, and consistency. If you have medical conditions (e.g., diabetes, pregnancy, or eating disorders), consult a healthcare professional first.'
          : 'Intermittent Fasting (IF) adalah pola makan berbasis waktu: Anda membatasi waktu makan pada jendela tertentu. Metode populer adalah 16:8 (puasa 16 jam, makan dalam 8 jam).\n\nCatatan: manfaat IF sangat bergantung pada kualitas makanan, porsi, dan konsistensi. Jika punya kondisi medis (misalnya diabetes, hamil, atau gangguan makan), sebaiknya konsultasi tenaga kesehatan sebelum mencoba.',
      'referencesTags': ['fasting', 'diet', 'sugar', 'activity'],
      'allowed': isEn
          ? 'During eating window: Balanced healthy meals (vegetables, protein, complex carbs).'
          : 'Saat jendela makan: Pola makan seimbang sehat (sayur, protein, karbo kompleks).',
      'avoid': isEn
          ? 'During fasting window: No caloric intake. Only plain water, unsweetened coffee/tea allowed.'
          : 'Saat jendela puasa: Dilarang mengonsumsi apapun yang berkalori. Hanya air putih, kopi/teh tanpa gula yang diizinkan.'
    },
    {
      'emoji': '🌾',
      'name': 'Whole Food Plant',
      'cal': 1900,
      'badge': isEn ? 'NEW' : 'BARU',
      'badgeColor': AppColors.info,
      'desc': isEn
          ? 'Whole plant-based. Eco-friendly & healthy.'
          : 'Berbasis tanaman utuh. Ramah lingkungan & kesehatan.',
      'longDesc': isEn
          ? 'The Whole Food Plant-Based (WFPB) diet emphasizes plant foods that are unrefined or minimally processed. It is ethical and clinically shown to help reverse several chronic disease risks.\n\nRelies heavily on vegetables, oats, quinoa, and a wide variety of legumes.'
          : 'Diet Berbasis Tanaman Utuh (WFPB) menekankan konsumsi makanan dari tanaman yang tidak melalui atau hanya sedikit proses pengolahan kimia. Diet ini sangat etis dan juga terbukti membalikkan beberapa risiko penyakit kronis.\n\nSangat mengandalkan sayuran, oat, quinoa, dan berbagai macam kacang-kacangan.',
      'allowed': isEn
          ? 'Whole grains, legumes, tubers, local vegetables, and mushrooms.'
          : 'Gandum utuh, polong-polongan, umbi-umbian, sayur mayur lokal, dan jamur.',
      'avoid': isEn
          ? 'All animal meats, dairy products, and ultra-processed vegan substitutes.'
          : 'Segala bentuk daging hewani, susu sapi/turunannya, dan makanan nabati hasil olahan pabrik (seperti sosis vegan instan).'
    },
  ];

  void _confirmCancelDiet(BuildContext context, String dietName) {
    final ap = context.read<ActivityProvider>();
    ap.cancelDietProgram();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          context.trPair(
            'Program diet "$dietName" dibatalkan. Target kalori kembali normal.',
            'Diet program "$dietName" cancelled. Calorie target reset to normal.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final theme = Theme.of(context);
    final ap = context.watch<ActivityProvider>();
    final activeDiet = ap.activeDietProgram;
    final activityRec = ap.dietActivityRecommendation;
    final foodRec = ap.dietFoodRecommendation;
    final diets = _buildDiets(isEn);

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (activeDiet != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary.withValues(alpha: 0.15),
                  AppColors.success.withValues(alpha: 0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: const Text('🥗', style: TextStyle(fontSize: 18)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.trPair('Diet Aktif', 'Active Diet'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          Text(
                            '$activeDiet • ${ap.calorieTarget} ${context.trPair('kkal/hari', 'kcal/day')}',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _confirmCancelDiet(context, activeDiet),
                      icon: const Icon(Icons.close_rounded, size: 15),
                      label: Text(
                        context.trPair('Batalkan Diet', 'Cancel Diet'),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: BorderSide(
                          color: Colors.redAccent.withValues(alpha: 0.5),
                        ),
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
                if (activityRec != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🏃 ', style: TextStyle(fontSize: 13)),
                      Expanded(
                        child: Text(
                          '${context.trPair('Saran Aktivitas:', 'Activity Tip:')} $activityRec',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.82),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (foodRec != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🍽️ ', style: TextStyle(fontSize: 13)),
                      Expanded(
                        child: Text(
                          '${context.trPair('Saran Makanan:', 'Food Tip:')} $foodRec',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.82),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
        ...diets.map((d) {
          final isCurrentDiet = activeDiet == d['name'].toString();
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: theme.extension<AppThemeExtension>()?.gradientCard ??
                      AppColors.gradientCard),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isCurrentDiet
                    ? theme.colorScheme.primary
                    : theme.dividerColor.withValues(alpha: 0.12),
                width: isCurrentDiet ? 1.8 : 1,
              ),
            ),
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        ProgramDetailScreen(data: d, type: 'diet'),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    Text(d['emoji'].toString(),
                        style: const TextStyle(fontSize: 34)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                d['name'].toString(),
                                style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    color: theme.textTheme.titleMedium?.color,
                                    fontFamily: 'Poppins'),
                              ),
                              if (isCurrentDiet)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    context.trPair('AKTIF', 'ACTIVE'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                )
                              else if (d['badge'].toString().isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: (d['badgeColor'] as Color)
                                          .withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(6)),
                                  child: Text(d['badge'].toString(),
                                      style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: d['badgeColor'] as Color)),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            d['desc'].toString(),
                            textAlign: TextAlign.start,
                            style: TextStyle(
                                fontSize: 13,
                                color: theme.textTheme.bodySmall?.color,
                                height: 1.4),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.trPair(
                                'Target: ${d['cal']} kkal/hari',
                                'Target: ${d['cal']} kcal/day'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color:
                                  theme.extension<AppThemeExtension>()?.warning ??
                                      AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 82,
                      child: isCurrentDiet
                          ? OutlinedButton(
                              onPressed: () => _confirmCancelDiet(
                                  context, d['name'].toString()),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.redAccent,
                                side: BorderSide(
                                  color: Colors.redAccent.withValues(alpha: 0.6),
                                ),
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 8),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              child: Text(
                                context.trPair('Batal', 'Cancel'),
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: theme.colorScheme.primary
                                        .withValues(alpha: 0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: TrText('Pilih',
                                    enText: 'Select',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white)),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _AchievementDef {
  final String id;
  final String emoji;
  final int target;
  final String titleId;
  final String titleEn;
  final String descId;
  final String descEn;
  final Color accentColor;
  final bool isStreakBased;

  const _AchievementDef({
    required this.id,
    required this.emoji,
    required this.target,
    required this.titleId,
    required this.titleEn,
    required this.descId,
    required this.descEn,
    required this.accentColor,
    this.isStreakBased = false,
  });
}

class _AchievementTab extends StatefulWidget {
  const _AchievementTab();

  @override
  State<_AchievementTab> createState() => _AchievementTabState();
}

class _AchievementTabState extends State<_AchievementTab> {
  final Map<String, Set<String>> _completedDates = {};
  final Map<String, String> _unlockedAt = {};
  bool _loaded = false;
  String _lastSyncSignature = '';

  static const List<_AchievementDef> _definitions = [
    _AchievementDef(
      id: 'steps_8k_7d',
      emoji: '👟',
      target: 7,
      titleId: 'Pelangkah Konsisten',
      titleEn: 'Consistent Walker',
      descId: 'Capai minimal 8.000 langkah/hari selama 7 hari.',
      descEn: 'Reach at least 8,000 steps/day for 7 days.',
      accentColor: Color(0xFF0EA5E9),
    ),
    _AchievementDef(
      id: 'steps_30d',
      emoji: '🏃',
      target: 30,
      titleId: 'Pejalan Maraton',
      titleEn: 'Marathon Walker',
      descId: 'Tempuh minimal 6.000 langkah/hari selama 30 hari.',
      descEn: 'Walk at least 6,000 steps/day for 30 days.',
      accentColor: Color(0xFF0284C7),
    ),
    _AchievementDef(
      id: 'hydration_7d',
      emoji: '💧',
      target: 7,
      titleId: 'Master Hidrasi',
      titleEn: 'Hydration Master',
      descId: 'Penuhi target minum air harian selama 7 hari.',
      descEn: 'Hit your daily water intake target for 7 days.',
      accentColor: Color(0xFF06B6D4),
    ),
    _AchievementDef(
      id: 'sleep_bedtime_7d',
      emoji: '🛌',
      target: 7,
      titleId: 'Konsisten Jam Tidur Ideal',
      titleEn: 'Healthy Bedtime Routine',
      descId: 'Tidur teratur pukul 20.30–23.30 (≥7 jam) selama 7 hari.',
      descEn: 'Go to bed between 20:30–23:30 (≥7h sleep) for 7 days.',
      accentColor: Color(0xFF6366F1),
    ),
    _AchievementDef(
      id: 'sleep_14d',
      emoji: '🌙',
      target: 14,
      titleId: 'Tidur Cukup & Berkualitas',
      titleEn: 'Quality Rest Architect',
      descId: 'Tidur cukup minimal 7 jam tiap malam selama 14 hari.',
      descEn: 'Sleep at least 7 hours per night for 14 days.',
      accentColor: Color(0xFF8B5CF6),
    ),
    _AchievementDef(
      id: 'calorie_log_7d',
      emoji: '🥗',
      target: 7,
      titleId: 'Pola Makan Terjaga',
      titleEn: 'Balanced Nutrition',
      descId: 'Catat makan harian & jaga kalori sesuai target selama 7 hari.',
      descEn: 'Log daily meals within your calorie target for 7 days.',
      accentColor: Color(0xFF10B981),
    ),
    _AchievementDef(
      id: 'burn_7d',
      emoji: '⚡',
      target: 7,
      titleId: 'Pembakar Kalori Aktif',
      titleEn: 'Active Calorie Burner',
      descId: 'Bakar minimal 150 kkal/hari lewat olahraga atau aktivitas 7 hari.',
      descEn: 'Burn at least 150 kcal/day through workouts for 7 days.',
      accentColor: Color(0xFFF97316),
    ),
    _AchievementDef(
      id: 'streak_7d',
      emoji: '🔥',
      target: 7,
      titleId: 'Api Streak Membara',
      titleEn: 'Blazing 7-Day Streak',
      descId: 'Pertahankan streak kebiasaan sehat 7 hari berturut-turut.',
      descEn: 'Maintain an active healthy streak for 7 consecutive days.',
      accentColor: Color(0xFFEF4444),
      isStreakBased: true,
    ),
    _AchievementDef(
      id: 'streak_30d',
      emoji: '👑',
      target: 30,
      titleId: 'Legenda Streak 30 Hari',
      titleEn: '30-Day Streak Legend',
      descId: 'Pertahankan streak kebiasaan sehat 30 hari berturut-turut.',
      descEn: 'Maintain an active healthy streak for 30 consecutive days.',
      accentColor: Color(0xFFD97706),
      isStreakBased: true,
    ),
    _AchievementDef(
      id: 'cerdik_30d',
      emoji: '🫀',
      target: 30,
      titleId: 'Hidup Bebas Asap CERDIK',
      titleEn: 'CERDIK Smoke-Free Life',
      descId: '5.000+ langkah, hidrasi terjaga & bebas asap rokok 30 hari.',
      descEn: '5,000+ steps, good hydration & smoke-free for 30 days.',
      accentColor: Color(0xFFEC4899),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  String get _todayStr => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final prefix = mounted ? context.read<ActivityProvider>().userPrefix : 'guest_';
    final map = <String, Set<String>>{};
    final unlocked = <String, String>{};
    for (final def in _definitions) {
      final list = prefs.getStringList('${prefix}challenge_days_${def.id}') ??
          const [];
      map[def.id] = list.toSet();
      final ts = prefs.getString('${prefix}steam_ach_unlocked_${def.id}');
      if (ts != null && ts.isNotEmpty) {
        unlocked[def.id] = ts;
      }
    }
    if (!mounted) return;
    setState(() {
      _completedDates
        ..clear()
        ..addAll(map);
      _unlockedAt
        ..clear()
        ..addAll(unlocked);
      _loaded = true;
    });
    if (mounted) {
      await _syncAutoProgress(context.read<ActivityProvider>());
    }
  }

  int _bestStreak(ActivityProvider ap) {
    final st = ap.healthStreak;
    return st.currentStreak > st.longestStreak
        ? st.currentStreak
        : st.longestStreak;
  }

  Set<String> _autoQualifiedDatesFor(String id, ActivityProvider ap) {
    final result = <String>{};
    for (final s in ap.dailySummariesWithToday) {
      if (s.date.isEmpty) continue;
      bool met = false;
      switch (id) {
        case 'steps_8k_7d':
          met = s.steps >= 8000;
          break;
        case 'steps_30d':
          met = s.steps >= 6000;
          break;
        case 'hydration_7d':
          met = s.waterGlasses >= ap.waterTarget;
          break;
        case 'calorie_log_7d':
          met = s.caloriesConsumed > 0 && s.caloriesConsumed <= ap.calorieTarget;
          break;
        case 'burn_7d':
          met = s.caloriesBurned >= 150;
          break;
        case 'sleep_14d':
          met = s.sleepHours >= 7.0;
          break;
        case 'cerdik_30d':
          met = s.steps >= 5000 &&
              s.waterGlasses >= (ap.waterTarget * 0.75).ceil() &&
              !s.isSmoker;
          break;
      }
      if (met) result.add(s.date);
    }

    if (id == 'sleep_bedtime_7d' || id == 'sleep_14d') {
      for (final rec in ap.sleepLogs) {
        if (rec.date.isEmpty) continue;
        if (id == 'sleep_bedtime_7d') {
          if (rec.durationHours >= 7.0 &&
              rec.bedtimeMinute >= 20 * 60 + 30 &&
              rec.bedtimeMinute <= 23 * 60 + 30) {
            result.add(rec.date);
          }
        } else if (rec.durationHours >= 7.0) {
          result.add(rec.date);
        }
      }
    }

    if (_isAutoMetToday(id, ap)) {
      result.add(_todayStr);
    }
    return result;
  }

  bool _isAutoMetToday(String id, ActivityProvider ap) {
    switch (id) {
      case 'steps_8k_7d':
        return ap.steps >= 8000;
      case 'steps_30d':
        return ap.steps >= 6000;
      case 'hydration_7d':
        return ap.waterGlasses >= ap.waterTarget;
      case 'sleep_bedtime_7d':
        final sleep = ap.todaySleepRecord;
        return sleep != null &&
            sleep.durationHours >= 7.0 &&
            sleep.bedtimeMinute >= 20 * 60 + 30 &&
            sleep.bedtimeMinute <= 23 * 60 + 30;
      case 'sleep_14d':
        return ap.todaySleepRecord?.isAdequate == true;
      case 'calorie_log_7d':
        return ap.calorieConsumed > 0 && ap.calorieConsumed <= ap.calorieTarget;
      case 'burn_7d':
        return ap.caloriesBurned >= 150;
      case 'cerdik_30d':
        return ap.steps >= 5000 &&
            ap.waterGlasses >= (ap.waterTarget * 0.75).ceil() &&
            !ap.isSmoker;
      default:
        return false;
    }
  }

  String _activitySignature(ActivityProvider ap) {
    final s = ap.todaySleepRecord;
    return '${ap.steps}_${ap.waterGlasses}_${ap.calorieConsumed}_'
        '${ap.caloriesBurned}_${ap.isSmoker}_${ap.healthStreak.currentStreak}_'
        '${ap.sleepLogs.length}_${s?.bedtimeMinute ?? -1}_${s?.durationHours ?? 0}_'
        '${ap.dailySummariesWithToday.length}';
  }

  Future<void> _syncAutoProgress(ActivityProvider ap) async {
    final prefs = await SharedPreferences.getInstance();
    final prefix = ap.userPrefix;
    var changed = false;
    final bestStreak = _bestStreak(ap);

    for (final def in _definitions) {
      int count;
      if (def.isStreakBased) {
        count = bestStreak;
      } else {
        final saved = _completedDates.putIfAbsent(def.id, () => <String>{});
        final autoDates = _autoQualifiedDatesFor(def.id, ap);
        final beforeLen = saved.length;
        saved.addAll(autoDates);
        if (saved.length != beforeLen) {
          changed = true;
          await prefs.setStringList(
              '${prefix}challenge_days_${def.id}', saved.toList());
        }
        count = saved.length;
      }

      if (count >= def.target && !_unlockedAt.containsKey(def.id)) {
        final nowLabel = DateFormat('dd MMM yyyy').format(DateTime.now());
        _unlockedAt[def.id] = nowLabel;
        await prefs.setString('${prefix}steam_ach_unlocked_${def.id}', nowLabel);
        changed = true;
      }
    }

    if (changed && mounted) {
      setState(() {});
    }
  }

  int _progressFor(_AchievementDef def, ActivityProvider ap) {
    if (def.isStreakBased) {
      return _bestStreak(ap).clamp(0, def.target);
    }
    final merged = <String>{
      ...?_completedDates[def.id],
      ..._autoQualifiedDatesFor(def.id, ap),
    };
    return merged.length.clamp(0, def.target);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEn = context.isEn;
    final ap = context.watch<ActivityProvider>();

    if (!_loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    final sig = _activitySignature(ap);
    if (sig != _lastSyncSignature) {
      _lastSyncSignature = sig;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncAutoProgress(ap);
      });
    }

    final items = _definitions.map((def) {
      final count = _progressFor(def, ap);
      final isUnlocked =
          count >= def.target || _unlockedAt.containsKey(def.id);
      return (
        def: def,
        count: isUnlocked ? def.target : count,
        unlocked: isUnlocked,
        dateLabel: _unlockedAt[def.id],
      );
    }).toList()
      ..sort((a, b) {
        if (a.unlocked == b.unlocked) return 0;
        return a.unlocked ? -1 : 1;
      });

    final unlockedTotal = items.where((item) => item.unlocked).length;
    final totalCount = items.length;

    return ListView.separated(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        14,
        16,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: items.length + 1,
      separatorBuilder: (_, idx) => idx == 0
          ? const SizedBox(height: 4)
          : Divider(
              height: 1,
              color: theme.dividerColor.withValues(alpha: isDark ? 0.16 : 0.12),
            ),
      itemBuilder: (_, idx) {
        if (idx == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Text(
                  isEn
                      ? 'ACHIEVEMENTS ($unlockedTotal / $totalCount)'
                      : 'PENCAPAIAN ($unlockedTotal / $totalCount)',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: theme.textTheme.bodySmall?.color,
                  ),
                ),
              ],
            ),
          );
        }

        final item = items[idx - 1];
        final def = item.def;
        final unlocked = item.unlocked;
        final accent = def.accentColor;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: unlocked
                      ? accent.withValues(alpha: isDark ? 0.22 : 0.12)
                      : theme.dividerColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: unlocked
                        ? accent.withValues(alpha: 0.65)
                        : theme.dividerColor.withValues(alpha: 0.24),
                    width: unlocked ? 1.5 : 1.0,
                  ),
                ),
                child: Center(
                  child: Opacity(
                    opacity: unlocked ? 1.0 : 0.42,
                    child: Text(
                      def.emoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEn ? def.titleEn : def.titleId,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: unlocked
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isEn ? def.descEn : def.descId,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        unlocked
                            ? Icons.check_circle_rounded
                            : Icons.lock_outline_rounded,
                        size: 14,
                        color: unlocked ? AppColors.success : theme.hintColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        unlocked
                            ? (isEn ? 'Achieved' : 'Tercapai')
                            : (isEn ? 'Locked' : 'Belum Tercapai'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: unlocked ? AppColors.success : theme.hintColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    unlocked
                        ? (item.dateLabel ??
                            DateFormat('dd MMM yyyy').format(DateTime.now()))
                        : '${item.count}/${def.target} ${isEn ? 'd' : 'hari'}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: theme.hintColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MeditationTab extends StatelessWidget {
  const _MeditationTab();
  static List<Map<String, dynamic>> _buildMeds(bool isEn) => [
    {
      'emoji': '🌅',
      'title': isEn ? 'Morning Meditation' : 'Meditasi Pagi',
      'duration': isEn ? '10 min' : '10 menit',
      'level': isEn ? 'Beginner' : 'Pemula',
      'desc': isEn
          ? 'Start the day with calm and positive focus. A simple breathing exercise designed to open your day with mental clarity.'
          : 'Mulai hari dengan ketenangan dan fokus positif. Latihan pernapasan sederhana yang dirancang untuk membuka hari Anda dengan kejernihan pikiran.'
    },
    {
      'emoji': '💼',
      'title': 'Breath for Focus',
      'duration': isEn ? '5 min' : '5 menit',
      'level': isEn ? 'All Levels' : 'Semua',
      'desc': isEn
          ? '4-7-8 breathing technique to boost concentration. Ideal between work hours or whenever you feel stuck.'
          : 'Teknik pernapasan 4-7-8 untuk meningkatkan konsentrasi. Cocok dilakukan di sela-sela jam kerja atau saat merasa buntu.'
    },
    {
      'emoji': '🌙',
      'title': 'Sleep Meditation',
      'duration': isEn ? '20 min' : '20 menit',
      'level': isEn ? 'All Levels' : 'Semua',
      'desc': isEn
          ? 'Deeply relax body and mind before sleeping. Follow the breath rhythm to guide brainwaves into the delta phase.'
          : 'Relaksasi tubuh sedalam-dalamnya dan pikiran sebelum tidur. Ikuti alunan nafas untuk mengantarkan gelombang otak masuk ke fase delta.'
    },
    {
      'emoji': '😰',
      'title': 'Anxiety Relief',
      'duration': isEn ? '15 min' : '15 menit',
      'level': isEn ? 'Intermediate' : 'Menengah',
      'desc': isEn
          ? 'Scientifically lower cortisol levels with diaphragmatic breathing. Helps calm a tense nervous system within minutes.'
          : 'Turunkan kadar kortisol secara ilmiah dengan pernapasan perut. Membantu menenangkan sistem saraf yang sedang tegang dalam hitungan menit.'
    },
  ];

  @override
  Widget build(BuildContext context) {
    final meds = _buildMeds(context.isEn);
    return ListView.builder(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: meds.length,
      itemBuilder: (context, i) {
        final m = meds[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: Theme.of(context)
                          .extension<AppThemeExtension>()
                          ?.gradientCard ??
                      AppColors.gradientCard),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color:
                      Theme.of(context).dividerColor.withValues(alpha: 0.1))),
          child: InkWell(
            onTap: () {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => MeditationScreen(data: m)));
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  Text(m['emoji'].toString(),
                      style: const TextStyle(fontSize: 38)),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m['title'].toString(),
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.color,
                              fontFamily: 'Poppins')),
                      const SizedBox(height: 4),
                      Text(m['desc'].toString(),
                          textAlign: TextAlign.start,
                          style: TextStyle(
                              fontSize: 13,
                              color:
                                  Theme.of(context).textTheme.bodySmall?.color,
                              height: 1.4),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 6),
                      Text('⏱ ${m['duration']}  •  🏷 ${m['level']}',
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.color)),
                    ],
                  )),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 72,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.2),
                                blurRadius: 4,
                                offset: const Offset(0, 2))
                          ]),
                      child: const Center(
                        child: TrText('Mulai',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                      ),
                    ),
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
