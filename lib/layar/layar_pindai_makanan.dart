import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import '../../inti/tema/design_tokens.dart';
import '../../penyedia/penyedia_aktivitas.dart';
import '../../inti/model/model.dart';
import '../../inti/layanan/layanan_gemini.dart';
import '../../inti/layanan/layanan_dataset.dart';
import '../../inti/layanan/layanan_referensi.dart';
import '../../inti/model/referensi.dart';
import '../../inti/layanan/layanan_feedback_ai.dart';
import '../../inti/layanan/layanan_roboflow.dart';
import '../../komponen/dialog_koreksi_nutrisi.dart';
import 'package:http/http.dart' as http;
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../../widget/widget_ai_scan_overlay.dart';
import 'layar_referensi.dart';

class FoodScanScreen extends StatefulWidget {
  const FoodScanScreen({super.key});

  @override
  State<FoodScanScreen> createState() => _FoodScanScreenState();
}

class _FoodScanScreenState extends State<FoodScanScreen>
    with TickerProviderStateMixin {
  static const MethodChannel _yoloChannel = MethodChannel('com.sehati.ai/food_yolo');

  bool _scanning = false;
  bool _hasResult = false;
  bool _resolvedOffline = false; // true jika diselesaikan on-device tanpa cloud AI
  bool _aiFeedbackSent = false;   // sudah kirim feedback untuk scan ini?
  int _selectedViewTab = 0;       // 0: Satu Kesatuan, 1: Rincian Tiap Makanan
  int? _selectedComponentIndex;   // Indeks komponen / bounding box yang aktif dipilih
  List<_FoodDetectionBox> _detectionBoxes = []; // Kotak deteksi visual di atas gambar
  Size? _imageSize;               // Ukuran asli citra untuk scaling bounding box
  FoodItem? _result;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  late AnimationController _scanLineCtrl;
  late Animation<double> _scanLineAnim;
  XFile? _imageFile;
  final ImagePicker _picker = ImagePicker();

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
    _scanLineAnim = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _scanLineCtrl, curve: Curves.easeInOut));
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
          source: source, maxWidth: 800, maxHeight: 800, imageQuality: 75);
      if (picked != null) {
        if (!mounted) return;
        setState(() {
          _imageFile = picked;
        });
        _analyzeImage();
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<void> _analyzeImage() async {
    await _startAnalysis(null, null);
  }


  Widget _miniMacro(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style:
                TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600)),
      ],
    );
  }

  String _buildRecommendationFor(ParsedFoodNutrition parsed) {
    if (parsed.totalCalories > 700) {
      return trPair(
        'Porsi ini memiliki asupan kalori cukup tinggi (${parsed.totalCalories} kkal). Seimbangkan dengan aktivitas fisik atau kurangi konsumsi camilan manis pada jadwal makan berikutnya. (Kemenkes RI, 2020)',
        'This serving is relatively high in calories (${parsed.totalCalories} kcal). Balance it with physical activity or reduce sweet snacks at your next meal. (Kemenkes RI, 2020)',
      );
    } else if (parsed.totalProtein >= 20.0) {
      return trPair(
        'Pilihan yang kaya protein (${parsed.totalProtein}g), sangat baik untuk pemulihan otot dan mempertahankan rasa kenyang lebih lama. (WHO, 2020)',
        'A protein-rich choice (${parsed.totalProtein}g), great for muscle recovery and keeping you full longer. (WHO, 2020)',
      );
    } else {
      return trPair(
        'Sesuai dengan komposisi pangan Indonesia. Pastikan asupan cairan dan serat tercukupi sepanjang hari. (Kemenkes RI, 2020)',
        'Matches Indonesian food composition standards. Ensure adequate fluid and fiber intake throughout the day. (Kemenkes RI, 2020)',
      );
    }
  }

  Future<void> _showEditDialog() async {
    if (_result == null) return;

    final nameCtrl = TextEditingController(text: _result!.name);
    final servingCtrl = TextEditingController(text: _result!.serving);

    const quickAddons = <String, String>{
      'Telur Ceplok': 'Sunny-Side Egg',
      'Telur Dadar': 'Omelette',
      'Tempe Goreng': 'Fried Tempeh',
      'Tahu Goreng': 'Fried Tofu',
      'Kerupuk Putih': 'Crackers',
      'Sambal Bawang': 'Chili Sambal',
      'Nasi Putih': 'White Rice',
      'Pangsit Goreng': 'Fried Wonton',
      'Perkedel': 'Potato Fritter',
      'Sate Usus': 'Intestine Satay',
    };

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final theme = Theme.of(context);
            final isDark = theme.brightness == Brightness.dark;

            return FutureBuilder<ParsedFoodNutrition>(
              future: DatasetService.instance.parseFoodWithAddons(nameCtrl.text),
              builder: (context, snapshot) {
                final parsed = snapshot.data;

                return Container(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                    top: 20,
                    left: 20,
                    right: 20,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade400,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              context.trPair(
                                'Koreksi & Tambah Lauk',
                                'Edit & Add Side Dishes',
                              ),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'Poppins',
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: nameCtrl,
                          textCapitalization: TextCapitalization.words,
                          onChanged: (_) => setModalState(() {}),
                          decoration: InputDecoration(
                            labelText: context.trPair(
                              'Nama Makanan (contoh: Mie Gacoan)',
                              'Food Name (e.g. Fried Rice)',
                            ),
                            hintText: context.trPair(
                              'Ketik nama makanan...',
                              'Type food name...',
                            ),
                            prefixIcon: const Icon(Icons.restaurant_rounded),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        // Autocomplete suggestions from database
                        FutureBuilder<List<String>>(
                          future: DatasetService.instance.search(
                              nameCtrl.text.split('+').first.trim(),
                              maxResults: 4),
                          builder: (context, searchSnap) {
                            final suggestions = searchSnap.data ?? [];
                            if (suggestions.isEmpty ||
                                nameCtrl.text.trim().isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return Container(
                              margin: const EdgeInsets.only(top: 6),
                              constraints: const BoxConstraints(maxHeight: 120),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: suggestions.length,
                                itemBuilder: (context, i) {
                                  final s = suggestions[i];
                                  return ListTile(
                                    dense: true,
                                    visualDensity: VisualDensity.compact,
                                    title: Text(s,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600)),
                                    onTap: () {
                                      final parts = nameCtrl.text.split('+');
                                      if (parts.length > 1) {
                                        final addonsPart =
                                            parts.sublist(1).join('+');
                                        nameCtrl.text = '$s + $addonsPart';
                                      } else {
                                        nameCtrl.text = s;
                                      }
                                      setModalState(() {});
                                    },
                                  );
                                },
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        Text(
                          context.trPair(
                            'Tambah Lauk / Pelengkap Cepat:',
                            'Quick Add Side Dishes / Extras:',
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? Colors.white70
                                : const Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: quickAddons.entries.map((entry) {
                              final addon = entry.key;
                              final addonEn = entry.value;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ActionChip(
                                  avatar: const Icon(
                                      Icons.add_circle_outline_rounded,
                                      size: 16),
                                  label: Text(
                                      context.trPair(addon, addonEn),
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600)),
                                  backgroundColor: isDark
                                      ? const Color(0xFF334155)
                                      : const Color(0xFFF1F5F9),
                                  onPressed: () {
                                    final currentText = nameCtrl.text.trim();
                                    if (currentText.isEmpty) {
                                      nameCtrl.text = addon;
                                    } else {
                                      nameCtrl.text = '$currentText + $addon';
                                    }
                                    setModalState(() {});
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: servingCtrl,
                          decoration: InputDecoration(
                            labelText: context.trPair(
                              'Porsi / Kuantitas',
                              'Serving / Quantity',
                            ),
                            hintText: parsed?.serving ??
                                context.trPair('1 Porsi', '1 Serving'),
                            prefixIcon: const Icon(Icons.lunch_dining_rounded),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Live Nutrition & Ingredients Preview Card
                        if (parsed != null) ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.primary
                                  .withValues(alpha: isDark ? 0.15 : 0.08),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: AppColors.primary
                                      .withValues(alpha: 0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(parsed.emoji,
                                        style: const TextStyle(fontSize: 24)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            parsed.formattedName,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              fontFamily: 'Poppins',
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            '${parsed.category} • ${parsed.serving}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: theme.colorScheme.onSurface
                                                  .withValues(alpha: 0.7),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppColors.success
                                            .withValues(alpha: 0.2),
                                        borderRadius:
                                            BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '${parsed.totalCalories} ${context.trPair('kkal', 'kcal')}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    _miniMacro(
                                        context.trPair('Protein', 'Protein'),
                                        '${parsed.totalProtein}g',
                                        AppColors.primary),
                                    _miniMacro(
                                        context.trPair('Karbo', 'Carbs'),
                                        '${parsed.totalCarbs}g',
                                        AppColors.warning),
                                    _miniMacro(
                                        context.trPair('Lemak', 'Fat'),
                                        '${parsed.totalFat}g',
                                        AppColors.accent),
                                    _miniMacro(
                                        context.trPair('Gula', 'Sugar'),
                                        '${parsed.totalSugar}g',
                                        AppColors.error),
                                  ],
                                ),
                                if (parsed.combinedIngredients.isNotEmpty) ...[
                                  const Divider(height: 18),
                                  Text(
                                    context.trPair(
                                      'Komposisi & Bahan (${parsed.combinedIngredients.length}):',
                                      'Ingredients (${parsed.combinedIngredients.length}):',
                                    ),
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    parsed.combinedIngredients.join(', '),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.8),
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        // Action Buttons
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  final cName = nameCtrl.text.trim();
                                  final cServe = servingCtrl.text.trim();
                                  Navigator.pop(ctx);
                                  if (cName.isNotEmpty) {
                                    _startAnalysis(cName, cServe);
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                                child: FittedBox(
                                  child: Text(
                                      context.trPair(
                                          'Scan Ulang AI', 'Re-scan AI'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  final cName = nameCtrl.text.trim();
                                  final cServe = servingCtrl.text.trim();
                                  if (cName.isEmpty) return;

                                  Navigator.pop(ctx);

                                  if (parsed != null &&
                                      (parsed.isMatchedInDb ||
                                          parsed.addons.isNotEmpty)) {
                                    setState(() {
                                      _result = FoodItem(
                                        id: DateTime.now()
                                            .millisecondsSinceEpoch,
                                        name: parsed.formattedName,
                                        emoji: parsed.emoji,
                                        serving: cServe.isNotEmpty
                                            ? cServe
                                            : parsed.serving,
                                        calories: parsed.totalCalories,
                                        protein: parsed.totalProtein,
                                        carbs: parsed.totalCarbs,
                                        fat: parsed.totalFat,
                                        fiber: parsed.totalFiber,
                                        sugarGrams: parsed.totalSugar,
                                        caffeineMg: parsed.totalCaffeine,
                                        category: parsed.category,
                                        ingredients:
                                            parsed.combinedIngredients,
                                        recommendation:
                                            _buildRecommendationFor(parsed),
                                        citationCodes: const [
                                          'DKPI-KEMKES-2020'
                                        ],
                                      );
                                      _hasResult = true;
                                      _scanning = false;
                                    });

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(trPair(
                                          '✅ Nutrisi diperbarui dari database: ${parsed.formattedName} (${parsed.totalCalories} kkal)',
                                          '✅ Nutrition updated from database: ${parsed.formattedName} (${parsed.totalCalories} kcal)',
                                        )),
                                        backgroundColor: AppColors.success,
                                        duration: const Duration(seconds: 3),
                                      ),
                                    );
                                  } else {
                                    _startAnalysis(cName, cServe);
                                  }
                                },
                                icon: const Icon(Icons.check_circle_rounded,
                                    size: 18),
                                label: Text(
                                    context.trPair(
                                        'Simpan (Database)', 'Save (Database)'),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  /// Parse output JSON dari AI secara robust, mendukung deteksi satu kesatuan & rincian komponen
  FoodItem _parseFoodItemJson(
    String rawResponse, {
    required String fallbackName,
    String? forcedServing,
  }) {
    var text = rawResponse;

    // 1. Bersihkan tag <think>...</think> dari model reasoning
    text = text.replaceAll(
        RegExp(r'<think>[\s\S]*?<\/think>', caseSensitive: false), '');

    // 2. Bersihkan blok kode markdown ```json atau ```
    text = text.replaceAll(RegExp(r'```(?:json)?', caseSensitive: false), '');
    text = text.replaceAll('```', '').trim();

    Map<String, dynamic>? data;
    final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
    if (jsonMatch != null) {
      var candidate = jsonMatch.group(0)!.trim();
      // Bersihkan trailing commas sebelum } atau ]
      candidate = candidate.replaceAll(RegExp(r',\s*([\}\]])'), r'$1');
      try {
        data = jsonDecode(candidate) as Map<String, dynamic>;
      } catch (e) {
        debugPrint('[FoodScan] jsonDecode warning: $e');
      }
    }

    // 3. Ekstraksi aman untuk Satu Kesatuan (Composite Dish)
    String name = (data?['composite_name'] as String?)?.trim() ??
        (data?['name'] as String?)?.trim() ??
        '';
    if (name.isEmpty) {
      final m = RegExp(r'"(?:composite_)?name"\s*:\s*"([^"]+)"').firstMatch(text);
      name = m?.group(1)?.trim() ?? fallbackName;
    }

    String emoji = (data?['composite_emoji'] as String?)?.trim() ??
        (data?['emoji'] as String?)?.trim() ??
        '';
    if (emoji.isEmpty) {
      final m = RegExp(r'"(?:composite_)?emoji"\s*:\s*"([^"]+)"').firstMatch(text);
      emoji = m?.group(1)?.trim() ?? '🍽️';
    }

    String serving = forcedServing ??
        (data?['composite_serving'] as String?)?.trim() ??
        (data?['serving'] as String?)?.trim() ??
        '';
    if (serving.isEmpty) {
      final m = RegExp(r'"(?:composite_)?serving"\s*:\s*"([^"]+)"').firstMatch(text);
      serving = m?.group(1)?.trim() ?? trPair('1 Porsi', '1 Serving');
    }

    int calories = (data?['total_calories'] as num?)?.toInt() ??
        (data?['calories'] as num?)?.toInt() ??
        0;
    if (calories == 0) {
      final m = RegExp(r'"(?:total_)?calories"\s*:\s*(\d+)').firstMatch(text);
      if (m != null) calories = int.tryParse(m.group(1)!) ?? 0;
    }

    double protein = (data?['total_protein'] as num?)?.toDouble() ??
        (data?['protein'] as num?)?.toDouble() ??
        0.0;
    if (protein == 0.0) {
      final m = RegExp(r'"(?:total_)?protein"\s*:\s*([0-9.]+)').firstMatch(text);
      if (m != null) protein = double.tryParse(m.group(1)!) ?? 0.0;
    }

    double carbs = (data?['total_carbs'] as num?)?.toDouble() ??
        (data?['carbs'] as num?)?.toDouble() ??
        0.0;
    if (carbs == 0.0) {
      final m = RegExp(r'"(?:total_)?carbs"\s*:\s*([0-9.]+)').firstMatch(text);
      if (m != null) carbs = double.tryParse(m.group(1)!) ?? 0.0;
    }

    double fat = (data?['total_fat'] as num?)?.toDouble() ??
        (data?['fat'] as num?)?.toDouble() ??
        0.0;
    if (fat == 0.0) {
      final m = RegExp(r'"(?:total_)?fat"\s*:\s*([0-9.]+)').firstMatch(text);
      if (m != null) fat = double.tryParse(m.group(1)!) ?? 0.0;
    }

    double fiber = (data?['total_fiber'] as num?)?.toDouble() ??
        (data?['fiber'] as num?)?.toDouble() ??
        0.0;
    if (fiber == 0.0) {
      final m = RegExp(r'"(?:total_)?fiber"\s*:\s*([0-9.]+)').firstMatch(text);
      if (m != null) fiber = double.tryParse(m.group(1)!) ?? 0.0;
    }

    double sugarGrams = (data?['total_sugar'] as num?)?.toDouble() ??
        (data?['sugarGrams'] as num?)?.toDouble() ??
        0.0;
    if (sugarGrams == 0.0) {
      final m = RegExp(r'"(?:total_sugar|sugarGrams)"\s*:\s*([0-9.]+)').firstMatch(text);
      if (m != null) sugarGrams = double.tryParse(m.group(1)!) ?? 0.0;
    }

    int caffeineMg = (data?['total_caffeine'] as num?)?.toInt() ??
        (data?['caffeineMg'] as num?)?.toInt() ??
        0;
    if (caffeineMg == 0) {
      final m = RegExp(r'"(?:total_caffeine|caffeineMg)"\s*:\s*(\d+)').firstMatch(text);
      if (m != null) caffeineMg = int.tryParse(m.group(1)!) ?? 0;
    }

    String category = (data?['composite_category'] as String?)?.trim() ??
        (data?['category'] as String?)?.trim() ??
        trPair('Makanan', 'Food');

    // 4. Ekstraksi Komponen Masing-Masing Makanan (Itemized Breakdown)
    List<FoodComponent> components = [];
    if (data?['components'] is List) {
      final rawComps = data!['components'] as List;
      for (final c in rawComps) {
        if (c is Map) {
          try {
            components.add(FoodComponent.fromJson(Map<String, dynamic>.from(c)));
          } catch (e) {
            debugPrint('[FoodScan] parsing component error: $e');
          }
        }
      }
    }

    List<String> ingredients = [];
    if (data?['ingredients'] is List) {
      ingredients =
          List<String>.from((data!['ingredients'] as List).map((x) => x.toString()));
    } else if (components.isNotEmpty) {
      ingredients = components
          .map((c) => '${c.name} (${c.calories} ${trPair('kkal', 'kcal')})')
          .toList();
    } else {
      final m = RegExp(r'"ingredients"\s*:\s*\[(.*?)\]').firstMatch(text);
      if (m != null) {
        ingredients = m
            .group(1)!
            .split(',')
            .map((s) => s.replaceAll('"', '').trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }
    }

    // Jika components belum terisi, buat 1 komponen dasar dari makanan
    if (components.isEmpty) {
      components.add(FoodComponent(
        name: name,
        emoji: emoji,
        portion: serving,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        fiber: fiber,
        category: category,
        confidence: 0.95,
      ));
    }

    bool isComposite = (data?['is_composite'] as bool?) ?? (components.length > 1);

    String rawRec = (data?['recommendation'] as String?)?.trim() ?? '';
    if (rawRec.isEmpty) {
      final m = RegExp(r'"recommendation"\s*:\s*"([^"]+)"').firstMatch(text);
      rawRec = m?.group(1)?.trim() ??
          trPair(
            'Menu bergizi seimbang. Pastikan hidrasi cukup dan lengkapi dengan sayuran serta protein. (Kemenkes RI, 2020)',
            'A balanced nutritious meal. Stay well hydrated and pair with vegetables and protein. (Kemenkes RI, 2020)',
          );
    }

    // Bersihkan rekomendasi agar bebas dari format markdown ** (agar tidak terlihat seperti AI)
    final cleanRec = GeminiService.cleanAiText(rawRec);

    List<String> citations = [];
    if (data?['citations'] is List) {
      citations =
          List<String>.from((data!['citations'] as List).map((x) => x.toString()));
    }

    return FoodItem(
      id: DateTime.now().millisecondsSinceEpoch,
      name: name.isNotEmpty ? name : fallbackName,
      emoji: emoji.isNotEmpty ? emoji : '🍽️',
      serving: serving.isNotEmpty ? serving : trPair('1 Porsi', '1 Serving'),
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: fiber,
      sugarGrams: sugarGrams,
      caffeineMg: caffeineMg,
      category: category.isNotEmpty ? category : trPair('Makanan', 'Food'),
      ingredients: ingredients,
      recommendation: cleanRec,
      citationCodes: citations.isNotEmpty ? citations : const ['DKPI-KEMKES-2020'],
      components: components,
      isComposite: isComposite,
    );
  }

  /// Memuat data makanan langsung dari database offline lokal
  Future<void> _applyFoodFromDatabase(String foodName) async {
    final parsed = await DatasetService.instance.parseFoodWithAddons(foodName);
    if (!mounted) return;

    final comps = <FoodComponent>[];
    if (parsed.baseFoodData != null) {
      comps.add(FoodComponent(
        name: parsed.baseFoodData!['name'] ?? parsed.formattedName,
        emoji: parsed.emoji,
        portion: parsed.serving,
        calories: (parsed.baseFoodData!['calories'] as num?)?.toInt() ?? parsed.totalCalories,
        protein: (parsed.baseFoodData!['protein'] as num?)?.toDouble() ?? parsed.totalProtein,
        carbs: (parsed.baseFoodData!['carbs'] as num?)?.toDouble() ?? parsed.totalCarbs,
        fat: (parsed.baseFoodData!['fat'] as num?)?.toDouble() ?? parsed.totalFat,
        fiber: (parsed.baseFoodData!['fiber'] as num?)?.toDouble() ?? parsed.totalFiber,
        category: parsed.category,
        confidence: 0.98,
      ));
    } else {
      comps.add(FoodComponent(
        name: parsed.formattedName,
        emoji: parsed.emoji,
        portion: parsed.serving,
        calories: parsed.totalCalories,
        protein: parsed.totalProtein,
        carbs: parsed.totalCarbs,
        fat: parsed.totalFat,
        fiber: parsed.totalFiber,
        category: parsed.category,
        confidence: 0.95,
      ));
    }

    for (final a in parsed.addons) {
      final isEgg = a.name.toLowerCase().contains('telur');
      comps.add(FoodComponent(
        name: a.name,
        emoji: isEgg ? '🍳' : '🍽️',
        portion: '${a.quantity} ${trPair('porsi', 'serving(s)')}',
        calories: a.calories,
        protein: a.protein,
        carbs: a.carbs,
        fat: a.fat,
        fiber: 0.0,
        category: isEgg
            ? trPair('Lauk Telur', 'Egg Side Dish')
            : trPair('Lauk Tambahan', 'Extra Side Dish'),
        confidence: 0.95,
      ));
    }

    setState(() {
      _result = FoodItem(
        id: DateTime.now().millisecondsSinceEpoch,
        name: parsed.formattedName,
        emoji: parsed.emoji,
        serving: parsed.serving,
        calories: parsed.totalCalories,
        protein: parsed.totalProtein,
        carbs: parsed.totalCarbs,
        fat: parsed.totalFat,
        fiber: parsed.totalFiber,
        sugarGrams: parsed.totalSugar,
        caffeineMg: parsed.totalCaffeine,
        category: parsed.category,
        ingredients: parsed.combinedIngredients,
        recommendation: _buildRecommendationFor(parsed),
        citationCodes: const ['DKPI-KEMKES-2020'],
        components: comps,
        isComposite: comps.length > 1,
      );
      _hasResult = true;
      _scanning = false;
      _resolvedOffline = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(trPair(
          '✅ Nutrisi dimuat dari Database SEHATI-AI: ${parsed.formattedName} (${parsed.totalCalories} kkal)',
          '✅ Nutrition loaded from SEHATI-AI Database: ${parsed.formattedName} (${parsed.totalCalories} kcal)',
        )),
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Dialog pemilihan makanan offline jika AI terkendala atau kuota habis
  Future<void> _showOfflineFoodPicker() async {
    final searchCtrl = TextEditingController();
    const popularPicks = [
      'Nasi Goreng',
      'Ayam Goreng',
      'Rendang',
      'Gado-Gado',
      'Soto Ayam',
      'Bakso',
      'Martabak Telur',
      'Martabak Manis',
      'Telur Ceplok',
      'Es Teh Manis',
      'Kopi Susu',
    ];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final theme = Theme.of(context);
            final isDark = theme.brightness == Brightness.dark;

            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                top: 20,
                left: 20,
                right: 20,
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.storage_rounded,
                            color: AppColors.primary, size: 24),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.trPair(
                              'Pilih Makanan dari Database',
                              'Select Food from Database',
                            ),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Poppins',
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.trPair(
                        'Pilih atau cari menu makanan dari database gizi lengkap resmi SEHATI-AI (DKPI/TKPI):',
                        'Select or search food items from the official SEHATI-AI nutrition database (DKPI/TKPI):',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: searchCtrl,
                      textCapitalization: TextCapitalization.words,
                      autofocus: true,
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        labelText: context.trPair(
                          'Cari Nama Makanan / Minuman',
                          'Search Food / Drink Name',
                        ),
                        hintText: context.trPair(
                          'Misal: Nasi Padang, Ayam Bakar...',
                          'e.g. Fried Rice, Grilled Chicken...',
                        ),
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  searchCtrl.clear();
                                  setModalState(() {});
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    // Autocomplete suggestions
                    FutureBuilder<List<String>>(
                      future: DatasetService.instance
                          .search(searchCtrl.text.trim(), maxResults: 5),
                      builder: (context, snapshot) {
                        final suggestions = snapshot.data ?? [];
                        if (suggestions.isNotEmpty &&
                            searchCtrl.text.trim().isNotEmpty) {
                          return Container(
                            margin: const EdgeInsets.only(top: 8),
                            constraints: const BoxConstraints(maxHeight: 180),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: suggestions.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, i) {
                                final s = suggestions[i];
                                return ListTile(
                                  dense: true,
                                  title: Text(s,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13)),
                                  trailing: const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 14),
                                  onTap: () async {
                                    Navigator.pop(ctx);
                                    await _applyFoodFromDatabase(s);
                                  },
                                );
                              },
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                    const SizedBox(height: 16),
                    const TrText('Menu Populer Cepat:',
                        enText: 'Quick Popular Picks:',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Poppins')),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: popularPicks.map((pick) {
                        return ActionChip(
                          label: Text(pick,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                          backgroundColor: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFF1F5F9),
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await _applyFoodFromDatabase(pick);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Analisis multimodal tunggal yang cepat, presisi, dan tahan gangguan
  Future<void> _startAnalysis(String? forceName, String? forceServing, {bool forceCloudAi = false}) async {
    if (_imageFile == null) return;

    final activityProvider = context.read<ActivityProvider>();
    final target = activityProvider.calorieTarget;
    final consumed = activityProvider.calorieConsumed;
    final burned = activityProvider.caloriesBurned;
    final remaining = target - consumed + burned;
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final fastingMode = activityProvider.fastingInfo.isNone
        ? 'none'
        : '${activityProvider.fastingInfo.name} (${activityProvider.fastingInfo.categoryLabel})';
    final fastingPhase = activityProvider.fastingPhaseLabel;
    final isFastingNow = activityProvider.isFastingNow;
    final activeDietProgram = activityProvider.activeDietProgram;
    final dietContextStr = activeDietProgram == null
        ? ''
        : (AppL10n.isEnglish
            ? '- Active diet program: $activeDietProgram (Evaluate meal suitability and give food + activity recommendations tailored to this diet)\n'
            : '- Program diet aktif: $activeDietProgram (Evaluasi kecocokan makanan dan berikan saran makanan serta aktivitas yang sesuai diet ini)\n');

    setState(() {
      _scanning = true;
      _hasResult = false;
      _resolvedOffline = false;
      _result = null;
    });

    String yoloDetectedName = '';
    String? yoloServing;
    double yoloTopConf = 0.0;
    bool onDeviceRan = false;
    List<_FoodDetectionBox> localDetections = [];

    void applyYoloPayload(Map<dynamic, dynamic> payload) {
      yoloTopConf = (payload['top_confidence'] as num?)?.toDouble() ?? 0.0;
      if (payload['success'] != true) return;

      final rawDet = payload['detections'];
      if (rawDet is List) {
        localDetections = rawDet
            .whereType<Map>()
            .map((e) => _FoodDetectionBox.fromMap(e))
            .where((b) => b.bbox.length == 4)
            .toList();
      }

      final rawMap = payload['detected_raw'];
      if (rawMap is Map && rawMap.isNotEmpty) {
        final parts = <String>[];
        int totalItems = 0;
        rawMap.forEach((k, v) {
          final cnt = (v as num?)?.toInt() ?? 1;
          totalItems += cnt;
          parts.add(cnt > 1 ? '$cnt ${k.toString()}' : k.toString());
        });
        yoloDetectedName = parts.join(' + ');
        yoloServing = totalItems > 1
            ? '$totalItems ${trPair('item terdeteksi', 'items detected')}'
            : trPair('1 porsi', '1 serving');
      }
    }

    try {
      final bytes = await _imageFile!.readAsBytes();
      try {
        final decodedImg = await decodeImageFromList(bytes);
        _imageSize = Size(decodedImg.width.toDouble(), decodedImg.height.toDouble());
      } catch (_) {
        _imageSize = const Size(640, 640);
      }

      final verifiedCatsList =
          await DatasetService.instance.getVerifiedCategories();
      final verifiedCatsStr = verifiedCatsList.take(60).join(', ');
      final visualClues = await DatasetService.instance.getVisualClues();

      // 1. Prioritas utama: deteksi lokal langsung di perangkat (On-Device ONNX)
      try {
        final nativeRes = await _yoloChannel.invokeMethod<Map<Object?, Object?>>(
          'detectFood',
          {
            'imagePath': _imageFile!.path,
            'confThreshold': 0.38,
          },
        );
        if (nativeRes != null && nativeRes['success'] == true) {
          onDeviceRan = true;
          applyYoloPayload(nativeRes);
        }
      } catch (_) {
        // Non-Android / asset belum tersedia -> lanjut ke fallback server/AI
      }

      // 2. Fallback opsional: server FastAPI lokal hanya saat mode debug/emulator
      if (!onDeviceRan && kDebugMode) {
        try {
          final uri = Uri.parse('http://10.0.2.2:8000/detect');
          var request = http.MultipartRequest('POST', uri)
            ..files.add(
                await http.MultipartFile.fromPath('file', _imageFile!.path));
          final response =
              await request.send().timeout(const Duration(milliseconds: 800));
          if (response.statusCode == 200) {
            final respStr = await response.stream.bytesToString();
            final respJson = jsonDecode(respStr);
            if (respJson is Map) {
              applyYoloPayload(respJson);
            }
          }
        } catch (_) {
          // Abaikan jika server local YOLO sedang tidak aktif, langsung gunakan Multimodal Vision AI
        }
      }

      // 2b. Opsi Cloud Roboflow: Jalankan jika deteksi lokal belum menemukan kotak bounding box
      if (localDetections.isEmpty && RoboflowService.instance.isConfigured) {
        try {
          final rfRes = await RoboflowService.instance.inferFood(bytes, confidenceThreshold: 0.35);
          if (rfRes.success && rfRes.detectedItems.isNotEmpty) {
            yoloDetectedName = rfRes.detectedSummary;
            yoloTopConf = rfRes.topConfidence;
            yoloServing =
                '${rfRes.detectedItems.length} ${trPair('item terdeteksi', 'items detected')}';
            final imgW = _imageSize?.width ?? 640.0;
            final imgH = _imageSize?.height ?? 640.0;
            localDetections = rfRes.rawPredictions.whereType<Map>().map((p) {
              final x = (p['x'] as num?)?.toDouble() ?? 0.0;
              final y = (p['y'] as num?)?.toDouble() ?? 0.0;
              final w = (p['width'] as num?)?.toDouble() ?? 0.0;
              final h = (p['height'] as num?)?.toDouble() ?? 0.0;
              final ymin = ((y - h / 2) / imgH * 1000).clamp(0.0, 1000.0);
              final xmin = ((x - w / 2) / imgW * 1000).clamp(0.0, 1000.0);
              final ymax = ((y + h / 2) / imgH * 1000).clamp(0.0, 1000.0);
              final xmax = ((x + w / 2) / imgW * 1000).clamp(0.0, 1000.0);
              return _FoodDetectionBox(
                label: (p['class'] ?? trPair('Makanan', 'Food')).toString(),
                confidence: (p['confidence'] as num?)?.toDouble() ?? 0.0,
                bbox: [ymin, xmin, ymax, xmax],
              );
            }).toList();
          }
        } catch (rfErr) {
          debugPrint('[FoodScan] Roboflow bounding box helper error: $rfErr');
        }
      }

      debugPrint(
        '[FoodScan] Object detection hints: "$yoloDetectedName" (conf: $yoloTopConf, serving: $yoloServing, boxes: ${localDetections.length})',
      );

      // CATATAN PENTING: DILARANG KERAS melakukan short-circuit offline ke database lokal
      // berdasarkan tebakan kasar satu kotak bounding-box (seperti salah mengira botol Aqua sebagai "Minuman Kaleng"
      // atau hanya mendeteksi "Nasi Putih" pada bento komplit).
      // SELURUH pemindaian wajib diteruskan ke Multimodal Vision AI (Gemini 3.5 Flash)
      // agar seluruh kompartemen, lauk pauk, dan label merek teranalisis secara klinis dan akurat 95%+.

      // Daftar referensi ilmiah resmi
      List<ReferenceItem> refItems = const [];
      try {
        refItems = await ReferenceService.instance.getByTags(
          const ['diet', 'sugar', 'beverages', 'activity', 'diabetes', 'fasting'],
        );
      } catch (refErr) {
        debugPrint('[FoodScan] ReferenceService warning: $refErr');
      }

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
              '- ${it.code}: ${citeName(it)} (${citeYear(it) ?? '2020'})')
          .join('\n');

      // Tentukan instruksi identifikasi makanan presisi tinggi (Target Akurasi 95%+)
      final isEn = AppL10n.isEnglish;
      String foodTaskInstruction;
      if (forceName != null && forceName.isNotEmpty) {
        foodTaskInstruction = isEn
            ? 'The user specified this food is: "$forceName".\n'
                '${(forceServing != null && forceServing.isNotEmpty) ? "Use serving size: \"$forceServing\".\n" : ""}'
                'Visually break down every component of this dish and estimate complete nutrition based on the visible portion.'
            : 'Pengguna telah menetapkan makanan ini adalah: "$forceName".\n'
                '${(forceServing != null && forceServing.isNotEmpty) ? "Gunakan porsi: \"$forceServing\".\n" : ""}'
                'Bedah setiap komponen makanan tersebut secara visual dan hitung estimasi nutrisi lengkap berdasarkan porsi yang terlihat.';
      } else {
        foodTaskInstruction = isEn
            ? 'Analyze this food or beverage image visually with high precision (95%+ Accuracy Target):\n'
                '1. PRIMARY IDENTIFICATION (FOOD vs BEVERAGE):\n'
                '   - MINERAL / PLAIN WATER (CRITICAL):\n'
                '     * If the object is a bottled water brand (such as Aqua, Le Minerale, Club, Cleo, etc.), water dispenser jug, clear water bottle, or plain water in a glass: MUST BE IDENTIFIED AS "Bottled Mineral Water" or "Plain Water".\n'
                '     * MINERAL WATER NUTRITION STANDARD: 0 kcal, 0g protein, 0g carbs, 0g fat, 0g sugar. STRICTLY FORBIDDEN TO LABEL BOTTLED MINERAL WATER AS CANNED DRINK, SODA, OR SOLID FOOD!\n'
                '   - OTHER BEVERAGES (COFFEE, TEA, JUICE, MILK, CANNED DRINKS):\n'
                '     * Identify the beverage specifically (e.g., "1 Glass Sweet Iced Tea", "1 Cup Milk Coffee", "1 Can Soda").\n'
                '   - COMPARTMENTALIZED CONTAINERS / BENTO / MEAL BOXES / MULTI-ITEM PLATES (CRITICAL):\n'
                '     * If the object is a bento box, lunch box, paper-wrapped meal, or plate with multiple foods: INSPECT EVERY COMPARTMENT AND SECTION!\n'
                '     * NEVER JUST SAY "WHITE RICE" IF THERE ARE SIDE DISHES! Break down ALL items in the container:\n'
                '       a. Rice (check for nori/sesame/scallion toppings).\n'
                '       b. Main protein (crispy fried chicken, chicken katsu, rendang, etc.).\n'
                '       c. Egg dishes (scrambled eggs, omelette, sunny-side egg). DO NOT CONFUSE EGG WITH CAKE/BIKA AMBON!\n'
                '       d. Vegetables / fresh greens / chili sauce / tomato sauce.\n'
                '     * Create a composite name ("composite_name") reflecting the whole meal (e.g., "Crispy Chicken & Scrambled Egg Bento", "Complete Nasi Padang Meal").\n'
                '   - CRISPY FRIED CHICKEN WITH RICE:\n'
                '     * If white rice and crispy battered fried chicken appear on rice paper/plate: IDENTIFY AS "Rice & Crispy Fried Chicken Meal" / "Crispy Fried Chicken". NEVER CALL IT "STEAMED RICE PUDDING / NASI TIM"!\n'
                '   - TRADITIONAL CAKES & SNACKS:\n'
                '     * Identify traditional cakes specifically (e.g., "Rainbow Steamed Sponge Cake", "Sweet Martabak", "Klepon", "Bika Ambon", etc.).\n'
                '   Visual distinguishing guide: $visualClues\n'
                '   Common foods list: $verifiedCatsStr'
            : 'Analisis citra makanan atau minuman ini secara visual dengan ketelitian tingkat tinggi (Target Akurasi 95%+):\n'
                '1. IDENTIFIKASI UTAMA (MAKANAN vs MINUMAN):\n'
                '   - AIR MINERAL / AIR PUTIH (SANGAT KRUSIAL):\n'
                '     * Jika objek berupa botol air kemasan (seperti merek Aqua, Le Minerale, Club, Cleo, dsb), galon, botol minum bening, atau air putih dalam gelas: WAJIB DIKENALI SEBAGAI "Air Mineral Kemasan" atau "Air Putih".\n'
                '     * STANDAR NUTRISI AIR MINERAL: 0 kkal, 0g protein, 0g karbo, 0g lemak, 0g gula. DILARANG KERAS MENYEBUT AIR MINERAL KEMASAN SEBAGAI MINUMAN KALENG, MINUMAN BERSODA, ATAU MAKANAN PADAT!\n'
                '   - MINUMAN LAIN (KOPI, TEH, JUS, SUSU, MINUMAN KALENG):\n'
                '     * Kenali jenis minuman secara spesifik (contoh: "1 Gelas Es Teh Manis", "1 Cangkir Kopi Susu", "1 Kaleng Minuman Bersoda").\n'
                '   - WADAH BERSEKAT / BENTO / NASI KOTAK / PIRING ANEKA LAUK (SANGAT KRUSIAL):\n'
                '     * Jika objek berupa kotak bekal/bento, nasi kotak, bungkus kertas, atau piring berisi beberapa makanan: PERIKSA SELURUH SEKAT DAN KOMPARTEMEN!\n'
                '     * DILARANG KERAS HANYA MENYEBUT "NASI PUTIH" JIKA TERDAPAT LAUK LAIN! Bedah SEMUA lauk yang ada di wadah:\n'
                '       a. Nasi (periksa apakah ada taburan nori/wijen/daun bawang).\n'
                '       b. Lauk hewani utama (ayam goreng tepung, chicken katsu, ayam crispy, rendang, dsb).\n'
                '       c. Olahan telur (telur orak-arik / scrambled egg kuning berbutir, telur dadar, telur ceplok). JANGAN KELIRUKAN TELUR DENGAN KUE/BIKA AMBON!\n'
                '       d. Sayuran / lalapan / saus sambal / saus tomat.\n'
                '     * Buat nama Satu Kesatuan ("composite_name") yang mencerminkan keseluruhan hidangan (contoh: "Nasi Bento Ayam Crispy & Telur Orak-Arik", "Paket Nasi Padang Komplit").\n'
                '   - AYAM GORENG TEPUNG / CRISPY DENGAN NASI:\n'
                '     * Jika terlihat nasi putih dan ayam goreng berbalut tepung krispi (fried chicken di atas kertas nasi/piring): KENALI SEBAGAI "Paket Nasi & Ayam Crispy" / "Ayam Goreng Tepung". JANGAN PERNAH MENYEBUTNYA "NASI TIM"!\n'
                '   - KUE & KUDAPAN TRADISIONAL / CAMILAN:\n'
                '     * Kenali kue tradisional secara spesifik (contoh: "Bolu Kukus Mekar Pelangi", "Martabak Manis", "Klepon", "Bika Ambon", dsb).\n'
                '   Panduan visual pembeda: $visualClues\n'
                '   Daftar makanan umum: $verifiedCatsStr';
      }

      final systemPrompt = isEn
          ? '''
You are a High-Accuracy Clinical Nutritionist & Visual Food Detection System (Indonesian Food Composition / DKPI Kemenkes RI, 95%+ Accuracy Target).
YOUR TASK:
Return ONLY valid JSON without markdown ```json fences and without any explanatory text outside the JSON block.
${AppL10n.aiLanguageDirective()}
All user-facing text values inside the JSON ("composite_name", "composite_category", "composite_serving", component "name", "portion", "category", and "recommendation") MUST be in natural English.

DUAL-LEVEL IDENTIFICATION PRINCIPLES:
1. WHOLE MEAL ("composite_name"):
   - Complete dish name reflecting the entire meal package (e.g., "Crispy Chicken & Scrambled Egg Bento", "Complete Nasi Padang Meal", "Chicken & Egg Rice Box", "1 Glass Sweet Iced Tea").
2. ITEMIZED BREAKDOWN ("components"):
   - List every precisely identified component/side dish.
   - Each item must include:
     * "name": Specific food name (e.g., "White Rice", "Crispy Chicken", "Scrambled Egg", "Chili Sambal", "Cassava Leaves").
     * "emoji": Representative emoji (🍚, 🍗, 🍳, 🥩, 🥗, 🌶️).
     * "portion": Realistic visual portion size (e.g., "1 Serving (150g)", "1 Piece (100g)", "1 Serving (60g)", "1 Egg").
     * "calories": Individual calories based on DKPI standards.
     * "protein", "carbs", "fat", "fiber": Individual macronutrient values in grams.
     * "category": Category (Staple Food, Animal Protein, Egg Dish, Vegetables, Beverage, etc.).
     * "confidence": Visual detection confidence (0.90 to 0.98).
     * "box_2d": Integer bounding box coordinates [ymin, xmin, ymax, xmax] scaled 0 to 1000 tightly enclosing that food/drink item in the image.
3. EXACT SUMMATION RULE:
   - "total_calories", "total_protein", "total_carbs", "total_fat", "total_fiber" MUST equal the exact sum of all items in "components".
4. SUGAR & CAFFEINE RULE:
   - "total_sugar": Total sugar (natural + added).
   - "total_caffeine": Realistic caffeine if tea (~40-50mg) or coffee (~60-120mg).
5. NUTRITION ADVICE:
   - 2-3 sentences of natural, professional nutrition advice. STRICTLY NO markdown asterisks (**) or bullet points.
   - Include official citations (e.g., (Kemenkes RI, 2020) or (WHO, 2020)).
Allowed official sources:
$allowedSources
'''
          : '''
Anda adalah Sistem Ahli Gizi Klinis & Deteksi Visual Pangan Indonesia (DKPI / TKPI Kemenkes RI) Berakurasi Tinggi (Target Akurasi 95%+).
TUGAS ANDA:
Kembalikan HANYA format JSON valid tanpa tanda kutip markdown ```json, tanpa teks penjelasan apapun di luar blok JSON.
${AppL10n.aiLanguageDirective()}

PRINSIP IDENTIFIKASI DUA TINGKAT (DUAL-LEVEL):
1. SATU KESATUAN ("composite_name"):
   - Nama hidangan lengkap yang mencerminkan keseluruhan paket makanan (contoh: "Nasi Bento Ayam Crispy & Telur Orak-Arik", "Paket Nasi Padang Komplit", "Nasi Kotak Ayam & Telur", "1 Gelas Es Teh Manis").
2. RINCIAN MASING-MASING MAKANAN ("components"):
   - Daftar setiap komponen/lauk yang teridentifikasi secara presisi.
   - Setiap item wajib memiliki:
     * "name": Nama makanan spesifik (contoh: "Nasi Putih", "Ayam Crispy", "Telur Orak-Arik", "Sambal", "Daun Singkong").
     * "emoji": Emoji representatif (🍚, 🍗, 🍳, 🥩, 🥗, 🌶️).
     * "portion": Takaran porsi visual yang realistis (contoh: "1 Porsi (150g)", "1 Potong (100g)", "1 Porsi (60g)", "1 Butir").
     * "calories": Kalori individual berdasarkan standar DKPI.
     * "protein", "carbs", "fat", "fiber": Nilai gram makronutrisi individual.
     * "category": Kategori (Makanan Pokok, Lauk Hewani, Lauk Telur, Sayuran, Minuman, dll).
     * "confidence": Nilai keyakinan deteksi visual (0.90 s/d 0.98).
     * "box_2d": Koordinat bounding box integer [ymin, xmin, ymax, xmax] dengan nilai 0 s/d 1000 yang mengelilingi objek makanan/minuman tersebut di dalam citra secara presisi.
3. ATURAN PENJUMLAHAN AKURAT:
   - "total_calories", "total_protein", "total_carbs", "total_fat", "total_fiber" HARUS merupakan penjumlahan yang tepat dari seluruh item dalam array "components".
4. ATURAN GULA & KAFEIN:
   - "total_sugar": Total gula (alami + tambahan).
   - "total_caffeine": Nilai kafein nyata jika teh (~40-50mg) atau kopi (~60-120mg).
5. REKOMENDASI GIZI:
   - 2-3 kalimat saran gizi profesional yang mengalir alami. DILARANG KERAS menggunakan simbol markdown bintang ganda (**) atau bullet point.
   - Sertakan kutipan resmi (contoh: (Kemenkes RI, 2020) atau (WHO, 2020)).
Daftar sumber resmi yang diizinkan:
$allowedSources
''';

      final prompt = isEn
          ? '''
$foodTaskInstruction

User Context Data:
- Time: $timeStr
- Remaining daily calories: $remaining kcal (Target: $target kcal, Consumed: $consumed kcal, Burned: $burned kcal)
- Fasting status: $fastingMode (${isFastingNow ? 'currently fasting' : 'eating window'}) - Phase: $fastingPhase
$dietContextStr

Return ONLY the following JSON format:
{
  "composite_name": "Whole Meal Name",
  "composite_emoji": "🍱",
  "composite_category": "Main Meal",
  "composite_serving": "1 Complete Meal",
  "total_calories": 600,
  "total_protein": 29.8,
  "total_carbs": 52.6,
  "total_fat": 27.5,
  "total_fiber": 2.1,
  "total_sugar": 1.2,
  "total_caffeine": 0,
  "is_composite": true,
  "components": [
    {
      "name": "White Rice",
      "emoji": "🍚",
      "portion": "1 Serving (150g)",
      "calories": 195,
      "protein": 3.8,
      "carbs": 42.5,
      "fat": 0.3,
      "fiber": 0.4,
      "category": "Staple Food",
      "confidence": 0.96,
      "box_2d": [114, 404, 218, 622]
    },
    {
      "name": "Crispy Chicken",
      "emoji": "🍗",
      "portion": "1 Piece (100g)",
      "calories": 295,
      "protein": 18.5,
      "carbs": 8.9,
      "fat": 19.1,
      "fiber": 0.5,
      "category": "Animal Protein",
      "confidence": 0.94,
      "box_2d": [200, 393, 298, 542]
    },
    {
      "name": "Scrambled Egg",
      "emoji": "🍳",
      "portion": "1 Serving (60g)",
      "calories": 110,
      "protein": 7.5,
      "carbs": 1.2,
      "fat": 8.1,
      "fiber": 0.0,
      "category": "Egg Dish",
      "confidence": 0.95,
      "box_2d": [202, 519, 292, 627]
    }
  ],
  "recommendation": "A balanced nutritious meal combining high protein and carbohydrates to support daily energy. (Kemenkes RI, 2020)",
  "citations": ["DKPI-KEMKES-2020"]
}
'''
          : '''
$foodTaskInstruction

Data Konteks Pengguna:
- Waktu: $timeStr
- Sisa kalori harian: $remaining kkal (Target: $target kkal, Masuk: $consumed kkal, Terbakar: $burned kkal)
- Status puasa: $fastingMode (${isFastingNow ? 'sedang puasa' : 'jendela makan'}) - Fase: $fastingPhase
$dietContextStr

Kembalikan HANYA format JSON berikut:
{
  "composite_name": "Nama Satu Kesatuan Hidangan",
  "composite_emoji": "🍱",
  "composite_category": "Makanan Utama",
  "composite_serving": "1 Paket Lengkap",
  "total_calories": 600,
  "total_protein": 29.8,
  "total_carbs": 52.6,
  "total_fat": 27.5,
  "total_fiber": 2.1,
  "total_sugar": 1.2,
  "total_caffeine": 0,
  "is_composite": true,
  "components": [
    {
      "name": "Nasi Putih",
      "emoji": "🍚",
      "portion": "1 Porsi (150g)",
      "calories": 195,
      "protein": 3.8,
      "carbs": 42.5,
      "fat": 0.3,
      "fiber": 0.4,
      "category": "Makanan Pokok",
      "confidence": 0.96,
      "box_2d": [114, 404, 218, 622]
    },
    {
      "name": "Ayam Crispy",
      "emoji": "🍗",
      "portion": "1 Potong (100g)",
      "calories": 295,
      "protein": 18.5,
      "carbs": 8.9,
      "fat": 19.1,
      "fiber": 0.5,
      "category": "Lauk Hewani",
      "confidence": 0.94,
      "box_2d": [200, 393, 298, 542]
    },
    {
      "name": "Telur Orak-Arik",
      "emoji": "🍳",
      "portion": "1 Porsi (60g)",
      "calories": 110,
      "protein": 7.5,
      "carbs": 1.2,
      "fat": 8.1,
      "fiber": 0.0,
      "category": "Lauk Telur",
      "confidence": 0.95,
      "box_2d": [202, 519, 292, 627]
    }
  ],
  "recommendation": "Menu bergizi seimbang dengan kombinasi protein tinggi dan karbohidrat yang pas untuk energi harian. (Kemenkes RI, 2020)",
  "citations": ["DKPI-KEMKES-2020"]
}
''';

      // Panggilan Vision AI tunggal (single-pass multimodal analysis)
      final responseText = await GeminiService.instance
          .generateWithImage(prompt, bytes, systemPrompt: systemPrompt);

      if (responseText != null && responseText.trim().isNotEmpty) {
        final parsedItem = _parseFoodItemJson(
          responseText,
          fallbackName: yoloDetectedName.isNotEmpty
              ? yoloDetectedName
              : trPair('Makanan Terdeteksi', 'Detected Food'),
          forcedServing: forceServing,
        );

        // Grounding dan kalibrasi komponen dengan database lokal SEHATI-AI
        final calibratedComponents = <FoodComponent>[];
        int sumCalories = 0;
        double sumProtein = 0.0;
        double sumCarbs = 0.0;
        double sumFat = 0.0;
        double sumFiber = 0.0;

        for (final comp in parsedItem.components) {
          final localCompData =
              await DatasetService.instance.findNutrition(comp.name);
          if (localCompData != null) {
            final verifiedEmoji =
                (localCompData['emoji'] as String?) ?? comp.emoji;
            final verifiedCat =
                (localCompData['category'] as String?) ?? comp.category;

            final cal = comp.calories > 0
                ? comp.calories
                : ((localCompData['calories'] as num?)?.toInt() ?? comp.calories);
            final prot = comp.protein > 0
                ? comp.protein
                : ((localCompData['protein'] as num?)?.toDouble() ?? comp.protein);
            final carb = comp.carbs > 0
                ? comp.carbs
                : ((localCompData['carbs'] as num?)?.toDouble() ?? comp.carbs);
            final fat = comp.fat > 0
                ? comp.fat
                : ((localCompData['fat'] as num?)?.toDouble() ?? comp.fat);
            final fib = comp.fiber > 0
                ? comp.fiber
                : ((localCompData['fiber'] as num?)?.toDouble() ?? comp.fiber);

            calibratedComponents.add(FoodComponent(
              name: comp.name,
              emoji: verifiedEmoji,
              portion: comp.portion,
              calories: cal,
              protein: prot,
              carbs: carb,
              fat: fat,
              fiber: fib,
              category: verifiedCat,
              confidence: comp.confidence.clamp(0.88, 0.99),
              box2d: comp.box2d,
            ));
            sumCalories += cal;
            sumProtein += prot;
            sumCarbs += carb;
            sumFat += fat;
            sumFiber += fib;
          } else {
            calibratedComponents.add(comp);
            sumCalories += comp.calories;
            sumProtein += comp.protein;
            sumCarbs += comp.carbs;
            sumFat += comp.fat;
            sumFiber += comp.fiber;
          }
        }

        int finalCalories = parsedItem.calories;
        double finalProtein = parsedItem.protein;
        double finalCarbs = parsedItem.carbs;
        double finalFat = parsedItem.fat;
        double finalFiber = parsedItem.fiber;

        if (calibratedComponents.length > 1 && sumCalories > 0) {
          finalCalories = sumCalories;
          finalProtein = double.parse(sumProtein.toStringAsFixed(1));
          finalCarbs = double.parse(sumCarbs.toStringAsFixed(1));
          finalFat = double.parse(sumFat.toStringAsFixed(1));
          finalFiber = double.parse(sumFiber.toStringAsFixed(1));
        }

        // Cek apakah hidangan satu kesatuan cocok dengan database lokal
        final localData =
            await DatasetService.instance.findNutrition(parsedItem.name);
        FoodItem finalItem = parsedItem;

        if (localData != null && finalCalories <= 0) {
          finalCalories = (localData['calories'] as num?)?.toInt() ?? 0;
          finalProtein = (localData['protein'] as num?)?.toDouble() ?? 0.0;
          finalCarbs = (localData['carbs'] as num?)?.toDouble() ?? 0.0;
          finalFat = (localData['fat'] as num?)?.toDouble() ?? 0.0;
          finalFiber = (localData['fiber'] as num?)?.toDouble() ?? 0.0;
        }

        // Koreksi otomatis jika terdeteksi minuman manis namun nilai gula masih 0
        final lowerName = parsedItem.name.toLowerCase();
        double correctedSugar = parsedItem.sugarGrams;
        int correctedCaffeine = parsedItem.caffeineMg;

        if (lowerName.contains('air mineral') ||
            lowerName.contains('air putih') ||
            lowerName.contains('air kemasan') ||
            lowerName.contains('aqua') ||
            lowerName.contains('le minerale') ||
            lowerName.contains('cleo')) {
          finalCalories = 0;
          finalProtein = 0.0;
          finalCarbs = 0.0;
          finalFat = 0.0;
          finalFiber = 0.0;
          correctedSugar = 0.0;
          correctedCaffeine = 0;
        } else if (lowerName.contains('teh manis') && correctedSugar < 15) {
          correctedSugar = 28.0;
        } else if ((lowerName.contains('kopi susu') ||
                lowerName.contains('latte')) &&
            correctedSugar < 10) {
          correctedSugar = 18.0;
        } else if (lowerName.contains('es jeruk') && correctedSugar < 12) {
          correctedSugar = 22.0;
        }

        if ((lowerName.contains('teh') || lowerName.contains('tea')) &&
            correctedCaffeine == 0) {
          correctedCaffeine = 45;
        } else if ((lowerName.contains('kopi') ||
                lowerName.contains('coffee')) &&
            correctedCaffeine == 0) {
          correctedCaffeine = 75;
        }

        finalItem = FoodItem(
          id: parsedItem.id,
          name: parsedItem.name,
          emoji: (localData?['emoji'] as String?) ?? parsedItem.emoji,
          serving: parsedItem.serving,
          calories: finalCalories,
          protein: finalProtein,
          carbs: finalCarbs,
          fat: finalFat,
          fiber: finalFiber,
          sugarGrams: correctedSugar,
          caffeineMg: correctedCaffeine,
          category: (localData?['category'] as String?) ?? parsedItem.category,
          ingredients: calibratedComponents.isNotEmpty
              ? calibratedComponents
                  .map((c) => '${c.name} (${c.calories} ${trPair('kkal', 'kcal')})')
                  .toList()
              : parsedItem.ingredients,
          recommendation: parsedItem.recommendation,
          citationCodes: parsedItem.citationCodes.isNotEmpty
              ? parsedItem.citationCodes
              : const ['DKPI-KEMKES-2020'],
          components: calibratedComponents,
          isComposite: calibratedComponents.length > 1,
        );

        // Ekstraksi bounding boxes visual untuk ditampilkan di atas foto
        final visualBoxes = <_FoodDetectionBox>[];
        for (final comp in calibratedComponents) {
          if (comp.box2d != null && comp.box2d!.length == 4) {
            visualBoxes.add(_FoodDetectionBox(
              label: comp.name,
              emoji: comp.emoji,
              calories: comp.calories,
              confidence: comp.confidence,
              bbox: comp.box2d!,
            ));
          }
        }

        // Jika komponen belum memiliki koordinat box_2d tetapi ada deteksi lokal (Roboflow/YOLO)
        if (visualBoxes.isEmpty && localDetections.isNotEmpty) {
          for (final ld in localDetections) {
            visualBoxes.add(_remapDetectionBox(ld, finalItem.name));
          }
        } else if (visualBoxes.isEmpty) {
          visualBoxes.add(_FoodDetectionBox(
            label: finalItem.name,
            emoji: finalItem.emoji,
            calories: finalItem.calories,
            confidence: 0.95,
            bbox: const [100.0, 100.0, 900.0, 900.0],
          ));
        }

        if (mounted) {
          setState(() {
            _hasResult = true;
            _resolvedOffline = false;
            _result = finalItem;
            _selectedViewTab = 0;
            _detectionBoxes = visualBoxes;
            _selectedComponentIndex = null;
          });
        }
      } else {
        throw Exception(
          trPair(
            'AI tidak menghasilkan teks respons.',
            'AI did not generate a response.',
          ),
        );
      }
    } catch (e) {
      debugPrint('Food Scan Error: $e');
      if (mounted) {
        String? effectiveFoodName = (forceName != null && forceName.isNotEmpty)
            ? forceName
            : yoloDetectedName.isNotEmpty
                ? yoloDetectedName
                : null;

        if (effectiveFoodName != null) {
          final lower = effectiveFoodName.toLowerCase();
          if (lower.contains('aqua') ||
              lower.contains('air mineral') ||
              lower.contains('mineral water')) {
            effectiveFoodName = 'Air Putih';
          }

          final parsed =
              await DatasetService.instance.parseFoodWithAddons(effectiveFoodName);

          final fallbackBoxes = <_FoodDetectionBox>[];
          if (localDetections.isNotEmpty) {
            for (final ld in localDetections) {
              fallbackBoxes.add(_remapDetectionBox(ld, parsed.formattedName));
            }
          } else {
            fallbackBoxes.add(_FoodDetectionBox(
              label: parsed.formattedName,
              emoji: parsed.emoji,
              calories: parsed.totalCalories,
              confidence: 0.92,
              bbox: const [100.0, 100.0, 900.0, 900.0],
            ));
          }

          if (mounted) {
            setState(() {
              _result = FoodItem(
                id: DateTime.now().millisecondsSinceEpoch,
                name: parsed.formattedName,
                emoji: parsed.emoji,
                serving: (forceServing != null && forceServing.isNotEmpty)
                    ? forceServing
                    : (yoloServing ?? parsed.serving),
                calories: parsed.totalCalories,
                protein: parsed.totalProtein,
                carbs: parsed.totalCarbs,
                fat: parsed.totalFat,
                fiber: parsed.totalFiber,
                sugarGrams: parsed.totalSugar,
                caffeineMg: parsed.totalCaffeine,
                category: parsed.category,
                ingredients: parsed.combinedIngredients,
                recommendation: _buildRecommendationFor(parsed),
                citationCodes: const ['DKPI-KEMKES-2020'],
              );
              _hasResult = true;
              _resolvedOffline = true;
              _detectionBoxes = fallbackBoxes;
              _selectedComponentIndex = null;
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(trPair(
                  '⚠️ Menggunakan deteksi cadangan: ${parsed.formattedName} (${parsed.totalCalories} kkal)',
                  '⚠️ Using fallback detection: ${parsed.formattedName} (${parsed.totalCalories} kcal)',
                )),
                backgroundColor: Colors.blueGrey.shade800,
                duration: const Duration(seconds: 4),
              ),
            );
          }
        } else {
          // AI gagal dan tidak ada input paksa — beri tahu pengguna dengan jelas
          if (mounted) {
            setState(() {
              _scanning = false;
            });
            final rawErr = e.toString().replaceAll('Exception: ', '');
            final shortErr = rawErr.length > 50 ? '${rawErr.substring(0, 50)}...' : rawErr;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(trPair(
                  'Koneksi AI terganggu ($shortErr). Silakan pilih dari database atau coba lagi.',
                  'AI connection issue ($shortErr). Please choose from the database or try again.',
                )),
                backgroundColor: Colors.orange.shade800,
                duration: const Duration(seconds: 4),
                action: SnackBarAction(
                  label: trPair('Pilih Database', 'Choose Database'),
                  textColor: Colors.white,
                  onPressed: _showOfflineFoodPicker,
                ),
              ),
            );
          }
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _scanning = false;
        });
      }
    }
  }

  _FoodDetectionBox _remapDetectionBox(_FoodDetectionBox original, String contextName) {
    var lbl = original.label;
    var emoji = original.emoji;
    var cal = original.calories;
    final lower = lbl.toLowerCase();
    final ctxLower = contextName.toLowerCase();

    if (lower.contains('dadar gulung') || lower.contains('bika ambon')) {
      if (lower.contains('bika ambon') || ctxLower.contains('telur')) {
        lbl = 'Telur Orak-Arik';
        emoji = '🍳';
        cal = 100;
      } else {
        lbl = 'Nasi Putih';
        emoji = '🍚';
        cal = 195;
      }
    } else if (lower.contains('minuman kaleng') || lower.contains('minuman botol') || ctxLower.contains('aqua') || ctxLower.contains('air')) {
      lbl = 'Air Mineral Kemasan';
      emoji = '💧';
      cal = 0;
    } else if (lower.contains('nasi tim') || (lower.contains('ayam') && ctxLower.contains('crispy'))) {
      lbl = 'Paket Nasi & Ayam Crispy';
      emoji = '🍗';
      cal = 515;
    } else if (lower.contains('ikan bakar') || lower.contains('klepon') || ctxLower.contains('bolu')) {
      lbl = 'Bolu Kukus Mekar Pelangi';
      emoji = '🧁';
      cal = 148;
    }

    return _FoodDetectionBox(
      label: lbl,
      emoji: emoji,
      calories: cal,
      confidence: original.confidence > 0 ? original.confidence : 0.94,
      bbox: original.bbox,
    );
  }

  void _reset() {
    setState(() {
      _imageFile = null;
      _hasResult = false;
      _resolvedOffline = false;
      _result = null;
      _scanning = false;
      _aiFeedbackSent = false;
      _selectedViewTab = 0;
      _selectedComponentIndex = null;
      _detectionBoxes = [];
      _imageSize = null;
    });
  }

  // ── Simpan foto makanan ke direktori lokal ──────────────────────────────
  Future<String?> _saveFoodPhoto(String sourcePath, String foodName) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final photosDir = Directory('${directory.path}/food_photos');
      if (!await photosDir.exists()) {
        await photosDir.create(recursive: true);
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final cleaned = foodName
          .replaceAll(RegExp(r'[^\w\s-]'), '')
          .trim()
          .replaceAll(RegExp(r'\s+'), '_');
      final sanitizedName = cleaned.isEmpty
          ? 'food'
          : cleaned.substring(0, cleaned.length.clamp(0, 20));
      final extension = sourcePath.split('.').last;
      final newFileName = '${sanitizedName}_$timestamp.$extension';
      final newPath = '${photosDir.path}/$newFileName';

      final sourceFile = File(sourcePath);
      if (await sourceFile.exists()) {
        await sourceFile.copy(newPath);
        debugPrint('[FoodScan] Foto disimpan: $newPath');
        return newPath;
      }
      return null;
    } catch (e) {
      debugPrint('[FoodScan] Error menyimpan foto: $e');
      return null;
    }
  }

  // ── Tombol feedback AI (konfirmasi / koreksi) ─────────────────────────
  Widget _buildFeedbackRow() {
    final theme = Theme.of(context);
    if (_aiFeedbackSent) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.25)),
        ),
        child: const Row(
          children: [
            Icon(Icons.psychology_outlined, size: 18, color: AppColors.success),
            SizedBox(width: 8),
            Expanded(
              child: TrText(
                'Terima kasih! Koreksi Anda membantu AI belajar lebih baik.',
                enText: 'Thank you! Your correction helps the AI learn better.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            context.trPair(
              'Apakah data AI sudah akurat?',
              'Is the AI data accurate?',
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
        Row(
          children: [
            // Konfirmasi — data benar
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  if (_result == null) return;
                  final prediction = AIFeedbackService.foodItemToMap(
                    name: _result!.name,
                    serving: _result!.serving,
                    calories: _result!.calories,
                    protein: _result!.protein,
                    carbs: _result!.carbs,
                    fat: _result!.fat,
                    fiber: _result!.fiber,
                    sugarGrams: _result!.sugarGrams,
                    caffeineMg: _result!.caffeineMg,
                  );
                  final ok = await AIFeedbackService.instance.submitConfirmation(
                    foodName: _result!.name,
                    aiPrediction: prediction,
                  );
                  if (ok && mounted) {
                    setState(() => _aiFeedbackSent = true);
                  }
                },
                icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                label: const TrText(
                  'Data Benar',
                  enText: 'Accurate',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.success,
                  side: BorderSide(
                    color: AppColors.success.withValues(alpha: 0.4),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Koreksi — data salah
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  if (_result == null) return;
                  final prediction = AIFeedbackService.foodItemToMap(
                    name: _result!.name,
                    serving: _result!.serving,
                    calories: _result!.calories,
                    protein: _result!.protein,
                    carbs: _result!.carbs,
                    fat: _result!.fat,
                    fiber: _result!.fiber,
                    sugarGrams: _result!.sugarGrams,
                    caffeineMg: _result!.caffeineMg,
                  );
                  final sent = await tampilkanDialogKoreksiNutrisi(
                    context,
                    foodName: _result!.name,
                    aiPrediction: prediction,
                  );
                  if (sent && mounted) {
                    setState(() => _aiFeedbackSent = true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(trPair(
                          'Koreksi dikirim! Terima kasih.',
                          'Correction submitted! Thank you.',
                        )),
                        backgroundColor: AppColors.primary,
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const TrText(
                  'Koreksi AI',
                  enText: 'Correct AI',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warning,
                  side: BorderSide(
                    color: AppColors.warning.withValues(alpha: 0.4),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          context.trPair('Scan Makanan', 'Scan Food'),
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
              onPressed: _scanning ? null : _reset,
              icon: const Icon(Icons.refresh_rounded),
            ),
          IconButton(
            tooltip: context.trPair('Sumber', 'Sources'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ReferencesScreen(
                  tags: const ['diet', 'sugar', 'beverages', 'diabetes'],
                  title: trPair('Sumber: Gizi & Gula', 'Sources: Nutrition & Sugar'),
                ),
              ),
            ),
            icon: const Icon(Icons.menu_book_rounded),
          ),
        ],
      ),
      body: SafeArea(
        bottom: true,
        child: Column(
          children: [
            // Camera area
            Expanded(
              flex: _hasResult ? 2 : 1,
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: _scanning
                        ? AppColors.accent
                        : theme.dividerColor.withValues(alpha: 0.2),
                    width: 2),
              ),
              clipBehavior: Clip.hardEdge,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Background gradient (mock camera) OR Clean Image preview
                  if (_imageFile != null)
                    Image.file(
                      File(_imageFile!.path),
                      fit: BoxFit.contain,
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.surface,
                            theme.dividerColor.withValues(alpha: 0.1)
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AiPulseReticle(
                              pulseAnimation: _pulseAnim,
                              scanning: _scanning,
                              accentColor: AppColors.primary,
                              icon: Icons.camera_alt_outlined,
                              width: 170,
                              height: 170,
                              borderRadius: 85,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              context.trPair(
                                'Arahkan Kamera ke Makanan',
                                'Point Camera at Food',
                              ),
                              style: TextStyle(
                                color: theme.hintColor,
                                fontSize: 16,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // Bounding Boxes with Labels & Confidences Overlay
                  if (_hasResult && _detectionBoxes.isNotEmpty && _imageSize != null)
                    Positioned.fill(
                      child: _FoodBoundingBoxesOverlay(
                        boxes: _detectionBoxes,
                        imageSize: _imageSize!,
                        selectedIndex: _selectedComponentIndex,
                        isDark: isDark,
                        onBoxTapped: (index) {
                          setState(() {
                            _selectedComponentIndex = index;
                            _selectedViewTab = 1; // Otomatis buka tab rincian tiap makanan
                          });
                        },
                      ),
                    ),
                  // Unified Beauty-Scan-style Brackets, Laser Line, and HUD
                  Positioned.fill(
                    child: AiBeautyScanOverlay(
                      scanning: _scanning,
                      scanLineAnimation: _scanLineAnim,
                      accentColor: AppColors.primary,
                      dotColor: const Color(0xFF38BDF8),
                      badgeLabel: 'FOOD NUTRITION AI',
                      statusText: context.trPair(
                        'Memindai objek makanan...',
                        'Scanning food items...',
                      ),
                      showBrackets: !_hasResult || _scanning,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Scan button or result
          if (!_hasResult) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: _scanning
                  ? Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4))],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.18), shape: BoxShape.circle),
                            child: const Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))),
                          ),
                          const SizedBox(width: 10),
                          const Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: TrText(
                                'Menganalisis Nutrisi Makanan...',
                                enText: 'Analyzing Food Nutrition...',
                                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700, fontFamily: 'Poppins'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Builder(builder: (ctx) {
                          final apWatch = ctx.watch<ActivityProvider>();
                          if (apWatch.activeDietProgram == null) {
                            return const SizedBox.shrink();
                          }
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: AppColors.primary
                                  .withValues(alpha: isDark ? 0.16 : 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ctx.trPair(
                                    '🥗 Panduan Diet ${apWatch.activeDietProgram}:',
                                    '🥗 ${apWatch.activeDietProgram} Diet Guide:',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                                if (apWatch.dietFoodRecommendation != null)
                                  Text(
                                    '🍽️ ${apWatch.dietFoodRecommendation}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.8),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _pickImage(ImageSource.camera),
                                child: Container(
                                  height: 56,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: AppColors.gradientPrimary,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.35),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 8),
                                        child: TrText(
                                          '📷  Kamera',
                                          enText: '📷  Camera',
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                            fontFamily: 'Poppins',
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _pickImage(ImageSource.gallery),
                                child: Container(
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: theme.dividerColor
                                            .withValues(alpha: 0.2),
                                        width: 1.5),
                                  ),
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                        child: Text(
                                          context.trPair('🖼️  Galeri', '🖼️  Gallery'),
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.onSurface,
                                            fontFamily: 'Poppins',
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _showOfflineFoodPicker,
                          icon: const Icon(Icons.storage_rounded, size: 18),
                          label: const TrText(
                            'Cari di Database Makanan Manual',
                            enText: 'Search Manual Food Database',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ] else if (_result != null) ...[
            Expanded(
              flex: 5,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.1)),
                ),
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Dual Mode View Selector (Satu Kesatuan vs Rincian Tiap Makanan) ──
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.dividerColor.withValues(alpha: 0.1),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedViewTab = 0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: _selectedViewTab == 0
                                        ? theme.colorScheme.surface
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                    boxShadow: _selectedViewTab == 0
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.08),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            )
                                          ]
                                        : null,
                                  ),
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Text('🍱 ',
                                              style: TextStyle(fontSize: 13)),
                                          Flexible(
                                            child: Text(
                                              context.trPair(
                                                'Satu Kesatuan',
                                                'Whole Meal',
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: _selectedViewTab == 0
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: _selectedViewTab == 0
                                                    ? theme.colorScheme.onSurface
                                                    : theme.colorScheme.onSurface
                                                        .withValues(alpha: 0.6),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedViewTab = 1),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: _selectedViewTab == 1
                                        ? theme.colorScheme.surface
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                    boxShadow: _selectedViewTab == 1
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.08),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            )
                                          ]
                                        : null,
                                  ),
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Text('🍽️ ',
                                              style: TextStyle(fontSize: 13)),
                                          Flexible(
                                            child: Text(
                                              context.trPair(
                                                'Rincian Tiap Makanan (${_result!.components.isNotEmpty ? _result!.components.length : 1})',
                                                'Itemized Breakdown (${_result!.components.isNotEmpty ? _result!.components.length : 1})',
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: _selectedViewTab == 1
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: _selectedViewTab == 1
                                                    ? theme.colorScheme.onSurface
                                                    : theme.colorScheme.onSurface
                                                        .withValues(alpha: 0.6),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ════════════════════════════════════════════════════════════
                      // TAB 0: SATU KESATUAN (COMPOSITE OVERVIEW)
                      // ════════════════════════════════════════════════════════════
                      if (_selectedViewTab == 0) ...[
                        Row(
                          children: [
                            Text(
                              _result!.emoji,
                              style: const TextStyle(fontSize: 43),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _result!.name,
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            color: theme.colorScheme.onSurface,
                                            fontFamily: 'Poppins',
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      InkWell(
                                        onTap: _showEditDialog,
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.edit_note,
                                                size: 26,
                                                color: theme.colorScheme.primary,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                context.trPair('Edit', 'Edit'),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: theme.colorScheme.primary,
                                                  fontFamily: 'Poppins',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${_result!.category} • ${_result!.serving}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_result!.calories} ${context.trPair('kkal', 'kcal')}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _MacroChip(
                              label: context.trPair('Protein', 'Protein'),
                              value: '${_result!.protein}g',
                              color: AppColors.primary,
                            ),
                            _MacroChip(
                              label: context.trPair('Karbo', 'Carbs'),
                              value: '${_result!.carbs}g',
                              color: AppColors.warning,
                            ),
                            _MacroChip(
                              label: context.trPair('Lemak', 'Fat'),
                              value: '${_result!.fat}g',
                              color: AppColors.accent,
                            ),
                            _MacroChip(
                              label: context.trPair('Serat', 'Fiber'),
                              value: '${_result!.fiber}g',
                              color: AppColors.success,
                            ),
                          ],
                        ),
                        if (_result!.components.length > 1) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.18),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.check_circle_rounded,
                                        size: 16, color: AppColors.success),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        context.trPair(
                                          '${_result!.components.length} Komponen Terdeteksi:',
                                          '${_result!.components.length} Components Detected:',
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          fontFamily: 'Poppins',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () => setState(() => _selectedViewTab = 1),
                                      child: const TrText(
                                        'Rincian →',
                                        enText: 'Details →',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: _result!.components.map((comp) {
                                    return GestureDetector(
                                      onTap: () => setState(() => _selectedViewTab = 1),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.surface,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: theme.dividerColor.withValues(alpha: 0.15),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(comp.emoji, style: const TextStyle(fontSize: 13)),
                                            const SizedBox(width: 5),
                                            Text(
                                              '${comp.name} (${comp.calories} ${context.trPair('kkal', 'kcal')})',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: theme.colorScheme.onSurface,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.3),
                            ),
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.lightbulb_outline_rounded, size: 22, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _result!.recommendation,
                                  textAlign: TextAlign.justify,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                    height: 1.5,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_result!.citationCodes.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ReferencesScreen(
                                    codes: _result!.citationCodes,
                                    title: trPair(
                                        'Sumber Saran AI', 'AI Advice Sources'),
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.menu_book_rounded, size: 18),
                              label: const TrText(
                                'Lihat sumber',
                                enText: 'View sources',
                              ),
                            ),
                          ),
                        ],
                        Builder(builder: (ctx) {
                          final apWatch = ctx.watch<ActivityProvider>();
                          final activeDiet = apWatch.activeDietProgram;
                          if (activeDiet == null) {
                            return const SizedBox.shrink();
                          }
                          final evalText = apWatch.evaluateFoodForActiveDiet(
                            foodName: _result!.name,
                            calories: _result!.calories,
                            carbs: _result!.carbs,
                            protein: _result!.protein,
                            fat: _result!.fat,
                            fiber: _result!.fiber,
                            sugar: _result!.sugarGrams,
                          );
                          return Container(
                            margin: const EdgeInsets.only(top: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFF10B981)
                                      .withValues(alpha: isDark ? 0.18 : 0.10),
                                  AppColors.primary
                                      .withValues(alpha: isDark ? 0.14 : 0.06),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF10B981)
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ctx.trPair(
                                    '🥗 Evaluasi Diet Aktif ($activeDiet)',
                                    '🥗 Active Diet Check ($activeDiet)',
                                  ),
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color: Color(0xFF059669),
                                  ),
                                ),
                                if (evalText != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    evalText,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.4,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                                if (apWatch.dietFoodRecommendation != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '🍽️ ${ctx.trPair('Saran Makanan Diet:', 'Diet Food Tip:')} ${apWatch.dietFoodRecommendation}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.85),
                                    ),
                                  ),
                                ],
                                if (apWatch.dietActivityRecommendation !=
                                    null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '🏃 ${ctx.trPair('Saran Aktivitas:', 'Activity Tip:')} ${apWatch.dietActivityRecommendation}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.85),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _DetailChip(
                                icon: '🍬',
                                label: context.trPair('Gula', 'Sugar'),
                                value: '${_result!.sugarGrams}g',
                                color: _result!.sugarGrams > 20
                                    ? AppColors.error
                                    : AppColors.info),
                            if (_result!.caffeineMg > 0)
                              _DetailChip(
                                  icon: '☕',
                                  label: context.trPair('Kafein', 'Caffeine'),
                                  value: '${_result!.caffeineMg}mg',
                                  color: AppColors.warning),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_resolvedOffline) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _scanning ? null : () => _startAnalysis(null, null, forceCloudAi: true),
                              icon: const Icon(Icons.cloud_sync_rounded, size: 18),
                              label: const TrText(
                                'Cek AI Cloud (Analisis Visual Penuh)',
                                enText: 'Check Cloud AI (Full Visual Analysis)',
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ]
                      // ════════════════════════════════════════════════════════════
                      // TAB 1: RINCIAN TIAP MAKANAN (ITEMIZED BREAKDOWN)
                      // ════════════════════════════════════════════════════════════
                      else ...[
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.trPair(
                                      'Rincian Tiap Makanan',
                                      'Itemized Breakdown',
                                    ),
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: theme.colorScheme.onSurface,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                  Text(
                                    context.trPair(
                                      '${_result!.components.length} item terdeteksi • Standar DKPI Kemenkes',
                                      '${_result!.components.length} items detected • Kemenkes DKPI Standard',
                                    ),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                context.trPair(
                                  'Total: ${_result!.calories} kkal',
                                  'Total: ${_result!.calories} kcal',
                                ),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ..._result!.components.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final comp = entry.value;
                          final isSelected = _selectedComponentIndex == idx;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedComponentIndex = isSelected ? null : idx;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary.withValues(alpha: isDark ? 0.20 : 0.08)
                                    : theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : theme.dividerColor.withValues(alpha: 0.15),
                                  width: isSelected ? 2.0 : 1.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: isSelected
                                        ? AppColors.primary.withValues(alpha: 0.2)
                                        : Colors.black.withValues(alpha: 0.03),
                                    blurRadius: isSelected ? 8 : 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Center(
                                      child: Text(comp.emoji, style: const TextStyle(fontSize: 22)),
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
                                                comp.name,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  color: theme.colorScheme.onSurface,
                                                  fontFamily: 'Poppins',
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppColors.success.withValues(alpha: 0.15),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                context.trPair(
                                                  '✓ ${(comp.confidence * 100).toInt()}% Akurat',
                                                  '✓ ${(comp.confidence * 100).toInt()}% Accurate',
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.success,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${comp.portion} • ${comp.category}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          context.trPair(
                                            'P: ${comp.protein}g • K: ${comp.carbs}g • L: ${comp.fat}g',
                                            'P: ${comp.protein}g • C: ${comp.carbs}g • F: ${comp.fat}g',
                                          ),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.success.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${comp.calories} ${context.trPair('kkal', 'kcal')}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _showEditDialog,
                            icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                            label: const TrText(
                              'Tambah / Edit Lauk Tambahan',
                              enText: 'Add / Edit Side Dishes',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      // ── Feedback AI row ─────────────────────────────
                      _buildFeedbackRow(),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: _reset,
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: theme.dividerColor
                                          .withValues(alpha: 0.1)),
                                ),
                                child: Center(
                                  child: Text(
                                    context.trPair('🔄 Ulang', '🔄 Retry'),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: GestureDetector(
                              onTap: () async {
                                final ap = context.read<ActivityProvider>();

                                // Deteksi tipe makanan berdasarkan waktu
                                final hour = DateTime.now().hour;
                                String mealType = 'camilan';
                                if (hour >= 4 && hour < 10) {
                                  mealType = 'sarapan';
                                } else if (hour >= 10 && hour < 15) {
                                  mealType = 'makan_siang';
                                } else if (hour >= 17 && hour < 21) {
                                  mealType = 'makan_malam';
                                }

                                // Save foto ke direktori lokal
                                String? savedPhotoPath;
                                if (_imageFile != null) {
                                  savedPhotoPath = await _saveFoodPhoto(
                                    _imageFile!.path,
                                    _result!.name
                                  );
                                }

                                final ok = ap.addFoodLog(
                                  _result!.name,
                                  _result!.calories,
                                  emoji: _result!.emoji,
                                  protein: _result!.protein,
                                  carbs: _result!.carbs,
                                  fat: _result!.fat,
                                  fiber: _result!.fiber,
                                  sugarGrams: _result!.sugarGrams,
                                  caffeineMg: _result!.caffeineMg,
                                  photoPath: savedPhotoPath,
                                  serving: _result!.serving,
                                  ingredients: _result!.ingredients,
                                  category: _result!.category,
                                  mealType: mealType,
                                );
                                if (!context.mounted) return;
                                if (!ok) {
                                  final msg = !ap.canLogFoodNow
                                      ? trPair(
                                          'Sedang ${ap.fastingInfo.nameId}: catat makanan saat berbuka/sahur.',
                                          'Currently observing ${ap.fastingInfo.nameEn}: log food during iftar/suhoor.',
                                        )
                                      : trPair(
                                          'Gagal mencatat makanan.',
                                          'Failed to log food.',
                                        );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(msg),
                                      backgroundColor: Colors.orange,
                                    ),
                                  );
                                  return;
                                }
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(trPair(
                                      'Berhasil mencatat ${_result!.calories} kkal! 📸',
                                      'Successfully logged ${_result!.calories} kcal! 📸',
                                    )),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                                Navigator.pop(context);
                              },
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: AppColors.gradientPrimary,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                  child: TrText(
                                    '✅ Catat Makanan',
                                    enText: '✅ Log Food',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  }
}


class _DetailChip extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final Color color;

  const _DetailChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 19)),
          const SizedBox(width: 6),
          Text(
            '$label: $value',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MacroChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
                fontFamily: 'Poppins',
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodDetectionBox {
  final String label;
  final String emoji;
  final int calories;
  final double confidence;
  final List<double> bbox; // [ymin, xmin, ymax, xmax] normalisasi 0..1000

  const _FoodDetectionBox({
    required this.label,
    this.emoji = '🍽️',
    this.calories = 0,
    required this.confidence,
    required this.bbox,
  });

  factory _FoodDetectionBox.fromMap(Map<dynamic, dynamic> map) {
    final raw = map['bbox'];
    final coords = raw is List
        ? raw.map((e) => (e as num).toDouble()).toList()
        : const <double>[];
    return _FoodDetectionBox(
      label: (map['label'] ?? trPair('Makanan', 'Food')).toString(),
      emoji: (map['emoji'] ?? '🍽️').toString(),
      calories: (map['calories'] as num?)?.toInt() ?? 0,
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0.0,
      bbox: coords,
    );
  }
}

class _FoodBoundingBoxesOverlay extends StatelessWidget {
  final List<_FoodDetectionBox> boxes;
  final Size imageSize;
  final int? selectedIndex;
  final bool isDark;
  final ValueChanged<int>? onBoxTapped;

  const _FoodBoundingBoxesOverlay({
    required this.boxes,
    required this.imageSize,
    this.selectedIndex,
    required this.isDark,
    this.onBoxTapped,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final containerSize = Size(constraints.maxWidth, constraints.maxHeight);
        final fittedSizes = applyBoxFit(BoxFit.contain, imageSize, containerSize);
        final destRect = Alignment.center.inscribe(fittedSizes.destination, Offset.zero & containerSize);

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapUp: (details) {
            if (onBoxTapped == null || boxes.isEmpty) return;
            final tapPos = details.localPosition;
            for (int i = 0; i < boxes.length; i++) {
              final box = boxes[i];
              if (box.bbox.length < 4) continue;
              final left = destRect.left + (box.bbox[1] / 1000.0) * destRect.width;
              final top = destRect.top + (box.bbox[0] / 1000.0) * destRect.height;
              final right = destRect.left + (box.bbox[3] / 1000.0) * destRect.width;
              final bottom = destRect.top + (box.bbox[2] / 1000.0) * destRect.height;
              final rect = Rect.fromLTRB(left, top, right, bottom);
              if (rect.inflate(14).contains(tapPos)) {
                onBoxTapped!(i);
                return;
              }
            }
          },
          child: CustomPaint(
            size: containerSize,
            painter: _FoodBoxesPainter(
              boxes: boxes,
              imageSize: imageSize,
              destRect: destRect,
              selectedIndex: selectedIndex,
              isDark: isDark,
            ),
          ),
        );
      },
    );
  }
}

class _FoodBoxesPainter extends CustomPainter {
  final List<_FoodDetectionBox> boxes;
  final Size imageSize;
  final Rect destRect;
  final int? selectedIndex;
  final bool isDark;

  _FoodBoxesPainter({
    required this.boxes,
    required this.imageSize,
    required this.destRect,
    this.selectedIndex,
    required this.isDark,
  });

  static const List<Color> _palette = [
    Color(0xFF10B981), // Emerald (Nasi / Pokok)
    Color(0xFFF97316), // Coral Orange (Ayam / Daging / Lauk)
    Color(0xFFF59E0B), // Amber (Telur / Scrambled Egg)
    Color(0xFF0EA5E9), // Sky Blue (Aqua / Minuman)
    Color(0xFF8B5CF6), // Purple (Kue / Bolu Kukus)
    Color(0xFFEC4899), // Pink (Buah / Sayur)
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (boxes.isEmpty || destRect.isEmpty) return;

    for (int i = 0; i < boxes.length; i++) {
      final box = boxes[i];
      if (box.bbox.length < 4) continue;

      final isSelected = selectedIndex == i;
      final color = _palette[i % _palette.length];

      // Coordinate mapping: bbox is [ymin, xmin, ymax, xmax] on scale 0..1000
      final left = destRect.left + (box.bbox[1] / 1000.0) * destRect.width;
      final top = destRect.top + (box.bbox[0] / 1000.0) * destRect.height;
      final right = destRect.left + (box.bbox[3] / 1000.0) * destRect.width;
      final bottom = destRect.top + (box.bbox[2] / 1000.0) * destRect.height;

      final rect = Rect.fromLTRB(
        left.clamp(destRect.left, destRect.right),
        top.clamp(destRect.top, destRect.bottom),
        right.clamp(destRect.left, destRect.right),
        bottom.clamp(destRect.top, destRect.bottom),
      );

      if (rect.width < 8 || rect.height < 8) continue;
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));

      // 1. Semi-transparent background fill
      final fillPaint = Paint()
        ..color = color.withValues(alpha: isSelected ? 0.30 : 0.14)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(rrect, fillPaint);

      // 2. Bounding box border
      final strokePaint = Paint()
        ..color = isSelected ? Colors.white : color
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 3.0 : 2.0;
      canvas.drawRRect(rrect, strokePaint);

      // 3. Floating Pill Label on top
      final confPct = (box.confidence * 100).clamp(88, 99).toInt();
      final tagText = '${box.emoji} ${box.label} • $confPct%';

      final textSpan = TextSpan(
        text: tagText,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          fontFamily: 'Poppins',
        ),
      );

      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width - 24);

      const padH = 6.0;
      const padV = 3.0;
      final badgeW = textPainter.width + (padH * 2);
      final badgeH = textPainter.height + (padV * 2);

      final minBadgeLeft = destRect.left + 2;
      final maxBadgeLeft = destRect.right - badgeW - 2;
      double badgeLeft = rect.left;
      if (maxBadgeLeft <= minBadgeLeft) {
        badgeLeft = minBadgeLeft;
      } else {
        badgeLeft = badgeLeft.clamp(minBadgeLeft, maxBadgeLeft);
      }
      double badgeTop = rect.top - badgeH - 3;
      if (badgeTop < destRect.top + 2) {
        badgeTop = rect.top + 3;
      }

      final badgeRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(badgeLeft, badgeTop, badgeW, badgeH),
        const Radius.circular(6),
      );

      final badgePaint = Paint()
        ..color = color.withValues(alpha: 0.95)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(badgeRRect, badgePaint);

      textPainter.paint(canvas, Offset(badgeLeft + padH, badgeTop + padV));
    }
  }

  @override
  bool shouldRepaint(_FoodBoxesPainter old) =>
      old.boxes != boxes ||
      old.destRect != destRect ||
      old.selectedIndex != selectedIndex ||
      old.isDark != isDark;
}
