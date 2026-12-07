// ==========================================
// BAGIAN: LAYANAN (SERVICES)
// Berisi logika bisnis, pemanggilan API, dan fungsi inti aplikasi.
// ==========================================

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../l10n/app_l10n.dart';
import 'layanan_minicpm_ondevice.dart';

/// Hybrid AI service for SEHATI-AI.
///
/// Flow:
/// 1. Try the active provider first.
/// 2. Rotate to the next key when that provider hits quota/rate limit.
/// 3. Fall back to the other provider when all keys of the current provider
///    are exhausted or the provider is temporarily unavailable.
///
/// Keys are injected with `--dart-define` so they are not committed to source.
/// For stronger security, route AI requests through your own backend proxy.
class GeminiService {
  GeminiService._();
  static final GeminiService instance = GeminiService._();

  static const String _assetConfigPath = 'assets/config/ai_config.json';
  static const String _groqKeysEnv = String.fromEnvironment('NUBI_GROQ_KEYS');
  static const String _geminiKeysEnv =
      String.fromEnvironment('NUBI_GEMINI_KEYS');
  static const String _openrouterKeysEnv =
      String.fromEnvironment('NUBI_OPENROUTER_KEYS');
  static const String _preferredProviderEnv =
      String.fromEnvironment('NUBI_AI_PRIMARY', defaultValue: 'gemini');

  List<_AiProvider> _providers = const [];
  int _currentProviderIndex = 0;
  String get currentProviderLabel =>
      _providers.isNotEmpty ? _providers[_currentProviderIndex].label : 'None';
  Future<void>? _initialization;
  bool _isInitialized = false;

  Future<void> initialize() {
    if (_isInitialized) return Future.value();
    final existing = _initialization;
    if (existing != null) return existing;
    final future = _loadConfiguration();
    _initialization = future;
    return future;
  }

  static String _withLanguageDirective(String? systemPrompt) {
    final directive = AppL10n.aiLanguageDirective();
    if (systemPrompt == null || systemPrompt.trim().isEmpty) {
      return directive;
    }
    return '${systemPrompt.trim()}\n\n$directive';
  }

  /// Send a text-only prompt with automatic key rotation and provider failover.
  Future<String?> generateText(
    String prompt, {
    String? model,
    String? systemPrompt,
  }) async {
    final effectiveSystemPrompt = _withLanguageDirective(systemPrompt);

    // 1. Try On-Device MiniCPM-V first (No limit, 100% local)
    if (MiniCpmVOnDeviceService.instance.isEnabled) {
      final onDeviceRes = await MiniCpmVOnDeviceService.instance.generateText(
        prompt,
        systemPrompt: effectiveSystemPrompt,
      );
      if (onDeviceRes != null && onDeviceRes.trim().isNotEmpty) {
        debugPrint('[HybridAI] Served by On-Device MiniCPM-V (No limit/Offline)');
        return cleanAiText(onDeviceRes);
      }
    }

    await initialize();
    return _executeWithFailover((provider) {
      if (provider.type == _AiProviderType.groq ||
          provider.type == _AiProviderType.openrouter) {
        return _generateGroqText(
          provider,
          prompt,
          model: model,
          systemPrompt: effectiveSystemPrompt,
        );
      }
      return _generateGeminiText(
        provider,
        prompt,
        model: model,
        systemPrompt: effectiveSystemPrompt,
      );
    });
  }

  /// Send a multi-turn chat conversation with automatic provider failover.
  Future<String?> generateChat(
    List<Map<String, String>> messages, {
    String? model,
    String? systemPrompt,
    double temperature = 0.5,
  }) async {
    final effectiveSystemPrompt = _withLanguageDirective(systemPrompt);

    // 1. Try On-Device MiniCPM-V first (No limit, 100% local)
    if (MiniCpmVOnDeviceService.instance.isEnabled) {
      final onDeviceRes = await MiniCpmVOnDeviceService.instance.generateChat(
        messages,
        systemPrompt: effectiveSystemPrompt,
      );
      if (onDeviceRes != null && onDeviceRes.trim().isNotEmpty) {
        debugPrint('[HybridAI] Served by On-Device MiniCPM-V Chat (No limit/Offline)');
        return cleanAiText(onDeviceRes);
      }
    }

    await initialize();
    return _executeWithFailover((provider) {
      if (provider.type == _AiProviderType.groq ||
          provider.type == _AiProviderType.openrouter) {
        return _generateGroqChat(
          provider,
          messages,
          model: model,
          systemPrompt: effectiveSystemPrompt,
          temperature: temperature,
        );
      }
      return _generateGeminiChat(
        provider,
        messages,
        model: model,
        systemPrompt: effectiveSystemPrompt,
        temperature: temperature,
      );
    });
  }

