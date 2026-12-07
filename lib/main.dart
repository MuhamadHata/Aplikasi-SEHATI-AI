import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sehati_step_notif/sehati_step_notif.dart';
import 'package:workmanager/workmanager.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'inti/tema/tema_aplikasi.dart';
import 'inti/tema/design_tokens.dart';
import 'inti/tema/ui_komponen.dart';
import 'layar/layar_pembuka.dart';
import 'layar/layar_pengantar.dart';
import 'layar/layar_autentikasi.dart';
import 'layar/layar_beranda.dart';
import 'layar/layar_chatbot_konsultasi.dart';
import 'layar/layar_sehati_ai.dart';
import 'layar/layar_pindai_makanan.dart';
import 'layar/layar_pindai_luka.dart';
import 'layar/layar_pindai_kecantikan.dart';
import 'layar/layar_latihan_ai.dart';
import 'layar/layar_preferensi_latihan.dart';
import 'layar/layar_pindai_diabetes.dart';
import 'layar/layar_aktivitas.dart';
import 'layar/layar_riwayat_aktivitas.dart';
import 'layar/layar_program.dart';
import 'layar/layar_profil.dart';
import 'layar/layar_pengaturan_profil.dart';
import 'layar/layar_direktori_latihan.dart';
import 'layar/layar_kesehatan_bulanan.dart';
import 'layar/layar_kalkulator_langkah.dart';
import 'layar/layar_referensi.dart';
import 'layar/layar_aging_score.dart';
import 'layar/layar_gula_darah.dart';
import 'layar/layar_input_manual_makanan.dart';
import 'layar/layar_riwayat_makanan.dart';
import 'layar/layar_gait_analysis.dart';
import 'layar/layar_tes_mbti.dart';
import 'layar/layar_tren_kesehatan.dart';
import 'layar/widget_kalender_kehamilan.dart';
import 'layar/layar_nubi_demo.dart';
import 'layar/layar_tentang.dart';
import 'package:provider/provider.dart';
import 'penyedia/penyedia_aktivitas.dart';
import 'penyedia/penyedia_gula_darah.dart';
import 'penyedia/penyedia_tema.dart';
import 'penyedia/penyedia_bahasa.dart';
import 'inti/l10n/app_l10n.dart';
import 'inti/layanan/layanan_gemini.dart';
import 'inti/layanan/layanan_notifikasi.dart';
import 'inti/layanan/konfigurasi_layanan_latar.dart';

@pragma('vm:entry-point')
void sehatiStepWatchdogDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await SehatiStepNotif.startStepService();
      await SehatiStepNotif.flushSensor();
      await SehatiStepNotif.ensureVisible();
      await NotificationService().checkAndFireBackgroundNudgesFromPrefs();
    } catch (_) {}
    return true;
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await initializeDateFormatting('id_ID', null);
    await initializeDateFormatting('en_US', null);
  } catch (_) {}

  // Pre-load theme & language BEFORE runApp to avoid flash of wrong theme/language
  final prefs = await SharedPreferences.getInstance();
  final savedDark = prefs.getBool('isDarkMode') ?? false;
  final savedLanguage =
      prefs.getString(LanguageProvider.prefKey) ?? LanguageProvider.indonesian;

  try {
    await Supabase.initialize(
      url: 'https://hckuwrzfkvhiddhejfth.supabase.co',
      anonKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imhja3V3cnpma3ZoaWRkaGVqZnRoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQ0NzUwNTAsImV4cCI6MjA5MDA1MTA1MH0.LdDwFktdWB8nDLbfZTZhmF_YU52alScU5T0e7yJRTGc',
    );
    await NotificationService().init();
    GeminiService.instance.initialize();

    // Inisialisasi background service secara aman (autoStart: false, tidak crash saat peluncuran)
    await BackgroundServiceConfig.initialize();

    // Watchdog berkala agar notifikasi langkah selalu muncul kembali bila terhapus
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await Workmanager().initialize(sehatiStepWatchdogDispatcher);
      await Workmanager().registerPeriodicTask(
        'sehati_step_notif_watchdog',
        'sehatiStepNotifWatchdog',
        frequency: const Duration(minutes: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    }
  } catch (e) {
    debugPrint('Initialization error: $e');
  }
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: savedDark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ActivityProvider()),
        ChangeNotifierProvider(create: (_) => BloodGlucoseProvider()),
        ChangeNotifierProvider(
            create: (_) => ThemeProvider(initialDark: savedDark)),
        ChangeNotifierProvider(
            create: (_) => LanguageProvider(initialCode: savedLanguage)),
      ],
      child: const SehatiAIApp(),
    ),
  );
}

