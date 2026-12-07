import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import '../l10n/app_l10n.dart';

class BeautyDatasetInsight {
  final int acneSampleCount;
  final int acneScarSampleCount;

  const BeautyDatasetInsight({
    required this.acneSampleCount,
    required this.acneScarSampleCount,
  });

  String get promptContext {
    if (acneSampleCount == 0 && acneScarSampleCount == 0) {
      return AppL10n.isEnglish
          ? '''
VISUAL SCREENING GUIDANCE FOR SEHATI-AI BEAUTY:
- Carefully distinguish active acne (inflamed papules, pustules, redness, active comedones) from post-acne marks/scars (dark/red hyperpigmentation, mild atrophic texture).
- Remain conservative and only report what is clearly visible in the photo.
'''
          : '''
PANDUAN SKRINING VISUAL SEHATI-AI BEAUTY:
- Pisahkan dengan cermat antara jerawat aktif (papul/pustul meradang, komedo meradang, kemerahan aktif) dengan bekas jerawat (noda kehitaman/kemerahan pasca-jerawat, tekstur bopeng ringan).
- Tetap konservatif dan hanya laporkan kondisi yang benar-benar tampak jelas pada foto.
''';
    }
    return AppL10n.isEnglish
        ? '''
LOCAL DATASET REFERENCE FOR SEHATI-AI BEAUTY:
- The "jerawat" (active acne) folder contains around $acneSampleCount sample images referencing active acne, inflamed comedones, and facial redness/inflammation patterns.
- The "bekas jerawat" (acne scars) folder contains around $acneScarSampleCount sample images referencing post-acne dark/red marks and mild atrophic texture.
- Prioritize separating these two conditions: active acne vs post-acne marks/scars.
- Use this dataset as supporting visual reference, remain conservative, and only report what is clearly visible in the photo.
'''
        : '''
REFERENSI DATASET LOKAL SEHATI-AI BEAUTY:
- Folder "jerawat" memuat sekitar $acneSampleCount contoh gambar untuk referensi jerawat aktif, komedo meradang, dan pola kemerahan/peradangan wajah.
- Folder "bekas jerawat" memuat sekitar $acneScarSampleCount contoh gambar untuk referensi noda pasca-jerawat, bekas kemerahan/kehitaman, dan tekstur bopeng ringan.
- Prioritaskan pemisahan dua kondisi ini: jerawat aktif vs bekas jerawat.
- Gunakan dataset ini sebagai referensi visual pendukung, tetapi tetap konservatif dan hanya laporkan yang benar-benar tampak di foto.
''';
  }
}

class BeautyDatasetService {
  BeautyDatasetService._();
  static final BeautyDatasetService instance = BeautyDatasetService._();

  BeautyDatasetInsight? _cache;

  Future<BeautyDatasetInsight> getInsight() async {
    final existing = _cache;
    if (existing != null) return existing;

    int acneCount = 0;
    int scarCount = 0;

    try {
      final raw = await rootBundle.loadString('AssetManifest.json');
      final manifest = jsonDecode(raw) as Map<String, dynamic>;
      final paths = manifest.keys;

      acneCount = paths
          .where((path) => path.startsWith('ai_workspace/dataset/jerawat/'))
          .where(_isImageAsset)
          .length;

      scarCount = paths
          .where(
              (path) => path.startsWith('ai_workspace/dataset/bekas jerawat/'))
          .where(_isImageAsset)
          .length;
    } catch (_) {
      // Optional enhancement only. Keep zero counts if manifest cannot be read.
    }

    final insight = BeautyDatasetInsight(
      acneSampleCount: acneCount,
      acneScarSampleCount: scarCount,
    );
    _cache = insight;
    return insight;
  }

  bool _isImageAsset(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp');
  }
}