  /// Send a multimodal request (text + image) with automatic provider failover.
  Future<String?> generateWithImage(
    String prompt,
    Uint8List imageBytes, {
    String? model,
    String? systemPrompt,
    String mimeType = 'image/jpeg',
  }) async {
    final effectiveSystemPrompt = _withLanguageDirective(systemPrompt);

    // 1. Try On-Device MiniCPM-V Vision first (No limit, 100% local)
    if (MiniCpmVOnDeviceService.instance.isEnabled) {
      final onDeviceRes = await MiniCpmVOnDeviceService.instance.generateVision(
        imageBytes: imageBytes,
        prompt: prompt,
        systemPrompt: effectiveSystemPrompt,
      );
      if (onDeviceRes != null && onDeviceRes.trim().isNotEmpty) {
        debugPrint('[HybridAI] Served by On-Device MiniCPM-V Vision (No limit/Offline)');
        return onDeviceRes.trim();
      }
    }

    await initialize();

    return _executeWithFailover((provider) {
      if (provider.type == _AiProviderType.groq ||
          provider.type == _AiProviderType.openrouter) {
        return _generateGroqWithImage(
          provider,
          prompt,
          imageBytes,
          model: model,
          systemPrompt: effectiveSystemPrompt,
          mimeType: mimeType,
        );
      }
      return _generateGeminiWithImage(
        provider,
        prompt,
        imageBytes,
        model: model,
        systemPrompt: effectiveSystemPrompt,
        mimeType: mimeType,
      );
    }, preferredType: _AiProviderType.gemini);
  }