class SehatiAIApp extends StatelessWidget {
  const SehatiAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<ThemeProvider, LanguageProvider>(
      builder: (context, themeProvider, languageProvider, child) {
        return MaterialApp(
          title: 'SEHATI-AI',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode:
              themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          initialRoute: '/',
          onGenerateRoute: (settings) {
            switch (settings.name) {
              case '/':
              case '/splash':
                return _fadeRoute(const SplashScreen(), settings);
              case '/onboarding':
                return _fadeRoute(const OnboardingScreen(), settings);
              case '/auth':
                return _fadeRoute(const AuthScreen(), settings);
              case '/setup-profile':
                return _fadeRoute(const SetupProfileScreen(), settings);
              case '/home':
                return _fadeRoute(const MainScaffold(), settings);
              case '/food-scan':
                return MaterialPageRoute(
                    builder: (_) => const FoodScanScreen(), settings: settings);
              case '/wound-scan':
                return MaterialPageRoute(
                    builder: (_) => const WoundScanScreen(), settings: settings);
              case '/ai-chat':
              case '/consultation-chat':
                return MaterialPageRoute(
                    builder: (_) => const ConsultationChatScreen(),
                    settings: settings);
              case '/beauty-scan':
                return MaterialPageRoute(
                    builder: (_) => const BeautyScanScreen(), settings: settings);
              case '/workout-ai':
                return MaterialPageRoute(
                    builder: (_) => const WorkoutAIScreen(), settings: settings);
              case '/workout-preferences':
                return MaterialPageRoute(
                    builder: (_) => const WorkoutPreferencesScreen(), settings: settings);
              case '/diabetes-scan':
                return MaterialPageRoute(
                    builder: (_) => const DiabetesScanScreen(), settings: settings);
              case '/activity-history':
                return MaterialPageRoute(
                    builder: (_) => const ActivityHistoryScreen(), settings: settings);
              case '/exercise-directory':
                return MaterialPageRoute(
                    builder: (_) => const ExerciseDirectoryScreen(), settings: settings);
              case '/monthly-health':
                return MaterialPageRoute(
                    builder: (_) => const MonthlyHealthScreen(), settings: settings);
              case '/step-calculator':
                return MaterialPageRoute(
                    builder: (_) => const StepCalorieCalculatorScreen(), settings: settings);
              case '/references':
                return MaterialPageRoute(
                    builder: (_) => const ReferencesScreen(), settings: settings);
              case '/aging-score':
                return MaterialPageRoute(
                    builder: (_) => const LifestyleAgingScoreScreen(), settings: settings);
              case '/blood-glucose':
                return MaterialPageRoute(
                    builder: (_) => const BloodGlucoseScreen(), settings: settings);
              case '/input-manual-makanan':
                return MaterialPageRoute(
                    builder: (_) => const ManualFoodSearchScreen(), settings: settings);
              case '/food-history':
                return MaterialPageRoute(
                    builder: (_) => const FoodHistoryScreen(), settings: settings);
              case '/gait-analysis':
                return MaterialPageRoute(
                    builder: (_) => const GaitAnalysisScreen(), settings: settings);
              case '/tes-mbti':
                return MaterialPageRoute(
                    builder: (_) => const MBTITestScreen(), settings: settings);
              case '/health-trends':
                return MaterialPageRoute(
                    builder: (_) => const HealthTrajectoryScreen(), settings: settings);
              case '/pregnancy-calendar':
                return MaterialPageRoute(
                    builder: (_) => Scaffold(
                          appBar: AppBar(
                            title: const TrText('Kalender Kehamilan',
                                enText: 'Pregnancy Calendar',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                          body: const PregnancyCalendarTab(),
                        ),
                    settings: settings);
              case '/nubi-demo':
                return MaterialPageRoute(
                    builder: (_) => const NubiDemoScreen(), settings: settings);
              case '/about':
                return MaterialPageRoute(
                    builder: (_) => const LayarTentang(), settings: settings);
              default:
                return _fadeRoute(const SplashScreen(), settings);
            }
          },
        );
      },
    );
  }

  PageRouteBuilder _fadeRoute(Widget page, RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (context, anim, __, child) {
        if (MediaQuery.disableAnimationsOf(context)) {
          return FadeTransition(opacity: anim, child: child);
        }
        final curved = CurvedAnimation(
          parent: anim,
          curve: AppTokens.easeEnter,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.015),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
      transitionDuration: AppTokens.pageAnim,
    );
  }
}

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;

