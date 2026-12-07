import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../inti/model/estimasi_langkah.dart';
import '../inti/tema/design_tokens.dart';
import '../penyedia/penyedia_aktivitas.dart';
import '../komponen/kutipan_sumber.dart';
import 'layar_referensi.dart';

class StepCalorieCalculatorScreen extends StatefulWidget {
  const StepCalorieCalculatorScreen({super.key});

  @override
  State<StepCalorieCalculatorScreen> createState() =>
      _StepCalorieCalculatorScreenState();
}

class _StepCalorieCalculatorScreenState
    extends State<StepCalorieCalculatorScreen> {
  final _calCtrl = TextEditingController(text: '200');
  final _stepsCtrl = TextEditingController(text: '3000');
  final _weightCtrl = TextEditingController();

  bool _modeCaloriesToSteps = true;
  StepIntensityPreset _preset = StepCalorieEstimator.presets[1];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final w = context.read<ActivityProvider>().weight;
      _weightCtrl.text = w.toStringAsFixed(1);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _calCtrl.dispose();
    _stepsCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  double _weightKg() => double.tryParse(_weightCtrl.text.trim()) ?? 0.0;

  int _calc() {
    final w = _weightKg();
    if (_modeCaloriesToSteps) {
      final cal = int.tryParse(_calCtrl.text.trim()) ?? 0;
      return StepCalorieEstimator.estimateStepsForCalories(
        caloriesKcal: cal,
        weightKg: w,
        preset: _preset,
      );
    }
    final steps = int.tryParse(_stepsCtrl.text.trim()) ?? 0;
    return StepCalorieEstimator.estimateCaloriesForSteps(
      steps: steps,
      weightKg: w,
      preset: _preset,
    );
  }

  int _calcMinutes() {
    final w = _weightKg();
    if (_modeCaloriesToSteps) {
      final cal = int.tryParse(_calCtrl.text.trim()) ?? 0;
      return StepCalorieEstimator.estimateMinutesForCalories(
        caloriesKcal: cal,
        weightKg: w,
        preset: _preset,
      );
    }
    return 0;
  }

  String _presetLabel(StepIntensityPreset p, bool isEn) {
    if (!isEn) return p.label;
    switch (p.id) {
      case 'walk_easy':
        return 'Easy walk';
      case 'walk_brisk':
        return 'Brisk walk';
      case 'run_light':
        return 'Light jog';
      default:
        return p.label;
    }
  }

  String _presetDescription(StepIntensityPreset p, bool isEn) {
    if (!isEn) return p.description;
    switch (p.id) {
      case 'walk_easy':
        return 'Slow walking ~3–4 km/h without heavy load. '
            'Suitable for beginners, seniors, or post-workout recovery.';
      case 'walk_brisk':
        return 'Brisk walking ~5–6 km/h, slightly out of breath. '
            'WHO recommends at least 150 min/week of this intensity for '
            'cardiovascular health.';
      case 'run_light':
        return 'Light jogging ~8 km/h. High-intensity aerobic activity '
            'very effective for burning calories & boosting heart-lung capacity.';
      default:
        return p.description;
    }
  }

  void _showFormulaInfo(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final isEn = sheetCtx.isEn;
        return SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 4,
            bottom: MediaQuery.of(context).viewInsets.bottom +
                MediaQuery.of(context).padding.bottom +
                24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEn
                    ? 'How It\'s Calculated: MET Formula'
                    : 'Cara Hitung: Rumus MET',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text(
                      isEn
                          ? 'kcal = MET × Weight(kg) × Time(hr)'
                          : StepCalorieEstimator.metFormula,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isEn
                    ? 'MET (Metabolic Equivalent of Task) is the ratio of metabolic rate '
                        'during activity compared to rest. Example: MET 3.8 means '
                        'your body burns 3.8× more energy than at rest. '
                        'This formula is validated by WHO for estimating physical activity '
                        'energy expenditure in the general population.'
                    : StepCalorieEstimator.metExplanation,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.6,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isEn ? 'MET Values by Intensity' : 'Nilai MET per Intensitas',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              ...StepCalorieEstimator.presets.map((p) {
                final desc = _presetDescription(p, isEn);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: theme.dividerColor.withValues(alpha: 0.12)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'MET ${p.met}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _presetLabel(p, isEn),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${p.stepsPerMinute} spm',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.hintColor,
                            ),
                          ),
                        ],
                      ),
                      if (desc.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          desc,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.45,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
              const SizedBox(height: 12),
              CitationFooter(
                sources: StepCalorieEstimator.formulaCitations,
                note: isEn
                    ? 'Estimates may vary depending on individual condition, terrain, and movement efficiency.'
                    : 'Estimasi dapat berbeda tergantung kondisi individu, medan, dan efisiensi gerak.',
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEn = context.isEn;
    final result = _calc();
    final minutes = _calcMinutes();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        title: Text(
            context.trPair('Kalkulator Langkah', 'Step Calculator'),
            style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w800,
                color: theme.textTheme.titleLarge?.color)),
        actions: [
          IconButton(
            tooltip: context.trPair('Cara hitung & sumber', 'Formula & sources'),
            onPressed: () => _showFormulaInfo(context),
            icon: const Icon(Icons.info_outline_rounded),
          ),
          IconButton(
            tooltip: context.trPair('Sumber referensi', 'Reference sources'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ReferencesScreen(
                    tags: const ['steps', 'activity', 'calories'],
                    title: trPair('Sumber: Aktivitas Fisik',
                        'Sources: Physical Activity'),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.menu_book_rounded),
          )
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: theme.extension<AppThemeExtension>()?.gradientCard ??
                    AppColors.gradientCard,
              ),
              borderRadius: BorderRadius.circular(8),
              border:
                  Border.all(color: theme.dividerColor.withValues(alpha: 0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mode',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => _modeCaloriesToSteps = true),
                        child: _ModeChip(
                          active: _modeCaloriesToSteps,
                          icon: '🔥',
                          label: context.trPair(
                              'Kalori → Langkah', 'Calories → Steps'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => _modeCaloriesToSteps = false),
                        child: _ModeChip(
                          active: !_modeCaloriesToSteps,
                          icon: '👟',
                          label: context.trPair(
                              'Langkah → Kalori', 'Steps → Calories'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _weightCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.trPair('Berat badan (kg)', 'Weight (kg)'),
                    prefixIcon: const Icon(Icons.monitor_weight_outlined),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<StepIntensityPreset>(
                  initialValue: _preset,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.trPair(
                        'Intensitas (perkiraan)', 'Intensity (estimate)'),
                    border: const OutlineInputBorder(),
                  ),
                  items: StepCalorieEstimator.presets
                      .map((p) => DropdownMenuItem(
                            value: p,
                            child: Text(
                              '${_presetLabel(p, isEn)} - ${p.stepsPerMinute} spm',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _preset = v ?? _preset),
                ),
                const SizedBox(height: 12),
                if (_modeCaloriesToSteps)
                  TextField(
                    controller: _calCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: context.trPair(
                          'Target kalori terbakar (kkal)',
                          'Target calories burned (kcal)'),
                      prefixIcon: const Icon(Icons.local_fire_department_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  )
                else
                  TextField(
                    controller: _stepsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: context.trPair(
                          'Target langkah (steps)', 'Target steps'),
                      prefixIcon: const Icon(Icons.directions_walk_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Hasil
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
                Row(
                  children: [
                    Text(
                      context.trPair('Hasil (perkiraan)', 'Result (estimate)'),
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: theme.colorScheme.onSurface,
                          fontFamily: 'Poppins'),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _showFormulaInfo(context),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline_rounded,
                              size: 14, color: theme.hintColor),
                          const SizedBox(width: 4),
                          Text(
                            context.trPair('Rumus MET', 'MET Formula'),
                            style: TextStyle(
                                fontSize: 12,
                                color: theme.hintColor,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _modeCaloriesToSteps
                      ? context.trPair('≈ $result langkah', '≈ $result steps')
                      : context.trPair('≈ $result kkal', '≈ $result kcal'),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                    fontFamily: 'Poppins',
                  ),
                ),
                if (_modeCaloriesToSteps && minutes > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    context.trPair(
                        '≈ $minutes menit ${_presetLabel(_preset, isEn)}',
                        '≈ $minutes min ${_presetLabel(_preset, isEn)}'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                // Rumus visual
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEn
                            ? '📐 kcal = MET × Weight(kg) × Time(hr)'
                            : '📐 ${StepCalorieEstimator.metFormula}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.trPair(
                          'MET ${_presetLabel(_preset, isEn)} = ${_preset.met} | Berat = ${_weightKg().toStringAsFixed(1)} kg',
                          'MET ${_presetLabel(_preset, isEn)} = ${_preset.met} | Weight = ${_weightKg().toStringAsFixed(1)} kg',
                        ),
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  context.trPair(
                    'Ini estimasi berbasis MET dan kecepatan langkah. Hasil bisa berbeda tergantung pace, kondisi tubuh, dan medan.',
                    'This is an estimate based on MET and step cadence. Results may vary depending on pace, body condition, and terrain.',
                  ),
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.65)),
                ),
                const SizedBox(height: 12),
                CitationFooter(
                  sources: StepCalorieEstimator.formulaCitations,
                ),
              ],
            ),
          ),
          // Deskripsi preset yang dipilih
          if (_presetDescription(_preset, isEn).isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '💡 ${_presetLabel(_preset, isEn)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _presetDescription(_preset, isEn),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _preset.citation,
                    style: TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: theme.hintColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final bool active;
  final String icon;
  final String label;

  const _ModeChip(
      {required this.active, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: active
            ? AppColors.primary.withValues(alpha: 0.15)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: active
              ? AppColors.primary.withValues(alpha: 0.35)
              : theme.dividerColor.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: active
                    ? AppColors.primary
                    : theme.colorScheme.onSurface.withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
