import 'package:flutter/material.dart';
import '../../inti/tema/design_tokens.dart';
import '../../inti/tema/ui_komponen.dart';
import '../../inti/l10n/app_l10n.dart';
import 'layar_chatbot_konsultasi.dart';

class SehatiAIScreen extends StatelessWidget {
  const SehatiAIScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<AppThemeExtension>();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.paddingOf(context).top + 16,
                20,
                AppTokens.large,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                        ),
                        child: const Center(
                          child: Icon(Icons.monitor_heart_outlined,
                              size: 24, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: AppTokens.rowGap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SEHATI-AI Hub',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: theme.textTheme.titleLarge?.color,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            Text(
                              context.trPair(
                                  'Teknologi AI untuk kesehatan Anda',
                                  'AI technology for your health'),
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppTokens.rowGap),
                      Container(
                        width: 44,
                        height: 44,
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                          border: Border.all(
                            color: AppColors.borderColor(context),
                          ),
                        ),
                        child: Image.asset(
                          'assets/images/logo_brin.webp',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.large),
                  // AI Banner — NUBI (Flex Row, Warm Clinical Surface, Zero Overlap)
                  WarmClinicalCard(
                    padding: const EdgeInsets.all(AppTokens.cardPad),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const WarmClinicalStatusPill(
                                label: 'Asisten SEHATI-AI',
                                textColor: AppColors.primary,
                                backgroundColor: AppColors.primaryTint,
                                icon: Icons.medical_services_outlined,
                              ),
                              const SizedBox(height: AppTokens.rowGap),
                              TrText(
                                'Nubi Siap Membantu!',
                                enText: 'Nubi is Ready to Help!',
                                style: TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w700,
                                  color: theme.textTheme.titleLarge?.color,
                                  fontFamily: 'Poppins',
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: AppTokens.small),
                              Text(
                                context.trPair(
                                    'Konsultasi kesehatan, analisis gaya hidup, & panduan nutrisi cerdas.',
                                    'Health consultation, lifestyle analysis, & smart nutrition guide.'),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: theme.textTheme.bodySmall?.color,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppTokens.rowGap),
                        SizedBox(
                          width: 88,
                          height: 108,
                          child: Image.asset(
                            'assets/images/maskot_nubi_doctor.webp',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.medical_services_outlined,
                              size: 48,
                              color: AppColors.primary,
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
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _AIFeatureCard(
                  imageAsset: 'assets/images/fitur/fitur_chatbot_ai.webp',
                  icon: Icons.medical_services_outlined,
                  title: 'SEHATI Care',
                  description: context.trPair(
                      'Konsultasi awal tentang gejala, penyakit, dan keresahan kesehatan secara interaktif.',
                      'Interactive initial consultation on symptoms, conditions, and health concerns.'),
                  badge: 'CHAT',
                  badgeColor: theme.colorScheme.primary,
                  gradientColors: ext?.gradientCard ?? AppColors.gradientCard,
                  accentColor: theme.colorScheme.primary,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ConsultationChatScreen(),
                      ),
                    );
                  },
                  stats: context.trPair('24/7 Konsul', '24/7 Consult'),
                ),
                const SizedBox(height: 14),
                _AIFeatureCard(
                  imageAsset: 'assets/images/fitur/fitur_food_ai.webp',
                  icon: Icons.restaurant_rounded,
                  title: 'SEHATI-AI Food',
                  description: context.trPair(
                      'Identifikasi makanan & estimasi kalori otomatis menggunakan kamera.',
                      'Identify food & estimate calories automatically using your camera.'),
                  badge: context.trPair('POPULER', 'POPULAR'),
                  badgeColor: ext?.success ?? AppColors.success,
                  gradientColors: ext?.gradientCard ?? AppColors.gradientCard,
                  accentColor: theme.colorScheme.primary,
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.transparent,
                      useSafeArea: true,
                      isScrollControlled: true,
                      builder: (_) => Container(
                        decoration: BoxDecoration(
                          color: theme.scaffoldBackgroundColor,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                        child: SafeArea(
                          top: false,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(width: 40, height: 4, decoration: BoxDecoration(color: theme.dividerColor.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2))),
                              const SizedBox(height: 16),
                              Row(children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(AppTokens.radiusSm)),
                                  child: const Icon(Icons.restaurant_rounded, size: 20, color: AppColors.primary),
                                ),
                                const SizedBox(width: 10),
                                Text('SEHATI-AI Food', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, fontFamily: 'Poppins', color: theme.colorScheme.onSurface)),
                              ]),
                              const SizedBox(height: 6),
                              Text(context.trPair('Pilih cara mencatat makananmu:', 'Choose how to log your meal:'), style: TextStyle(fontSize: 14, color: theme.textTheme.bodyMedium?.color)),
                              const SizedBox(height: 16),
                              WarmClinicalTapScale(
                                onTap: () {
                                  Navigator.pop(context);
                                  Navigator.pushNamed(context, '/food-scan');
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(AppTokens.radiusMd)),
                                  child: Row(children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(AppTokens.radiusSm)),
                                      child: const Icon(Icons.camera_alt_outlined, size: 26, color: Colors.white),
                                    ),
                                    const SizedBox(width: 12),
                                    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      TrText('Scan Makanan', enText: 'Scan Food', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
                                      TrText('Foto makanan & AI kenali otomatis', enText: 'Snap food photo & AI detects automatically', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                    ])),
                                    const Icon(Icons.chevron_right_rounded, color: Colors.white70),
                                  ]),
                                ),
                              ),
                              const SizedBox(height: 12),
                              WarmClinicalTapScale(
                                onTap: () {
                                  Navigator.pop(context);
                                  Navigator.pushNamed(context, '/input-manual-makanan');
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                                    border: Border.all(color: AppColors.borderColor(context)),
                                  ),
                                  child: Row(children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(AppTokens.radiusSm)),
                                      child: const Icon(Icons.edit_outlined, size: 26, color: AppColors.primary),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text(context.trPair('Input Manual', 'Manual Input'), style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'Poppins')),
                                      Text(context.trPair('Cari dari database 1000+ makanan', 'Search from 1000+ foods database'), style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 13)),
                                    ])),
                                    Icon(Icons.chevron_right_rounded, color: theme.dividerColor),
                                  ]),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  stats: context.trPair('98% Akurasi', '98% Accuracy'),
                ),
                const SizedBox(height: 14),
                _AIFeatureCard(
                  imageAsset: 'assets/images/fitur/fitur_beauty_ai.webp',
                  icon: Icons.face_retouching_natural_rounded,
                  title: 'SEHATI-AI Beauty',
                  description: context.trPair(
                      'Analisis kondisi kulit, hidrasi, dan tingkat kelelahan wajah.',
                      'Analyze skin condition, hydration, and facial fatigue level.'),
                  badge: context.trPair('BARU', 'NEW'),
                  badgeColor: AppColors.hydration,
                  gradientColors: ext?.gradientCard ?? AppColors.gradientCard,
                  accentColor: AppColors.hydration,
                  route: '/beauty-scan',
                  stats: context.trPair('Multi-analisis', 'Multi-analysis'),
                ),
                const SizedBox(height: 14),
                _AIFeatureCard(
                  icon: Icons.healing_rounded,
                  title: context.trPair('SEHATI-AI Scan Luka', 'SEHATI-AI Wound Scan'),
                  description: context.trPair(
                      'Deteksi jenis luka luar (bakar, sayat, lecet, memar, ulkus) & panduan P3K.',
                      'Detect external wound types (burn, cut, abrasion, bruise, ulcer) & first-aid guide.'),
                  badge: 'AI SCAN',
                  badgeColor: AppColors.energy,
                  gradientColors: ext?.gradientCard ?? AppColors.gradientCard,
                  accentColor: AppColors.energy,
                  route: '/wound-scan',
                  stats: context.trPair('7 Kelas Luka', '7 Wound Classes'),
                ),
                const SizedBox(height: 14),
                _AIFeatureCard(
                  imageAsset: 'assets/images/fitur/fitur_workout_ai.webp',
                  icon: Icons.fitness_center_rounded,
                  title: 'SEHATI-AI Workout',
                  description: context.trPair(
                      'Program latihan personal berdasarkan profil dan tujuan kesehatanmu.',
                      'Personalized workout program based on your profile and health goals.'),
                  badge: 'AI',
                  badgeColor: AppColors.energy,
                  gradientColors: ext?.gradientCard ?? AppColors.gradientCard,
                  accentColor: AppColors.success,
                  onTap: () {
                    Navigator.pushNamed(context, '/workout-ai');
                  },
                  stats: 'Personalized',
                ),
                const SizedBox(height: 14),
                _AIFeatureCard(
                  imageAsset: 'assets/images/fitur/fitur_diabetes_ai.webp',
                  icon: Icons.shield_outlined,
                  title: 'SEHATI-AI Diabetes',
                  description: context.trPair(
                      'Analisis risiko diabetes berdasarkan data medis & faktor keturunan.',
                      'Diabetes risk analysis based on medical data & family history.'),
                  badge: context.trPair('SKRINING', 'SCREENING'),
                  badgeColor: AppColors.error,
                  gradientColors: ext?.gradientCard ?? AppColors.gradientCard,
                  accentColor: AppColors.error,
                  route: '/diabetes-scan',
                  stats: context.trPair('Akurasi Tinggi', 'High Accuracy'),
                ),
                const SizedBox(height: 14),
                _AIFeatureCard(
                  imageAsset: 'assets/images/fitur/fitur_glucose_ai.webp',
                  icon: Icons.bloodtype_outlined,
                  title: context.trPair('SEHATI-AI Gula Darah', 'SEHATI-AI Blood Glucose'),
                  description: context.trPair(
                      'Pemantauan kadar glukosa, glycemic variability, dan analisis cerdas pola makan.',
                      'Blood glucose tracking, glycemic variability, and smart diet analysis.'),
                  badge: context.trPair('MEDIS', 'MEDICAL'),
                  badgeColor: AppColors.error,
                  gradientColors: ext?.gradientCard ?? AppColors.gradientCard,
                  accentColor: AppColors.error,
                  route: '/blood-glucose',
                  stats: 'Glycemic Advisor',
                ),
                const SizedBox(height: 14),
                _AIFeatureCard(
                  imageAsset: 'assets/images/fitur/fitur_mbti_ai.webp',
                  icon: Icons.psychology_outlined,
                  title: context.trPair('SEHATI-AI Tes MBTI & Mental', 'SEHATI-AI MBTI & Mental'),
                  description: context.trPair(
                      'Asesmen kepribadian 16 tipe MBTI dan pengaruhnya terhadap kesehatan mental & stres.',
                      '16-type MBTI personality assessment and its impact on mental health & stress.'),
                  badge: context.trPair('PSIKOLOGI', 'PSYCHOLOGY'),
                  badgeColor: AppColors.sleep,
                  gradientColors: ext?.gradientCard ?? AppColors.gradientCard,
                  accentColor: AppColors.sleep,
                  route: '/tes-mbti',
                  stats: context.trPair('16 Tipe', '16 Types'),
                ),
                const SizedBox(height: AppTokens.large),
                // Security note
                WarmClinicalCard(
                  padding: const EdgeInsets.all(AppTokens.medium),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline_rounded, size: 24, color: AppColors.primary),
                      const SizedBox(width: AppTokens.rowGap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.trPair('Data Aman & Privat', 'Safe & Private Data'),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: theme.textTheme.titleMedium?.color,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.trPair(
                                  'Analisis kesehatan diproses secara terenkripsi dan aman. Data pribadi Anda tetap terlindungi dan tidak dibagikan ke pihak ketiga.',
                                  'Health analyses are processed securely with encryption. Your personal data stays protected and is never shared with third parties.'),
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.textTheme.bodySmall?.color,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _AIFeatureCard extends StatelessWidget {
  final String? imageAsset;
  final IconData? icon;
  final String title;
  final String description;
  final String badge;
  final Color badgeColor;
  final List<Color> gradientColors;
  final Color accentColor;
  final String? route;
  final VoidCallback? onTap;
  final String stats;

  const _AIFeatureCard({
    this.imageAsset,
    this.icon,
    required this.title,
    required this.description,
    required this.badge,
    required this.badgeColor,
    required this.gradientColors,
    required this.accentColor,
    this.route,
    this.onTap,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final effectiveAccent = isDark ? AppColors.darkPrimaryBright : accentColor;

    return WarmClinicalTapScale(
      onTap: onTap ??
          () {
            if (route != null) Navigator.pushNamed(context, route!);
          },
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppColors.borderColor(context)),
          boxShadow: AppColors.subtleShadow(context),
        ),
        padding: const EdgeInsets.all(AppTokens.medium),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurfaceAlt : AppColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppColors.borderColor(context)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd - 1),
                child: imageAsset != null
                    ? Image.asset(
                        imageAsset!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Icon(icon ?? Icons.medical_services_outlined,
                              size: 28, color: effectiveAccent),
                        ),
                      )
                    : Center(
                        child: Icon(icon ?? Icons.medical_services_outlined,
                            size: 28, color: effectiveAccent),
                      ),
              ),
            ),
            const SizedBox(width: AppTokens.rowGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 16.5,
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                            color: theme.textTheme.titleLarge?.color,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTokens.small),
                      WarmClinicalStatusPill(
                        label: badge,
                        textColor: badgeColor,
                        backgroundColor: badgeColor.withValues(alpha: 0.12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: theme.textTheme.bodySmall?.color,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: AppTokens.rowGap),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.borderColor(context),
                  ),
                  const SizedBox(height: AppTokens.small),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          stats,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: effectiveAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTokens.small),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: effectiveAccent.withValues(alpha: isDark ? 0.16 : 0.10),
                          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                        ),
                        child: Text(
                          context.trPair('Mulai →', 'Start →'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: effectiveAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