  // Tab order: Home, Activity, SEHATI-AI (center), Program, Profile
  final List<Widget> _tabs = const [
    HomeScreen(),
    ActivityScreen(),
    SehatiAIScreen(),
    ProgramScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: IndexedStack(
          index: _currentIndex,
          children: _tabs,
        ),
        bottomNavigationBar: _SehhatiBottomNav(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  BOTTOM NAVIGATION — Vektor 24x24, tanpa emoji, tinggi 64dp
//  Spesifikasi: height 56–64dp di luar home indicator,
//  icon 24x24 dp, label 12sp, aktif/semi-aktif分明
// ═══════════════════════════════════════════════════════════════════════════════

class _SehhatiBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _SehhatiBottomNav({required this.currentIndex, required this.onTap});

  // Ikon vektor 24x24 — Material Icons (bukan emoji)
  static const _items = [
    _NavItem(
      icon: Icons.home_outlined,
      iconActive: Icons.home,
      label: 'Beranda',
    ),
    _NavItem(
      icon: Icons.directions_run_outlined,
      iconActive: Icons.directions_run,
      label: 'Aktivitas',
    ),
    _NavItem(
      icon: Icons.monitor_heart_outlined,
      iconActive: Icons.monitor_heart_rounded,
      label: 'SEHATI-AI',
      isCenter: true,
    ),
    _NavItem(
      icon: Icons.flag_outlined,
      iconActive: Icons.flag,
      label: 'Program',
    ),
    _NavItem(
      icon: Icons.person_outline,
      iconActive: Icons.person,
      label: 'Profil',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // Bottom nav container with responsive SafeArea
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: AppColors.borderColor(context),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        bottom: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: _items.asMap().entries.map((e) {
              final i = e.key;
              final item = e.value;
              final isActive = currentIndex == i;

              if (item.isCenter) {
                return Expanded(
                  child: _CenterNavButton(
                    isActive: isActive,
                    onTap: () => onTap(i),
                  ),
                );
              }

              return Expanded(
                child: _SideNavButton(
                  icon: item.icon,
                  iconActive: item.iconActive,
                  label: context.tr(item.label),
                  isActive: isActive,
                  onTap: () => onTap(i),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData iconActive;
  final String label;
  final bool isCenter;
  const _NavItem({
    required this.icon,
    required this.iconActive,
    required this.label,
    this.isCenter = false,
  });
}

// ── Center button (SEHATI-AI) ────────────────────────────────────────────────

class _CenterNavButton extends StatelessWidget {
  final bool isActive;
  final VoidCallback onTap;

  const _CenterNavButton({
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeColor =
        isDark ? AppColors.darkPrimaryBright : theme.colorScheme.primary;
    final idleBg =
        isDark ? AppColors.darkSurfaceAlt : AppColors.surfaceSecondary;

    return WarmClinicalTapScale(
      onTap: onTap,
      minHeight: AppTokens.touchMin,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: AppTokens.smallAnim,
            curve: AppTokens.easeState,
            width: 48,
            height: 44,
            decoration: BoxDecoration(
              color: isActive ? theme.colorScheme.primary : idleBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isActive
                    ? theme.colorScheme.primary
                    : AppColors.borderColor(context),
                width: 1,
              ),
            ),
            child: Icon(
              isActive
                  ? Icons.monitor_heart_rounded
                  : Icons.monitor_heart_outlined,
              size: 22,
              color: isActive ? Colors.white : theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SEHATI-AI',
                  style: TextStyle(
                    fontSize: 10,
                    fontFamily: 'Poppins',
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: isActive
                        ? activeColor
                        : theme.textTheme.bodySmall?.color,
                    letterSpacing: 0.2,
                  ),
                ),
                if (isActive) ...[
                  const SizedBox(width: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: activeColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Side navigation buttons ─────────────────────────────────────────────────

class _SideNavButton extends StatelessWidget {
  final IconData icon;
  final IconData iconActive;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _SideNavButton({
    required this.icon,
    required this.iconActive,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeColor =
        isDark ? AppColors.darkPrimaryBright : theme.colorScheme.primary;

    return WarmClinicalTapScale(
      onTap: onTap,
      minHeight: AppTokens.touchMin,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: AppTokens.smallAnim,
            curve: AppTokens.easeState,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isActive
                  ? activeColor.withValues(alpha: isDark ? 0.16 : 0.10)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isActive ? iconActive : icon,
              size: 22,
              color: isActive
                  ? activeColor
                  : theme.textTheme.bodySmall?.color,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedDefaultTextStyle(
              duration: AppTokens.smallAnim,
              curve: AppTokens.easeState,
              style: TextStyle(
                fontSize: 11,
                fontFamily: 'Poppins',
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? activeColor
                    : theme.textTheme.bodySmall?.color,
              ),
              child: Text(label, maxLines: 1),
            ),
          ),
          const SizedBox(height: 2),
          if (isActive)
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: activeColor,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
