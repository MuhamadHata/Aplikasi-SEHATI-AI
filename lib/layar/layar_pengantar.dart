import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../inti/tema/design_tokens.dart';
import '../../inti/tema/ui_komponen.dart';
import '../../inti/l10n/app_l10n.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  List<_SlideData> _buildSlides(bool isEn) => [
    _SlideData(
      icon: Icons.camera_alt_outlined,
      title: isEn ? 'Scan Food with AI' : 'Scan Makanan dengan AI',
      description: isEn
          ? 'Automatically identify food using the smart camera. Calculate calories, protein, and carbs in real-time.'
          : 'Identifikasi makanan otomatis menggunakan kamera pintar. Hitung kalori, protein, dan karbohidrat secara real-time.',
      accentColor: AppColors.primary,
    ),
    _SlideData(
      icon: Icons.face_retouching_natural_outlined,
      title: isEn ? 'AI Beauty Analysis' : 'Analisis Kecantikan AI',
      description: isEn
          ? 'Detect skin conditions, facial fatigue levels, and get personalized hydration recommendations just for you.'
          : 'Deteksi kondisi kulit, level kelelahan wajah, dan dapatkan rekomendasi hidrasi personal khusus untuk Anda.',
      accentColor: AppColors.primary,
    ),
    _SlideData(
      icon: Icons.directions_run_outlined,
      title: isEn ? 'Complete Activity Tracker' : 'Pelacak Aktivitas Lengkap',
      description: isEn
          ? 'Track running, walking, water intake, and daily health statistics in one integrated platform.'
          : 'Pantau lari, jalan kaki, konsumsi air, dan statistik harian Anda dalam satu platform terintegrasi.',
      accentColor: AppColors.success,
    ),
  ];

  void _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/auth', (route) => false);
    }
  }

  void _goNext(int totalSlides) {
    if (_currentPage < totalSlides - 1) {
      _pageController.nextPage(
        duration: AppTokens.pageAnim,
        curve: AppTokens.easeEnter,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final slides = _buildSlides(isEn);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemCount: slides.length,
            itemBuilder: (context, index) => _SlidePage(slide: slides[index]),
          ),
          // Skip button
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 20,
            child: WarmClinicalTapScale(
              onTap: _finishOnboarding,
              minHeight: AppTokens.touchMin,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Text(
                  context.tr('Lewati'),
                  style: TextStyle(
                    color: theme.textTheme.bodyMedium?.color,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          // Bottom area
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  children: [
                    // Dots
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(slides.length, (i) {
                        final isActive = i == _currentPage;
                        return AnimatedContainer(
                          duration: AppTokens.smallAnim,
                          curve: AppTokens.easeState,
                          width: isActive ? 24 : 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.primary
                                : AppColors.borderColor(context),
                            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: AppTokens.large),
                    // Next button
                    WarmClinicalTapScale(
                      onTap: () => _goNext(slides.length),
                      minHeight: 50,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                        ),
                        child: Center(
                          child: Text(
                            _currentPage == slides.length - 1
                                ? context.trPair('Mulai Sekarang', 'Get Started')
                                : context.trPair('Lanjut →', 'Next →'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideData {
  final IconData icon;
  final String title;
  final String description;
  final Color accentColor;

  const _SlideData({
    required this.icon,
    required this.title,
    required this.description,
    required this.accentColor,
  });
}

class _SlidePage extends StatelessWidget {
  final _SlideData slide;
  const _SlidePage({required this.slide});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 56),
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppColors.borderColor(context)),
                boxShadow: AppColors.subtleShadow(context),
              ),
              child: Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: slide.accentColor.withValues(alpha: isDark ? 0.18 : 0.10),
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                  child: Icon(
                    slide.icon,
                    size: 32,
                    color: isDark
                        ? AppColors.darkPrimaryBright
                        : slide.accentColor,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              slide.title,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
                height: 1.3,
                fontFamily: 'Poppins',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              slide.description,
              style: TextStyle(
                fontSize: 15,
                color: theme.textTheme.bodyMedium?.color,
                height: 1.55,
                fontFamily: 'Poppins',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 140),
          ],
        ),
      ),
    );
  }
}
