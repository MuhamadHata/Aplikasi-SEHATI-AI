import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../inti/l10n/app_l10n.dart';
import '../../penyedia/penyedia_aktivitas.dart';
import '../../penyedia/penyedia_gula_darah.dart';
import '../../inti/tema/design_tokens.dart';
import '../../inti/layanan/layanan_gemini.dart';
import '../../inti/layanan/layanan_referensi.dart';
import '../../inti/model/referensi.dart';
import 'dart:convert';
import '../../widget/widget_ai_scan_overlay.dart';
import 'layar_referensi.dart';

class DiabetesScanScreen extends StatefulWidget {
  const DiabetesScanScreen({super.key});

  @override
  State<DiabetesScanScreen> createState() => _DiabetesScanScreenState();
}

class _DiabetesScanScreenState extends State<DiabetesScanScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  List<String> _citations = const [];
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;
  late final AnimationController _scanLineCtrl;
  late final Animation<double> _scanLineAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _scanLineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _scanLineAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanLineCtrl, curve: Curves.easeInOut),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ap = context.read<ActivityProvider>();
      _ageCtrl.text = ap.age.toString();
      _bmiCtrl.text = ap.bmi.toStringAsFixed(1);
      final latestGlucose = context.read<BloodGlucoseProvider>().catatanTerbaru;
      if (latestGlucose != null && latestGlucose.nilai > 0) {
        _glucoseCtrl.text = latestGlucose.nilai.toStringAsFixed(0);
      }
    });
  }

  final TextEditingController _pregnanciesCtrl =
      TextEditingController(text: '0');
  final TextEditingController _glucoseCtrl = TextEditingController();
  final TextEditingController _bloodPressureCtrl = TextEditingController();
  final TextEditingController _bmiCtrl = TextEditingController();
  final TextEditingController _dpfCtrl = TextEditingController(text: '0.5');
  final TextEditingController _ageCtrl = TextEditingController();

  bool _isLoading = false;
  String? _result;
  bool _isHighRisk = false;

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _scanLineCtrl.dispose();
    _pregnanciesCtrl.dispose();
    _glucoseCtrl.dispose();
    _bloodPressureCtrl.dispose();
    _bmiCtrl.dispose();
    _dpfCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  Future<void> _analyzeDiabetesRisk() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _result = null;
      _citations = const [];
    });

    try {
      final ap = context.read<ActivityProvider>();
      final String gender = ap.gender;
      final fastingMode = ap.fastingInfo.isNone
          ? 'none'
          : '${ap.fastingInfo.name} (${ap.fastingInfo.categoryLabel})';
      final fastingPhase = ap.fastingPhaseLabel;
      final isFastingNow = ap.isFastingNow;

      final List<ReferenceItem> refItems =
          await ReferenceService.instance.getByTags(
        const ['diabetes', 'blood_pressure', 'fasting', 'sugar', 'activity'],
      );

      String citeName(ReferenceItem it) {
        final p = it.publisher.toLowerCase();
        if (p.contains('world health organization')) return 'WHO';
        if (p.contains('kementerian kesehatan')) return 'Kemenkes RI';
        return it.publisher;
      }

      String? citeYear(ReferenceItem it) {
        final v = it.published;
        if (v == null || v.trim().isEmpty) return null;
        final dt = DateTime.tryParse(v.trim());
        if (dt != null) return dt.year.toString();
        final m = RegExp(r'\b(19\d{2}|20\d{2})\b').firstMatch(v);
        return m?.group(0);
      }

      final allowedSources = refItems
          .map((it) =>
              '- ${it.code}: ${citeName(it)} (${citeYear(it) ?? 'n/a'})')
          .join('\n');

      final isEn = AppL10n.isEnglish;
      final systemPrompt = isEn
          ? '''
You are an Endocrinologist and diabetes screening AI (educational, not a definitive diagnosis).
Your task: explain the estimated risk based on user inputs and provide safe lifestyle recommendations.

MANDATORY CITATION RULES:
- Every recommendation sentence MUST include a citation formatted as (Source, Year), e.g., (WHO, 2024).
- You may ONLY use sources from this list (use the appropriate name & year):
$allowedSources
- Do not invent new sources.
${AppL10n.aiLanguageDirective()}

Respond ONLY in this exact JSON format, without markdown blocks:
{
  "riskPercentage": 75,
  "riskType": "Type 2 Diabetes / Prediabetes / High Risk due to Obesity",
  "riskLevel": "High | Low",
  "explanation": "Brief 2-3 paragraph explanation of why this result is given (dominant factors).",
  "recommendations": ["Advice 1 (Source, Year)", "Advice 2 (Source, Year)", "Advice 3 (Source, Year)"],
  "citations": ["WHO-DIABETES-FACTSHEET"]
}
IMPORTANT: Do not output anything other than the JSON above.
'''
          : '''
Anda adalah Dokter Spesialis Endokrinologi dan AI skrining diabetes (edukasi, bukan diagnosis definitif).
Tugas Anda: menjelaskan estimasi risiko berdasarkan input pengguna, dan memberi rekomendasi gaya hidup yang aman.

ATURAN KUTIPAN WAJIB:
- Setiap kalimat rekomendasi HARUS menyertakan kutipan format (Sumber, Tahun), contoh: (WHO, 2024).
- Anda hanya boleh menggunakan sumber dari daftar ini (gunakan nama & tahun yang sesuai):
$allowedSources
- Jangan membuat sumber baru.
${AppL10n.aiLanguageDirective()}

Berikan respons HANYA dalam format JSON persis seperti ini, tanpa markdown block:
{
  "riskPercentage": 75,
  "riskType": "Diabetes Tipe 2 / Pra-diabetes / Risiko Tinggi karena Obesitas",
  "riskLevel": "Tinggi | Rendah",
  "explanation": "Penjelasan ringkas 2-3 paragraf mengapa hasil ini diberikan (faktor dominan).",
  "recommendations": ["Saran 1 (Sumber, Tahun)", "Saran 2 (Sumber, Tahun)", "Saran 3 (Sumber, Tahun)"],
  "citations": ["WHO-DIABETES-FACTSHEET"]
}
PENTING: Jangan berikan output selain JSON di atas.
''';

      final prompt = isEn
          ? '''
Analyze the following patient health metrics and provide a risk prediction:
- Gender: $gender
- Pregnancies: ${_pregnanciesCtrl.text}
- Glucose: ${_glucoseCtrl.text} mg/dL (Normal: 70-99, Prediabetes: 100-125, Diabetes: >=126)
- BloodPressure (Diastolic): ${_bloodPressureCtrl.text} mm Hg
- BMI: ${_bmiCtrl.text}
- DiabetesPedigreeFunction (Family History): ${_dpfCtrl.text}
- Age: ${_ageCtrl.text} years

Additional context:
- Fasting mode: $fastingMode
- Current status: ${isFastingNow ? 'currently fasting' : 'eating window'}
- Phase: $fastingPhase

Based on the data above (especially Glucose and BMI as primary factors in the Pima dataset), provide your JSON output now.
      '''
          : '''
Analisis metrik kesehatan pasien berikut dan berikan prediksi risikonya:
- Gender: $gender
- Pregnancies (Kehamilan): ${_pregnanciesCtrl.text}
- Glucose (Gula Darah): ${_glucoseCtrl.text} mg/dL (Normal: 70-99, Pra-diabetes: 100-125, Diabetes: >=126)
- BloodPressure (Tekanan Darah Diastolik): ${_bloodPressureCtrl.text} mm Hg
- BMI (Indeks Massa Tubuh): ${_bmiCtrl.text}
- DiabetesPedigreeFunction (Riwayat Keluarga): ${_dpfCtrl.text}
- Age (Umur): ${_ageCtrl.text} tahun

Konteks tambahan:
- Mode puasa: $fastingMode
- Status saat ini: ${isFastingNow ? 'sedang puasa' : 'jendela makan'}
- Fase: $fastingPhase

Berdasarkan data di atas (khususnya Glukosa dan BMI sebagai faktor utama dalam dataset Pima), berikan hasil JSON Anda sekarang.
      ''';

      final responseText = await GeminiService.instance
          .generateText(prompt, systemPrompt: systemPrompt);

      if (responseText != null && responseText.trim().isNotEmpty) {
        final match = RegExp(r'\{[\s\S]*\}').firstMatch(responseText);
        final jsonString = (match?.group(0) ?? responseText).trim();

        final isHigh = jsonString.contains('"riskLevel": "Tinggi"') ||
            jsonString.contains('"riskLevel":"Tinggi"') ||
            jsonString.contains('"riskLevel": "High"') ||
            jsonString.contains('"riskLevel":"High"');

        try {
          final parsed = jsonDecode(jsonString) as Map<String, dynamic>;
          _citations = List<String>.from(parsed['citations'] ?? const []);
        } catch (_) {
          _citations = const [];
        }

        if (mounted) {
          setState(() {
            _isHighRisk = isHigh;
            _result = jsonString;
          });
        }
      } else {
        throw Exception('Empty AI response');
      }
    } catch (e) {
      if (!mounted) return;
      final bool isQuota = e.toString().toLowerCase().contains('quota') ||
          e.toString().contains('429');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isQuota
              ? trPair(
                  '⚠️ Layanan AI sedang padat. Silakan coba beberapa saat lagi.',
                  '⚠️ AI service is currently busy. Please try again in a moment.',
                )
              : trPair(
                  '❌ Gagal menganalisis risiko diabetes. Periksa koneksi lalu coba lagi.',
                  '❌ Failed to analyze diabetes risk. Check your connection and try again.',
                )),
          backgroundColor: isQuota ? Colors.orange : Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildTextField(
      BuildContext context, String label, TextEditingController controller,
      {String? hint, String? helper}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: TextStyle(
            color: theme.colorScheme.onSurface, fontFamily: 'Poppins'),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: helper,
          helperStyle: TextStyle(color: theme.hintColor),
          labelStyle: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: theme.dividerColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: theme.dividerColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: theme.colorScheme.primary),
          ),
          filled: true,
          fillColor: theme.colorScheme.surface,
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return trPair('Wajib diisi', 'Required');
          }
          if (double.tryParse(value) == null) {
            return trPair('Harus berupa angka', 'Must be a number');
          }
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ap = context.watch<ActivityProvider>();
    final String gender = ap.gender;
    final bpHelper = ap.fastingMode == 'none'
        ? context.trPair(
            'Tekanan Darah Diastolik (mm Hg)',
            'Diastolic Blood Pressure (mm Hg)',
          )
        : context.trPair(
            'Tekanan Darah Diastolik (mm Hg)\nMode puasa: ${ap.fastingPhaseLabel}. Isi sesuai jam pengukuran.',
            'Diastolic Blood Pressure (mm Hg)\nFasting mode: ${ap.fastingPhaseLabel}. Enter value per measurement time.',
          );
    final gLower = gender.trim().toLowerCase();
    final bool isMale = gLower == 'pria' ||
        gLower == 'male' ||
        gLower == 'laki-laki' ||
        gLower == 'l';
    if (isMale && _pregnanciesCtrl.text != '0') {
      _pregnanciesCtrl.text = '0';
    }

    // Basic JSON parser
    String? explanation;
    int? riskPercentage;
    String? riskType;
    List<String> recommendations = const [];
    List<String> citations = _citations;

    if (_result != null) {
      try {
        final Map<String, dynamic> data = jsonDecode(_result!);
        explanation = data['explanation']?.toString();
        final rawPct = data['riskPercentage'];
        if (rawPct is num) {
          riskPercentage = rawPct.round().clamp(0, 100);
        } else if (rawPct != null) {
          riskPercentage =
              int.tryParse(rawPct.toString().replaceAll(RegExp(r'[^0-9]'), ''))
                  ?.clamp(0, 100);
        }
        riskType = data['riskType']?.toString();
        recommendations = (data['recommendations'] is List)
            ? (data['recommendations'] as List)
                .map((e) => e.toString())
                .toList()
            : const [];
        citations = (data['citations'] is List)
            ? (data['citations'] as List).map((e) => e.toString()).toList()
            : citations;
      } catch (e) {
        explanation = context.trPair(
          "Gagal memparsing penjelasan AI.",
          "Failed to parse AI explanation.",
        );
      }
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        title: Text(context.trPair('Deteksi Diabetes', 'Diabetes Screening'),
            style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface)),
        centerTitle: true,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: SafeArea(
        bottom: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.1)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Center(
                        child: Icon(Icons.bloodtype_outlined,
                            size: 32, color: AppColors.accent),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.trPair('Skrining Medis', 'Medical Screening'),
                            style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                                fontFamily: 'Poppins'),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.trPair(
                              'Masukkan data metrik tubuh untuk memprediksi risiko diabetes.',
                              'Enter body metrics to predict diabetes risk.',
                            ),
                            style: TextStyle(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.7),
                                fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              _buildTextField(
                  context,
                  context.trPair('Umur (Tahun)', 'Age (Years)'),
                  _ageCtrl,
                  hint: context.trPair('Contoh: 45', 'Example: 45')),
              _buildTextField(
                  context,
                  context.trPair('Gula Darah (Glucose)', 'Blood Glucose'),
                  _glucoseCtrl,
                  hint: context.trPair('Contoh: 120', 'Example: 120'),
                  helper: '0 - 200 mg/dL'),
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 12),
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    ),
                    onPressed: () async {
                      await Navigator.pushNamed(context, '/blood-glucose');
                      if (context.mounted) {
                        final latest = context.read<BloodGlucoseProvider>().catatanTerbaru;
                        if (latest != null && latest.nilai > 0) {
                          _glucoseCtrl.text = latest.nilai.toStringAsFixed(0);
                        }
                      }
                    },
                    icon: const Icon(Icons.monitor_heart_outlined, size: 16),
                    label: Text(
                      context.trPair(
                        'Buka Monitor & Log Gula Darah',
                        'Open Blood Glucose Monitor & Log',
                      ),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
              _buildTextField(
                  context,
                  context.trPair('Indeks Massa Tubuh (BMI)', 'Body Mass Index (BMI)'),
                  _bmiCtrl,
                  hint: context.trPair('Contoh: 28.5', 'Example: 28.5'),
                  helper: context.trPair(
                    'Berat(kg) / Tinggi(m)²',
                    'Weight(kg) / Height(m)²',
                  )),
              _buildTextField(
                  context,
                  context.trPair('Tekanan Darah (Blood Pressure)', 'Blood Pressure'),
                  _bloodPressureCtrl,
                  hint: context.trPair('Contoh: 70', 'Example: 70'),
                  helper: bpHelper),
              if (!isMale)
                _buildTextField(
                    context,
                    context.trPair('Kehamilan (Pregnancies)', 'Pregnancies'),
                    _pregnanciesCtrl,
                    hint: context.trPair('Contoh: 0', 'Example: 0'),
                    helper: context.trPair('Jumlah kehamilan', 'Number of pregnancies')),
              _buildTextField(
                  context,
                  context.trPair(
                    'Riwayat Keluarga (Pedigree Function)',
                    'Family History (Pedigree Function)',
                  ),
                  _dpfCtrl,
                  hint: context.trPair('Contoh: 0.5', 'Example: 0.5'),
                  helper: context.trPair(
                    'Riwayat diabetes keluarga (0.1 - 2.5)',
                    'Family diabetes history (0.1 - 2.5)',
                  )),
              _PedigreeQuickPick(
                onPick: (v) => setState(() => _dpfCtrl.text = v),
                onOpenSources: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReferencesScreen(
                        tags: const ['diabetes', 'dpf', 'dataset'],
                        title: trPair(
                          'Sumber: Pedigree Function',
                          'Sources: Pedigree Function',
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _isLoading
                  ? Container(
                      height: 210,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.error,
                          width: 2,
                        ),
                      ),
                      clipBehavior: Clip.hardEdge,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 42),
                              child: AiPulseReticle(
                                pulseAnimation: _pulseAnim,
                                scanning: true,
                                accentColor: AppColors.error,
                                icon: Icons.bloodtype_rounded,
                                width: 120,
                                height: 120,
                                borderRadius: 60,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: AiBeautyScanOverlay(
                              scanning: true,
                              scanLineAnimation: _scanLineAnim,
                              accentColor: AppColors.error,
                              badgeLabel: 'DIABETES RISK AI',
                              statusText: context.trPair(
                                'Memindai & menganalisis profil risiko...',
                                'Scanning & analyzing risk profile...',
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ElevatedButton(
                      onPressed: _analyzeDiabetesRisk,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 4,
                      ),
                      child: Text(
                          context.trPair('Mulai Analisis', 'Start Analysis'),
                          style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontFamily: 'Poppins')),
                    ),
              if (_result != null && !_isLoading) ...[
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _isHighRisk
                        ? AppColors.error.withValues(alpha: 0.1)
                        : AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                        color:
                            _isHighRisk ? AppColors.error : AppColors.success,
                        width: 2),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _isHighRisk
                            ? context.trPair('RISIKO TINGGI', 'HIGH RISK')
                            : context.trPair('RISIKO RENDAH', 'LOW RISK'),
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          color:
                              _isHighRisk ? AppColors.error : AppColors.success,
                          fontFamily: 'Poppins',
                          letterSpacing: 1.5,
                        ),
                      ),
                      if (riskPercentage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          '$riskPercentage%',
                          style: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w900,
                            color: _isHighRisk
                                ? AppColors.error
                                : AppColors.success,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        Text(
                          context.trPair('Estimasi Risiko', 'Estimated Risk'),
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if (riskType != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: (_isHighRisk
                                        ? AppColors.error
                                        : AppColors.success)
                                    .withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            riskType,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _isHighRisk
                                  ? AppColors.error
                                  : AppColors.success,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        explanation ??
                            context.trPair(
                              'Data diterima dan teranalisis.',
                              'Data received and analyzed.',
                            ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                      if (recommendations.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            context.trPair('Rekomendasi', 'Recommendations'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: theme.colorScheme.onSurface,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...recommendations.map((r) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '• ',
                                    style: TextStyle(
                                        color: theme.colorScheme.onSurface),
                                  ),
                                  Expanded(
                                    child: Text(
                                      r,
                                      style: TextStyle(
                                        color: theme.colorScheme.onSurface,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )),
                      ],
                      if (citations.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ReferencesScreen(
                                  codes: citations,
                                  title: trPair('Sumber Saran AI', 'AI Advice Sources'),
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.menu_book_rounded, size: 18),
                            label: Text(context.trPair('Lihat sumber', 'View sources')),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    ),
  );
}
}

class CircularProgressColor extends StatelessWidget {
  const CircularProgressColor({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(12.0),
      child: CircularProgressIndicator(color: AppColors.error),
    );
  }
}

class _PedigreeQuickPick extends StatelessWidget {
  final void Function(String value) onPick;
  final VoidCallback onOpenSources;

  _PedigreeQuickPick({required this.onPick, required this.onOpenSources});

  void _showDpfDetail(BuildContext context) {
    final theme = Theme.of(context);
    // DPF value table
    final dpfEntries = [
      {
        'val': '0.1',
        'label': trPair('Tidak ada riwayat', 'No family history'),
        'who': trPair(
          'Tidak diketahui ada anggota keluarga dengan diabetes.',
          'No known family members with diabetes.',
        ),
        'color': 0xFF10B981,
      },
      {
        'val': '0.3',
        'label': trPair('Riwayat jauh (kakek/nenek)', 'Distant history (grandparents)'),
        'who': trPair(
          'Satu atau dua kakek/nenek/paman/tante dengan diabetes. Pengaruh genetik lebih rendah.',
          'One or two grandparents/aunts/uncles with diabetes. Lower genetic influence.',
        ),
        'color': 0xFF84CC16,
      },
      {
        'val': '0.5',
        'label': trPair('Satu orang tua / saudara kandung', 'One parent / sibling'),
        'who': trPair(
          'Ibu, ayah, atau satu saudara kandung terdiagnosis diabetes. Risiko meningkat ~2×.',
          'Mother, father, or one sibling diagnosed with diabetes. Risk increases ~2×.',
        ),
        'color': 0xFFF59E0B,
      },
      {
        'val': '1.0',
        'label': trPair('≥2 anggota keluarga inti', '≥2 immediate family members'),
        'who': trPair(
          'Misal: dua orang tua, atau satu orang tua + saudara kandung. Risiko cukup signifikan.',
          'E.g., both parents, or one parent + sibling. Fairly significant risk.',
        ),
        'color': 0xFFF97316,
      },
      {
        'val': '1.5',
        'label': trPair('Banyak riwayat (3+ orang)', 'Multiple history (3+ relatives)'),
        'who': trPair(
          'Tiga atau lebih anggota keluarga inti/kakek-nenek. Riwayat keluarga kuat.',
          'Three or more immediate family members/grandparents. Strong family history.',
        ),
        'color': 0xFFEF4444,
      },
      {
        'val': '2.0+',
        'label': trPair('Riwayat sangat kuat', 'Very strong history'),
        'who': trPair(
          'Diabetes lintas generasi (kakek, orang tua, saudara). Pengaruh genetik dominan.',
          'Diabetes across generations (grandparents, parents, siblings). Dominant genetic influence.',
        ),
        'color': 0xFF9F1239,
      },
    ];

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.92,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            Text(
              trPair('Panduan Nilai DPF', 'DPF Value Guide'),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.onSurface,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 6),
            Text(
              trPair(
                'DiabetesPedigreeFunction (DPF) adalah fitur dari dataset Pima Indians Diabetes '
                    '(NIDDK, 1988) untuk merangkum pengaruh riwayat keluarga dalam satu angka. '
                    'Gunakan tabel berikut untuk memilih nilai yang paling mendekati kondisi Anda.',
                'DiabetesPedigreeFunction (DPF) is a feature from the Pima Indians Diabetes dataset '
                    '(NIDDK, 1988) summarizing family history influence into a single number. '
                    'Use the table below to select the value closest to your condition.',
              ),
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
              ),
            ),
            const SizedBox(height: 14),
            ...dpfEntries.map((e) {
              final color = Color(e['color'] as int);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                            onPick(e['val'] as String);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              e['val'] as String,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: color,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            e['label'] as String,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Icon(Icons.touch_app_rounded,
                            size: 16, color: color.withValues(alpha: 0.6)),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      e['who'] as String,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            // Kutipan
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.library_books_rounded,
                          size: 14, color: theme.hintColor),
                      const SizedBox(width: 6),
                      Text(
                          trPair(
                            'Sumber Dataset & Kutipan',
                            'Dataset Sources & Citations',
                          ),
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: theme.hintColor)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _CiteRow(Icons.health_and_safety_rounded,
                      'Smith et al., Pima Indians Diabetes Dataset, 1988 (NIDDK/UCI ML Repository)'),
                  _CiteRow(Icons.health_and_safety_rounded, 'WHO Diabetes Fact Sheet, 2023'),
                  _CiteRow(
                      Icons.health_and_safety_rounded,
                      trPair(
                        'Kemenkes RI, Pedoman Pengendalian Diabetes Melitus, 2021',
                        'Indonesian MoH, Diabetes Mellitus Control Guidelines, 2021',
                      )),
                  const SizedBox(height: 6),
                  Text(
                    trPair(
                      'Angka DPF adalah estimasi untuk keperluan prediksi model. Bukan pengganti diagnosis klinis.',
                      'DPF values are estimates for model prediction purposes. Not a substitute for clinical diagnosis.',
                    ),
                    style: TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: theme.hintColor.withValues(alpha: 0.75)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                onOpenSources();
              },
              icon: const Icon(Icons.menu_book_rounded, size: 18),
              label: Text(trPair('Lihat Semua Sumber', 'View All Sources')),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.trPair('Pilihan cepat DPF', 'Quick DPF pick'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => _showDpfDetail(context),
                icon: const Icon(Icons.info_outline_rounded, size: 18),
                label: Text(context.trPair('Panduan Nilai', 'Value Guide')),
              )
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PickChip(
                label: context.trPair(
                  '0.1 – Tidak ada riwayat',
                  '0.1 – No family history',
                ),
                onTap: () => onPick('0.1'),
              ),
              _PickChip(
                label: context.trPair(
                  '0.5 – Satu orang tua/saudara',
                  '0.5 – One parent/sibling',
                ),
                onTap: () => onPick('0.5'),
              ),
              _PickChip(
                label: context.trPair(
                  '1.0 – ≥2 keluarga inti',
                  '1.0 – ≥2 immediate family',
                ),
                onTap: () => onPick('1.0'),
              ),
              _PickChip(
                label: context.trPair(
                  '1.5 – Banyak riwayat',
                  '1.5 – Strong family history',
                ),
                onTap: () => onPick('1.5'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.trPair(
              'Tap "Panduan Nilai" untuk melihat tabel penjelasan per nilai beserta kutipan sumber.',
              'Tap "Value Guide" to view the detailed explanation table and source citations.',
            ),
            style: TextStyle(fontSize: 12, color: theme.hintColor, height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _CiteRow extends StatelessWidget {
  final IconData icon;
  final String text;
  _CiteRow(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24, color: Theme.of(context).colorScheme.primary), // const TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.75)),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  _PickChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color:
              theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.12)),
        ),
        child: Text(
          label,
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85)),
        ),
      ),
    );
  }
}