  /// Menghasilkan evaluasi kesehatan harian (Daily Health Briefing) personal oleh Nubi AI
  Future<String?> generateDailyHealthBriefing({
    required String userName,
    required int steps,
    required int stepTarget,
    required int calorieConsumed,
    required int calorieTarget,
    required int caloriesBurned,
    required int waterGlasses,
    required int waterTarget,
    double? sleepHours,
    double? latestGlucose,
  }) async {
    final effectiveName =
        (userName.trim().isEmpty || userName.trim().toLowerCase() == 'user')
            ? trPair('Sahabat Sehat', 'Healthy Friend')
            : userName.trim();
    final locale = AppL10n.isEnglish ? 'en_US' : 'id_ID';
    final formattedTarget = NumberFormat('#,###', locale).format(stepTarget);
    final formattedSteps = NumberFormat('#,###', locale).format(steps);
    final pctSteps =
        (stepTarget > 0 ? (steps / stepTarget * 100).round() : 0);

    final prompt = AppL10n.isEnglish
        ? '''
You are Nubi, the warm, cheerful, and caring personal AI health assistant mascot of SEHATI-AI.
Your task: Provide a concise, personal, and motivating Daily Health Briefing for the user named $effectiveName based on today's data:
- User Name: $effectiveName
- Step Progress: $formattedSteps of official target $formattedTarget steps ($pctSteps% achieved)
- Official Step Target: exactly $formattedTarget steps (NEVER change this number)
- Calories Consumed: $calorieConsumed kcal (Daily target: $calorieTarget kcal)
- Calories Burned: $caloriesBurned kcal
- Water Intake: $waterGlasses of $waterTarget glasses
${sleepHours != null && sleepHours > 0 ? "- Sleep Duration: ${sleepHours.toStringAsFixed(1)} hours" : ""}
${latestGlucose != null && latestGlucose > 0 ? "- Latest Blood Glucose: ${latestGlucose.toStringAsFixed(0)} mg/dL" : ""}

MANDATORY FORMAT & TONE RULES (VERY IMPORTANT):
1. NAME GREETING: Greet the user by their name "$effectiveName" (e.g. "Hi $effectiveName", "Great job $effectiveName"). NEVER use generic words like "User"!
2. STEP TARGET: If you mention the step target, state EXACTLY "$formattedTarget steps" (as configured by the user). NEVER say 10,000 steps unless the user's target is actually 10,000.
3. NO MARKDOWN SYMBOLS: DO NOT use double asterisks (**), single asterisks (*), underscores (_), hash (#), backticks (`), or bullet symbols (- / •). Write in natural, flowing plain sentences.
4. LENGTH: Write 3 to 4 concise, meaningful sentences:
   - Sentence 1: Warm appreciation of today's progress greeting $effectiveName.
   - Sentences 2-3: Concrete tactical advice for physical activity (towards $formattedTarget steps), hydration, or dinner/calorie choices.
   - Last sentence: Warm encouraging closing remark.
${AppL10n.aiLanguageDirective()}
'''
        : '''
Anda adalah Nubi, maskot dan asisten kesehatan AI personal yang hangat, ceria, dan peduli dari aplikasi SEHATI-AI.
Tugas Anda: Berikan evaluasi harian (Daily Health Briefing) yang ringkas, personal, dan memotivasi untuk pengguna bernama $effectiveName berdasarkan data hari ini:
- Nama Pengguna: $effectiveName
- Progres Langkah Kaki: $formattedSteps dari target resmi $formattedTarget langkah ($pctSteps% tercapai)
- Target Resmi Langkah Pengguna: tepat $formattedTarget langkah (JANGAN PERNAH ubah angka ini)
- Kalori Masuk: $calorieConsumed kkal (Target harian: $calorieTarget kkal)
- Kalori Terbakar: $caloriesBurned kkal
- Konsumsi Air: $waterGlasses dari target $waterTarget gelas
${sleepHours != null && sleepHours > 0 ? "- Durasi Tidur: ${sleepHours.toStringAsFixed(1)} jam" : ""}
${latestGlucose != null && latestGlucose > 0 ? "- Gula Darah Terakhir: ${latestGlucose.toStringAsFixed(0)} mg/dL" : ""}

ATURAN WAJIB FORMAT & GAYA BAHASA (SANGAT PENTING):
1. SAPAAN NAMA: Sapa pengguna dengan namanya "$effectiveName" (contoh: "Halo $effectiveName", "Semangat $effectiveName", atau "Selamat $effectiveName"). DILARANG KERAS menggunakan kata generic seperti "User", "Pengguna", atau "Selamat User"!
2. TARGET LANGKAH: Jika Anda menyebutkan target langkah, sebutkan PERSIS "$formattedTarget langkah" (sesuai yang diatur pengguna). DILARANG KERAS menyebutkan 10.000 langkah kecuali jika target pengguna memang 10.000 langkah.
3. BEBAS DARI SIMBOL MARKDOWN (AGAR TIDAK TERLIHAT SEPERTI TEKS AI): DILARANG KERAS menggunakan tanda bintang ganda (**), tanda bintang (*), garis bawah (_), tanda pagar (#), backtick (`), atau simbol bullet (- / •). Tuliskan dalam bentuk kalimat narasi biasa yang mengalir alami dan rapi.
4. PANJANG TEKS: Tulis 3 sampai 4 kalimat yang padat dan bermakna:
   - Kalimat 1: Apresiasi ramah progres hari ini yang menyapa $effectiveName.
   - Kalimat 2-3: Saran taktis konkret untuk aktivitas fisik (menuju target $formattedTarget langkah), hidrasi, atau pilihan makan malam/kalori.
   - Kalimat terakhir: Kalimat penutup penyemangat yang hangat.
${AppL10n.aiLanguageDirective()}
''';
    try {
      final res = await generateText(prompt);
      if (res != null && res.trim().isNotEmpty) {
        return _sanitizeBriefingOutput(res.trim(), effectiveName, stepTarget);
      }
    } catch (e) {
      debugPrint('[GeminiService] Briefing generation warning: $e');
    }
    // Fallback heuristic jika AI offline atau error kuota
    if (steps >= stepTarget) {
      return trPair(
        'Hebat sekali, $effectiveName! Target $formattedTarget langkah harianmu sudah tercapai hari ini. Pertahankan hidrasi tubuh dengan minum air putih yang cukup dan istirahat berkualitas malam ini.',
        'Awesome job, $effectiveName! You have reached your daily goal of $formattedTarget steps today. Keep staying hydrated with plenty of water and get quality rest tonight.',
      );
    } else {
      return trPair(
        'Semangat, $effectiveName! Kamu sudah melangkah $formattedSteps dari target $formattedTarget langkah hari ini. Coba luangkan 10-15 menit jalan santai untuk mendekati target harianmu dan jangan lupa cukupi konsumsi air putih.',
        'Keep going, $effectiveName! You have walked $formattedSteps of your $formattedTarget steps goal today. Try taking a 10-15 minute brisk walk to get closer to your daily target and remember to stay hydrated.',
      );
    }
  }

