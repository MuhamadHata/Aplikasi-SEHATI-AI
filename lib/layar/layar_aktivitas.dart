import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart' hide Path;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../../inti/tema/design_tokens.dart';
import '../../inti/tema/ui_komponen.dart';
import '../../penyedia/penyedia_aktivitas.dart';
import '../../inti/model/catatan_aktivitas.dart';
import '../inti/layanan/layanan_rute_cerdas.dart';

const LatLng _defaultCenter = LatLng(-6.2088, 106.8456);

enum JenisAktivitas {
  lari,
  sepeda,
  hiking,
  trailRun,
  sepedaTrail,
}

extension JenisAktivitasExt on JenisAktivitas {
  String get dbType {
    switch (this) {
      case JenisAktivitas.lari: return 'Lari';
      case JenisAktivitas.sepeda: return 'Bersepeda';
      case JenisAktivitas.hiking: return 'Hiking';
      case JenisAktivitas.trailRun: return 'Trail Run';
      case JenisAktivitas.sepedaTrail: return 'Sepeda Trail';
    }
  }

  String get label {
    switch (this) {
      case JenisAktivitas.lari: return trPair('Lari', 'Run');
      case JenisAktivitas.sepeda: return trPair('Bersepeda', 'Cycling');
      case JenisAktivitas.hiking: return 'Hiking';
      case JenisAktivitas.trailRun: return 'Trail Run';
      case JenisAktivitas.sepedaTrail: return trPair('Sepeda Trail', 'Trail Cycling');
    }
  }

  IconData get icon {
    switch (this) {
      case JenisAktivitas.lari: return Icons.directions_run_rounded;
      case JenisAktivitas.sepeda: return Icons.directions_bike_rounded;
      case JenisAktivitas.hiking: return Icons.hiking_rounded;
      case JenisAktivitas.trailRun: return Icons.terrain_rounded;
      case JenisAktivitas.sepedaTrail: return Icons.pedal_bike_rounded;
    }
  }

  Color get color {
    switch (this) {
      case JenisAktivitas.lari: return const Color(0xFFFC5200);
      case JenisAktivitas.sepeda: return const Color(0xFF0284C7);
      case JenisAktivitas.hiking: return const Color(0xFF78350F);
      case JenisAktivitas.trailRun: return const Color(0xFF059669);
      case JenisAktivitas.sepedaTrail: return const Color(0xFFEA580C);
    }
  }

  String get subtitle {
    switch (this) {
      case JenisAktivitas.lari:
        return trPair('Jalur aspal & perkotaan', 'Asphalt & urban routes');
      case JenisAktivitas.sepeda:
        return trPair('Jalan raya & lintasan datar', 'Roads & flat tracks');
      case JenisAktivitas.hiking:
        return trPair('Gunung & jalur alam terbuka',
            'Mountains & open nature trails');
      case JenisAktivitas.trailRun:
        return trPair('Jalur alam & perbukitan', 'Nature trails & hills');
      case JenisAktivitas.sepedaTrail:
        return trPair(
            'Off-road & medan menantang', 'Off-road & challenging terrain');
    }
  }

  bool get isCycling =>
      this == JenisAktivitas.sepeda || this == JenisAktivitas.sepedaTrail;

  bool get isHikingOrTrail =>
      this == JenisAktivitas.hiking ||
      this == JenisAktivitas.trailRun ||
      this == JenisAktivitas.sepedaTrail;

  bool get requiresGps => true;

  double get met {
    switch (this) {
      case JenisAktivitas.lari: return 9.0;
      case JenisAktivitas.sepeda: return 7.5;
      case JenisAktivitas.hiking: return 6.0;
      case JenisAktivitas.trailRun: return 10.5;
      case JenisAktivitas.sepedaTrail: return 9.5;
    }
  }

