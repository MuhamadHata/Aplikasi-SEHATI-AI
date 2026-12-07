// ============================================================
// LAYAR ANALISIS GAIT — Gait Quality Index Dashboard
// ============================================================
// Menampilkan analisis kualitas langkah kaki secara real-time
// berbasis GQI (4 dimensi) + Cadence Coach.
//
// Referensi Ilmiah:
//  • Del Din et al. (2022). JMIR mHealth — Smartphone Gait Analysis
//  • Tudor-Locke et al. (2011). Int. J. Behav. Nutr. — Cadence & Intensity
//  • Frontiers Aging Neuroscience (2023) — Gait sebagai Biomarker Penuaan
//  • WHO PA Guidelines (2020) — 150+ min/week moderate intensity
// ============================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../../inti/tema/design_tokens.dart';
import 'dart:math' as math;
import '../inti/ml/gait_quality_index.dart';
import '../inti/ml/filter_sinyal.dart';
import '../inti/tema/ikon_mapper.dart';
import '../penyedia/penyedia_aktivitas.dart';
import '../komponen/kutipan_sumber.dart';
import '../widget/nubi_mascot.dart';
import 'layar_referensi.dart';

class GaitAnalysisScreen extends StatefulWidget {
  const GaitAnalysisScreen({super.key});

  @override
  State<GaitAnalysisScreen> createState() => _GaitAnalysisScreenState();
}