  /// Membersihkan teks dari semua formatting AI (markdown **) dan menyelaraskan nama & target
  static String _sanitizeBriefingOutput(
    String raw,
    String effectiveName,
    int targetSteps,
  ) {
    String text = raw;

    // Bersihkan semua jenis markdown bold, italic, heading, code, bullet
    text = text.replaceAllMapped(
        RegExp(r'\*\*([^*]+)\*\*'), (m) => m.group(1) ?? '');
    text = text.replaceAllMapped(
        RegExp(r'\*([^*]+)\*'), (m) => m.group(1) ?? '');
    text = text.replaceAllMapped(
        RegExp(r'__([^_]+)__'), (m) => m.group(1) ?? '');
    text = text.replaceAllMapped(
        RegExp(r'_([^_]+)_'), (m) => m.group(1) ?? '');
    text = text.replaceAll('**', '');
    text = text.replaceAll('*', '');
    text = text.replaceAll('`', '');
    text = text.replaceAll(RegExp(r'^\s*#+\s*', multiLine: true), '');
    text = text.replaceAll(RegExp(r'^\s*[-•]\s*', multiLine: true), '');

    // Sanitasi sapaan nama agar tidak ada "Selamat, User" atau "User"
    final safeName =
        (effectiveName.isNotEmpty && effectiveName.toLowerCase() != 'user')
            ? effectiveName
            : trPair('Sahabat Sehat', 'Healthy Friend');
    text = text.replaceAll(
        RegExp(r'\bSelamat,?\s*User\b', caseSensitive: false), 'Selamat, $safeName');
    text = text.replaceAll(
        RegExp(r'\bHalo,?\s*User\b', caseSensitive: false), 'Halo, $safeName');
    text = text.replaceAll(
        RegExp(r'\bHai,?\s*User\b', caseSensitive: false), 'Hai, $safeName');
    text = text.replaceAll(
        RegExp(r'\bHello,?\s*User\b', caseSensitive: false), 'Hello, $safeName');
    text = text.replaceAll(
        RegExp(r'\bHi,?\s*User\b', caseSensitive: false), 'Hi, $safeName');
    text = text.replaceAll(
        RegExp(r'\bSemangat,?\s*User\b', caseSensitive: false), 'Semangat, $safeName');
    text = text.replaceAll(RegExp(r',\s*User,', caseSensitive: false), ', $safeName,');
    text = text.replaceAll(RegExp(r'\bUser\b', caseSensitive: false), safeName);

    // Pastikan jika ada target langkah yang disebutkan, cocok dengan target user
    if (targetSteps > 0 && targetSteps != 10000) {
      final locale = AppL10n.isEnglish ? 'en_US' : 'id_ID';
      final formattedTarget = NumberFormat('#,###', locale).format(targetSteps);
      final defaultStepWord = trPair(' langkah', ' steps');
      text = text.replaceAllMapped(
        RegExp(r'(target\s+)?10[.,]?000(\s+(?:langkah|steps))?', caseSensitive: false),
        (match) {
          final prefix = match.group(1) ?? '';
          final suffix = match.group(2) ?? defaultStepWord;
          return '$prefix$formattedTarget$suffix';
        },
      );
    }

    // Bersihkan glitch format regex seperti $12.000$2 (hanya bila benar-benar ada penanda $)
    final stepWord = trPair('langkah', 'steps');
    text = text.replaceAllMapped(
      RegExp(r'\$1([0-9.,]+)\$2'),
      (match) => '${match.group(1)} $stepWord',
    );
    text = text.replaceAll(r'$', '');

    text = text.replaceAll(RegExp(r'[ \t]+'), ' ');
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return text.trim();
  }

  Future<String?> _executeWithFailover(
    Future<String?> Function(_AiProvider provider) request, {
    _AiProviderType? preferredType,
  }) async {
    if (_providers.isEmpty) {
      throw Exception(
        trPair(
          'AI provider belum dikonfigurasi. Isi NUBI_GROQ_KEYS dan/atau '
              'NUBI_GEMINI_KEYS via --dart-define.',
          'AI provider is not configured yet. Set NUBI_GROQ_KEYS and/or '
              'NUBI_GEMINI_KEYS via --dart-define.',
        ),
      );
    }

    final errors = <String>[];
    final providerList = List<_AiProvider>.from(_providers);
    if (preferredType != null) {
      providerList.sort((a, b) {
        if (a.type == preferredType && b.type != preferredType) return -1;
        if (b.type == preferredType && a.type != preferredType) return 1;
        return 0;
      });
    }

    for (int providerAttempt = 0;
        providerAttempt < providerList.length;
        providerAttempt++) {
      final providerIndex = preferredType != null
          ? providerAttempt
          : (_currentProviderIndex + providerAttempt) % providerList.length;
      final provider = providerList[providerIndex];

      for (int keyAttempt = 0;
          keyAttempt < provider.apiKeys.length;
          keyAttempt++) {
        try {
          final response = await request(provider);
          final actualIdx = _providers.indexOf(provider);
          if (actualIdx >= 0) {
            _currentProviderIndex = actualIdx;
          }
          return response;
        } catch (e) {
          final errorText = e.toString();
          errors.add('${provider.label}[key ${provider.currentKeyIndex + 1}]: '
              '$errorText');

          final exhausted = _isUsageLimitError(errorText);
          final fallbackNeeded = _shouldFallbackProvider(errorText);
          final shouldTryNextKey =
              (exhausted || fallbackNeeded) && provider.rotateKey();

          debugPrint('[HybridAI] ${provider.label} failed: $errorText');

          if (shouldTryNextKey) {
            continue;
          }

          if (fallbackNeeded) {
            break;
          }

          // Break out of inner key loop and let next provider attempt
          break;
        }
      }
    }

    throw Exception(
      trPair(
        '[HybridAI] Semua provider AI gagal. Detail: ${errors.join(' | ')}',
        '[HybridAI] All AI providers failed. Details: ${errors.join(' | ')}',
      ),
    );
  }

