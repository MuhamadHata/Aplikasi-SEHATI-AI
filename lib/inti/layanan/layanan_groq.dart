// ==========================================
// BAGIAN: LAYANAN (SERVICES)
// Berisi logika bisnis, pemanggilan API, dan fungsi inti aplikasi.
// ==========================================

import '../l10n/app_l10n.dart';
import 'layanan_gemini.dart';

/// Groq API Service — delegates to Hybrid AI (`GeminiService`) with automatic
/// key loading (`ai_config.json` / `--dart-define`) and provider failover.
class GroqService {
  static const String _defaultModel = 'openai/gpt-oss-120b';

  /// Chat completion with anti-hallucination system prompt
  static Future<String> chat({
    required String userMessage,
    String? systemPrompt,
    String model = _defaultModel,
    double temperature = 0.4,
  }) async {
    final baseSystem = systemPrompt ??
        (AppL10n.isEnglish
            ? '''You are SEHATI-AI, a personal health and fitness assistant.
Strict rules:
1. ONLY answer questions related to health, nutrition, exercise, and fitness.
2. Politely decline questions outside these topics.
3. DO NOT fabricate medical data or calorie numbers you are not confident about.
4. Always recommend consulting a doctor for serious medical issues.
5. Answer concisely, clearly, and practically. Use relevant emojis.
6. DO NOT hallucinate non-existent food, medication, or supplement names.'''
            : '''Anda adalah SEHATI-AI, asisten kesehatan dan kebugaran pribadi dalam bahasa Indonesia.
Aturan ketat:
1. HANYA jawab pertanyaan terkait kesehatan, nutrisi, olahraga, dan kebugaran.
2. Jika ditanya di luar topik tersebut, tolak dengan sopan.
3. TIDAK boleh membuat data medis atau angka kalori yang tidak Anda yakini kebenarannya.
4. Selalu sarankan konsultasi dokter untuk masalah medis serius.
5. Jawab dengan singkat, jelas, dan praktis. Gunakan emoji yang relevan.
6. JANGAN hallucinate nama makanan, obat, atau suplemen yang tidak ada.''');
    final effectiveSystem = '$baseSystem\n\n${AppL10n.aiLanguageDirective()}';

    try {
      final result = await GeminiService.instance.generateText(
        userMessage,
        systemPrompt: effectiveSystem,
      );
      if (result != null && result.trim().isNotEmpty) {
        return result.trim();
      }
      return trPair(
        'Layanan AI belum merespons. Silakan coba lagi beberapa saat.',
        'AI service did not respond. Please try again shortly.',
      );
    } catch (e) {
      return trPair(
        'Koneksi gagal: $e. Pastikan perangkat terhubung ke internet.',
        'Connection failed: $e. Please ensure your device is connected to the internet.',
      );
    }
  }

  /// Quick food analysis — estimates nutrition from food name + portion
  static Future<String> analyzeFoodNutrition(String foodDescription) async {
    return chat(
      userMessage: AppL10n.isEnglish
          ? 'Briefly analyze the nutritional value of: $foodDescription\n'
              'Response format:\n'
              '🍽️ [Food Name]\n'
              '⚡ Calories: ~X kcal\n'
              '🥩 Protein: ~Xg | 🍞 Carbs: ~Xg | 🧈 Fat: ~Xg\n'
              '💡 Tips: [1 sentence tip]\n'
              'If unsure, write "rough estimate" and provide a range.\n'
              '${AppL10n.aiLanguageDirective()}'
          : 'Analisis nilai gizi singkat untuk: $foodDescription\n'
              'Format jawaban:\n'
              '🍽️ [Nama Makanan]\n'
              '⚡ Kalori: ~X kkal\n'
              '🥩 Protein: ~Xg | 🍞 Karbo: ~Xg | 🧈 Lemak: ~Xg\n'
              '💡 Tips: [1 kalimat saran]\n'
              'Jika tidak yakin, tulis "estimasi kasar" dan berikan range.\n'
              '${AppL10n.aiLanguageDirective()}',
      temperature: 0.2,
    );
  }

  /// Exercise recommendation based on profile
  static Future<String> getExerciseRecommendation({
    required String dietProgram,
    required double bmi,
    required int daysPerWeek,
  }) async {
    return chat(
      userMessage: AppL10n.isEnglish
          ? 'Create a brief weekly exercise plan for:\n'
              '- Diet program: $dietProgram\n'
              '- BMI: ${bmi.toStringAsFixed(1)}\n'
              '- Frequency: $daysPerWeek days/week\n'
              'Provide a concise schedule with duration and exercise types.\n'
              '${AppL10n.aiLanguageDirective()}'
          : 'Buat rencana olahraga mingguan singkat untuk:\n'
              '- Program diet: $dietProgram\n'
              '- IMT: ${bmi.toStringAsFixed(1)}\n'
              '- Frekuensi: $daysPerWeek hari/minggu\n'
              'Berikan jadwal singkat dengan durasi dan tipe latihan.\n'
              '${AppL10n.aiLanguageDirective()}',
      temperature: 0.3,
    );
  }

  /// Beauty & health skin analysis
  static Future<String> analyzeSkinHealth(String skinDescription) async {
    return chat(
      userMessage: AppL10n.isEnglish
          ? 'Brief skincare tips for skin condition: $skinDescription\n'
              'Provide: 1) Possible causes, 2) Natural care recommendations, 3) When to see a doctor.\n'
              '${AppL10n.aiLanguageDirective()}'
          : 'Tips singkat perawatan untuk kondisi kulit: $skinDescription\n'
              'Berikan: 1) Kemungkinan penyebab, 2) Rekomendasi perawatan alami, 3) Kapan ke dokter.\n'
              '${AppL10n.aiLanguageDirective()}',
      temperature: 0.3,
    );
  }

  static bool get isConfigured =>
      GeminiService.instance.currentProviderLabel != 'None';
}