class _GaitAnalysisScreenState extends State<GaitAnalysisScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  GaitQualityResult _result = GaitQualityResult.empty;
  CadenceCoach? _coach;
  bool _isSimulating = false;
  bool _isLiveSensorActive = false;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  final GaitQualityAnalyzer _liveAnalyzer = GaitQualityAnalyzer();
  final ButterworthLowPassFilter _lowPass =
      ButterworthLowPassFilter(sampleRateHz: 50.0, cutoffHz: 4.5);
  final FeatureExtractor _extractor = const FeatureExtractor(sampleRateHz: 50.0);
  final List<double> _magWindow = [];
  DateTime _lastWindowEval = DateTime.fromMillisecondsSinceEpoch(0);
  double _prevFilteredMag = 9.8;
  bool _wasRising = false;
  DateTime? _lastPeakTime;

  // Riwayat GQI untuk mini chart (last 10)
  final List<double> _gqiHistory = [];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => _initCoach());
  }

  void _initCoach() {
    final ap = context.read<ActivityProvider>();
    _coach = CadenceCoach(
      ageYears: ap.age,
      bmi: ap.bmi,
      fitnessLevel: _mapFitnessLevel(ap.workoutLevel),
    );
  }

  String _mapFitnessLevel(String? level) {
    if (level == null) return 'menengah';
    if (level.toLowerCase().contains('pemula') ||
        level.toLowerCase().contains('beginner')) {
      return 'pemula';
    }
    if (level.toLowerCase().contains('lanjut') ||
        level.toLowerCase().contains('advanced')) {
      return 'lanjut';
    }
    return 'menengah';
  }

  void _toggleLiveSensor() {
    if (_isLiveSensorActive) {
      _stopLiveSensor();
    } else {
      _startLiveSensor();
    }
  }

  void _startLiveSensor() {
    if (_isLiveSensorActive) return;
    _liveAnalyzer.reset();
    _lowPass.reset();
    _magWindow.clear();
    _lastPeakTime = null;
    _wasRising = false;
    _prevFilteredMag = 9.8;

    try {
      _accelSub = accelerometerEventStream(
        samplingPeriod: const Duration(milliseconds: 20),
      ).listen(
        (event) {
          final mag = math.sqrt(
              event.x * event.x + event.y * event.y + event.z * event.z);
          final filtered = _lowPass.process(mag);
          _magWindow.add(filtered);
          if (_magWindow.length > 100) {
            _magWindow.removeAt(0);
          }

          // Deteksi puncak langkah (step peak detection)
          final now = DateTime.now();
          DateTime? detectedStepTime;
          final isRising = filtered > _prevFilteredMag;
          if (_wasRising && !isRising && _prevFilteredMag > 10.6) {
            if (_lastPeakTime == null ||
                now.difference(_lastPeakTime!).inMilliseconds >= 300) {
              _lastPeakTime = now;
              detectedStepTime = now;
            }
          }
          _wasRising = isRising;
          _prevFilteredMag = filtered;

          // Evaluasi GQI setiap ~700ms begitu window cukup (>= 50 sample / ~1 detik)
          if (_magWindow.length >= 50 &&
              (detectedStepTime != null ||
                  now.difference(_lastWindowEval).inMilliseconds >= 700)) {
            _lastWindowEval = now;
            final features = _extractor.extract(List<double>.from(_magWindow));
            if (features != null && mounted) {
              final analyzed = _liveAnalyzer.analyze(
                features: features,
                stepTimestamp: detectedStepTime,
              );
              setState(() {
                _result = analyzed;
                if (analyzed.overall > 0) {
                  _gqiHistory.add(analyzed.overall);
                  if (_gqiHistory.length > 10) _gqiHistory.removeAt(0);
                }
              });
            }
          }
        },
        onError: (e) {
          _stopLiveSensor();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.trPair(
                  'Sensor accelerometer tidak tersedia pada perangkat ini.',
                  'Accelerometer sensor is not available on this device.',
                )),
              ),
            );
          }
        },
      );

      setState(() => _isLiveSensorActive = true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trPair(
              'Gagal mengakses sensor accelerometer.',
              'Failed to access accelerometer sensor.',
            )),
          ),
        );
      }
    }
  }

  void _stopLiveSensor() {
    _accelSub?.cancel();
    _accelSub = null;
    if (mounted) {
      setState(() => _isLiveSensorActive = false);
    }
  }

  void _simulateGait() async {
    if (_isSimulating) return;
    if (_isLiveSensorActive) _stopLiveSensor();
    setState(() => _isSimulating = true);

    final analyzer = GaitQualityAnalyzer();

    // Simulasi 5 window analisis (menggunakan fitur dummy untuk demo)
    for (int i = 0; i < 5; i++) {
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;

      // Simulasi fitur sinyal berjalan normal 100 spm
      final fakeFeatures = SignalFeatures(
        mean: 9.8,
        stdDev: 1.2 + (i * 0.1),
        rms: 10.2,
        variance: 1.44,
        zcr: 40.0 + (i * 2),
        peakToPeak: 4.8,
        dominantFreqHz: 1.7, // ~100 spm = 1.67 Hz
        stepBandEnergy: 0.65,
        shakeBandEnergy: 0.08,
        kurtosis: 3.2,
        skewness: 0.1,
        spectralEntropy: 0.35,
      );

      final now = DateTime.now();
      final result = analyzer.analyze(
        features: fakeFeatures,
        stepTimestamp: now,
      );

      setState(() {
        _result = result;
        _gqiHistory.add(result.overall);
        if (_gqiHistory.length > 10) _gqiHistory.removeAt(0);
      });
    }

    setState(() => _isSimulating = false);
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  String _localizedHealthLabel(BuildContext context, GaitQualityResult result) {
    if (!context.isEn) return result.healthLabel;
    if (result.overall <= 0 && result.actualCadenceSpm <= 0) {
      return 'No Data Yet';
    }
    if (result.overall >= 85) return 'Excellent 🌟';
    if (result.overall >= 70) return 'Good 👍';
    if (result.overall >= 55) return 'Fair ✅';
    if (result.overall >= 40) return 'Needs Practice ⚠️';
    return 'Start Moving 🚶';
  }

  String _localizedFeedbackMessage(
      BuildContext context, GaitQualityResult result) {
    if (!context.isEn) return result.feedbackMessage;
    if (result.actualCadenceSpm <= 0) {
      return result.feedbackMessage.contains('real-time')
          ? 'Start walking to see real-time gait quality analysis.'
          : 'Start walking to see gait quality analysis.';
    }
    if (result.overall >= 85) {
      return '🌟 Outstanding gait quality! Your step rhythm is very consistent and efficient. Keep it up!';
    }
    if (result.overall >= 70) {
      final zoneLabel =
          _localizedIntensityLabel(context, result.intensityCategory);
      return '👍 Your gait is good. Cadence ${result.actualCadenceSpm.toStringAsFixed(0)} spm is in the $zoneLabel zone.';
    }
    if (result.overall >= 55) {
      if (result.actualCadenceSpm < 100) {
        return '💡 Try speeding up your steps. Target ≥100 spm to reach moderate aerobic intensity (WHO/Tudor-Locke).';
      }
      if (result.feedbackMessage.contains('kurang konsisten')) {
        return '💡 Step rhythm is less consistent. Try walking with a more regular and steady pace.';
      }
      return '💡 Fairly good gait. Focus on a more regular rhythm to improve your score.';
    }
    if (result.actualCadenceSpm < 40) {
      return '⚠️ Very low movement detected. Walk more actively to get an accurate analysis.';
    }
    return '⚠️ Gait quality needs improvement. Walk with a more rhythmic and consistent stride.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<AppThemeExtension>();
    final ap = context.watch<ActivityProvider>();
    final result = _result;
    final coach = _coach ?? CadenceCoach(ageYears: ap.age, bmi: ap.bmi);
    final cadenceSpm = result.actualCadenceSpm;
    final coachStatus = coach.evaluate(cadenceSpm);
    final statusColorValue =
        CadenceCoach.statusColor[coachStatus] ?? 0xFF94A3B8;
    final statusColor = Color(statusColorValue);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        title: const Text(
          'Gait Quality Index',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: context.trPair('Sumber Ilmiah', 'Scientific Sources'),
            icon: const Icon(Icons.menu_book_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ReferencesScreen(
                  title: trPair(
                      'Referensi: Analisis Gait', 'References: Gait Analysis'),
                  tags: const ['gait', 'steps', 'cadence', 'aging'],
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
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
          // ── Intro ──────────────────────────────────────────────────────────
          _InfoCard(theme: theme),
          const SizedBox(height: 16),

          // ── GQI Meter (Circular) ───────────────────────────────────────────
          _GqiCircularMeter(
            score: result.overall,
            label: _localizedHealthLabel(context, result),
            pulseAnimation: _pulseAnimation,
            ext: ext,
          ),
          const SizedBox(height: 16),

          // ── Nubi Reaction Bubble ──────────────────────────────────────────
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 70,
                  height: 70,
                  child: NubiMascot(
                    pose: result.overall >= 75
                        ? NubiPose.success
                        : result.overall >= 55
                            ? NubiPose.wave
                            : result.overall > 0
                                ? NubiPose.doctor
                                : NubiPose.meditate,
                    size: 55,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  constraints: const BoxConstraints(maxWidth: 220),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: theme.dividerColor.withValues(alpha: 0.12)),
                  ),
                  child: Text(
                    result.overall >= 85
                        ? context.trPair(
                            'Wah, kualitas berjalanmu luar biasa! Ritme dan langkahmu sangat mantap. Nubi bangga! 🌟',
                            'Wow, your walking quality is awesome! Your rhythm and stride are super steady. Nubi is proud! 🌟')
                        : result.overall >= 70
                            ? context.trPair(
                                'Langkahmu sudah baik dan stabil! Pertahankan ritme berjalan sehat ini ya! 👍',
                                'Your stride is good and steady! Keep up this healthy walking rhythm! 👍')
                            : result.overall >= 55
                                ? context.trPair(
                                    'Ayo percepat sedikit langkahmu! Kejar target cadence spm optimalmu bersama Nubi! ↗️',
                                    'Speed up your steps a little! Chase your optimal spm cadence target with Nubi! ↗️')
                                : result.overall > 0
                                    ? context.trPair(
                                        'Aktivitas terdeteksi, tapi ritme langkahmu kurang teratur. Yuk ikuti panduan coach! ⚠️',
                                        'Activity detected, but your step rhythm is irregular. Follow the coach guide! ⚠️')
                                    : context.trPair(
                                        'Halo! Nubi siap menemanimu berjalan sehat hari ini. Yuk mulai bergerak! 🚶‍♂️',
                                        'Hi! Nubi is ready to accompany your healthy walk today. Let\'s get moving! 🚶‍♂️'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── 4 Dimensi GQI ─────────────────────────────────────────────────
          Text(
            context.trPair(
                '📐 4 Dimensi Kualitas Gait', '📐 4 Dimensions of Gait Quality'),
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          _DimensionGrid(result: result, theme: theme),
          const SizedBox(height: 16),

          // ── Cadence Coach ──────────────────────────────────────────────────
          _CadenceCoachCard(
            result: result,
            coach: coach,
            coachStatus: coachStatus,
            statusColor: statusColor,
            theme: theme,
          ),
          const SizedBox(height: 16),

          // ── Feedback Message ───────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(8),
              border:
                  Border.all(color: theme.dividerColor.withValues(alpha: 0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.trPair('💬 Umpan Balik', '💬 Feedback'),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _localizedFeedbackMessage(context, result),
                  style: TextStyle(
                    height: 1.5,
                    fontSize: 13,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.80),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Mini History Chart ─────────────────────────────────────────────
          if (_gqiHistory.length >= 2) ...[
            _MiniLineChart(values: _gqiHistory, theme: theme),
            const SizedBox(height: 16),
          ],

          // ── Live Sensor Button (Real Accelerometer) ────────────────────────
          FilledButton.icon(
            onPressed: _isSimulating ? null : _toggleLiveSensor,
            icon: Icon(
              _isLiveSensorActive
                  ? Icons.stop_circle_rounded
                  : Icons.sensors_rounded,
            ),
            label: Text(_isLiveSensorActive
                ? context.trPair(
                    'Hentikan Sensor Real-Time', 'Stop Real-Time Sensor')
                : context.trPair(
                    'Mulai Analisis Gait Real-Time (Sensor HP)',
                    'Start Real-Time Gait Analysis (Sensor)')),
            style: FilledButton.styleFrom(
              backgroundColor: _isLiveSensorActive
                  ? AppColors.error
                  : theme.colorScheme.primary,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 10),
          // ── Demo / Preview Button ──────────────────────────────────────────
          OutlinedButton.icon(
            onPressed: (_isSimulating || _isLiveSensorActive)
                ? null
                : _simulateGait,
            icon: _isSimulating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.play_circle_outline_rounded),
            label: Text(_isSimulating
                ? context.trPair('Menjalankan Demo...', 'Running Demo...')
                : context.trPair(
                    'Pratinjau Mode Simulasi (Demo)',
                    'Preview Simulation Mode (Demo)')),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 46),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          const CitationWidget(
            sources: [
              'Del Din S et al., JMIR mHealth, 2022',
              'Tudor-Locke C et al., Int. J. Behav. Nutr., 2011',
              'Frontiers Aging Neuroscience, 2023',
              'WHO PA Guidelines, 2020',
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

String _localizedIntensityLabel(
    BuildContext context, CadenceIntensity intensity) {
  switch (intensity) {
    case CadenceIntensity.sedentary:
      return 'Sedentary';
    case CadenceIntensity.light:
      return context.trPair('Ringan', 'Light');
    case CadenceIntensity.moderate:
      return context.trPair('Sedang ✅', 'Moderate ✅');
    case CadenceIntensity.vigorous:
      return context.trPair('Intensif 🔥', 'Vigorous 🔥');
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widget: Info Card
// ─────────────────────────────────────────────────────────────────────────────
class _InfoCard extends StatelessWidget {
  final ThemeData theme;
  const _InfoCard({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.directions_walk_rounded, size: 24, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gait Quality Index (GQI)',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.onSurface,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.trPair(
                    'Analisis kualitas berjalan real-time dari sensor accelerometer. '
                        'Gait yang teratur adalah biomarker kesehatan dan risiko penuaan. '
                        '(Del Din et al., JMIR 2022)',
                    'Real-time walking quality analysis from the accelerometer sensor. '
                        'Regular gait is a biomarker of health and aging risk. '
                        '(Del Din et al., JMIR 2022)',
                  ),
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.70),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widget: GQI Circular Meter
// ─────────────────────────────────────────────────────────────────────────────
class _GqiCircularMeter extends StatelessWidget {
  final double score;
  final String label;
  final Animation<double> pulseAnimation;
  final AppThemeExtension? ext;

  const _GqiCircularMeter({
    required this.score,
    required this.label,
    required this.pulseAnimation,
    this.ext,
  });

  Color _scoreColor(double s) {
    if (s >= 75) return AppColors.success;
    if (s >= 55) return AppColors.warning;
    return AppColors.error;
  }

  @override
  Widget build(BuildContext context) {
    final color = _scoreColor(score);

    return Center(
      child: AnimatedBuilder(
        animation: pulseAnimation,
        builder: (_, child) => Transform.scale(
          scale: score > 0 ? pulseAnimation.value : 1.0,
          child: child,
        ),
        child: Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: 0.12),
                color.withValues(alpha: 0.04),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.25),
                blurRadius: 24,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 180,
                height: 180,
                child: CircularProgressIndicator(
                  value: score / 100,
                  strokeWidth: 12,
                  backgroundColor: color.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation(color),
                  strokeCap: StrokeCap.round,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    score.toStringAsFixed(0),
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w900,
                      color: color,
                      height: 1,
                    ),
                  ),
                  Text(
                    '/100',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: color.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widget: 4 Dimension Grid
// ─────────────────────────────────────────────────────────────────────────────
class _DimensionGrid extends StatelessWidget {
  final GaitQualityResult result;
  final ThemeData theme;

  const _DimensionGrid({required this.result, required this.theme});

  @override
  Widget build(BuildContext context) {
    final dims = [
      _DimData(
        label: 'Stride Regularity',
        value: result.strideRegularity,
        icon: Icons.health_and_safety_rounded,
        hint: context.trPair(
          'CV interval langkah\n(Del Din 2022)',
          'Step interval CV\n(Del Din 2022)',
        ),
        color: const Color(0xFF0D9488),
      ),
      _DimData(
        label: 'Step Efficiency',
        value: result.stepEfficiency,
        icon: Icons.bolt_rounded,
        hint: context.trPair(
          'Energi band langkah\n(Ainsworth 2011)',
          'Step band energy\n(Ainsworth 2011)',
        ),
        color: const Color(0xFFF59E0B),
      ),
      _DimData(
        label: 'Gait Stability',
        value: result.gaitStability,
        icon: Icons.bar_chart_rounded,
        hint: context.trPair(
          'Inv. Spectral Entropy\n(MDPI Sensors 2021)',
          'Inv. Spectral Entropy\n(MDPI Sensors 2021)',
        ),
        color: const Color(0xFF06B6D4),
      ),
      _DimData(
        label: 'Cadence Quality',
        value: result.cadenceQuality,
        icon: Icons.health_and_safety_rounded,
        hint: context.trPair(
          'vs target ≥100 spm\n(Tudor-Locke 2011)',
          'vs target ≥100 spm\n(Tudor-Locke 2011)',
        ),
        color: AppColors.primary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final aspectRatio = constraints.maxWidth < 350 ? 1.05 : 1.24;
        return GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: aspectRatio,
          children: dims.map((d) => _DimCard(data: d, theme: theme)).toList(),
        );
      },
    );
  }
}

class _DimData {
  final String label, hint;
  final IconData icon;
  final double value;
  final Color color;

  const _DimData({
    required this.label,
    required this.value,
    required this.icon,
    required this.hint,
    required this.color,
  });
}

class _DimCard extends StatelessWidget {
  final _DimData data;
  final ThemeData theme;

  const _DimCard({required this.data, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: data.color.withValues(alpha: 0.20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(data.icon, size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  data.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  data.value.toStringAsFixed(0),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: data.color,
                    height: 1,
                  ),
                ),
              ),
              Text(
                '/100',
                style: TextStyle(
                  fontSize: 11,
                  color: data.color.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: data.value / 100,
              minHeight: 5,
              backgroundColor: data.color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(data.color),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.hint,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.50),
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widget: Cadence Coach Card
// ─────────────────────────────────────────────────────────────────────────────
class _CadenceCoachCard extends StatelessWidget {
  final GaitQualityResult result;
  final CadenceCoach coach;
  final CadenceStatus coachStatus;
  final Color statusColor;
  final ThemeData theme;

  const _CadenceCoachCard({
    required this.result,
    required this.coach,
    required this.coachStatus,
    required this.statusColor,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final actualSpm = result.actualCadenceSpm;
    final targetSpm = coach.targetCadenceSpm;
    final progress =
        actualSpm > 0 ? (actualSpm / targetSpm).clamp(0.0, 1.2) : 0.0;
    final intensity = result.intensityCategory;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: statusColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child:
                    Icon(IkonMapper.dariEmoji(intensity.emoji), size: 20, color: Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cadence Coach',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      _localizedIntensityLabel(context, intensity),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              // Actual cadence badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${actualSpm.toStringAsFixed(0)} spm',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Progress bar: actual vs target
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.trPair('Cadence Anda', 'Your Cadence'),
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                        Text(
                          'Target: ${targetSpm.toStringAsFixed(0)} spm',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        minHeight: 10,
                        backgroundColor: statusColor.withValues(alpha: 0.12),
                        valueColor: AlwaysStoppedAnimation(statusColor),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Coach message
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _localizedCoachMessage(context, coach, actualSpm),
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.trPair(
              '📖 Tudor-Locke et al., 2011: cadence ≥100 spm = intensitas sedang (WHO moderate intensity)',
              '📖 Tudor-Locke et al., 2011: cadence ≥100 spm = moderate intensity (WHO moderate intensity)',
            ),
            style: TextStyle(
              fontSize: 9,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  String _localizedCoachMessage(
      BuildContext context, CadenceCoach coach, double actualSpm) {
    if (!context.isEn) return coach.coachMessage(actualSpm);
    final status = coach.evaluate(actualSpm);
    final targetStr = coach.targetCadenceSpm.toStringAsFixed(0);
    final actualStr = actualSpm.toStringAsFixed(0);
    switch (status) {
      case CadenceStatus.idle:
        return '🚶 Start walking — your target cadence: $targetStr spm';
      case CadenceStatus.tooSlow:
        return '⬆️ Speed up your steps! ($actualStr spm → target $targetStr spm)';
      case CadenceStatus.slightlyLow:
        return '↗️ Slightly faster to reach the optimal intensity zone ($targetStr spm)';
      case CadenceStatus.optimal:
        return '✅ Optimal cadence! Maintain this rhythm ($actualStr spm)';
      case CadenceStatus.tooFast:
        return '⬇️ Slow down slightly to keep it sustainable ($actualStr spm)';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widget: Mini Line Chart (GQI History)
// ─────────────────────────────────────────────────────────────────────────────
class _MiniLineChart extends StatelessWidget {
  final List<double> values;
  final ThemeData theme;

  const _MiniLineChart({required this.values, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.trPair('📈 Tren GQI Session Ini', '📈 GQI Trend This Session'),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: CustomPaint(
              painter: _LineChartPainter(
                values: values,
                color: AppColors.primary,
              ),
              size: const Size(double.infinity, 80),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(context.trPair('Awal', 'Start'),
                  style: TextStyle(
                      fontSize: 9,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.4))),
              Text(context.trPair('Sekarang', 'Now'),
                  style: TextStyle(
                      fontSize: 9,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.4))),
            ],
          ),
        ],
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> values;
  final Color color;

  const _LineChartPainter({required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    const double leftPad = 30;
    const double rightPad = 10;
    const double topPad = 10;
    const double bottomPad = 10;
    final chartW = (size.width - leftPad - rightPad).clamp(20.0, size.width);
    final chartH = (size.height - topPad - bottomPad).clamp(20.0, size.height);

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0.0)],
      ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH))
      ..style = PaintingStyle.fill;

    final maxVal = values.reduce(math.max).clamp(1.0, 100.0);
    final minVal = values.reduce(math.min).clamp(0.0, 99.0);
    final range = (maxVal - minVal).clamp(5.0, 100.0);

    // Label Y min & max di gutter kiri agar tidak tumpang tindih dengan kurva
    final labelStyle = TextStyle(
      color: color.withValues(alpha: 0.65),
      fontSize: 9.5,
      fontWeight: FontWeight.w700,
    );
    for (final entry in [(maxVal, topPad), (minVal, topPad + chartH)]) {
      final tp = TextPainter(
        text: TextSpan(text: '${entry.$1.round()}', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(math.max(0, leftPad - tp.width - 5), entry.$2 - tp.height / 2),
      );
    }

    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < values.length; i++) {
      final x = leftPad + chartW * i / (values.length - 1);
      final y = topPad + chartH - (chartH * (values[i] - minVal) / range);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, topPad + chartH);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(leftPad + chartW, topPad + chartH);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);

    // Dot di ujung terakhir dalam margin aman
    if (values.isNotEmpty) {
      final lastX = leftPad + chartW;
      final lastY =
          topPad + chartH - (chartH * (values.last - minVal) / range);
      canvas.drawCircle(
        Offset(lastX, lastY),
        4.5,
        Paint()..color = color,
      );
      canvas.drawCircle(
        Offset(lastX, lastY),
        2.0,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(_LineChartPainter old) =>
      old.values != values || old.color != color;
}

// Import untuk SignalFeatures — tersedia dari filter_sinyal.dart via gait_quality_index.dart