  Future<String?> _generateGroqText(
    _AiProvider provider,
    String prompt, {
    String? model,
    String? systemPrompt,
    double temperature = 0.7,
  }) async {
    final messages = <Map<String, dynamic>>[];
    if (systemPrompt != null && systemPrompt.isNotEmpty) {
      messages.add({'role': 'system', 'content': systemPrompt});
    }
    messages.add({'role': 'user', 'content': prompt});

    return _postGroq(
      provider,
      messages: messages,
      model: model ?? provider.textModel,
      temperature: temperature,
      timeout: const Duration(seconds: 30),
    );
  }

  Future<String?> _generateGroqChat(
    _AiProvider provider,
    List<Map<String, String>> messages, {
    String? model,
    String? systemPrompt,
    double temperature = 0.5,
  }) async {
    final requestMessages = <Map<String, dynamic>>[];

    if (systemPrompt != null && systemPrompt.isNotEmpty) {
      requestMessages.add({'role': 'system', 'content': systemPrompt});
    }

    for (final message in messages) {
      final role = message['role']?.trim();
      final content = message['content']?.trim();
      if (role == null || role.isEmpty || content == null || content.isEmpty) {
        continue;
      }
      requestMessages.add({'role': role, 'content': content});
    }

    if (requestMessages.isEmpty) {
      throw ArgumentError('Messages cannot be empty.');
    }

    return _postGroq(
      provider,
      messages: requestMessages,
      model: model ?? provider.textModel,
      temperature: temperature,
      timeout: const Duration(seconds: 45),
    );
  }

  Future<String?> _generateGroqWithImage(
    _AiProvider provider,
    String prompt,
    Uint8List imageBytes, {
    String? model,
    String? systemPrompt,
    String mimeType = 'image/jpeg',
    double temperature = 0.7,
  }) async {
    final base64Image = base64Encode(imageBytes);
    final messages = <Map<String, dynamic>>[];

    if (systemPrompt != null && systemPrompt.isNotEmpty) {
      messages.add({'role': 'system', 'content': systemPrompt});
    }

    messages.add({
      'role': 'user',
      'content': [
        {'type': 'text', 'text': prompt},
        {
          'type': 'image_url',
          'image_url': {
            'url': 'data:$mimeType;base64,$base64Image',
          },
        },
      ],
    });

    return _postGroq(
      provider,
      messages: messages,
      model: model ?? provider.visionModel,
      temperature: temperature,
      timeout: const Duration(seconds: 60),
    );
  }

  Future<String?> _postGroq(
    _AiProvider provider, {
    required List<Map<String, dynamic>> messages,
    required String model,
    required double temperature,
    required Duration timeout,
  }) async {
    http.Response response = await http
        .post(
          Uri.parse(provider.baseUrl),
          headers: {
            'Authorization': 'Bearer ${provider.currentKey}',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            'messages': messages,
            'temperature': temperature,
          }),
        )
        .timeout(timeout);

