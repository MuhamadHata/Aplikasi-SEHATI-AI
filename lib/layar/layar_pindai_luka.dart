import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../inti/l10n/app_l10n.dart';
import '../../inti/layanan/layanan_gemini.dart';
import '../../inti/tema/design_tokens.dart';
import '../../widget/widget_ai_scan_overlay.dart';

class WoundScanScreen extends StatefulWidget {
  const WoundScanScreen({super.key});

  @override
  State<WoundScanScreen> createState() => _WoundScanScreenState();
}

class _WoundScanScreenState extends State<WoundScanScreen>
    with TickerProviderStateMixin {
  static const MethodChannel _yoloChannel = MethodChannel('com.sehati.ai/wound_yolo');
  static const String _yoloEndpoint = 'http://10.0.2.2:8000/detect-wound';

  final ImagePicker _picker = ImagePicker();
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;
  late final AnimationController _scanLineCtrl;
  late final Animation<double> _scanLineAnim;

  XFile? _imageFile;
  Uint8List? _imageBytes;
  ui.Size? _imageSize;
  bool _scanning = false;
  bool _hasResult = false;
  String? _aiError;
  _WoundScanResult? _result;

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
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _scanLineAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanLineCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _scanLineCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final decoded = await decodeImageFromList(bytes);

      if (!mounted) return;
      setState(() {
        _imageFile = picked;
        _imageBytes = bytes;
        _imageSize = ui.Size(decoded.width.toDouble(), decoded.height.toDouble());
        _aiError = null;
      });
      await _analyzeWound(bytes);
    } catch (e) {
      debugPrint('Wound picker error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              trPair('Gagal memuat gambar: $e', 'Failed to load image: $e'),
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _analyzeWound(Uint8List imageBytes) async {
    if (_imageFile == null) return;
    setState(() {
      _scanning = true;
      _hasResult = false;
      _result = null;
      _aiError = null;
    });

    String yoloPrimary = '';
    String yoloSummary = '';
    String yoloSource = '';
    double yoloConf = 0.0;
    bool onDeviceRan = false;
    List<_WoundDetectionBox> detections = [];

    // 1. Prioritas utama: inferensi langsung di perangkat (On-Device)
    try {
      final nativeRes = await _yoloChannel.invokeMethod<Map<Object?, Object?>>(
        'detectWound',
        {
          'imagePath': _imageFile!.path,
          'confThreshold': 0.38,
        },
      );
      if (nativeRes != null) {
        onDeviceRan = true;
        yoloConf = (nativeRes['top_confidence'] as num?)?.toDouble() ?? 0.0;
        if (nativeRes['success'] == true) {
          yoloSource = 'On-Device';
          yoloPrimary = (nativeRes['primary_wound'] ?? '').toString();
          yoloSummary = (nativeRes['detected_summary'] ?? '').toString();
          final rawDet = nativeRes['detections'];
          if (rawDet is List) {
            detections = rawDet
                .whereType<Map>()
                .map((e) => _WoundDetectionBox.fromMap(e))
                .where((b) => b.bbox.length == 4)
                .toList();
          }
        }
      }
    } catch (_) {
      // Platform non-Android atau plugin belum tersedia -> lanjut ke fallback HTTP/AI
    }

    // 2. Fallback opsional: server FastAPI lokal hanya pada mode debug/emulator
    if (!onDeviceRan && kDebugMode) {
      try {
        final uri = Uri.parse(_yoloEndpoint);
        final req = http.MultipartRequest('POST', uri)
          ..files.add(
            await http.MultipartFile.fromPath('file', _imageFile!.path),
          );
        final streamed = await req.send().timeout(const Duration(milliseconds: 3000));
        if (streamed.statusCode == 200) {
          final body = await streamed.stream.bytesToString();
          final jsonMap = jsonDecode(body) as Map<String, dynamic>;
          yoloConf = (jsonMap['top_confidence'] as num?)?.toDouble() ?? 0.0;
          if (jsonMap['success'] == true) {
            yoloSource = 'Server';
            yoloPrimary = (jsonMap['primary_wound'] ?? '').toString();
            yoloSummary = (jsonMap['detected_summary'] ?? '').toString();
            final rawDet = jsonMap['detections'];
            if (rawDet is List) {
              detections = rawDet
                  .whereType<Map>()
                  .map((e) => _WoundDetectionBox.fromMap(e))
                  .where((b) => b.bbox.length == 4)
                  .toList();
            }
          }
        }
      } catch (_) {
        // Server lokal tidak aktif -> lanjut ke Multimodal Vision AI
      }
    }

    // 3. Analisis klinis & panduan P3K menggunakan Multimodal Vision AI
    try {
      final isEn = AppL10n.isEnglish;
      final yoloHint = yoloPrimary.isNotEmpty
          ? (isEn
              ? 'YOLO model ($yoloSource) detected: "$yoloPrimary" '
                  '(summary: $yoloSummary, confidence ${(yoloConf * 100).round()}%). '
                  'Verify visually on the image; use this detection as the main reference if accurate.'
              : 'Model YOLO ($yoloSource) mendeteksi: "$yoloPrimary" '
                  '(ringkasan: $yoloSummary, keyakinan ${(yoloConf * 100).round()}%). '
                  'Verifikasi secara visual pada gambar; gunakan deteksi ini sebagai rujukan utama jika sesuai.')
          : (isEn
              ? 'No YOLO detection above threshold. Visually identify the type of external wound or skin condition from this photo.'
              : 'Tidak ada deteksi YOLO di atas threshold. Identifikasi jenis luka luar atau kondisi kulit dari foto ini secara visual.');

      final systemPrompt = isEn
          ? 'You are a first-aid health education assistant. '
              'TASK: Objectively analyze the external wound/skin condition image and return ONLY valid JSON without markdown backticks. '
              'RULES: Do not make definitive diagnostic claims; use clear language without ** symbols or markdown bullets inside text values; '
              'always emphasize infection warning signs and when to visit a doctor/ER.\n${AppL10n.aiLanguageDirective()}'
          : 'Anda adalah asisten edukasi kesehatan pertolongan pertama (P3K) di Indonesia. '
              'TUGAS: Analisis gambar luka luar/kondisi kulit secara objektif dan kembalikan HANYA JSON valid tanpa markdown backtick. '
              'ATURAN: Jangan membuat klaim diagnosis pasti; gunakan bahasa jelas tanpa simbol ** atau bullet markdown di dalam nilai teks; '
              'selalu tekankan tanda bahaya infeksi dan kapan harus ke dokter/IGD.\n${AppL10n.aiLanguageDirective()}';

      final prompt = isEn
          ? '''
$yoloHint

Common external wound categories: Burn, Abrasion, Bruise, Cut/Incision, Laceration, Surgical Wound, Chronic Wound / Ulcer, or other external skin conditions.

Return ONLY JSON with this exact format:
{
  "conditionName": "Condition Name / Wound Type",
  "severity": "Mild | Moderate | Severe",
  "urgency": "Self-Care | Clinic Consultation | Go to ER Immediately",
  "summary": "2-sentence visual summary without markdown symbols.",
  "box_2d": [ymin, xmin, ymax, xmax],
  "firstAidSteps": ["First aid step 1", "First aid step 2", "First aid step 3"],
  "warningSigns": ["Warning sign 1", "Warning sign 2"],
  "disclaimer": "This result is an AI-based initial screening and not an official medical diagnosis. Seek medical attention immediately if the wound is deep, bleeding heavily, or worsening."
}
(Note: for box_2d use integers 0-1000 bounding the main wound area, or null if no wound is visible.)
'''
          : '''
$yoloHint

Kategori utama luka luar yang umum: Luka Bakar, Luka Lecet, Memar, Luka Sayat, Luka Robek, Luka Operasi, Luka Kronis / Ulkus, atau kondisi kulit luar lainnya.

Kembalikan HANYA JSON dengan format persis:
{
  "conditionName": "Nama Kondisi / Jenis Luka",
  "severity": "Ringan | Sedang | Berat",
  "urgency": "Perawatan Mandiri | Konsultasi Klinik | Segera ke IGD",
  "summary": "Ringkasan visual 2 kalimat tanpa simbol markdown.",
  "box_2d": [ymin, xmin, ymax, xmax],
  "firstAidSteps": ["Langkah P3K 1", "Langkah P3K 2", "Langkah P3K 3"],
  "warningSigns": ["Tanda bahaya 1", "Tanda bahaya 2"],
  "disclaimer": "Hasil ini merupakan skrining awal berbasis AI dan bukan diagnosis medis resmi. Segera periksakan ke tenaga medis jika luka dalam, berdarah hebat, atau memburuk."
}
(Catatan: untuk box_2d gunakan bilangan bulat 0-1000 yang melingkupi area luka utama, atau null jika tidak tampak luka.)
''';

      final aiRaw = await GeminiService.instance.generateWithImage(
        prompt,
        imageBytes,
        systemPrompt: systemPrompt,
      );

      if (aiRaw == null || aiRaw.trim().isEmpty) {
        throw Exception(trPair(
          'Server AI tidak mengembalikan hasil analisis.',
          'AI server returned an empty analysis.',
        ));
      }

      var parsed = _parseAiJson(
        aiRaw,
        yoloPrimary: yoloPrimary,
        yoloConf: yoloConf,
        yoloSummary: yoloSummary,
        yoloSource: yoloSource,
        detections: detections,
      );
      // Selaraskan label kotak utama dengan hasil verifikasi visual AI agar tidak kontradiktif
      if (parsed.detections.isNotEmpty &&
          parsed.conditionName.isNotEmpty &&
          !parsed.conditionName.toLowerCase().contains('tidak terdeteksi') &&
          !parsed.conditionName.toLowerCase().contains('not detected')) {
        final topBox = parsed.detections.first;
        final syncedBoxes = [
          _WoundDetectionBox(
            label: parsed.conditionName,
            confidence: topBox.confidence,
            bbox: topBox.bbox,
          ),
          ...parsed.detections.skip(1),
        ];
        parsed = parsed.copyWithDetections(syncedBoxes);
      }

      if (!mounted) return;
      setState(() {
        _result = parsed;
        _hasResult = true;
        _scanning = false;
        _aiError = null;
      });
    } catch (e) {
      debugPrint('Wound scan AI error: $e');
      if (!mounted) return;
      final errMsg = trPair(
        'Analisis AI cloud gagal terhubung. Periksa internet lalu coba analisis ulang.',
        'Cloud AI analysis failed to connect. Check your internet and retry.',
      );
      if (yoloPrimary.isNotEmpty) {
        setState(() {
          _result = _buildLocalFallback(
            yoloPrimary: yoloPrimary,
            yoloConf: yoloConf,
            yoloSummary: yoloSummary,
            yoloSource: yoloSource.isNotEmpty ? yoloSource : 'On-Device',
            detections: detections,
          );
          _hasResult = true;
          _scanning = false;
          _aiError = errMsg;
        });
      } else {
        setState(() {
          _scanning = false;
          _aiError = errMsg;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errMsg),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  _WoundScanResult _parseAiJson(
    String raw, {
    required String yoloPrimary,
    required double yoloConf,
    required String yoloSummary,
    required String yoloSource,
    required List<_WoundDetectionBox> detections,
  }) {
    try {
      String cleaned = raw
          .replaceAll(RegExp(r'<think>[\s\S]*?</think>', caseSensitive: false), '')
          .replaceAll(RegExp(r'```(?:json)?', caseSensitive: false), '')
          .replaceAll('```', '')
          .trim();
      final jsonStart = cleaned.indexOf('{');
      final jsonEnd = cleaned.lastIndexOf('}');
      if (jsonStart >= 0 && jsonEnd > jsonStart) {
        cleaned = cleaned.substring(jsonStart, jsonEnd + 1);
      }
      cleaned = cleaned.replaceAll(RegExp(r',\s*([\]}])'), r'$1');
      final map = jsonDecode(cleaned) as Map<String, dynamic>;

      List<String> readList(dynamic val, List<String> fallback) {
        if (val is List) {
          final items = val
              .map((e) => GeminiService.cleanAiText(e?.toString() ?? ''))
              .where((s) => s.isNotEmpty)
              .toList();
          if (items.isNotEmpty) return items;
        }
        return fallback;
      }

      final fallback = _buildLocalFallback(
        yoloPrimary: yoloPrimary,
        yoloConf: yoloConf,
        yoloSummary: yoloSummary,
        yoloSource: yoloSource,
        detections: detections,
      );

      final cond = GeminiService.cleanAiText(
        (map['conditionName'] ?? '').toString(),
      );
      final resolvedCond = cond.isNotEmpty ? cond : fallback.conditionName;

      var resolvedDetections = detections;
      if (resolvedDetections.isEmpty &&
          map['box_2d'] is List &&
          (map['box_2d'] as List).length == 4) {
        final rawBox = (map['box_2d'] as List)
            .map((e) => (e is num) ? e.toDouble() : double.tryParse('$e') ?? -1.0)
            .toList();
        if (rawBox.every((v) => v >= 0)) {
          final scale = rawBox.any((v) => v > 1.0) ? 1000.0 : 1.0;
          final yMin = (rawBox[0] / scale).clamp(0.0, 1.0);
          final xMin = (rawBox[1] / scale).clamp(0.0, 1.0);
          final yMax = (rawBox[2] / scale).clamp(0.0, 1.0);
          final xMax = (rawBox[3] / scale).clamp(0.0, 1.0);
          if ((xMax - xMin) > 0.02 && (yMax - yMin) > 0.02) {
            resolvedDetections = [
              _WoundDetectionBox(
                label: resolvedCond,
                confidence: yoloConf > 0 ? yoloConf : 0.85,
                bbox: [xMin, yMin, xMax, yMax],
              ),
            ];
          }
        }
      }

      return _WoundScanResult(
        conditionName: resolvedCond,
        severity: GeminiService.cleanAiText(
          (map['severity'] ?? fallback.severity).toString(),
        ),
        urgency: GeminiService.cleanAiText(
          (map['urgency'] ?? fallback.urgency).toString(),
        ),
        summary: GeminiService.cleanAiText(
          (map['summary'] ?? fallback.summary).toString(),
        ),
        firstAidSteps: readList(map['firstAidSteps'], fallback.firstAidSteps),
        warningSigns: readList(map['warningSigns'], fallback.warningSigns),
        disclaimer: GeminiService.cleanAiText(
          (map['disclaimer'] ?? fallback.disclaimer).toString(),
        ),
        yoloConfidence: yoloConf,
        yoloSummary: yoloSummary,
        yoloSource: yoloSource,
        detections: resolvedDetections,
      );
    } catch (_) {
      return _buildLocalFallback(
        yoloPrimary: yoloPrimary,
        yoloConf: yoloConf,
        yoloSummary: yoloSummary,
        yoloSource: yoloSource,
        detections: detections,
      );
    }
  }

  _WoundScanResult _buildLocalFallback({
    required String yoloPrimary,
    required double yoloConf,
    required String yoloSummary,
    required String yoloSource,
    required List<_WoundDetectionBox> detections,
  }) {
    final label = yoloPrimary.isNotEmpty
        ? yoloPrimary
        : trPair('Tidak Terdeteksi Luka Jelas', 'No Clear Wound Detected');
    final lower = label.toLowerCase();

    String severity = trPair('Sedang', 'Moderate');
    String urgency = trPair('Perawatan Mandiri', 'Self-Care');
    List<String> steps = [
      trPair(
        'Cuci tangan dengan sabun sebelum menyentuh area luka.',
        'Wash your hands with soap before touching the wound area.',
      ),
      trPair(
        'Bersihkan area sekitar luka secara lembut dengan air mengalir atau NaCl 0,9%.',
        'Gently clean around the wound with running water or 0.9% saline (NaCl).',
      ),
      trPair(
        'Tutup luka dengan kasa steril bersih bila berisiko terkena kotoran.',
        'Cover the wound with clean sterile gauze if exposed to dirt.',
      ),
    ];

    if (lower.contains('derajat 3') ||
        lower.contains('robek') ||
        lower.contains('degree 3') ||
        lower.contains('lacerat')) {
      severity = trPair('Berat', 'Severe');
      urgency = trPair('Segera ke IGD', 'Go to ER Immediately');
      steps = [
        trPair(
          'Jangan menarik jaringan atau kain yang menempel pada luka.',
          'Do not pull off tissue or fabric stuck to the wound.',
        ),
        trPair(
          'Tekan perlahan area sekitar bila terjadi perdarahan dengan kasa steril.',
          'Apply gentle pressure around the area with sterile gauze if bleeding occurs.',
        ),
        trPair(
          'Segera cari pertolongan medis atau menuju IGD terdekat.',
          'Seek medical help immediately or go to the nearest ER.',
        ),
      ];
    } else if (lower.contains('bakar') || lower.contains('burn')) {
      severity = (lower.contains('derajat 1') || lower.contains('degree 1'))
          ? trPair('Ringan', 'Mild')
          : trPair('Sedang', 'Moderate');
      urgency = (lower.contains('derajat 2') || lower.contains('degree 2'))
          ? trPair('Konsultasi Klinik', 'Clinic Consultation')
          : trPair('Perawatan Mandiri', 'Self-Care');
      steps = [
        trPair(
          'Aliri area luka bakar dengan air sejuk mengalir selama 15-20 menit (bukan es batu).',
          'Run cool (not icy) water over the burn area for 15-20 minutes.',
        ),
        trPair(
          'Jangan mengoleskan pasta gigi, mentega, atau memecahkan lepuhan.',
          'Do not apply toothpaste or butter, and do not pop blisters.',
        ),
        trPair(
          'Tutup longgar dengan kasa steril tidak lengket.',
          'Cover loosely with non-stick sterile gauze.',
        ),
      ];
    } else if (lower.contains('kronis') ||
        lower.contains('ulkus') ||
        lower.contains('chronic') ||
        lower.contains('ulcer')) {
      severity = trPair('Berat', 'Severe');
      urgency = trPair('Konsultasi Klinik', 'Clinic Consultation');
      steps = [
        trPair(
          'Jaga area ulkus tetap bersih, lembap terkontrol, dan bebas tekanan/gesekan.',
          'Keep the ulcer area clean, moderately moist, and free from pressure or friction.',
        ),
        trPair(
          'Hindari merendam kaki/luka terlalu lama atau memakai obat oles sembarangan.',
          'Avoid soaking the foot/wound for too long or using unprescribed topical ointments.',
        ),
        trPair(
          'Lakukan kontrol rutin ke dokter atau perawat luka profesional.',
          'Schedule regular check-ups with a doctor or professional wound nurse.',
        ),
      ];
    } else if (lower.contains('memar') || lower.contains('bruise')) {
      severity = trPair('Ringan', 'Mild');
      urgency = trPair('Perawatan Mandiri', 'Self-Care');
      steps = [
        trPair(
          'Kompres dingin area memar selama 15 menit (lapisi es dengan kain).',
          'Apply a cold compress to the bruised area for 15 minutes (wrap ice in a cloth).',
        ),
        trPair(
          'Istirahatkan dan posisikan bagian tubuh lebih tinggi bila memungkinkan.',
          'Rest and elevate the affected body part if possible.',
        ),
        trPair(
          'Pantau bila bengkak atau nyeri hebat tidak berkurang setelah 48 jam.',
          'Monitor if severe swelling or pain does not improve after 48 hours.',
        ),
      ];
    }

    return _WoundScanResult(
      conditionName: label,
      severity: severity,
      urgency: urgency,
      summary: yoloPrimary.isNotEmpty
          ? trPair(
              'Terdeteksi pola visual yang mengarah pada $label dengan tingkat keyakinan ${(yoloConf * 100).round()}%.',
              'Detected visual patterns indicating $label with ${(yoloConf * 100).round()}% confidence.',
            )
          : trPair(
              'Tidak ditemukan luka luar yang jelas (${(yoloConf * 100).round()}%). Pastikan cahaya terang dan fokus ke area kulit, atau hubungkan internet untuk analisis AI.',
              'No clear external wound detected (${(yoloConf * 100).round()}%). Ensure bright lighting and focus on the skin area, or connect to the internet for AI analysis.',
            ),
      firstAidSteps: steps,
      warningSigns: [
        trPair(
          'Kemerahan meluas, bengkak makin parah, atau terasa panas berdenyut.',
          'Spreading redness, worsening swelling, or throbbing warmth.',
        ),
        trPair(
          'Keluar nanah berbau atau disertai demam.',
          'Foul-smelling pus discharge or accompanied by fever.',
        ),
        trPair(
          'Perdarahan tidak berhenti setelah ditekan 10-15 menit.',
          'Bleeding does not stop after 10-15 minutes of continuous pressure.',
        ),
      ],
      disclaimer: trPair(
        'Hasil ini merupakan skrining awal berbasis AI dan bukan diagnosis medis resmi. Segera konsultasikan ke tenaga kesehatan bila ragu atau gejala memburuk.',
        'This result is an AI-based initial screening and not an official medical diagnosis. Consult a healthcare professional immediately if unsure or if symptoms worsen.',
      ),
      yoloConfidence: yoloConf,
      yoloSummary: yoloSummary,
      yoloSource: yoloSource,
      detections: detections,
    );
  }

  void _resetScan() {
    setState(() {
      _imageFile = null;
      _imageBytes = null;
      _imageSize = null;
      _hasResult = false;
      _result = null;
      _aiError = null;
      _scanning = false;
    });
  }

  Color _urgencyColor(String urgency) {
    final lower = urgency.toLowerCase();
    if (lower.contains('igd') ||
        lower.contains('segera') ||
        RegExp(r'\ber\b').hasMatch(lower) ||
        lower.contains('immediate') ||
        lower.contains('emergency')) {
      return AppColors.error;
    }
    if (lower.contains('klinik') ||
        lower.contains('dokter') ||
        lower.contains('clinic') ||
        lower.contains('doctor')) {
      return AppColors.warning;
    }
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          context.trPair('Scan Luka Luar', 'External Wound Scan'),
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        actions: [
          if (_hasResult || _imageFile != null)
            IconButton(
              tooltip: context.trPair('Pindai Ulang', 'Rescan'),
              onPressed: _scanning ? null : _resetScan,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: SafeArea(
        bottom: true,
        child: Column(
          children: [
            // Area kamera / preview + bounding box YOLO
            Expanded(
              flex: _hasResult ? 2 : 1,
              child: Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _scanning
                        ? AppColors.accent
                        : theme.dividerColor.withValues(alpha: 0.2),
                    width: 2,
                  ),
                ),
                clipBehavior: Clip.hardEdge,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_imageFile != null)
                      Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(
                            File(_imageFile!.path),
                            fit: BoxFit.contain,
                          ),
                          if (_result != null &&
                              _result!.detections.isNotEmpty &&
                              _imageSize != null)
                            CustomPaint(
                              painter: _WoundBoxPainter(
                                detections: _result!.detections,
                                imageSize: _imageSize!,
                                boxColor: AppColors.accent,
                              ),
                            ),
                        ],
                      )
                    else
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AiPulseReticle(
                                pulseAnimation: _pulseAnim,
                                scanning: _scanning,
                                accentColor: AppColors.accent,
                                icon: Icons.healing_rounded,
                                width: 170,
                                height: 170,
                                borderRadius: 85,
                              ),
                              const SizedBox(height: 18),
                              Text(
                                context.trPair(
                                  'Arahkan Kamera ke Area Luka Luar',
                                  'Point Camera at External Wound Area',
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: theme.colorScheme.onSurface,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                context.trPair(
                                  'Pastikan pencahayaan cukup terang dan area luka terlihat jelas.',
                                  'Ensure bright lighting and that the wound area is clearly visible.',
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: theme.hintColor,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (!_hasResult || _scanning)
                      Positioned.fill(
                        child: AiBeautyScanOverlay(
                          scanning: _scanning,
                          scanLineAnimation: _scanLineAnim,
                          accentColor: AppColors.accent,
                          badgeLabel: 'WOUND & P3K AI',
                          statusText: context.trPair(
                            'Memindai kondisi area luka...',
                            'Scanning wound condition...',
                          ),
                          showBrackets: !_hasResult,
                        ),
                      ),
                  ],
                ),
              ),
            ),

            if (!_hasResult)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: _scanning
                    ? Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: AppColors.accent,
                                strokeWidth: 2,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Text(
                                context.trPair(
                                  'Memindai & menganalisis area luka...',
                                  'Scanning & analyzing wound area...',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_aiError != null && _imageBytes != null) ...[
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.error.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.wifi_off_rounded,
                                      color: AppColors.error, size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _aiError!,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: () =>
                                        _analyzeWound(_imageBytes!),
                                    child: Text(
                                      context.trPair('Coba Lagi', 'Retry'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      _pickImage(ImageSource.camera),
                                  icon: const Icon(Icons.camera_alt_rounded),
                                  label: Text(
                                    context.trPair('Kamera', 'Camera'),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.accent,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(54),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _pickImage(ImageSource.gallery),
                                  icon: const Icon(Icons.photo_library_rounded),
                                  label: Text(
                                    context.trPair('Galeri', 'Gallery'),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(54),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              )
            else if (_result != null)
              Expanded(
                flex: 4,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.12),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _result!.conditionName,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'Poppins',
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _StatusPill(
                                        label: context.trPair(
                                          'Tingkat: ${_result!.severity}',
                                          'Severity: ${_result!.severity}',
                                        ),
                                        color: AppColors.primary,
                                      ),
                                      _StatusPill(
                                        label: _result!.urgency,
                                        color: _urgencyColor(_result!.urgency),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _result!.summary,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          context.trPair(
                            'Langkah Pertolongan Pertama (P3K)',
                            'First Aid Steps',
                          ),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Poppins',
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ..._result!.firstAidSteps.asMap().entries.map(
                              (e) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${e.key + 1}. ',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        e.value,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const TrText(
                                'Tanda Bahaya (Segera ke Dokter)',
                                enText: 'Warning Signs (See a Doctor Immediately)',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.error,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ..._result!.warningSigns.map(
                                (w) => Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Text(
                                    '• $w',
                                    style: const TextStyle(fontSize: 13, height: 1.35),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: theme.dividerColor.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: theme.hintColor,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _result!.disclaimer,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.hintColor,
                                    height: 1.35,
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
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _WoundDetectionBox {
  final String label;
  final double confidence;
  final List<double> bbox;

  const _WoundDetectionBox({
    required this.label,
    required this.confidence,
    required this.bbox,
  });

  factory _WoundDetectionBox.fromMap(Map map) {
    final rawBox = map['bbox'];
    final coords = <double>[];
    if (rawBox is List) {
      for (final v in rawBox) {
        if (v is num) coords.add(v.toDouble());
      }
    }
    return _WoundDetectionBox(
      label: (map['label'] ?? trPair('Luka', 'Wound')).toString(),
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0.0,
      bbox: coords,
    );
  }
}

class _WoundScanResult {
  final String conditionName;
  final String severity;
  final String urgency;
  final String summary;
  final List<String> firstAidSteps;
  final List<String> warningSigns;
  final String disclaimer;
  final double yoloConfidence;
  final String yoloSummary;
  final String yoloSource;
  final List<_WoundDetectionBox> detections;

  const _WoundScanResult({
    required this.conditionName,
    required this.severity,
    required this.urgency,
    required this.summary,
    required this.firstAidSteps,
    required this.warningSigns,
    required this.disclaimer,
    required this.yoloConfidence,
    required this.yoloSummary,
    required this.yoloSource,
    required this.detections,
  });

  _WoundScanResult copyWithDetections(List<_WoundDetectionBox> updated) {
    return _WoundScanResult(
      conditionName: conditionName,
      severity: severity,
      urgency: urgency,
      summary: summary,
      firstAidSteps: firstAidSteps,
      warningSigns: warningSigns,
      disclaimer: disclaimer,
      yoloConfidence: yoloConfidence,
      yoloSummary: yoloSummary,
      yoloSource: yoloSource,
      detections: updated,
    );
  }
}

class _WoundBoxPainter extends CustomPainter {
  final List<_WoundDetectionBox> detections;
  final ui.Size imageSize;
  final Color boxColor;

  const _WoundBoxPainter({
    required this.detections,
    required this.imageSize,
    required this.boxColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (imageSize.width <= 0 || imageSize.height <= 0) return;

    // Hitung area gambar aktual saat dirender dengan BoxFit.contain
    final fitted = applyBoxFit(BoxFit.contain, imageSize, size);
    final dstSize = fitted.destination;
    final offsetX = (size.width - dstSize.width) / 2.0;
    final offsetY = (size.height - dstSize.height) / 2.0;

    final boxPaint = Paint()
      ..color = boxColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    for (final det in detections) {
      if (det.bbox.length != 4) continue;
      final left = (offsetX + det.bbox[0].clamp(0.0, 1.0) * dstSize.width)
          .clamp(offsetX, offsetX + dstSize.width);
      final top = (offsetY + det.bbox[1].clamp(0.0, 1.0) * dstSize.height)
          .clamp(offsetY, offsetY + dstSize.height);
      final right = (offsetX + det.bbox[2].clamp(0.0, 1.0) * dstSize.width)
          .clamp(offsetX, offsetX + dstSize.width);
      final bottom = (offsetY + det.bbox[3].clamp(0.0, 1.0) * dstSize.height)
          .clamp(offsetY, offsetY + dstSize.height);
      if (right <= left || bottom <= top) continue;

      final rect = Rect.fromLTRB(left, top, right, bottom);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        boxPaint,
      );

      final caption = '${det.label} ${(det.confidence * 100).round()}%';
      final tp = TextPainter(
        text: TextSpan(
          text: caption,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: math.max(20.0, size.width - 12));

      final maxTop = math.max(0.0, size.height - tp.height - 6);
      final maxLeft = math.max(0.0, size.width - tp.width - 10);
      final labelTop = (top - tp.height - 6).clamp(0.0, maxTop);
      final bgRect = Rect.fromLTWH(
        left.clamp(0.0, maxLeft),
        labelTop,
        tp.width + 10,
        tp.height + 4,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bgRect, const Radius.circular(4)),
        Paint()..color = boxColor,
      );
      tp.paint(canvas, Offset(bgRect.left + 5, bgRect.top + 2));
    }
  }

  @override
  bool shouldRepaint(_WoundBoxPainter old) =>
      old.detections != detections || old.imageSize != imageSize;
}

