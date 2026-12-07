import '../l10n/app_l10n.dart';

class StepIntensityPreset {
  final String id;
  final String label;
  final double met;
  final int stepsPerMinute;
  final String description;
  final String citation;

  const StepIntensityPreset({
    required this.id,
    required this.label,
    required this.met,
    required this.stepsPerMinute,
    this.description = '',
    this.citation = '',
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StepIntensityPreset && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// Komprehensif: rumus MET untuk estimasi kalori dari aktivitas fisik.
///
/// RUMUS:
///   kkal = MET × Berat (kg) × Durasi (jam)
///
/// MET (Metabolic Equivalent of Task) adalah unit yang menggambarkan
/// intensitas relatif aktivitas fisik. Nilai MET 1.0 = duduk diam.
///
/// Kutipan:
/// - WHO Physical Activity Guidelines, 2020
/// - Ainsworth BE et al., Compendium of Physical Activities, 2011
/// - Kemenkes RI, Pedoman Aktivitas Fisik Indonesia, 2020
class StepCalorieEstimator {
  static String get metFormula => trPair(
        'kkal = MET × Berat(kg) × Waktu(jam)',
        'kcal = MET × Weight(kg) × Time(hours)',
      );

  static String get metExplanation => trPair(
        'MET (Metabolic Equivalent of Task) adalah rasio laju metabolisme '
            'saat beraktivitas dibanding istirahat. Contoh: MET 3.8 artinya '
            'tubuh membakar 3.8× lebih banyak energi daripada saat diam. '
            'Rumus ini divalidasi oleh WHO untuk estimasi pengeluaran energi '
            'aktivitas fisik pada populasi umum.',
        'MET (Metabolic Equivalent of Task) is the ratio of your working metabolic rate '
            'to your resting metabolic rate. For example, MET 3.8 means '
            'your body burns 3.8× more energy than while sitting still. '
            'This formula is validated by WHO for estimating physical activity energy expenditure '
            'in the general population.',
      );

  static List<String> get formulaCitations => [
        'WHO Physical Activity Guidelines, 2020',
        'Ainsworth et al., Compendium of PA, 2011',
        trPair(
          'Kemenkes RI, Pedoman AktFisik, 2020',
          'Indonesian MoH, Physical Activity Guidelines, 2020',
        ),
      ];

  static List<StepIntensityPreset> get presets => <StepIntensityPreset>[
        StepIntensityPreset(
          id: 'walk_easy',
          label: trPair('Jalan santai', 'Light walk'),
          met: 2.8,
          stepsPerMinute: 90,
          description: trPair(
            'Berjalan pelan ~3–4 km/jam, tanpa beban berat. '
                'Cocok untuk pemula, lansia, atau pemulihan pasca olahraga.',
            'Slow walk ~3–4 km/h without heavy load. '
                'Ideal for beginners, seniors, or post-workout recovery.',
          ),
          citation: 'MET 2.8 – Ainsworth et al., 2011',
        ),
        StepIntensityPreset(
          id: 'walk_brisk',
          label: trPair('Jalan cepat', 'Brisk walk'),
          met: 3.8,
          stepsPerMinute: 110,
          description: trPair(
            'Berjalan cepat ~5–6 km/jam, terasa agak ngos-ngosan. '
                'WHO merekomendasikan minimal 150 mnt/minggu jenis ini untuk '
                'kesehatan kardiovaskular.',
            'Brisk walk ~5–6 km/h, slightly out of breath. '
                'WHO recommends at least 150 min/week of this intensity for '
                'cardiovascular health.',
          ),
          citation: 'MET 3.8 – Ainsworth et al., 2011 | WHO PA Guidelines, 2020',
        ),
        StepIntensityPreset(
          id: 'run_light',
          label: trPair('Lari ringan', 'Light jog'),
          met: 7.0,
          stepsPerMinute: 160,
          description: trPair(
            'Lari ringan ~8 km/jam. Aktivitas aerobik intensitas '
                'tinggi yang sangat efektif membakar kalori & meningkatkan '
                'kapasitas jantung-paru.',
            'Light jog ~8 km/h. Vigorous aerobic activity '
                'that effectively burns calories & improves '
                'cardiorespiratory fitness.',
          ),
          citation: 'MET 7.0 – Ainsworth et al., 2011',
        ),
      ];

  /// Approximation using MET:
  /// kcal = MET * weightKg * hours
  static int estimateStepsForCalories({
    required int caloriesKcal,
    required double weightKg,
    required StepIntensityPreset preset,
  }) {
    if (caloriesKcal <= 0 || weightKg <= 0) return 0;
    final steps =
        caloriesKcal * 60.0 * preset.stepsPerMinute / (preset.met * weightKg);
    return steps.round().clamp(0, 200000);
  }

  static int estimateCaloriesForSteps({
    required int steps,
    required double weightKg,
    required StepIntensityPreset preset,
  }) {
    if (steps <= 0 || weightKg <= 0) return 0;
    final hours = steps / (preset.stepsPerMinute * 60.0);
    final kcal = preset.met * weightKg * hours;
    return kcal.round().clamp(0, 20000);
  }

  /// Estimasi menit yang dibutuhkan untuk membakar [caloriesKcal] kkal
  static int estimateMinutesForCalories({
    required int caloriesKcal,
    required double weightKg,
    required StepIntensityPreset preset,
  }) {
    if (caloriesKcal <= 0 || weightKg <= 0) return 0;
    final hours = caloriesKcal / (preset.met * weightKg);
    return (hours * 60).round().clamp(0, 9999);
  }
}