    if (response.statusCode == 404 || response.statusCode == 400) {
      final hasImage = messages.any((m) {
        final c = m['content'];
        return c is List &&
            c.any((part) => part is Map && part['type'] == 'image_url');
      });
      final fallbackModel = provider.type == _AiProviderType.openrouter
          ? (hasImage
              ? 'google/gemini-2.0-flash-exp:free'
              : 'meta-llama/llama-3.3-70b-instruct:free')
          : (hasImage ? 'qwen/qwen3.8-27b' : 'openai/gpt-oss-120b');
      if (model != fallbackModel) {
        debugPrint(
          '[HybridAI] Model $model failed (${response.statusCode}), fallback to $fallbackModel',
        );
        response = await http
            .post(
              Uri.parse(provider.baseUrl),
              headers: {
                'Authorization': 'Bearer ${provider.currentKey}',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'model': fallbackModel,
                'messages': messages,
                'temperature': temperature,
              }),
            )
            .timeout(timeout);
      }
    }

    return _parseGroqResponse(response);
  }

  Future<String?> _generateGeminiText(
    _AiProvider provider,
    String prompt, {
    String? model,
    String? systemPrompt,
    double temperature = 0.7,
  }) async {
    final contents = [
      {
        'role': 'user',
        'parts': [
          {'text': prompt},
        ],
      },
    ];

    return _postGemini(
      provider,
      contents: contents,
      model: model ?? provider.textModel,
      systemPrompt: systemPrompt,
      temperature: temperature,
      timeout: const Duration(seconds: 30),
    );
  }

  Future<String?> _generateGeminiChat(
    _AiProvider provider,
    List<Map<String, String>> messages, {
    String? model,
    String? systemPrompt,
    double temperature = 0.5,
  }) async {
    final contents = <Map<String, dynamic>>[];

    for (final message in messages) {
      final role = message['role']?.trim().toLowerCase();
      final content = message['content']?.trim();
      if (content == null || content.isEmpty) {
        continue;
      }

      final geminiRole = role == 'assistant' ? 'model' : 'user';
      // Gemini REST API mensyaratkan percakapan diawali role 'user'
      if (contents.isEmpty && geminiRole == 'model') {
        continue;
      }
      // Gabungkan pesan berurutan dengan role yang sama agar tidak ditolak HTTP 400
      if (contents.isNotEmpty && contents.last['role'] == geminiRole) {
        final parts = contents.last['parts'] as List<dynamic>;
        parts.add({'text': content});
      } else {
        contents.add({
          'role': geminiRole,
          'parts': [
            {'text': content},
          ],
        });
      }
    }

    if (contents.isEmpty) {
      throw ArgumentError('Messages cannot be empty.');
    }

    return _postGemini(
      provider,
      contents: contents,
      model: model ?? provider.textModel,
      systemPrompt: systemPrompt,
      temperature: temperature,
      timeout: const Duration(seconds: 45),
    );
  }

  Future<String?> _generateGeminiWithImage(
    _AiProvider provider,
    String prompt,
    Uint8List imageBytes, {
    String? model,
    String? systemPrompt,
    String mimeType = 'image/jpeg',
    double temperature = 0.5,
  }) async {
    final contents = [
      {
        'role': 'user',
        'parts': [
          {'text': prompt},
          {
            'inline_data': {
              'mime_type': mimeType,
              'data': base64Encode(imageBytes),
            },
          },
        ],
      },
    ];

    return _postGemini(
      provider,
      contents: contents,
      model: model ?? provider.visionModel,
      systemPrompt: systemPrompt,
      temperature: temperature,
      timeout: const Duration(seconds: 45),
    );
  }

  Future<String?> _postGemini(
    _AiProvider provider, {
    required List<Map<String, dynamic>> contents,
    required String model,
    required double temperature,
    required Duration timeout,
    String? systemPrompt,
  }) async {
    final payload = <String, dynamic>{
      'contents': contents,
      'generationConfig': {
        'temperature': temperature,
      },
    };

    if (systemPrompt != null && systemPrompt.isNotEmpty) {
      payload['system_instruction'] = {
        'parts': [
          {'text': systemPrompt},
        ],
      };
    }

    final candidateModels = <String>[
      model,
      'gemini-3.5-flash',
      'gemini-3.5-flash-lite',
      'gemini-3-flash-preview',
      'gemini-3.1-flash-lite',
    ];
    final seenModels = <String>{};
    final modelsToTry = candidateModels.where((m) => seenModels.add(m)).toList();

    final perAttemptTimeout = timeout.inSeconds > 25
        ? const Duration(seconds: 25)
        : timeout;

    http.Response? lastResponse;
    Object? lastError;

    for (final effectiveModel in modelsToTry) {
      final uri = Uri.parse(
          '${provider.baseUrl}/$effectiveModel:generateContent?key=${provider.currentKey}');
      try {
        final headers = <String, String>{
          'x-goog-api-key': provider.currentKey,
          'Content-Type': 'application/json',
        };
        final response = await http
            .post(
              uri,
              headers: headers,
              body: jsonEncode(payload),
            )
            .timeout(perAttemptTimeout);

        if (response.statusCode == 200) {
          return _parseGeminiResponse(response);
        }

        lastResponse = response;
        debugPrint(
          '[Gemini] Model $effectiveModel returned HTTP ${response.statusCode}, trying next model...',
        );

        // Jika key salah / diblokir, tidak perlu coba model lain dengan key yang sama
        if (response.statusCode == 401 || response.statusCode == 403) {
          break;
        }
      } catch (e) {
        lastError = e;
        debugPrint('[Gemini] Model $effectiveModel exception: $e');
      }
    }

    if (lastResponse != null) {
      return _parseGeminiResponse(lastResponse);
    }

    if (lastError != null) {
      throw lastError;
    }

    throw Exception(trPair(
      'Tidak ada respon dari server Gemini AI.',
      'No response from the Gemini AI server.',
    ));
  }

  /// Membersihkan teks AI dari formatting bintang ganda (**), garis pembatas,
  /// serta tanda hubung/bullet di awal baris (- ) agar tidak terkesan kaku (AI slop),
  /// melainkan tampil alami, naratif, dan profesional.
  static String cleanAiText(String text) {
    if (text.isEmpty) return text;
    // Bersihkan tag <think>...</think> dari model reasoning
    var cleaned = text
        .replaceAll(RegExp(r'<think>[\s\S]*?<\/think>', caseSensitive: false), '')
        .trim();
    cleaned = cleaned
        .replaceAll('**', '')
        .replaceAll('__', '')
        .replaceAll('`', '');

    final lines = cleaned.split('\n');
    final processed = <String>[];
    for (final line in lines) {
      var trimmed = line.trim();
      // Lewati garis pemisah horizontal markdown
      if (RegExp(r'^[\-\_]{2,}$').hasMatch(trimmed)) {
        continue;
      }
      // Hapus bullet marker di awal baris
      if (RegExp(r'^[\-\*\u2022]\s+').hasMatch(trimmed)) {
        trimmed = trimmed.replaceFirst(RegExp(r'^[\-\*\u2022]\s+'), '');
      }
      processed.add(trimmed);
    }
    return processed.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  String? _parseGroqResponse(http.Response response) {
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final raw = data['choices']?[0]?['message']?['content'] as String?;
      return raw != null ? cleanAiText(raw) : null;
    }

    throw Exception('Groq API error ${response.statusCode}: ${response.body}');
  }

  String? _parseGeminiResponse(http.Response response) {
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final candidates = data['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        throw Exception('Gemini API returned no candidates.');
      }

      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      if (parts == null || parts.isEmpty) {
        throw Exception('Gemini API returned empty content.');
      }

      final text = parts
          .map((part) => part is Map<String, dynamic> ? part['text'] : null)
          .whereType<String>()
          .join('\n')
          .trim();

      if (text.isEmpty) {
        throw Exception('Gemini API returned no text output.');
      }

      return cleanAiText(text);
    }

    throw Exception('Gemini API error ${response.statusCode}: ${response.body}');
  }

  bool _isUsageLimitError(String error) {
    final normalized = error.toLowerCase();
    return normalized.contains('429') ||
        normalized.contains('quota') ||
        normalized.contains('rate limit') ||
        normalized.contains('rate_limit') ||
        normalized.contains('resource_exhausted') ||
        normalized.contains('too many requests') ||
        normalized.contains('usage limit');
  }

  bool _shouldFallbackProvider(String error) {
    final normalized = error.toLowerCase();
    return normalized.contains('400') ||
        normalized.contains('401') ||
        normalized.contains('403') ||
        normalized.contains('404') ||
        normalized.contains('500') ||
        normalized.contains('502') ||
        normalized.contains('503') ||
        normalized.contains('504') ||
        normalized.contains('timed out') ||
        normalized.contains('timeout') ||
        normalized.contains('socketexception') ||
        normalized.contains('connection closed') ||
        normalized.contains('connection reset') ||
        normalized.contains('temporarily unavailable') ||
        normalized.contains('unavailable') ||
        normalized.contains('invalid api key') ||
        normalized.contains('api key not valid') ||
        normalized.contains('model not found') ||
        normalized.contains('decommissioned') ||
        normalized.contains('image_url') ||
        normalized.contains('multimodal') ||
        normalized.contains('not supported') ||
        normalized.contains('not found');
  }

  Future<void> _loadConfiguration() async {
    final assetConfig = await _readAssetConfig();
    final preferredRaw = _firstNonEmpty(
      _preferredProviderEnv,
      assetConfig?['NUBI_AI_PRIMARY']?.toString(),
      assetConfig?['primary']?.toString(),
    );

    final groqKeys = _parseKeys(
      _groqKeysEnv,
      fallback: assetConfig?['NUBI_GROQ_KEYS'] ?? assetConfig?['groqKeys'],
    );
    final geminiKeys = _parseKeys(
      _geminiKeysEnv,
      fallback:
          assetConfig?['NUBI_GEMINI_KEYS'] ?? assetConfig?['geminiKeys'],
    );
    final openrouterKeys = _parseKeys(
      _openrouterKeysEnv,
      fallback:
          assetConfig?['NUBI_OPENROUTER_KEYS'] ?? assetConfig?['openrouterKeys'],
    );

    _providers = _buildProviders(
      groqKeys: groqKeys,
      geminiKeys: geminiKeys,
      openrouterKeys: openrouterKeys,
      preferredProviderRaw: preferredRaw,
    );
    _currentProviderIndex = _initialProviderIndex(
      providers: _providers,
      preferredProviderRaw: preferredRaw,
    );
    _isInitialized = true;
    debugPrint(
      '[HybridAI] Loaded ${_providers.length} provider(s) from configuration.',
    );
  }

  Future<Map<String, dynamic>?> _readAssetConfig() async {
    try {
      final raw = await rootBundle.loadString(_assetConfigPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Optional local asset config; ignore when not present.
    }
    return null;
  }

  List<_AiProvider> _buildProviders({
    required List<String> groqKeys,
    required List<String> geminiKeys,
    required List<String> openrouterKeys,
    required String preferredProviderRaw,
  }) {
    final providers = <_AiProvider>[];

    if (groqKeys.isNotEmpty) {
      providers.add(
        _AiProvider(
          type: _AiProviderType.groq,
          label: 'Groq',
          apiKeys: groqKeys,
          textModel: 'openai/gpt-oss-120b',
          visionModel: 'qwen/qwen3.8-27b',
          baseUrl: 'https://api.groq.com/openai/v1/chat/completions',
        ),
      );
    }

    if (openrouterKeys.isNotEmpty) {
      providers.add(
        _AiProvider(
          type: _AiProviderType.openrouter,
          label: 'OpenRouter',
          apiKeys: openrouterKeys,
          textModel: 'meta-llama/llama-3.3-70b-instruct:free',
          visionModel: 'google/gemini-2.0-flash-exp:free',
          baseUrl: 'https://openrouter.ai/api/v1/chat/completions',
        ),
      );
    }

    if (geminiKeys.isNotEmpty) {
      providers.add(
        _AiProvider(
          type: _AiProviderType.gemini,
          label: 'Gemini',
          apiKeys: geminiKeys,
          textModel: 'gemini-3.5-flash',
          visionModel: 'gemini-3.5-flash',
          baseUrl: 'https://generativelanguage.googleapis.com/v1beta/models',
        ),
      );
    }

    providers.sort((a, b) {
      final preferred = _parseProviderType(preferredProviderRaw);
      if (preferred == null) return 0;
      if (a.type == preferred && b.type != preferred) return -1;
      if (b.type == preferred && a.type != preferred) return 1;
      return 0;
    });

    return List.unmodifiable(providers);
  }

  List<String> _parseKeys(String raw, {Object? fallback}) {
    if (raw.trim().isNotEmpty) {
      return _splitKeys(raw);
    }

    if (fallback is String) {
      return _splitKeys(fallback);
    }

    if (fallback is List) {
      return fallback
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    }

    return const [];
  }

  List<String> _splitKeys(String raw) {
    return raw
        .split(RegExp(r'[\n,;]+'))
        .map((key) => key.trim())
        .where((key) => key.isNotEmpty)
        .toList(growable: false);
  }

  String _firstNonEmpty(String primary, String? secondary, String? tertiary) {
    if (primary.trim().isNotEmpty) return primary.trim();
    if ((secondary ?? '').trim().isNotEmpty) return secondary!.trim();
    if ((tertiary ?? '').trim().isNotEmpty) return tertiary!.trim();
    return 'gemini';
  }

  _AiProviderType? _parseProviderType(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'groq':
        return _AiProviderType.groq;
      case 'openrouter':
        return _AiProviderType.openrouter;
      case 'gemini':
        return _AiProviderType.gemini;
      default:
        return null;
    }
  }

  int _initialProviderIndex({
    required List<_AiProvider> providers,
    required String preferredProviderRaw,
  }) {
    if (providers.isEmpty) return 0;
    final preferred = _parseProviderType(preferredProviderRaw);
    if (preferred == null) return 0;
    final index = providers.indexWhere((provider) => provider.type == preferred);
    return index >= 0 ? index : 0;
  }
}

enum _AiProviderType {
  groq,
  openrouter,
  gemini,
}

class _AiProvider {
  _AiProvider({
    required this.type,
    required this.label,
    required this.apiKeys,
    required this.textModel,
    required this.visionModel,
    required this.baseUrl,
  });

  final _AiProviderType type;
  final String label;
  final List<String> apiKeys;
  final String textModel;
  final String visionModel;
  final String baseUrl;

  int currentKeyIndex = 0;

  String get currentKey => apiKeys[currentKeyIndex];

  bool rotateKey() {
    if (apiKeys.length <= 1) {
      return false;
    }
    if (currentKeyIndex < apiKeys.length - 1) {
      currentKeyIndex++;
      debugPrint('[$label] Rotating to key index $currentKeyIndex');
      return true;
    }
    currentKeyIndex = 0;
    return false;
  }
}