  String get primaryMetric {
    switch (this) {
      case JenisAktivitas.lari: return 'Pace';
      case JenisAktivitas.sepeda: return trPair('Kecepatan', 'Speed');
      case JenisAktivitas.hiking: return trPair('Elevasi', 'Elevation');
      case JenisAktivitas.trailRun: return 'Pace';
      case JenisAktivitas.sepedaTrail: return trPair('Kecepatan', 'Speed');
    }
  }
}

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});
  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        title: Text(
          context.trPair('Aktivitas', 'Activity'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontFamily: 'Poppins',
            fontSize: 22,
            color: Theme.of(context).textTheme.titleLarge?.color,
          ),
        ),
        actions: [
          Container(
            width: 38,
            height: 38,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),
            ),
            child: Image.asset(
              'assets/images/logo_brin.webp',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: Icon(Icons.history_rounded, color: primary, size: 26),
              tooltip:
                  context.trPair('Riwayat Aktivitas', 'Activity History'),
              onPressed: () => Navigator.pushNamed(context, '/activity-history'),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(54),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Container(
              height: 44,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: false,
                indicator: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.28),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerHeight: 0,
                labelColor: Colors.white,
                unselectedLabelColor:
                    isDark ? Colors.white60 : const Color(0xFF64748B),
                labelPadding: EdgeInsets.zero,
                tabs: [
                  _buildNavTab(
                      icon: Icons.flash_on_rounded,
                      label: context.trPair('Aktivitas', 'Activity')),
                  _buildNavTab(
                      emoji: '👟', label: context.trPair('Langkah', 'Steps')),
                  _buildNavTab(
                      emoji: '💧', label: context.trPair('Air', 'Water')),
                  _buildNavTab(
                      emoji: '🍽️', label: context.trPair('Makanan', 'Food')),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _ActivityMapTab(isDark: isDark),
          const _StepCounterTab(),
          const _WaterTab(),
          const _FoodLogTab(),
        ],
      ),
    );
  }

  Widget _buildNavTab({IconData? icon, String? emoji, required String label}) {
    return Tab(
      height: 38,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null)
                Icon(icon, size: 14)
              else if (emoji != null)
                Text(emoji, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Poppins',
                  fontSize: 11,
                ),
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Step Counter Tab (Image 4) ──────────────────────────────────────────────
class _StepCounterTab extends StatefulWidget {
  const _StepCounterTab();
  @override
  State<_StepCounterTab> createState() => _StepCounterTabState();
}

class _StepCounterTabState extends State<_StepCounterTab> {
  static const List<int> _stepPresets = [2000, 5000, 7000, 10000];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ActivityProvider>().requestActivityPermissions();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ActivityProvider>(
      builder: (context, provider, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final steps = provider.steps;
        final stepTarget =
            provider.stepTarget > 0 ? provider.stepTarget : 10000;
        final progress = (steps / stepTarget).clamp(0.0, 1.0);
        final calFromSteps = (steps * 0.04).round();
        final distKm = (steps / 1400.0);
        final isResting = steps == 0 || provider.currentSpeedKmh < 0.5;
        final cadence = provider.currentSpeedKmh > 0.5
            ? (provider.currentSpeedKmh * 20).round().toString()
            : '--';

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            children: [
              // ── Main Step Circular Ring Card (Image 4) ──
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border.all(
                    color: AppColors.borderColor(context),
                  ),
                  boxShadow: AppColors.subtleShadow(context),
                ),
                child: Column(
                  children: [
                    // Hollow Progress Ring (600ms calibrated 0 -> target motion)
                    SizedBox(
                      width: 210,
                      height: 210,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: MediaQuery.disableAnimationsOf(context)
                              ? progress
                              : 0.0,
                          end: progress,
                        ),
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : AppTokens.dataMotionAnim,
                        curve: AppTokens.easeEnter,
                        builder: (context, animProg, child) {
                          return CustomPaint(
                            painter: _StepRingPainter(
                              progress: animProg,
                              primaryColor: isDark
                                  ? AppColors.darkPrimaryBright
                                  : AppColors.primary,
                              isDark: isDark,
                            ),
                            child: child,
                          );
                        },
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '$steps',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 48,
                                      fontWeight: FontWeight.w900,
                                      fontFamily: 'Poppins',
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                      letterSpacing: -1,
                                    ),
                                  ),
                                ),
                              ),
                              Text(
                                context.trPair('langkah', 'steps'),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: isDark
                                      ? Colors.white54
                                      : const Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white10
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.white12
                                        : const Color(0xFFCBD5E1),
                                  ),
                                ),
                                child: Text(
                                  isResting
                                      ? context.trPair('Istirahat', 'Resting')
                                      : context.trPair(
                                          'Aktif Melangkah', 'Active Walking'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? Colors.white70
                                        : const Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          context.trPair('Target: $stepTarget langkah',
                              'Target: $stepTarget steps'),
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                            color:
                                isDark ? Colors.white60 : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Divider
                    Divider(
                      height: 1,
                      color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                    ),
                    const SizedBox(height: 18),

                    // 3 Stat Columns (Image 4)
                    Row(
                      children: [
                        // Column 1: Kalori
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              children: [
                                const Text('🔥',
                                    style: TextStyle(fontSize: 20)),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    context.trPair(
                                        '$calFromSteps kkal',
                                        '$calFromSteps kcal'),
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'Poppins',
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  context.trPair('Kalori', 'Calories'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? Colors.white54
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Column 2: Jarak
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              children: [
                                const Text('〰️',
                                    style: TextStyle(fontSize: 20)),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '${distKm.toStringAsFixed(2)} km',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'Poppins',
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  context.trPair('Jarak', 'Distance'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? Colors.white54
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Column 3: Cadence
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              children: [
                                const Text('🏃',
                                    style: TextStyle(fontSize: 20)),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '$cadence spm',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'Poppins',
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Cadence',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? Colors.white54
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Target Harian Card (Image 4) ──
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border.all(
                    color: AppColors.borderColor(context),
                  ),
                  boxShadow: AppColors.subtleShadow(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.trPair('Target Harian', 'Daily Target'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Poppins',
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${(progress * 100).round()}%',
                          style: AppTypography.tabular(
                            TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Poppins',
                              color: isDark
                                  ? AppColors.darkPrimaryBright
                                  : AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.rowGap),
                    WarmClinicalProgressBar(
                      value: progress,
                      color: isDark
                          ? AppColors.darkPrimaryBright
                          : AppColors.primary,
                      height: 10,
                    ),
                    const SizedBox(height: AppTokens.medium),

                    // Preset Buttons: 2K, 5K, 7K, 10K
                    Row(
                      children: _stepPresets.map((preset) {
                        final isSelected = preset == stepTarget;
                        final activeColor = isDark
                            ? AppColors.darkPrimaryBright
                            : AppColors.primary;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: WarmClinicalTapScale(
                              onTap: () async {
                                await context
                                    .read<ActivityProvider>()
                                    .updateStepTarget(preset);
                              },
                              minHeight: AppTokens.touchMin,
                              child: AnimatedContainer(
                                duration: AppTokens.smallAnim,
                                curve: AppTokens.easeState,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primaryTint.withValues(
                                          alpha: isDark ? 0.16 : 1.0)
                                      : (isDark
                                          ? AppColors.darkSurfaceAlt
                                          : AppColors.surfaceContainer),
                                  borderRadius: BorderRadius.circular(
                                      AppTokens.radiusSm),
                                  border: Border.all(
                                    color: isSelected
                                        ? activeColor
                                        : AppColors.borderColor(context),
                                    width: isSelected ? 1.5 : 1.0,
                                  ),
                                ),
                                child: Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (isSelected) ...[
                                        Icon(Icons.check_rounded,
                                            size: 15, color: activeColor),
                                        const SizedBox(width: 4),
                                      ],
                                      Text(
                                        '${preset ~/ 1000}K',
                                        style: AppTypography.tabular(
                                          TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            fontFamily: 'Poppins',
                                            color: isSelected
                                                ? activeColor
                                                : (isDark
                                                    ? AppColors.darkTextSecondary
                                                    : AppColors.textMuted),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Navigation Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () =>
                          Navigator.pushNamed(context, '/gait-analysis'),
                      icon: const Icon(Icons.directions_walk_rounded, size: 18),
                      label: const Text(
                        'Gait Analysis',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () =>
                          Navigator.pushNamed(context, '/step-calculator'),
                      icon: const Icon(Icons.calculate_outlined, size: 18),
                      label: Text(
                        context.trPair('Kalkulator', 'Calculator'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

class _StepRingPainter extends CustomPainter {
  final double progress;
  final Color primaryColor;
  final bool isDark;

  const _StepRingPainter({
    required this.progress,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 16;
    const strokeW = 18.0;

    // Background track
    final bgPaint = Paint()
      ..color = (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
      ..strokeWidth = strokeW
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    if (progress > 0) {
      final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
      const gradient = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [
          Color(0xFF0284C7),
          Color(0xFF0EA5E9),
          Color(0xFF38BDF8),
        ],
      );

      final progressPaint = Paint()
        ..shader = gradient
            .createShader(Rect.fromCircle(center: center, radius: radius))
        ..strokeWidth = strokeW
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweepAngle,
        false,
        progressPaint,
      );

      // Glowing tip dot
      final tipAngle = -math.pi / 2 + sweepAngle;
      final tipX = center.dx + radius * math.cos(tipAngle);
      final tipY = center.dy + radius * math.sin(tipAngle);
      final dotPaint = Paint()..color = Colors.white;
      final glowPaint = Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.6);
      canvas.drawCircle(Offset(tipX, tipY), 9, glowPaint);
      canvas.drawCircle(Offset(tipX, tipY), 5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StepRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}

// ─── GPS Map Tab ────────────────────────────────────────────────────────────────
// ─── GPS Map Tab ────────────────────────────────────────────────────────────────
class RecommendedRoute {
  final String id;
  final String name;
  final String type;
  final double distanceKm;
  final int estMinutes;
  final String terrain;
  final int elevationGainM;
  final String difficulty;
  final String description;
  final List<LatLng> waypoints;
  final bool isTrackLoop;
  final int laps;
  final bool isSafeFromHighway;
  final String? warningBadge;

  const RecommendedRoute({
    required this.id,
    required this.name,
    required this.type,
    required this.distanceKm,
    required this.estMinutes,
    required this.terrain,
    required this.elevationGainM,
    required this.difficulty,
    required this.description,
    required this.waypoints,
    this.isTrackLoop = false,
    this.laps = 1,
    this.isSafeFromHighway = true,
    this.warningBadge,
  });
}

class _ActivityMapTab extends StatefulWidget {
  final bool isDark;
  const _ActivityMapTab({required this.isDark});
  @override
  State<_ActivityMapTab> createState() => _ActivityMapTabState();
}

class _ActivityMapTabState extends State<_ActivityMapTab>
    with WidgetsBindingObserver {
  final fm.MapController _mapController = fm.MapController();
  JenisAktivitas _selectedJenis = JenisAktivitas.lari;
  RecommendedRoute? _selectedRoute;

  bool _locationLoading = false;
  String? _locationError;
  LatLng? _currentPos;
  StreamSubscription<Position>? _positionSub;
  double _userHeading = 0.0;
  bool _isLoadingRoute = false;
  int _selectedTrackLaps = 5; // Default 5 laps = 2.0 km untuk track lari lapangan

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initLocation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {}

  Future<void> _initLocation() async {
    if (!mounted) return;
    setState(() {
      _locationLoading = true;
      _locationError = null;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _locationError = trPair(
              'Layanan lokasi dinonaktifkan.\nAktifkan GPS di pengaturan perangkat Anda.',
              'Location service is disabled.\nEnable GPS in your device settings.',
            );
            _locationLoading = false;
          });
        }
        return;
      }

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever ||
          perm == LocationPermission.denied) {
        if (mounted) {
          setState(() {
            _locationError = trPair(
              'Izin lokasi ditolak.\nBuka Pengaturan → Izin Aplikasi untuk mengaktifkannya.',
              'Location permission denied.\nOpen Settings → App Permissions to enable it.',
            );
            _locationLoading = false;
          });
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 0,
        ),
      );

      if (mounted) {
        final newPos = LatLng(pos.latitude, pos.longitude);
        setState(() {
          _currentPos = newPos;
          if (pos.heading > 0) _userHeading = pos.heading;
          _locationLoading = false;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _currentPos != null) {
            try {
              _mapController.move(newPos, 17);
            } catch (e) {
              debugPrint('MapController error: $e');
            }
          }
        });
      }

      // Start live stream to follow user like Google Maps
      _positionSub?.cancel();
      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 2,
        ),
      ).listen(
        (p) {
          if (!mounted) return;
          final updatedPos = LatLng(p.latitude, p.longitude);
          setState(() {
            _currentPos = updatedPos;
            if (p.heading > 0 && !p.heading.isNaN && !p.heading.isInfinite) {
              _userHeading = p.heading;
            }
          });
        },
        onError: (e) {
          debugPrint('Activity position stream error: $e');
        },
        cancelOnError: false,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _locationError = trPair(
            'Gagal mendeteksi lokasi GPS: $e',
            'Failed to detect GPS location: $e',
          );
          _locationLoading = false;
        });
      }
    }
  }

  Future<void> _selectAndDisplayRoute(RecommendedRoute route) async {
    final origin = _currentPos ?? _defaultCenter;
    setState(() => _isLoadingRoute = true);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(trPair(
            'Menghubungkan jalur rute GPS "${route.name}"...',
            'Connecting GPS route "${route.name}"...',
          )),
          duration: const Duration(seconds: 2),
          backgroundColor: const Color(0xFF1A73E8),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    final List<LatLng> realWaypoints;
    if (route.isTrackLoop || route.id.startsWith('dest_')) {
      // Loop lapangan atletik 400m atau rute gunung asli: pertahankan koordinat presisi asli tanpa OSRM
      realWaypoints = route.waypoints;
    } else {
      final targets = route.waypoints.length > 1
          ? route.waypoints.sublist(1)
          : [
              LatLng(origin.latitude + 0.0035, origin.longitude + 0.0030),
              LatLng(origin.latitude + 0.0050, origin.longitude - 0.0015),
              origin,
            ];

      realWaypoints = await _fetchRealStreetRoute(
        start: origin,
        targetWaypoints: targets,
        isCycling: _selectedJenis.isCycling,
      );
    }

    final updated = RecommendedRoute(
      id: route.id,
      name: route.name,
      type: route.type,
      distanceKm: route.distanceKm,
      estMinutes: route.estMinutes,
      terrain: route.terrain,
      elevationGainM: route.elevationGainM,
      difficulty: route.difficulty,
      description: route.description,
      waypoints: realWaypoints,
      isTrackLoop: route.isTrackLoop,
      laps: route.laps,
      isSafeFromHighway: route.isSafeFromHighway,
      warningBadge: route.warningBadge,
    );

    if (mounted) {
      setState(() {
        _selectedRoute = updated;
        _isLoadingRoute = false;
      });

      if (realWaypoints.isNotEmpty) {
        try {
          final bounds = fm.LatLngBounds.fromPoints(realWaypoints);
          _mapController.fitCamera(
            fm.CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.fromLTRB(40, 100, 40, 180),
            ),
          );
        } catch (_) {
          _mapController.move(realWaypoints.first, 16.5);
        }
      }
    }
  }

  Future<List<LatLng>> _fetchRealStreetRoute({
    required LatLng start,
    required List<LatLng> targetWaypoints,
    required bool isCycling,
  }) async {
    try {
      final mode = isCycling ? 'bicycle' : 'foot';
      final allPoints = [start, ...targetWaypoints];
      final coordsStr = allPoints.map((p) => '${p.longitude},${p.latitude}').join(';');
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/$mode/$coordsStr?overview=full&geometries=geojson',
      );
      final resp = await http.get(url).timeout(const Duration(seconds: 4));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data['code'] == 'Ok' &&
            data['routes'] != null &&
            (data['routes'] as List).isNotEmpty) {
          final coordsList = data['routes'][0]['geometry']['coordinates'] as List;
          final result = coordsList
              .map<LatLng>((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
              .toList();
          if (result.length >= 2) return result;
        }
      }
    } catch (e) {
      debugPrint('OSRM routing fallback: $e');
    }

    return _generateGridStreetPath(start, targetWaypoints);
  }

  List<LatLng> _generateGridStreetPath(LatLng start, List<LatLng> targets) {
    final path = <LatLng>[start];
    var curr = start;
    for (final tgt in targets) {
      final latSteps = ((tgt.latitude - curr.latitude).abs() / 0.0003).ceil().clamp(2, 12);
      for (int i = 1; i <= latSteps; i++) {
        final f = i / latSteps;
        path.add(LatLng(curr.latitude + (tgt.latitude - curr.latitude) * f, curr.longitude));
      }
      final lngSteps = ((tgt.longitude - curr.longitude).abs() / 0.0003).ceil().clamp(2, 12);
      for (int i = 1; i <= lngSteps; i++) {
        final f = i / lngSteps;
        path.add(LatLng(tgt.latitude, curr.longitude + (tgt.longitude - curr.longitude) * f));
      }
      curr = tgt;
    }
    return path;
  }

  String _localizedDifficulty(String diff) {
    switch (diff) {
      case 'Mudah':
        return trPair('Mudah', 'Easy');
      case 'Menengah':
        return trPair('Menengah', 'Moderate');
      case 'Menantang':
        return trPair('Menantang', 'Challenging');
      case 'Mudah - Menengah':
        return trPair('Mudah - Menengah', 'Easy - Moderate');
      case 'Santai':
        return trPair('Santai', 'Casual');
      case 'Sedang':
        return trPair('Sedang', 'Moderate');
      default:
        return diff;
    }
  }

  List<RecommendedRoute> _getNearbyRoutes(LatLng origin, JenisAktivitas jenis) {
    final lat = origin.latitude;
    final lng = origin.longitude;

    if (jenis == JenisAktivitas.lari) {
      final trackDist = double.parse((_selectedTrackLaps * 0.40).toStringAsFixed(1));
      final trackEstMin = (_selectedTrackLaps * 2.5).round();

      return [
        RecommendedRoute(
          id: 'route_track_400m',
          name: trPair(
            'Loop Lapangan 400m ($_selectedTrackLaps Putaran)',
            '400m Track Loop ($_selectedTrackLaps Laps)',
          ),
          type: trPair('Lari Lapangan', 'Track Run'),
          distanceKm: trackDist,
          estMinutes: trackEstMin,
          terrain: trPair(
            'Lintasan Tartan / Rumput Lapangan',
            'Tartan Track / Field Grass',
          ),
          elevationGainM: 0,
          difficulty: 'Mudah',
          description: trPair(
            'Rute oval standar atletik 400m yang berputar di dalam lapangan. 100% aman, 0% risiko kendaraan, bebas jalan raya.',
            'Standard 400m oval athletic track loop inside the field. 100% safe, 0% vehicle risk, highway-free.',
          ),
          waypoints: SmartRouteService.generateAthleticTrackLoop(
            origin,
            laps: _selectedTrackLaps,
            headingDegrees: _userHeading,
          ),
          isTrackLoop: true,
          laps: _selectedTrackLaps,
          isSafeFromHighway: true,
        ),
        RecommendedRoute(
          id: 'route_safe_residential',
          name: trPair(
            'Loop Pemukiman & Gang Santai',
            'Relaxed Neighborhood & Alley Loop',
          ),
          type: trPair('Lari Santai', 'Easy Run'),
          distanceKm: 1.5,
          estMinutes: 10,
          terrain: trPair(
            'Jalan Lingkungan & Paving Perumahan',
            'Neighborhood Streets & Paved Paths',
          ),
          elevationGainM: 5,
          difficulty: 'Mudah',
          description: trPair(
            'Rute santai melingkar di sekeliling blok perumahan dan jalan lingkungan terdekat. Terhindar dari jalan raya utama.',
            'Relaxed loop around nearby residential blocks and neighborhood streets. Away from main highways.',
          ),
          waypoints: [
            origin,
            LatLng(lat + 0.0012, lng + 0.0010),
            LatLng(lat + 0.0018, lng - 0.0006),
            LatLng(lat + 0.0008, lng - 0.0012),
            origin,
          ],
          isSafeFromHighway: true,
        ),
        RecommendedRoute(
          id: 'route_circuit_2',
          name: trPair(
            'Sirkuit Interval Lingkungan 2.8K',
            '2.8K Neighborhood Interval Circuit',
          ),
          type: trPair('Lari Tempo', 'Tempo Run'),
          distanceKm: 2.8,
          estMinutes: 18,
          terrain: trPair(
            'Jalan Lingkungan Sekunder',
            'Secondary Neighborhood Roads',
          ),
          elevationGainM: 15,
          difficulty: 'Menengah',
          description: trPair(
            'Lintasan melingkar jalan pemukiman sekunder minim kendaraan ramai, ideal untuk melatih ritme nafas.',
            'Circular secondary residential path with minimal traffic, ideal for pacing and breathing rhythm.',
          ),
          waypoints: [
            origin,
            LatLng(lat + 0.0022, lng + 0.0018),
            LatLng(lat + 0.0032, lng + 0.0008),
            LatLng(lat + 0.0014, lng - 0.0012),
            origin,
          ],
          isSafeFromHighway: true,
        ),
        RecommendedRoute(
          id: 'route_endurance_3',
          name: trPair(
            'Tantangan 5K Endurance',
            '5K Endurance Challenge',
          ),
          type: trPair('Lari Jarak Jauh', 'Long Distance Run'),
          distanceKm: 5.1,
          estMinutes: 31,
          terrain: trPair(
            'Kombinasi Aspal Halus & Tanjakan Ringan',
            'Smooth Asphalt & Gentle Hills',
          ),
          elevationGainM: 42,
          difficulty: 'Menengah',
          description: trPair(
            'Target jarak 5K untuk pembakaran kalori optimal dan peningkatan stamina kardiovaskular.',
            '5K distance target for optimal calorie burn and cardiovascular stamina boost.',
          ),
          waypoints: [
            origin,
            LatLng(lat - 0.0042, lng + 0.0048),
            LatLng(lat - 0.0088, lng + 0.0032),
            LatLng(lat - 0.0112, lng - 0.0024),
            LatLng(lat - 0.0048, lng - 0.0038),
            origin,
          ],
          isSafeFromHighway: false,
        ),
      ];
    }

    if (jenis.isCycling) {
      return [
        RecommendedRoute(
          id: 'route_loop_bike',
          name: trPair('Loop Sepeda Kota Santai', 'Casual City Bike Loop'),
          type: trPair('Sepeda', 'Cycling'),
          distanceKm: 4.2,
          estMinutes: 12,
          terrain: trPair(
            'Aspal Halus & Jalur Sepeda',
            'Smooth Asphalt & Bike Lanes',
          ),
          elevationGainM: 14,
          difficulty: 'Mudah',
          description: trPair(
            'Rute melingkar aman dan nyaman yang berawal serta berakhir tepat di posisi Anda saat ini.',
            'Safe and comfortable loop starting and ending right at your current location.',
          ),
          waypoints: [
            origin,
            LatLng(lat + 0.0038, lng + 0.0032),
            LatLng(lat + 0.0058, lng - 0.0016),
            LatLng(lat + 0.0022, lng - 0.0038),
            origin,
          ],
          isSafeFromHighway: true,
        ),
        RecommendedRoute(
          id: 'route_circuit_bike',
          name: trPair(
            'Sirkuit Akselerasi & Sprint',
            'Acceleration & Sprint Circuit',
          ),
          type: trPair('Sepeda', 'Cycling'),
          distanceKm: 6.5,
          estMinutes: 18,
          terrain: trPair(
            'Jalan Raya & Lintasan Terbuka',
            'Main Roads & Open Track',
          ),
          elevationGainM: 26,
          difficulty: 'Menengah',
          description: trPair(
            'Lintasan terbuka minim persimpangan, ideal untuk melatih cadence gowes dan konsistensi kecepatan.',
            'Open track with minimal intersections, ideal for pedaling cadence and speed consistency.',
          ),
          waypoints: [
            origin,
            LatLng(lat + 0.0068, lng + 0.0052),
            LatLng(lat + 0.0108, lng + 0.0032),
            LatLng(lat + 0.0042, lng - 0.0022),
            origin,
          ],
          isSafeFromHighway: false,
        ),
        RecommendedRoute(
          id: 'route_endurance_bike',
          name: trPair(
            'Rute Gowes Jarak Jauh 10K',
            '10K Endurance Cycling Route',
          ),
          type: trPair('Sepeda', 'Cycling'),
          distanceKm: 10.2,
          estMinutes: 28,
          terrain: trPair(
            'Kombinasi Aspal & Tanjakan Ringan',
            'Smooth Asphalt & Gentle Climbs',
          ),
          elevationGainM: 48,
          difficulty: 'Menengah',
          description: trPair(
            'Target jarak gowes 10K untuk pembakaran kalori maksimal dan latihan ketahanan kardiovaskular.',
            '10K cycling target for maximum calorie burn and cardiovascular endurance training.',
          ),
          waypoints: [
            origin,
            LatLng(lat - 0.0052, lng + 0.0062),
            LatLng(lat - 0.0112, lng + 0.0042),
            LatLng(lat - 0.0142, lng - 0.0032),
            LatLng(lat - 0.0062, lng - 0.0052),
            origin,
          ],
          isSafeFromHighway: false,
        ),
      ];
    }

    // Untuk Hiking, Trail Run, Sepeda Trail:
    final hikingCheck = SmartRouteService.checkHikingAvailability(origin);

    if (hikingCheck.isHikingNearby && hikingCheck.nearestSpot != null) {
      final spot = hikingCheck.nearestSpot!;
      return [
        RecommendedRoute(
          id: 'route_trail_authentic',
          name: trPair(
            'Jalur Pendakian ${spot.name}',
            '${spot.name} Hiking Trail',
          ),
          type: jenis.label,
          distanceKm: 4.8,
          estMinutes: 80,
          terrain: spot.terrain,
          elevationGainM: (spot.elevationM * 0.35).round(),
          difficulty: spot.difficulty,
          description: trPair(
            '${spot.description}\n(Spot terverifikasi: ~${hikingCheck.distanceToNearestKm.toStringAsFixed(1)} km dari posisi Anda)',
            '${spot.description}\n(Verified spot: ~${hikingCheck.distanceToNearestKm.toStringAsFixed(1)} km from your location)',
          ),
          waypoints: [
            LatLng(spot.lat, spot.lng),
            LatLng(spot.lat + 0.0032, spot.lng + 0.0026),
            LatLng(spot.lat + 0.0064, spot.lng + 0.0040),
            LatLng(spot.lat + 0.0036, spot.lng - 0.0016),
            LatLng(spot.lat, spot.lng),
          ],
          isSafeFromHighway: true,
        ),
        RecommendedRoute(
          id: 'route_trail_ridge',
          name: trPair(
            'Sirkuit Punggungan Alam & Tanjakan',
            'Nature Ridge & Climb Circuit',
          ),
          type: jenis.label,
          distanceKm: 6.2,
          estMinutes: 110,
          terrain: trPair(
            'Tanah Padat, Akar Pohon & Tanjakan',
            'Packed Dirt, Tree Roots & Climbs',
          ),
          elevationGainM: (spot.elevationM * 0.55).round(),
          difficulty: 'Menantang',
          description: trPair(
            'Tantangan elevasi alami dengan kontur variatif di kawasan perbukitan hijau.',
            'Natural elevation challenge with varied contours across green hilly terrain.',
          ),
          waypoints: [
            LatLng(spot.lat, spot.lng),
            LatLng(spot.lat + 0.0045, spot.lng - 0.0055),
            LatLng(spot.lat + 0.0085, spot.lng - 0.0090),
            LatLng(spot.lat + 0.0125, spot.lng - 0.0065),
            LatLng(spot.lat, spot.lng),
          ],
          isSafeFromHighway: true,
        ),
      ];
    } else {
      // Area Perkotaan / Pemukiman:
      return const <RecommendedRoute>[];
    }
  }

  void _startTracking() {
    context.read<ActivityProvider>().startTracking(_selectedJenis.dbType);
  }

  void _pauseTracking() => context.read<ActivityProvider>().pauseTracking();
  void _resumeTracking() => context.read<ActivityProvider>().resumeTracking();

  Future<void> _showAutoPausePopup() async {
    final provider = context.read<ActivityProvider>();
    if (provider.isAutoPausePopupOpen) return;

    provider.pauseTracking();
    provider.setAutoPausePopupOpen(true);

    final action = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          trPair('Aktivitas Terhenti?', 'Activity Paused?'),
          style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              color: Theme.of(context).textTheme.titleLarge?.color),
        ),
        content: Text(
          trPair(
            'Kami mendeteksi Anda berhenti bergerak.\nIngin melanjutkan atau menyelesaikan sesi ini?',
            'We detected you stopped moving.\nWould you like to resume or finish this session?',
          ),
          style: TextStyle(
            color: Theme.of(context).textTheme.bodyMedium?.color,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(trPair('Selesai', 'Finish')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
            ),
            child: Text(trPair('Lanjut', 'Resume'),
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    provider.setAutoPausePopupOpen(false);
    if (!mounted) return;

    if (action == true) {
      provider.resumeTracking();
      return;
    }

    if (action == false) {
      await _stopTracking();
    }
  }

  Future<void> _stopTracking() async {
    final provider = context.read<ActivityProvider>();
    final distanceKm = provider.activeDistanceKm;
    final seconds = provider.activeSeconds;
    final calories = provider.activeCalories;
    final typeLabel = _selectedJenis.label;
    final isCycling = _selectedJenis.isCycling;

    final paceStr = _formatPace(provider.averagePaceMinPerKm);
    final speedUnit = trPair('km/j', 'km/h');
    final avgSpeedStr =
        '${provider.averageSpeedKmh.toStringAsFixed(1)} $speedUnit';
    final maxSpeedStr =
        '${provider.maxSpeedKmh.toStringAsFixed(1)} $speedUnit';
    final stepsStr = '${provider.activeEstimatedSteps}';

    await provider.stopTracking();

    if ((distanceKm > 0 || seconds >= 10) && mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(_selectedJenis.icon, color: _selectedJenis.color, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  trPair(
                    'Sesi $typeLabel Selesai!',
                    '$typeLabel Session Complete!',
                  ),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: Theme.of(context).textTheme.titleLarge?.color,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ResultRow(trPair('Jarak', 'Distance'),
                  '${distanceKm.toStringAsFixed(2)} km'),
              _ResultRow(trPair('Waktu', 'Time'), _formatTime(seconds)),
              _ResultRow(trPair('Kalori', 'Calories'),
                  trPair('$calories kkal', '$calories kcal')),
              if (isCycling) ...[
                _ResultRow(
                    trPair('Kecepatan Rata-rata', 'Average Speed'), avgSpeedStr),
                _ResultRow(
                    trPair('Kecepatan Maksimal', 'Max Speed'), maxSpeedStr),
              ] else ...[
                _ResultRow(trPair('Pace Rata-rata', 'Average Pace'), paceStr),
                _ResultRow(trPair('Estimasi Langkah', 'Est. Steps'), stepsStr),
              ],
            ],
          ),
          actions: [
            if (provider.history.isNotEmpty &&
                provider.history.first.route.length >= 2)
              TextButton.icon(
                onPressed: () {
                  final lastSession = provider.history.first;
                  final nameCtrl = TextEditingController(
                    text: trPair(
                      'Rute ${lastSession.type} ${DateFormat('dd MMM').format(lastSession.date)}',
                      '$typeLabel Route ${DateFormat('dd MMM').format(lastSession.date)}',
                    ),
                  );
                  showDialog(
                    context: context,
                    builder: (dlgCtx) => AlertDialog(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18)),
                      title: Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              color: Colors.amber, size: 24),
                          const SizedBox(width: 8),
                          Text(
                              trPair('Simpan Rute Favorit',
                                  'Save Favorite Route'),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trPair(
                              'Simpan jalur ini sebagai Rute Favorit agar bisa dipandu sebagai Ghost Route lain waktu.',
                              'Save this path as a Favorite Route so it can guide you as a Ghost Route next time.',
                            ),
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: nameCtrl,
                            decoration: InputDecoration(
                              labelText: trPair('Nama Rute', 'Route Name'),
                              hintText: trPair(
                                'Misal: Rute Pagi Lapangan',
                                'e.g., Morning Field Route',
                              ),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(dlgCtx),
                            child: Text(trPair('Batal', 'Cancel'))),
                        ElevatedButton(
                          onPressed: () async {
                            final name = nameCtrl.text.trim();
                            Navigator.pop(dlgCtx);
                            await provider.toggleFavoriteRoute(lastSession.id,
                                customName: name.isNotEmpty ? name : null);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(trPair(
                                    'Rute "$name" berhasil disimpan sebagai Rute Favorit!',
                                    'Route "$name" saved as a Favorite Route!',
                                  )),
                                  backgroundColor: const Color(0xFF10B981),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber.shade700,
                            foregroundColor: Colors.white,
                          ),
                          child: Text(trPair('Simpan', 'Save')),
                        ),
                      ],
                    ),
                  );
                },
                icon: const Icon(Icons.star_rounded,
                    color: Colors.amber, size: 20),
                label: Text(
                  trPair('Simpan Rute', 'Save Route'),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.amber),
                ),
              ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: _selectedJenis.color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(trPair('Tutup', 'Close'),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }
  }

  String _formatTime(int totalSeconds) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    if (h > 0) {
      return "${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
    }
    return "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  }

  String _formatPace(double paceMinPerKm) {
    if (paceMinPerKm <= 0 || paceMinPerKm.isInfinite || paceMinPerKm.isNaN) {
      return "--'--\"";
    }
    final m = paceMinPerKm.floor();
    final s = ((paceMinPerKm - m) * 60).round();
    return "$m'${s.toString().padLeft(2, '0')}\"";
  }

  void _centerOnUser() {
    if (_currentPos != null) {
      _mapController.move(_currentPos!, 17);
    } else {
      _initLocation();
    }
  }

  void _showActivityPickerModal(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.75,
            ),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 20,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                trPair('Pilih Aktivitas Olahraga', 'Choose Sport Activity'),
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                trPair(
                  'Sesuaikan olahraga untuk metrik dan kalkulasi akurat',
                  'Match your activity for accurate metrics and calculations',
                ),
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: JenisAktivitas.values.map((j) {
                    final isSelected = j == _selectedJenis;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? j.color.withValues(alpha: isDark ? 0.2 : 0.08)
                            : (isDark
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFF8FAFC)),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? j.color
                              : (isDark
                                  ? Colors.white10
                                  : const Color(0xFFE2E8F0)),
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: j.color.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(j.icon, color: j.color, size: 24),
                        ),
                        title: Text(
                          j.label,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                        ),
                        subtitle: Text(
                          j.subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.white54
                                : const Color(0xFF64748B),
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(Icons.check_circle_rounded,
                                color: j.color, size: 24)
                            : Icon(Icons.circle_outlined,
                                color:
                                    isDark ? Colors.white24 : Colors.black26,
                                size: 22),
                        onTap: () {
                          setState(() {
                            _selectedJenis = j;
                            _selectedRoute = null;
                          });
                          Navigator.pop(ctx);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        );
      },
    );
  }

  Future<void> _startAreaScanAndShowRoutes(bool isDark) async {
    // Tampilkan dialog animasi pemindaian cerdas GPS & analisis lingkungan sekitar
    int scanStep = 0;
    Timer? scanTimer;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            scanTimer ??= Timer.periodic(const Duration(milliseconds: 420), (t) {
              if (t.tick >= 4) {
                t.cancel();
                if (Navigator.canPop(dialogCtx)) {
                  Navigator.pop(dialogCtx);
                }
              } else {
                setDialogState(() {
                  scanStep = t.tick;
                });
              }
            });

            final stepTexts = [
              trPair('📡 Mengunci koordinat GPS akurat...',
                  '📡 Locking accurate GPS coordinates...'),
              trPair('🏘️ Menganalisis lingkungan sekitar (pemukiman & gang)...',
                  '🏘️ Analyzing surroundings (neighborhoods & paths)...'),
              trPair('🛡️ Menyaring jalan raya utama & memeriksa kontur alam...',
                  '🛡️ Filtering main highways & checking terrain contours...'),
              trPair('✨ Menyesuaikan opsi rute dengan posisi Anda...',
                  '✨ Tailoring route options to your location...'),
            ];

            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 70,
                        height: 70,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor: AlwaysStoppedAnimation<Color>(_selectedJenis.color),
                        ),
                      ),
                      Icon(
                        Icons.radar_rounded,
                        color: _selectedJenis.color,
                        size: 34,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    trPair('Memindai Area Sekitar...',
                        'Scanning Nearby Area...'),
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      stepTexts[scanStep.clamp(0, stepTexts.length - 1)],
                      key: ValueKey<int>(scanStep),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white70 : const Color(0xFF64748B),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    scanTimer?.cancel();
    if (!mounted) return;

    _showRouteRecommendationModal(context, isDark);
  }

  void _showRouteRecommendationModal(BuildContext context, bool isDark) {
    final origin = _currentPos ?? _defaultCenter;

    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final routes = _getNearbyRoutes(origin, _selectedJenis);
            final isHikingType = _selectedJenis.isHikingOrTrail;
            final hikingStatus = isHikingType
                ? SmartRouteService.checkHikingAvailability(origin)
                : null;

            return SafeArea(
              top: false,
              child: Container(
                height: MediaQuery.of(context).size.height * 0.82,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 24,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.black12,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _selectedJenis.color.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(_selectedJenis.icon,
                            color: _selectedJenis.color, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trPair(
                                'Pilihan Rute ${_selectedJenis.label}',
                                '${_selectedJenis.label} Route Options',
                              ),
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              _currentPos != null
                                  ? trPair(
                                      'GPS Terkunci • Rute disesuaikan dengan lingkungan Anda',
                                      'GPS Locked • Routes tailored to your surroundings',
                                    )
                                  : trPair(
                                      'GPS mencari posisi... • Menampilkan rute adaptif',
                                      'Searching GPS... • Showing adaptive routes',
                                    ),
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? Colors.white60 : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // ─── KARTU UTAMA: BUAT RUTE SENDIRI SECARA BEBAS ─────────────
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [const Color(0xFF1E3A8A), const Color(0xFF0F172A)]
                            : [const Color(0xFFEFF6FF), const Color(0xFFDBEAFE)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF0284C7),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0284C7).withValues(alpha: 0.15),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0284C7),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(Icons.edit_road_rounded,
                                  color: Colors.white, size: 18),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        trPair('Buat Rute Sendiri',
                                            'Create Your Own Route'),
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                          color: isDark ? Colors.white : const Color(0xFF1E3A8A),
                                        ),
                                      ),
                                      const Spacer(),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0D9488),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          trPair('★ Pilihan Utama',
                                              '★ Top Choice'),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    trPair(
                                      'Bebas lewati gang & jalan mana pun',
                                      'Freely explore any path or street',
                                    ),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: isDark ? Colors.white70 : const Color(0xFF1E40AF),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          trPair(
                            'GPS akan menggambar garis jejak nyata secara live mengikuti ke mana pun langkah Anda bergerak tanpa batasan template jalur.',
                            'GPS will draw your live trail wherever you move without being limited to preset route templates.',
                          ),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: isDark ? Colors.white70 : const Color(0xFF334155),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              setState(() {
                                _selectedRoute = null; // Reset template route to use pure free tracking
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(trPair(
                                    'Mode Rekam Rute Sendiri aktif! Tekan tombol Play (▶️) di bawah dan mulai melangkah.',
                                    'Free Route Recording active! Tap Play (▶️) below and start moving.',
                                  )),
                                  backgroundColor: const Color(0xFF0D9488),
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 3),
                                ),
                              );
                            },
                            icon: const Icon(Icons.play_circle_fill_rounded, size: 16),
                            label: Text(
                              trPair('Gunakan Mode Rekam Bebas',
                                  'Use Free Recording Mode'),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 11.5),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0D9488),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ─── KARTU RUTE FAVORIT SAYA (GHOST ROUTE) ───────────────────
                  Builder(
                    builder: (favCtx) {
                      final favRoutes =
                          favCtx.watch<ActivityProvider>().favoriteRoutes;
                      if (favRoutes.isEmpty) return const SizedBox.shrink();

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isDark
                                ? [
                                    const Color(0xFF78350F),
                                    const Color(0xFF1E293B)
                                  ]
                                : [
                                    const Color(0xFFFFFBEB),
                                    const Color(0xFFFEF3C7)
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.amber.shade600,
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.amber.withValues(alpha: 0.15),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade700,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.star_rounded,
                                      color: Colors.white, size: 18),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        trPair(
                                          'Rute Favorit Saya (${favRoutes.length})',
                                          'My Favorite Routes (${favRoutes.length})',
                                        ),
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: isDark
                                              ? Colors.white
                                              : const Color(0xFF92400E),
                                        ),
                                      ),
                                      Text(
                                        trPair(
                                          'Panduan jejak (Ghost Route) dari rekaman Anda',
                                          'Trail guide (Ghost Route) from your past recordings',
                                        ),
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isDark
                                              ? Colors.white70
                                              : const Color(0xFFB45309),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 90,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: favRoutes.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (ctx, i) {
                                  final fav = favRoutes[i];
                                  final isCurrentSelected =
                                      _selectedRoute?.id == 'fav_${fav.id}';
                                  return Container(
                                    width: 200,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF0F172A)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isCurrentSelected
                                            ? Colors.amber.shade700
                                            : (isDark
                                                ? Colors.white12
                                                : Colors.black12),
                                        width: isCurrentSelected ? 2 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          fav.customName ??
                                              trPair(
                                                'Rute ${fav.type} ${DateFormat('dd MMM').format(fav.date)}',
                                                '${fav.type} Route ${DateFormat('dd MMM').format(fav.date)}',
                                              ),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11.5,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          trPair(
                                            '${fav.distanceKm.toStringAsFixed(2)} km • ${(fav.durationSeconds ~/ 60)} mnt',
                                            '${fav.distanceKm.toStringAsFixed(2)} km • ${(fav.durationSeconds ~/ 60)} min',
                                          ),
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: isDark
                                                ? Colors.white60
                                                : Colors.black54,
                                          ),
                                        ),
                                        SizedBox(
                                          width: double.infinity,
                                          height: 26,
                                          child: ElevatedButton(
                                            onPressed: () {
                                              final favLabel = trPair(
                                                  'Rute Favorit',
                                                  'Favorite Route');
                                              final ghostRoute =
                                                  RecommendedRoute(
                                                id: 'fav_${fav.id}',
                                                name:
                                                    '⭐ ${fav.customName ?? favLabel}',
                                                type: fav.type,
                                                distanceKm: fav.distanceKm,
                                                estMinutes: (fav
                                                            .durationSeconds /
                                                        60)
                                                    .round(),
                                                terrain: trPair(
                                                    'Rute Favorit Pribadi',
                                                    'Personal Favorite Route'),
                                                elevationGainM: 10,
                                                difficulty: fav.distanceKm > 5
                                                    ? 'Sedang'
                                                    : 'Santai',
                                                description: trPair(
                                                  'Rute hasil rekaman mandiri Anda sebelumnya.',
                                                  'Route from your previous self-recorded session.',
                                                ),
                                                waypoints: fav.route,
                                              );
                                              setState(() {
                                                _selectedRoute = ghostRoute;
                                              });
                                              Navigator.pop(modalCtx);
                                              if (fav.route.isNotEmpty) {
                                                _mapController.move(
                                                    fav.route.first, 15);
                                              }
                                              final shortFav = trPair(
                                                  'Favorit', 'Favorite');
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(trPair(
                                                    'Ghost Route "${fav.customName ?? shortFav}" diaktifkan! Garis biru akan memandu Anda.',
                                                    'Ghost Route "${fav.customName ?? shortFav}" activated! The blue line will guide you.',
                                                  )),
                                                  backgroundColor:
                                                      const Color(0xFF10B981),
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                ),
                                              );
                                            },
                                            style: ElevatedButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              backgroundColor: isCurrentSelected
                                                  ? Colors.amber.shade700
                                                  : const Color(0xFF0D9488),
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                            ),
                                            child: Text(
                                              isCurrentSelected
                                                  ? trPair('Aktif', 'Active')
                                                  : trPair('Pilih Panduan',
                                                      'Use Guide'),
                                              style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  // ─── Pilihan Putaran Lap Khusus Mode Lari Lapangan ─────────────
                  if (_selectedJenis == JenisAktivitas.lari)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: isDark ? 0.15 : 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.stadium_rounded,
                                  color: Color(0xFF10B981), size: 18),
                              const SizedBox(width: 8),
                              Text(
                                trPair('Mode Lapangan Atletik (400m Track)',
                                    'Athletic Track Mode (400m Track)'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 12.5),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  trPair('0% Jalan Raya', '0% Traffic'),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            trPair(
                              'Rute oval berputar di dalam lapangan tanpa keluar ke jalan raya. Pilih putaran:',
                              'Oval loop inside the field without entering main roads. Choose laps:',
                            ),
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.white70 : const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (final laps in [3, 5, 10, 12]) ...[
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                                    child: InkWell(
                                      onTap: () {
                                        setModalState(() {
                                          setState(() {
                                            _selectedTrackLaps = laps;
                                          });
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _selectedTrackLaps == laps
                                              ? const Color(0xFF10B981)
                                              : (isDark
                                                  ? Colors.white10
                                                  : Colors.black.withValues(alpha: 0.05)),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _selectedTrackLaps == laps
                                                ? const Color(0xFF10B981)
                                                : (isDark
                                                    ? Colors.white24
                                                    : Colors.black12),
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            Text(
                                              laps == 12 ? '12.5x' : '${laps}x',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 11.5,
                                                color: _selectedTrackLaps == laps
                                                    ? Colors.white
                                                    : (isDark
                                                        ? Colors.white
                                                        : Colors.black87),
                                              ),
                                            ),
                                            Text(
                                              laps == 12
                                                  ? '5.0 km'
                                                  : '${(laps * 0.4).toStringAsFixed(1)} km',
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                color: _selectedTrackLaps == laps
                                                    ? Colors.white70
                                                    : (isDark
                                                        ? Colors.white60
                                                        : Colors.black54),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),

                  // ─── Peringatan Area Perkotaan Khusus Hiking / Trail ──────────
                  if (isHikingType && hikingStatus != null && !hikingStatus.isHikingNearby)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.15 : 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.location_city_rounded,
                                  color: Color(0xFFD97706), size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  trPair(
                                    'Deteksi Lokasi: Kawasan Pemukiman / Perkotaan',
                                    'Location Detected: Residential / Urban Area',
                                  ),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: Color(0xFFB45309)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            trPair(
                              'Lokasi Anda berada di kawasan pemukiman (~${hikingStatus.distanceToNearestKm.toStringAsFixed(1)} km dari kaki ${hikingStatus.nearestSpot?.name ?? 'gunung'}).\n\nJalur pendakian alami tidak dapat dibuat di atas jalan perumahan. Untuk berolahraga di sekitar sini, gunakan Mode Rekam Rute Sendiri di atas. Jika ingin mendaki, Anda dapat melihat rute resmi di Basecamp berikut:',
                              'You are in a residential area (~${hikingStatus.distanceToNearestKm.toStringAsFixed(1)} km from ${hikingStatus.nearestSpot?.name ?? 'the mountain'}).\n\nNatural hiking trails cannot be generated over residential streets. To work out nearby, use Free Route Recording above. If you want to hike, view official routes at these basecamps:',
                            ),
                            style: TextStyle(
                                fontSize: 11,
                                color: isDark ? Colors.white70 : const Color(0xFF78350F),
                                height: 1.35),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    setState(() {
                                      _selectedRoute = null;
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(trPair(
                                          'Mode Rekam Rute Sendiri aktif! Tekan Play (▶️) untuk mulai melangkah.',
                                          'Free Route Recording active! Tap Play (▶️) to start moving.',
                                        )),
                                        backgroundColor: const Color(0xFF0D9488),
                                        duration: const Duration(seconds: 3),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.edit_road_rounded, size: 15),
                                  label: Text(
                                      trPair('Rekam Bebas di Sini',
                                          'Free Record Here'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11)),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: isDark ? Colors.white : const Color(0xFF92400E),
                                    side: BorderSide(
                                        color: const Color(0xFFD97706).withValues(alpha: 0.5)),
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    setState(() {
                                      _selectedJenis = JenisAktivitas.lari;
                                      _selectedRoute = null;
                                    });
                                    _showRouteRecommendationModal(context, isDark);
                                  },
                                  icon: const Icon(Icons.directions_run_rounded, size: 15),
                                  label: Text(
                                      trPair('Ganti ke Mode Lari',
                                          'Switch to Run Mode'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFD97706),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  // ─── Header List Rute / Destinasi ─────────────────────────────
                  if (isHikingType && hikingStatus != null && !hikingStatus.isHikingNearby) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        trPair(
                          'Destinasi Hiking Terdekat dari Posisi Anda:',
                          'Nearest Hiking Destinations from Your Location:',
                        ),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: isDark ? Colors.white70 : const Color(0xFF334155),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: hikingStatus.nearestDestinations.length,
                        itemBuilder: (context, idx) {
                          final dest = hikingStatus.nearestDestinations[idx];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        dest.name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0D9488).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '~${dest.distanceKm.toStringAsFixed(1)} km',
                                        style: const TextStyle(
                                            color: Color(0xFF0D9488),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10.5),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  dest.region,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  dest.description,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    _buildMiniBadge(Icons.landscape_rounded, '+${dest.elevationM}m', isDark),
                                    const SizedBox(width: 6),
                                    _buildMiniBadge(Icons.terrain_rounded,
                                        _localizedDifficulty(dest.difficulty), isDark),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      final mountainRoute = RecommendedRoute(
                                        id: 'dest_${dest.id}',
                                        name: trPair('Jalur ${dest.name}',
                                            '${dest.name} Trail'),
                                        type: trPair(
                                            'Hiking Gunung', 'Mountain Hiking'),
                                        distanceKm: 5.2,
                                        estMinutes: 95,
                                        terrain: dest.terrain,
                                        elevationGainM: (dest.elevationM * 0.35).round(),
                                        difficulty: dest.difficulty,
                                        description: trPair(
                                          '${dest.description}\n(Jarak dari lokasi Anda: ~${dest.distanceKm.toStringAsFixed(1)} km)',
                                          '${dest.description}\n(Distance from your location: ~${dest.distanceKm.toStringAsFixed(1)} km)',
                                        ),
                                        waypoints: [
                                          LatLng(dest.lat, dest.lng),
                                          LatLng(dest.lat + 0.0035, dest.lng + 0.0028),
                                          LatLng(dest.lat + 0.0068, dest.lng + 0.0042),
                                          LatLng(dest.lat + 0.0032, dest.lng - 0.0018),
                                          LatLng(dest.lat, dest.lng),
                                        ],
                                        isSafeFromHighway: true,
                                      );
                                      Navigator.pop(ctx);
                                      _selectAndDisplayRoute(mountainRoute);
                                    },
                                    icon: const Icon(Icons.map_rounded, size: 16),
                                    label: Text(
                                        trPair('Tampilkan Rute Gunung di Peta',
                                            'Show Mountain Route on Map'),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF78350F),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ] else ...[
                    // ─── List Rute Normal (Lari / Sepeda / Hiking di Pegunungan) ─
                    Expanded(
                      child: ListView.builder(
                        itemCount: routes.length,
                        itemBuilder: (context, idx) {
                          final r = routes[idx];
                          final isCurrentActive = _selectedRoute?.id == r.id;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isCurrentActive
                                  ? const Color(0xFF0D9488).withValues(alpha: isDark ? 0.2 : 0.08)
                                  : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isCurrentActive
                                    ? const Color(0xFF0D9488)
                                    : (isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
                                width: isCurrentActive ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        r.name,
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: (r.difficulty == 'Mudah'
                                                ? Colors.green
                                                : r.difficulty == 'Menengah'
                                                    ? Colors.orange
                                                    : Colors.red)
                                            .withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        _localizedDifficulty(r.difficulty),
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: r.difficulty == 'Mudah'
                                              ? Colors.green
                                              : r.difficulty == 'Menengah'
                                                  ? Colors.orange
                                                  : Colors.red,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),

                                // Safety & Track Badges
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    if (r.isTrackLoop)
                                      _buildSafetyBadge(
                                        Icons.stadium_rounded,
                                        trPair('Loop Lapangan 400m',
                                            '400m Track Loop'),
                                        const Color(0xFF10B981),
                                        isDark,
                                      ),
                                    if (r.isSafeFromHighway)
                                      _buildSafetyBadge(
                                        Icons.verified_user_rounded,
                                        trPair('Bebas Jalan Raya',
                                            'Traffic-Free'),
                                        const Color(0xFF0284C7),
                                        isDark,
                                      )
                                    else
                                      _buildSafetyBadge(
                                        Icons.warning_rounded,
                                        trPair('Jalan Raya & Tanjakan',
                                            'Main Roads & Hills'),
                                        const Color(0xFFF59E0B),
                                        isDark,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  r.description,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    _buildMiniBadge(Icons.straighten_rounded, '${r.distanceKm} km', isDark),
                                    const SizedBox(width: 8),
                                    _buildMiniBadge(
                                        Icons.timer_outlined,
                                        trPair('~${r.estMinutes} mnt',
                                            '~${r.estMinutes} min'),
                                        isDark),
                                    const SizedBox(width: 8),
                                    _buildMiniBadge(Icons.landscape_rounded, '+${r.elevationGainM}m', isDark),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _selectAndDisplayRoute(r);
                                    },
                                    icon: Icon(
                                      isCurrentActive ? Icons.check_circle_rounded : Icons.map_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      isCurrentActive
                                          ? trPair('Rute Aktif di Peta',
                                              'Active Route on Map')
                                          : trPair(
                                              'Pilih & Tampilkan di Peta',
                                              'Select & Show on Map'),
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isCurrentActive
                                          ? const Color(0xFF059669)
                                          : const Color(0xFF0D9488),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            );
          },
        );
      },
    );
  }

  Widget _buildSafetyBadge(IconData icon, String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniBadge(IconData icon, String text, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: isDark ? Colors.white70 : const Color(0xFF64748B)),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ActivityProvider>();
    final dietRec = provider.dietActivityRecommendation;
    final isDark = widget.isDark;
    final primaryColor = _selectedJenis.color;

    final bool isTracking = provider.isTracking;
    final isCycling = _selectedJenis.isCycling;
    final route = isTracking ? provider.activeRoute : <LatLng>[];

    // Auto pause check (hanya untuk aktivitas berbasis GPS, >= 45 detik berhenti bergerak, dan belum dijeda)
    if (isTracking &&
        _selectedJenis.requiresGps &&
        !provider.isPaused &&
        provider.secondsSinceLastMove >= 45 &&
        !provider.isAutoPausePopupOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showAutoPausePopup();
      });
    }

    return Column(
      children: [
        // Diet recommendation banner (jika ada)
        if (dietRec != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: primaryColor.withValues(alpha: 0.12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.local_fire_department,
                      color: primaryColor, size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.trPair(
                          '🥗 Diet ${provider.activeDietProgram}: $dietRec',
                          '🥗 ${provider.activeDietProgram} Diet: $dietRec',
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: primaryColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (provider.dietFoodRecommendation != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          context.trPair(
                            '🍽️ Saran makanan: ${provider.dietFoodRecommendation}',
                            '🍽️ Food tip: ${provider.dietFoodRecommendation}',
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

        // Map section
        Expanded(
          flex: isTracking ? 5 : 8,
          child: Stack(
            children: [
              // OpenStreetMap via flutter_map (selalu tampil)
                fm.FlutterMap(
                  mapController: _mapController,
                  options: fm.MapOptions(
                    initialCenter: _currentPos ?? _defaultCenter,
                    initialZoom: 17,
                    interactionOptions: const fm.InteractionOptions(
                      flags: fm.InteractiveFlag.all,
                    ),
                  ),
                  children: [
                    fm.TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.sehati.ai.activity',
                    ),
                    // Garis Rekomendasi Rute terpilih (Google Maps style road polyline)
                    if (_selectedRoute != null &&
                        _selectedRoute!.waypoints.length >= 2) ...[
                      fm.PolylineLayer(
                        polylines: [
                          // White outer casing for high contrast on streets
                          fm.Polyline(
                            points: _selectedRoute!.waypoints,
                            strokeWidth: 9,
                            color: Colors.white,
                            strokeCap: StrokeCap.round,
                            strokeJoin: StrokeJoin.round,
                          ),
                          // Signature Google Maps vibrant navigation blue
                          fm.Polyline(
                            points: _selectedRoute!.waypoints,
                            strokeWidth: 5.5,
                            color: const Color(0xFF1A73E8),
                            strokeCap: StrokeCap.round,
                            strokeJoin: StrokeJoin.round,
                          ),
                        ],
                      ),
                      // Marker untuk titik mulai & akhir rekomendasi rute (Google Maps style)
                      fm.MarkerLayer(
                        markers: [
                          // Titik mulai (Green circle with play icon)
                          fm.Marker(
                            point: _selectedRoute!.waypoints.first,
                            width: 36,
                            height: 36,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2.5),
                                boxShadow: const [
                                  BoxShadow(color: Colors.black26, blurRadius: 4),
                                ],
                              ),
                              child: const Center(
                                child: Icon(Icons.play_arrow_rounded,
                                    color: Colors.white, size: 20),
                              ),
                            ),
                          ),
                          // Titik akhir jika > 1 titik (Red circle with flag icon)
                          if (_selectedRoute!.waypoints.length > 1)
                            fm.Marker(
                              point: _selectedRoute!.waypoints.last,
                              width: 36,
                              height: 36,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2.5),
                                  boxShadow: const [
                                    BoxShadow(color: Colors.black26, blurRadius: 4),
                                  ],
                                ),
                                child: const Center(
                                  child: Icon(Icons.flag_rounded,
                                      color: Colors.white, size: 18),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    // Route polyline live tracking
                    if (route.length >= 2)
                      fm.PolylineLayer(
                        polylines: [
                          fm.Polyline(
                            points: route,
                            strokeWidth: 9,
                            color: Colors.white.withValues(alpha: 0.8),
                            strokeCap: StrokeCap.round,
                            strokeJoin: StrokeJoin.round,
                          ),
                          fm.Polyline(
                            points: route,
                            strokeWidth: 5.5,
                            color: primaryColor,
                            strokeCap: StrokeCap.round,
                            strokeJoin: StrokeJoin.round,
                          ),
                        ],
                      ),
                    // Live User Location Marker (Google Maps directional pointer style!)
                    if (_currentPos != null)
                      fm.MarkerLayer(
                        markers: [
                          fm.Marker(
                            point: _currentPos!,
                            width: 64,
                            height: 64,
                            child: _GoogleMapsUserPointer(
                              color: primaryColor,
                              heading: _userHeading,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),

              // Indikator memuat rute OSRM
              if (_isLoadingRoute)
                Positioned(
                  top: 14,
                  left: 24,
                  right: 24,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Color(0xFF1A73E8),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          context.trPair('Menghubungkan jalur jalan raya GPS...',
                              'Connecting GPS road route...'),
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),

              // Loading overlay
              if (_locationLoading)
                Container(
                  color: Colors.black38,
                  child: const Center(child: CircularProgressIndicator()),
                ),

              // Floating GPS status banner jika ada kendala GPS
              if (_locationError != null)
                Positioned(
                  top: 14,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E293B).withValues(alpha: 0.95)
                          : Colors.white.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                      border: Border.all(
                        color: Colors.amber.withValues(alpha: 0.8),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_off_rounded,
                            color: Colors.amber, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _locationError!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        TextButton(
                          onPressed: _initLocation,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(context.trPair('Coba Lagi', 'Retry'),
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ),

              // Banner rute rekomendasi aktif di bagian atas peta
              if (_selectedRoute != null)
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(
                          color: const Color(0xFF0D9488).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.alt_route_rounded,
                            color: Color(0xFF0D9488), size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _selectedRoute!.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${_selectedRoute!.distanceKm} km • ${_selectedRoute!.terrain}',
                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => setState(() => _selectedRoute = null),
                        ),
                      ],
                    ),
                  ),
                ),

              // Banner mode rekam mandiri jika tidak ada template rute terpilih
              if (_selectedRoute == null && !isTracking)
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E293B).withValues(alpha: 0.94)
                          : Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(
                        color: primaryColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.edit_road_rounded,
                              color: primaryColor, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                context.trPair(
                                  'Mode: Rekam Rute Sendiri (Bebas)',
                                  'Mode: Free Route Recording',
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                context.trPair(
                                  'Tekan ▶️ lalu bergerak; GPS otomatis menggambar rute di gang/jalan Anda.',
                                  'Tap ▶️ and move; GPS automatically draws your route along your path.',
                                ),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Center-on-user FAB
              Positioned(
                bottom: 16,
                right: 16,
                child: FloatingActionButton.small(
                  heroTag: 'center_activity_tab',
                  onPressed: _centerOnUser,
                  backgroundColor:
                      isDark ? const Color(0xFF1E293B) : Colors.white,
                  elevation: 4,
                  child: Icon(
                    Icons.my_location,
                    color: primaryColor,
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Bottom Section:
        // Saat TIDAK MEREKAM -> Dock Kontrol Ala Strava (Aktivitas | Mulai Play | Rekomendasi Rute)
        // Saat MEREKAM -> Panel Metrik Live (Timer, Pace/Kecepatan, Langkah, Kalori, Tombol Jeda & Selesai)
        if (!isTracking)
          _buildStravaControlDock(context, isDark, provider)
        else
          _buildActiveMetricsHUD(context, isDark, provider, isCycling),
      ],
    );
  }

  Widget _buildStravaControlDock(
      BuildContext context, bool isDark, ActivityProvider provider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // 1. KIRI: Pemilih Aktivitas (Expanded + Center -> simetris 50% sisi kiri)
            Expanded(
              child: Center(
                child: InkWell(
                  onTap: () => _showActivityPickerModal(context, isDark),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: _selectedJenis.color.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                            border: Border.all(color: _selectedJenis.color, width: 2),
                          ),
                          child: Icon(_selectedJenis.icon,
                              color: _selectedJenis.color, size: 26),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _selectedJenis.label,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(Icons.keyboard_arrow_up_rounded,
                                size: 16,
                                color: isDark ? Colors.white70 : const Color(0xFF64748B)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 2. TENGAH: Tombol Mulai dengan Logo Play (Tepat 50% di Tengah Layar)
            GestureDetector(
              onTap: () {
                if (_selectedJenis.requiresGps &&
                    _locationError != null &&
                    _currentPos == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(trPair(
                        'Mencari sinyal GPS untuk ${_selectedJenis.label}... Sesi dimulai.',
                        'Searching GPS signal for ${_selectedJenis.label}... Session started.',
                      )),
                      backgroundColor: Colors.orange,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                  _initLocation();
                }
                _startTracking();
              },
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      _selectedJenis.color,
                      _selectedJenis.color.withValues(alpha: 0.85),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _selectedJenis.color.withValues(alpha: 0.38),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.play_arrow_rounded,
                    size: 46,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

            // 3. KANAN: Pindai Rute Sekitar (Expanded + Center -> simetris 50% sisi kanan, jarak identik!)
            Expanded(
              child: Center(
                child: InkWell(
                  onTap: () => _startAreaScanAndShowRoutes(isDark),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0D9488).withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: const Color(0xFF0D9488), width: 2),
                          ),
                          child: const Icon(Icons.radar_rounded,
                              color: Color(0xFF0D9488), size: 26),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.trPair('Pindai Rute', 'Scan Routes'),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveMetricsHUD(BuildContext context, bool isDark,
      ActivityProvider provider, bool isCycling) {
    final distanceKm = provider.activeDistanceKm;
    final seconds = provider.activeSeconds;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Activity Type indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _selectedJenis.color.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(_selectedJenis.icon,
                          color: _selectedJenis.color, size: 18),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _selectedJenis.label,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: provider.isPaused ? Colors.amber : Colors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      provider.isPaused
                          ? context.trPair('Dijeda', 'Paused')
                          : context.trPair('Merekam', 'Recording'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color:
                            isDark ? Colors.white60 : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Hero Timer Display (Hanya muncul saat tombol Mulai ditekan)
            Text(
              _formatTime(seconds),
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w900,
                fontFamily: 'Poppins',
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 16),

            // Metrics Grid sesuai jenis aktivitas
            if (isCycling) ...[
              // SEPEDA & SEPEDA TRAIL: Jarak, Kecepatan Live, Kecepatan Avg, Max, Kalori
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatBox(
                    emoji: '📍',
                    value: '${distanceKm.toStringAsFixed(2)} km',
                    label: context.trPair('Jarak', 'Distance'),
                    isDark: isDark,
                  ),
                  _StatBox(
                    emoji: '🚴',
                    value:
                        '${provider.currentSpeedKmh.toStringAsFixed(1)} ${context.trPair('km/j', 'km/h')}',
                    label: context.trPair('Kecepatan Live', 'Live Speed'),
                    isDark: isDark,
                  ),
                  _StatBox(
                    emoji: '⚡',
                    value:
                        '${provider.averageSpeedKmh.toStringAsFixed(1)} ${context.trPair('km/j', 'km/h')}',
                    label: context.trPair('Kecepatan Avg', 'Avg Speed'),
                    isDark: isDark,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatBox(
                    emoji: '🚀',
                    value:
                        '${provider.maxSpeedKmh.toStringAsFixed(1)} ${context.trPair('km/j', 'km/h')}',
                    label: context.trPair('Kecepatan Max', 'Max Speed'),
                    isDark: isDark,
                  ),
                  _StatBox(
                    emoji: '🔥',
                    value: context.trPair('${provider.activeCalories} kkal',
                        '${provider.activeCalories} kcal'),
                    label: context.trPair('Kalori', 'Calories'),
                    isDark: isDark,
                  ),
                ],
              ),
            ] else ...[
              // LARI, TRAIL RUN & HIKING: Jarak, Pace Live, Pace Avg, Langkah, Kalori
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatBox(
                    emoji: '📍',
                    value: '${distanceKm.toStringAsFixed(2)} km',
                    label: context.trPair('Jarak', 'Distance'),
                    isDark: isDark,
                  ),
                  _StatBox(
                    emoji: '⚡',
                    value: _formatPace(provider.livePaceMinPerKm),
                    label: 'Pace Live',
                    isDark: isDark,
                  ),
                  _StatBox(
                    emoji: '⏱️',
                    value: _formatPace(provider.averagePaceMinPerKm),
                    label: context.trPair('Pace Avg', 'Avg Pace'),
                    isDark: isDark,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatBox(
                    emoji: '👟',
                    value: '${provider.activeEstimatedSteps}',
                    label: context.trPair('Langkah', 'Steps'),
                    isDark: isDark,
                  ),
                  _StatBox(
                    emoji: '🔥',
                    value: context.trPair('${provider.activeCalories} kkal',
                        '${provider.activeCalories} kcal'),
                    label: context.trPair('Kalori', 'Calories'),
                    isDark: isDark,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 22),

              // Control Buttons: Jeda / Lanjut & Selesai
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: provider.isPaused ? _resumeTracking : _pauseTracking,
                      icon: Icon(
                        provider.isPaused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        size: 22,
                      ),
                      label: Text(
                        provider.isPaused
                            ? context.trPair('Lanjut', 'Resume')
                            : context.trPair('Jeda', 'Pause'),
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFF1F5F9),
                        foregroundColor: isDark
                            ? Colors.white
                            : const Color(0xFF0F172A),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _stopTracking,
                      icon: const Icon(Icons.stop_rounded, size: 22),
                      label: Text(
                        context.trPair('Selesai', 'Finish'),
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 2,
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

// ─── Google Maps User Pointer with Live Heading & Navigation Cone ──────────────
class _GoogleMapsUserPointer extends StatefulWidget {
  final Color color;
  final double heading;
  const _GoogleMapsUserPointer({
    required this.color,
    this.heading = 0.0,
  });

  @override
  State<_GoogleMapsUserPointer> createState() => _GoogleMapsUserPointerState();
}

class _GoogleMapsUserPointerState extends State<_GoogleMapsUserPointer>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(duration: const Duration(seconds: 2), vsync: this)
      ..repeat();
    _pulse = Tween<double>(begin: 0.5, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeHeading = (widget.heading.isNaN || widget.heading.isInfinite)
        ? 0.0
        : widget.heading;
    final double radHeading = safeHeading * math.pi / 180;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Directional sight cone / beam (Google Maps signature navigation beam)
            Transform.rotate(
              angle: radHeading,
              child: const CustomPaint(
                size: Size(64, 64),
                painter: _DirectionBeamPainter(beamColor: Color(0xFF1A73E8)),
              ),
            ),
            // Pulsing accuracy halo
            Opacity(
              opacity: (1 - _pulse.value).clamp(0.0, 1.0) * 0.75,
              child: Container(
                width: 54 * _pulse.value,
                height: 54 * _pulse.value,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A73E8).withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            // Accuracy ring
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: const Color(0xFF1A73E8).withValues(alpha: 0.18),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.8),
                  width: 1,
                ),
              ),
            ),
            // Central Navigation Pin with heading arrow
            Transform.rotate(
              angle: radHeading,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A73E8),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x661A73E8),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.navigation_rounded,
                    size: 11,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DirectionBeamPainter extends CustomPainter {
  final Color beamColor;
  const _DirectionBeamPainter({required this.beamColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final path = Path();
    const beamAngle = 35 * math.pi / 180;
    const beamLength = 30.0;

    path.moveTo(center.dx, center.dy);
    path.arcTo(
      Rect.fromCircle(center: center, radius: beamLength),
      -math.pi / 2 - beamAngle,
      beamAngle * 2,
      false,
    );
    path.close();

    final gradient = RadialGradient(
      center: Alignment.center,
      radius: 0.85,
      colors: [
        beamColor.withValues(alpha: 0.4),
        beamColor.withValues(alpha: 0.0),
      ],
    );

    final paint = Paint()
      ..shader = gradient.createShader(Rect.fromCircle(center: center, radius: beamLength))
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _DirectionBeamPainter oldDelegate) => false;
}

// ─── Stat Box ──────────────────────────────────────────────────────────────────
class _StatBox extends StatelessWidget {
  final String emoji;
  final String value;
  final String label;
  final bool isDark;
  const _StatBox(
      {required this.emoji,
      required this.value,
      required this.label,
      required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            fontFamily: 'Poppins',
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white54 : const Color(0xFF94A3B8),
          ),
        ),
      ],
    );
  }
}

// ─── Result Row ────────────────────────────────────────────────────────────────
class _ResultRow extends StatelessWidget {
  final String label;
  final String value;
  const _ResultRow(this.label, this.value);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  color: Theme.of(context).textTheme.bodySmall?.color)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// ─── Water Tab (Animated Fluid & Rising Bubbles) ───────────────────────────────
class _WaterTab extends StatefulWidget {
  const _WaterTab();

  @override
  State<_WaterTab> createState() => _WaterTabState();
}

class _WaterTabState extends State<_WaterTab>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      duration: const Duration(milliseconds: 2400),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ActivityProvider>();
    final consumed = provider.waterGlasses;
    final target = provider.waterTarget > 0 ? provider.waterTarget : 8;
    final progress = (consumed / target).clamp(0.0, 1.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final consumedLiters = consumed * 0.25;
    final targetLiters = target * 0.25;

    String hydLevel;
    Color hydColor;
    if (progress < 0.35) {
      hydLevel = context.trPair('Butuh Minum Air', 'Needs Water');
      hydColor = const Color(0xFFEF4444);
    } else if (progress < 0.65) {
      hydLevel = context.trPair('Cukup Terhidrasi', 'Fairly Hydrated');
      hydColor = const Color(0xFFF59E0B);
    } else if (progress < 0.90) {
      hydLevel = context.trPair('Terhidrasi Baik', 'Well Hydrated');
      hydColor = const Color(0xFF10B981);
    } else {
      hydLevel = context.trPair('Sangat Terhidrasi', 'Optimally Hydrated');
      hydColor = AppColors.hydration;
    }

    return RefreshIndicator(
      onRefresh: () => context.read<ActivityProvider>().refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          children: [
            // ── Speech Bubble Nubi (Image 3) ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: Image.asset(
                    'assets/images/maskot_nubi_drink.webp',
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.water_drop_rounded,
                        color: Color(0xFF0284C7),
                        size: 36),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
                      border: Border.all(
                          color: isDark
                              ? Colors.white10
                              : const Color(0xFFE2E8F0)),
                      boxShadow: isDark
                          ? []
                          : [
                              BoxShadow(
                                color: const Color(0xFF0F172A)
                                    .withValues(alpha: 0.03),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                    ),
                    child: Text(
                      context.trPair(
                        'Yuk minum air! Tubuh butuh hidrasi agar tetap segar dan sehat. 💧',
                        'Let\'s drink water! Your body needs hydration to stay fresh and healthy. 💧',
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Water Glass Card with Dynamic Waves & Floating Bubbles ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                ),
                boxShadow: isDark
                    ? []
                    : [
                        BoxShadow(
                          color:
                              const Color(0xFF0F172A).withValues(alpha: 0.04),
                          blurRadius: 18,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Column(
                children: [
                  // Animated Glass Graphic with smooth fill transition
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.0, end: progress),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeInOutCubic,
                    builder: (context, animatedFill, _) {
                      return AnimatedBuilder(
                        animation: _waveCtrl,
                        builder: (_, __) {
                          return SizedBox(
                            width: 140,
                            height: 210,
                            child: CustomPaint(
                              painter: _WaterGlassPainter(
                                fillProgress: animatedFill,
                                wavePhase: _waveCtrl.value * 2 * math.pi,
                                bubbleProgress: _waveCtrl.value,
                                waterColor: const Color(0xFF0284C7),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Liters Number
                  Text(
                    '${consumedLiters.toStringAsFixed(2)} L',
                    style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Poppins',
                      color: Color(0xFF0284C7),
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.trPair(
                      'dari ${targetLiters.toStringAsFixed(1)} L (~$target gelas)',
                      'of ${targetLiters.toStringAsFixed(1)} L (~$target glasses)',
                    ),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white54 : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Status Pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: hydColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: hydColor.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                              color: hydColor, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          hydLevel,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: hydColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // ── Quick Add / Remove Controls ──
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: ElevatedButton(
                    onPressed: consumed > 0
                        ? () => context.read<ActivityProvider>().removeWater()
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFF1F5F9),
                      foregroundColor:
                          isDark ? Colors.white : const Color(0xFF0F172A),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: const Text('− 250 ml',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final ap = context.read<ActivityProvider>();
                      if (!ap.canDrinkWaterNow) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(trPair(
                              'Sedang ${ap.fastingInfo.nameId}: catat minum saat waktu berbuka/sahur.',
                              'Currently observing ${ap.fastingInfo.nameEn}: log water during iftar/suhoor.',
                            )),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                        return;
                      }
                      ap.addWater();
                    },
                    icon: const Icon(Icons.water_drop_rounded, size: 20),
                    label: Text(
                        context.trPair(
                            '+ 250 ml (1 Gelas)', '+ 250 ml (1 Glass)'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 1,
                  child: ElevatedButton(
                    onPressed: () {
                      final ap = context.read<ActivityProvider>();
                      if (!ap.canDrinkWaterNow) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(trPair(
                              'Sedang ${ap.fastingInfo.nameId}: catat minum saat waktu berbuka/sahur.',
                              'Currently observing ${ap.fastingInfo.nameEn}: log water during iftar/suhoor.',
                            )),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                        return;
                      }
                      ap.addWater();
                      ap.addWater();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark
                          ? const Color(0xFF0C4A6E)
                          : const Color(0xFFE0F2FE),
                      foregroundColor: const Color(0xFF0284C7),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: const Text('+ 500 ml',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13)),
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

class _WaterGlassPainter extends CustomPainter {
  final double fillProgress;
  final double wavePhase;
  final double bubbleProgress;
  final Color waterColor;

  const _WaterGlassPainter({
    required this.fillProgress,
    this.wavePhase = 0.0,
    this.bubbleProgress = 0.0,
    required this.waterColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Glass outline path
    final glassPath = Path();
    glassPath.moveTo(w * 0.12, 0);
    glassPath.lineTo(w * 0.88, 0);
    glassPath.lineTo(w * 0.80, h * 0.92);
    glassPath.quadraticBezierTo(w * 0.78, h, w * 0.65, h);
    glassPath.lineTo(w * 0.35, h);
    glassPath.quadraticBezierTo(w * 0.22, h, w * 0.20, h * 0.92);
    glassPath.close();

    // Clip to glass interior
    canvas.save();
    canvas.clipPath(glassPath);

    // Glass interior backdrop
    final bgPaint = Paint()
      ..color = const Color(0xFFE0F2FE).withValues(alpha: 0.30);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // Dynamic Wave Fluid
    final waterHeight = h * fillProgress.clamp(0.0, 1.0);
    final waterTop = h - waterHeight;

    if (waterHeight > 0) {
      final waterPath = Path();
      waterPath.moveTo(0, waterTop);

      // Oscillating sine wave surface
      final waveAmp = (fillProgress >= 0.98 || fillProgress <= 0.02) ? 1.5 : 4.2;
      for (double x = 0; x <= w; x += 3) {
        final y = waterTop + math.sin((x / w * 2 * math.pi) + wavePhase) * waveAmp;
        waterPath.lineTo(x, y);
      }
      waterPath.lineTo(w, h);
      waterPath.lineTo(0, h);
      waterPath.close();

      const waterGradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF38BDF8),
          Color(0xFF0284C7),
          Color(0xFF0369A1),
        ],
      );
      final waterPaint = Paint()
        ..shader = waterGradient
            .createShader(Rect.fromLTWH(0, waterTop - 5, w, waterHeight + 10))
        ..style = PaintingStyle.fill;
      canvas.drawPath(waterPath, waterPaint);

      // Glowing surface ripple highlight
      final surfacePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;
      final surfaceLine = Path();
      surfaceLine.moveTo(0, waterTop);
      for (double x = 0; x <= w; x += 3) {
        final y = waterTop + math.sin((x / w * 2 * math.pi) + wavePhase) * waveAmp;
        surfaceLine.lineTo(x, y);
      }
      canvas.drawPath(surfaceLine, surfacePaint);

      // Continuous animated floating bubbles
      final bubbleList = [
        (0.30, 0.70, 3.2, 1.0),
        (0.55, 0.45, 4.0, 1.2),
        (0.42, 0.85, 2.5, 0.8),
        (0.70, 0.60, 3.6, 1.4),
        (0.35, 0.30, 2.8, 0.9),
        (0.65, 0.75, 3.0, 1.1),
      ];

      for (int i = 0; i < bubbleList.length; i++) {
        final b = bubbleList[i];
        final speedFactor = b.$4;
        // Travel upwards towards waterTop
        final travel = ((bubbleProgress * speedFactor + b.$2) % 1.0);
        final bY = waterTop + (waterHeight * (1.0 - travel));
        final bX = (w * b.$1) + math.sin(travel * 3 * math.pi + i) * 3;
        final bRadius = b.$3;

        // Bubble fade near surface
        final alpha = (travel < 0.85 ? 0.35 : (1.0 - travel) * 2.3).clamp(0.0, 0.4);
        final bPaint = Paint()..color = Colors.white.withValues(alpha: alpha);
        canvas.drawCircle(Offset(bX, bY), bRadius, bPaint);

        // Tiny white reflection dot
        final shinePaint = Paint()..color = Colors.white.withValues(alpha: alpha * 1.5);
        canvas.drawCircle(Offset(bX - 0.8, bY - 0.8), bRadius * 0.35, shinePaint);
      }
    }

    // Glass reflection highlights (curved glass look)
    final reflectionPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.fill;
    final reflexPath = Path();
    reflexPath.moveTo(w * 0.18, h * 0.08);
    reflexPath.lineTo(w * 0.26, h * 0.08);
    reflexPath.lineTo(w * 0.28, h * 0.84);
    reflexPath.lineTo(w * 0.22, h * 0.84);
    reflexPath.close();
    canvas.drawPath(reflexPath, reflectionPaint);

    canvas.restore();

    // Glass border stroke
    final borderPaint = Paint()
      ..color = const Color(0xFFBAE6FD)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(glassPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _WaterGlassPainter oldDelegate) =>
      oldDelegate.fillProgress != fillProgress ||
      oldDelegate.wavePhase != wavePhase ||
      oldDelegate.bubbleProgress != bubbleProgress ||
      oldDelegate.waterColor != waterColor;
}

// ─── Nutrition Summary Card ─────────────────────────────────────────────────────
class _NutritionSummaryCard extends StatelessWidget {
  final List<FoodLog> logs;
  final Color primaryColor;
  const _NutritionSummaryCard({required this.logs, required this.primaryColor});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double totalProtein = 0, totalCarbs = 0, totalFat = 0;
    double totalFiber = 0, totalSugar = 0;
    int totalCalories = 0, totalCaffeine = 0;
    for (final log in logs) {
      totalCalories += log.calories;
      totalProtein  += log.protein;
      totalCarbs    += log.carbs;
      totalFat      += log.fat;
      totalFiber    += log.fiber;
      totalSugar    += log.sugarGrams;
      totalCaffeine += log.caffeineMg;
    }
    final calorieTarget = context.watch<ActivityProvider>().calorieTarget;
    final safeTarget = calorieTarget > 0 ? calorieTarget : 2000;
    final progress = (totalCalories / safeTarget).clamp(0.0, 1.0);
    final isOver = totalCalories > safeTarget;
    final remaining = (safeTarget - totalCalories).abs();
    final ringColor = isOver ? const Color(0xFFF97316) : primaryColor;

    // Target makro proporsional harian (~25% protein, ~50% karbo, ~25% lemak)
    final proteinTarget = (safeTarget * 0.25 / 4.0).clamp(40.0, 250.0);
    final carbsTarget = (safeTarget * 0.50 / 4.0).clamp(100.0, 450.0);
    final fatTarget = (safeTarget * 0.25 / 9.0).clamp(30.0, 150.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                : isOver
                    ? [const Color(0xFFFFF7ED), Colors.white]
                    : [const Color(0xFFF5F3FF), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isOver
                ? Colors.orange.withValues(alpha: 0.45)
                : primaryColor.withValues(alpha: isDark ? 0.28 : 0.18),
          ),
          boxShadow: [
            BoxShadow(
              color: ringColor.withValues(alpha: isDark ? 0.12 : 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.trPair(
                        'Ringkasan Nutrisi Hari Ini', 'Today\'s Nutrition Summary'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: (isOver ? Colors.orange : const Color(0xFF10B981))
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isOver
                        ? context.trPair('⚠️ +$remaining kkal', '⚠️ +$remaining kcal')
                        : context.trPair('Sisa $remaining kkal', '$remaining kcal left'),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isOver ? Colors.orange.shade700 : const Color(0xFF059669),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Ring Kalori Harian
                SizedBox(
                  width: 86,
                  height: 86,
                  child: CustomPaint(
                    painter: _CalorieRingPainter(
                      progress: progress,
                      trackColor: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                      activeColor: ringColor,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$totalCalories',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              height: 1.05,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            '/ $safeTarget',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white54 : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // 3 Progress Bar Makronutrisi Utama
                Expanded(
                  child: Column(
                    children: [
                      _MacroProgressBar(
                        label: '💪 Protein',
                        grams: totalProtein,
                        target: proteinTarget,
                        color: const Color(0xFF4F46E5),
                        isDark: isDark,
                      ),
                      const SizedBox(height: 8),
                      _MacroProgressBar(
                        label: context.trPair('🌾 Karbohidrat', '🌾 Carbs'),
                        grams: totalCarbs,
                        target: carbsTarget,
                        color: const Color(0xFFF59E0B),
                        isDark: isDark,
                      ),
                      const SizedBox(height: 8),
                      _MacroProgressBar(
                        label: context.trPair('🫐 Lemak', '🫐 Fat'),
                        grams: totalFat,
                        target: fatTarget,
                        color: const Color(0xFFEC4899),
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(
              height: 1,
              color: Theme.of(context).dividerColor.withValues(alpha: 0.14),
            ),
            const SizedBox(height: 12),
            // 4 Kartu Mikro-Nutrisi Simetris
            Row(
              children: [
                _MacroSummaryItem(
                  label: context.trPair('Serat', 'Fiber'),
                  value: '${totalFiber.toStringAsFixed(1)}g',
                  color: const Color(0xFF0D9488),
                  emoji: '🥦',
                ),
                const SizedBox(width: 6),
                _MacroSummaryItem(
                  label: context.trPair('Gula', 'Sugar'),
                  value: '${totalSugar.toStringAsFixed(1)}g',
                  color: const Color(0xFF9333EA),
                  emoji: '🍬',
                ),
                const SizedBox(width: 6),
                _MacroSummaryItem(
                  label: context.trPair('Kafein', 'Caffeine'),
                  value: '${totalCaffeine}mg',
                  color: const Color(0xFF92400E),
                  emoji: '☕',
                ),
                const SizedBox(width: 6),
                _MacroSummaryItem(
                  label: context.trPair('Porsi', 'Items'),
                  value: '${logs.length}x',
                  color: const Color(0xFF16A34A),
                  emoji: '🍱',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color activeColor;

  const _CalorieRingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 6;
    const stroke = 8.5;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter old) =>
      old.progress != progress ||
      old.activeColor != activeColor ||
      old.trackColor != trackColor;
}

class _MacroProgressBar extends StatelessWidget {
  final String label;
  final double grams;
  final double target;
  final Color color;
  final bool isDark;

  const _MacroProgressBar({
    required this.label,
    required this.grams,
    required this.target,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = target > 0 ? (grams / target).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white70 : const Color(0xFF334155),
                ),
              ),
            ),
            Text(
              '${grams.toStringAsFixed(0)}g',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3.5),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor:
                isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _MacroSummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final String emoji;
  const _MacroSummaryItem(
      {required this.label, required this.value, required this.color, required this.emoji});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.14 : 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 15)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white60 : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Inline Macro Badge ─────────────────────────────────────────────────────────
class _InlineMacro extends StatelessWidget {
  final String text;
  final Color color;
  const _InlineMacro(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

// ─── Food Log Card ───────────────────────────────────────────────────────────────
class _FoodLogCard extends StatelessWidget {
  final FoodLog log;
  final Color primaryColor;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback? onQuickRepeat;

  const _FoodLogCard({
    required this.log,
    required this.primaryColor,
    required this.onTap,
    required this.onDelete,
    this.onQuickRepeat,
  });

  ({String label, String emoji, Color color}) _mealMeta(
      BuildContext context, String mealType) {
    switch (mealType) {
      case 'sarapan':
        return (
          label: context.trPair('Sarapan', 'Breakfast'),
          emoji: '🌅',
          color: const Color(0xFFD97706),
        );
      case 'siang':
      case 'makan_siang':
        return (
          label: context.trPair('Siang', 'Lunch'),
          emoji: '☀️',
          color: const Color(0xFF059669),
        );
      case 'malam':
      case 'makan_malam':
        return (
          label: context.trPair('Malam', 'Dinner'),
          emoji: '🌙',
          color: const Color(0xFF4F46E5),
        );
      default:
        return (
          label: context.trPair('Camilan', 'Snack'),
          emoji: '🍪',
          color: const Color(0xFFEC4899),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasPhoto = log.photoPath != null && log.photoPath!.isNotEmpty;
    final meal = _mealMeta(context, log.mealType);

    return Dismissible(
      key: ValueKey('${log.foodName}_${log.time}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.delete_outline, color: Colors.redAccent),
            const SizedBox(height: 4),
            Text(context.trPair('Hapus', 'Delete'),
                style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: meal.color.withValues(alpha: isDark ? 0.25 : 0.16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  // Food Photo or Emoji dalam frame tint
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: hasPhoto
                          ? null
                          : LinearGradient(
                              colors: [
                                meal.color.withValues(alpha: 0.18),
                                primaryColor.withValues(alpha: 0.08),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: meal.color.withValues(alpha: 0.25),
                      ),
                    ),
                    child: hasPhoto
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Image.file(
                              File(log.photoPath!),
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Center(
                                child: Text(log.emoji, style: const TextStyle(fontSize: 26)),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(log.emoji, style: const TextStyle(fontSize: 26)),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                log.foodName,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (hasPhoto)
                              Icon(
                                Icons.photo_camera,
                                size: 14,
                                color: primaryColor.withValues(alpha: 0.55),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '⏰ ${log.time}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Theme.of(context).textTheme.bodySmall?.color,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: meal.color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${meal.emoji} ${meal.label}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: meal.color,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (log.protein > 0 || log.carbs > 0 || log.fat > 0) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 5,
                            runSpacing: 4,
                            children: [
                              if (log.protein > 0)
                                _InlineMacro('💪 ${log.protein.toStringAsFixed(0)}g', Colors.indigo),
                              if (log.carbs > 0)
                                _InlineMacro('🌾 ${log.carbs.toStringAsFixed(0)}g', Colors.orange),
                              if (log.fat > 0)
                                _InlineMacro('🫐 ${log.fat.toStringAsFixed(0)}g', Colors.pink),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${log.calories}',
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      Text(
                        context.trPair('kkal', 'kcal'),
                        style: TextStyle(
                          color: primaryColor.withValues(alpha: 0.72),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (onQuickRepeat != null) ...[
                        const SizedBox(height: 4),
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: onQuickRepeat,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '+1',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: primaryColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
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

// ─── Food Log Tab ──────────────────────────────────────────────────────────────
class _FoodLogTab extends StatelessWidget {
  const _FoodLogTab();

  String _currentMealType() {
    final h = DateTime.now().hour;
    if (h >= 4 && h < 10) return 'sarapan';
    if (h >= 10 && h < 15) return 'siang';
    if (h >= 17 && h < 22) return 'malam';
    return 'camilan';
  }

  void _quickLogPreset(
    BuildContext context, {
    required String name,
    required int calories,
    required String emoji,
    double protein = 0,
    double carbs = 0,
    double fat = 0,
    double sugar = 0,
    int caffeineMg = 0,
  }) {
    final ap = context.read<ActivityProvider>();
    final ok = ap.addFoodLog(
          name,
          calories,
          emoji: emoji,
          protein: protein,
          carbs: carbs,
          fat: fat,
          sugarGrams: sugar,
          caffeineMg: caffeineMg,
          serving: context.trPair('1 porsi cepat', '1 quick serving'),
          mealType: _currentMealType(),
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? const Color(0xFF10B981) : Colors.orange.shade800,
        content: Text(
          ok
              ? context.trPair(
                  '✅ $name (+$calories kkal) ditambahkan!',
                  '✅ $name (+$calories kcal) logged!',
                )
              : context.trPair(
                  '${ap.fastingInfo.nameId} aktif — catat saat berbuka/sahur.',
                  '${ap.fastingInfo.nameEn} active — log during iftar/suhoor.',
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ActivityProvider>();
    final logs = provider.foodLogs;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () => context.read<ActivityProvider>().refresh(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // ── Unified Header + Action Hero ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.trPair('🍽️ Log Makanan', '🍽️ Food Log'),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'Poppins',
                                color: Theme.of(context).textTheme.titleLarge?.color,
                              ),
                            ),
                            Text(
                              logs.isEmpty
                                  ? context.trPair(
                                      'Rakit piringmu atau scan 1 detik dengan AI',
                                      'Build your plate or scan in 1s with AI',
                                    )
                                  : context.trPair(
                                      '${logs.length} menu tercatat hari ini • Tetap konsisten!',
                                      '${logs.length} meal(s) logged today • Keep going!',
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white60 : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (provider.activeDietProgram != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF10B981)
                                .withValues(alpha: isDark ? 0.18 : 0.10),
                            primaryColor
                                .withValues(alpha: isDark ? 0.14 : 0.06),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF10B981).withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text('🥗', style: TextStyle(fontSize: 18)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.trPair(
                                    'Diet Aktif: ${provider.activeDietProgram} (${provider.calorieTarget} kkal)',
                                    'Active Diet: ${provider.activeDietProgram} (${provider.calorieTarget} kcal)',
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF065F46),
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  provider.cancelDietProgram();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      content: Text(context.trPair(
                                        'Program diet dibatalkan.',
                                        'Diet program cancelled.',
                                      )),
                                    ),
                                  );
                                },
                                style: TextButton.styleFrom(
                                  minimumSize: Size.zero,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  foregroundColor: Colors.redAccent,
                                ),
                                child: Text(
                                  context.trPair('Batal Diet', 'Cancel Diet'),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (provider.dietFoodRecommendation != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              '🍽️ ${context.trPair('Rekomendasi Makanan:', 'Food Tip:')} ${provider.dietFoodRecommendation}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.85)
                                    : const Color(0xFF1E293B),
                                height: 1.35,
                              ),
                            ),
                          ],
                          if (provider.dietActivityRecommendation != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              '🏃 ${context.trPair('Saran Aktivitas:', 'Activity Tip:')} ${provider.dietActivityRecommendation}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF334155),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  // Primary Gradient Visual Builder Card CTA
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () =>
                          Navigator.pushNamed(context, '/input-manual-makanan'),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                          boxShadow: AppColors.subtleShadow(context),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: const Center(
                                child: Text('🍽️', style: TextStyle(fontSize: 22)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.trPair(
                                      'Rakit Piring & Gelas Visual',
                                      'Visual Plate & Drink Log',
                                    ),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    context.trPair(
                                      'Makanan pokok, lauk-pauk, sayur, buah, minuman & jajanan',
                                      'Staple food, protein dishes, veggies, fruits, drinks & snacks',
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.88),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded,
                                color: Colors.white, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Symmetric Secondary Actions (Scan Kamera AI & Manual)
                  Row(
                    children: [
                      Expanded(
                        child: _FoodActionTile(
                          emoji: '📷',
                          title: context.trPair('Scan Kamera AI', 'AI Food Scan'),
                          accent: AppColors.primary,
                          isDark: isDark,
                          onTap: () => Navigator.pushNamed(context, '/food-scan'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _FoodActionTile(
                          emoji: '📝',
                          title: context.trPair('Manual', 'Manual'),
                          accent: const Color(0xFFEA580C),
                          isDark: isDark,
                          onTap: () =>
                              Navigator.pushNamed(context, '/input-manual-makanan'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Strip 1-Tap Catat Kilat agar tidak malas mengisi
                  Text(
                    context.trPair('⚡ Catat Kilat 1-Tap:', '⚡ Quick 1-Tap Log:'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _QuickFoodChip(
                          label: context.trPair('💧 +Air 250ml', '💧 +250ml Water'),
                          color: const Color(0xFF0284C7),
                          isDark: isDark,
                          onTap: () {
                            final added = context.read<ActivityProvider>().addWater();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: const Color(0xFF0284C7),
                                content: Text(
                                  added
                                      ? context.trPair(
                                          '💧 +1 gelas air minum dicatat!',
                                          '💧 +1 glass of water logged!',
                                        )
                                      : context.trPair(
                                          'Target air sudah penuh atau sedang berpuasa.',
                                          'Water target reached or fasting window active.',
                                        ),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 6),
                        _QuickFoodChip(
                          label: '🍳 Nasi + Telur (340)',
                          color: const Color(0xFFD97706),
                          isDark: isDark,
                          onTap: () => _quickLogPreset(
                            context,
                            name: 'Nasi Putih + Telur Dadar',
                            calories: 340,
                            emoji: '🍳',
                            protein: 12,
                            carbs: 48,
                            fat: 11,
                          ),
                        ),
                        const SizedBox(width: 6),
                        _QuickFoodChip(
                          label: '☕ Kopi Susu (140)',
                          color: const Color(0xFF92400E),
                          isDark: isDark,
                          onTap: () => _quickLogPreset(
                            context,
                            name: 'Es Kopi Susu Gula Aren',
                            calories: 140,
                            emoji: '☕',
                            protein: 2.5,
                            carbs: 20,
                            fat: 5,
                            sugar: 14,
                            caffeineMg: 85,
                          ),
                        ),
                        const SizedBox(width: 6),
                        _QuickFoodChip(
                          label: '🍗 Dada Ayam (195)',
                          color: const Color(0xFFEA580C),
                          isDark: isDark,
                          onTap: () => _quickLogPreset(
                            context,
                            name: 'Dada Ayam Panggang',
                            calories: 195,
                            emoji: '🍗',
                            protein: 32,
                            carbs: 0,
                            fat: 6.5,
                          ),
                        ),
                        const SizedBox(width: 6),
                        _QuickFoodChip(
                          label: '🍌 Pisang / Buah (95)',
                          color: const Color(0xFF059669),
                          isDark: isDark,
                          onTap: () => _quickLogPreset(
                            context,
                            name: 'Pisang Cavendish / Buah Segar',
                            calories: 95,
                            emoji: '🍌',
                            protein: 1.2,
                            carbs: 24,
                            fat: 0.3,
                            sugar: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Nutrition Summary ──
          SliverToBoxAdapter(
            child: _NutritionSummaryCard(logs: logs, primaryColor: primaryColor),
          ),

          // ── Empty State or List ──
          if (logs.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Text('🍽️', style: TextStyle(fontSize: 34)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.trPair('Belum ada log makanan hari ini',
                            'No food logs today yet'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.trPair(
                          'Mulai dengan merakit piring, memilih minuman, atau scan foto makanan.',
                          'Start by building your plate, picking a drink, or scanning your meal.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark ? Colors.white60 : const Color(0xFF64748B),
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () =>
                                Navigator.pushNamed(context, '/food-scan'),
                            icon: const Icon(Icons.camera_alt, size: 16),
                            label: Text(
                                context.trPair('Scan Makanan', 'Scan Food')),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.pushNamed(
                                context, '/input-manual-makanan'),
                            icon: const Icon(Icons.restaurant_menu, size: 16),
                            label: Text(context.trPair(
                                'Input Visual / Manual', 'Visual / Manual Log')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) {
                    final log = logs[i];
                    return _FoodLogCard(
                      log: log,
                      primaryColor: primaryColor,
                      onTap: () => _showFoodDetail(context, log),
                      onDelete: () => _confirmDeleteDialog(context, log),
                      onQuickRepeat: () => _quickLogPreset(
                        context,
                        name: log.foodName,
                        calories: log.calories,
                        emoji: log.emoji,
                        protein: log.protein,
                        carbs: log.carbs,
                        fat: log.fat,
                        sugar: log.sugarGrams,
                        caffeineMg: log.caffeineMg,
                      ),
                    );
                  },
                  childCount: logs.length,
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  void _confirmDeleteDialog(BuildContext context, FoodLog log) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(trPair('Hapus Log?', 'Delete Log?')),
        content: Text(trPair(
          'Hapus "${log.foodName}" (${log.calories} kkal) dari log hari ini?',
          'Remove "${log.foodName}" (${log.calories} kcal) from today\'s log?',
        )),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(trPair('Batal', 'Cancel'))),
          TextButton(
            onPressed: () {
              context.read<ActivityProvider>().removeFoodLog(log);
              Navigator.pop(ctx);
            },
            child: Text(trPair('Hapus', 'Delete'),
                style: const TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  void _showFoodDetail(BuildContext context, FoodLog log) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom +
                MediaQuery.of(context).padding.bottom,
          ),
          child: DraggableScrollableSheet(
            initialChildSize: 0.65,
            minChildSize: 0.4,
            maxChildSize: 0.9,
            expand: false,
            builder: (_, scrollController) {
              return ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(24),
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: theme.dividerColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: Text(
                      log.emoji,
                      style: const TextStyle(fontSize: 80),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      log.foodName,
                      style: const TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w800),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${log.calories} kcal',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    trPair('Informasi Nutrisi', 'Nutrition Information'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildMacroBox('${log.protein.toStringAsFixed(1)}g',
                          'Protein', Colors.indigo),
                      const SizedBox(width: 8),
                      _buildMacroBox('${log.carbs.toStringAsFixed(1)}g',
                          trPair('Karbo', 'Carbs'), Colors.orange),
                      const SizedBox(width: 8),
                      _buildMacroBox('${log.fat.toStringAsFixed(1)}g',
                          trPair('Lemak', 'Fat'), Colors.pink),
                      const SizedBox(width: 8),
                      _buildMacroBox('${log.fiber.toStringAsFixed(1)}g',
                          trPair('Serat', 'Fiber'), Colors.teal),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE0F2FE)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lightbulb_outline_rounded, size: 24, color: isDark ? Colors.lightBlueAccent : Colors.blue[800]),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                trPair('Detail & Waktu Konsumsi',
                                    'Details & Meal Time'),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: isDark
                                      ? Colors.lightBlueAccent
                                      : Colors.blue[800],
                                ),
                              ),
                              const SizedBox(height: 12),
                              _buildDetailTextRow(context,
                                  trPair('Waktu', 'Time'), log.time),
                              _buildDetailTextRow(context,
                                  trPair('Gula', 'Sugar'), '${log.sugarGrams}g'),
                              _buildDetailTextRow(
                                  context,
                                  trPair('Kafein', 'Caffeine'),
                                  '${log.caffeineMg}mg'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildMacroBox(String value, String label, MaterialColor color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color[700],
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color[800],
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailTextRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  color: theme.textTheme.bodyMedium?.color
                      ?.withValues(alpha: 0.8))),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87)),
        ],
      ),
    );
  }
}

class _FoodActionTile extends StatelessWidget {
  final String emoji;
  final String title;
  final Color accent;
  final bool isDark;
  final VoidCallback onTap;

  const _FoodActionTile({
    required this.emoji,
    required this.title,
    required this.accent,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: 0.28)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : accent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickFoodChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool isDark;
  final VoidCallback onTap;

  const _QuickFoodChip({
    required this.label,
    required this.color,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.18 : 0.10),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
