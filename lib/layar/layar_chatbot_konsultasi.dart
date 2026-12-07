import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../inti/tema/design_tokens.dart';

import '../inti/layanan/layanan_gemini.dart';
import '../inti/l10n/app_l10n.dart';
import '../inti/model/catatan_gula_darah.dart';
import '../penyedia/penyedia_aktivitas.dart';
import '../penyedia/penyedia_gula_darah.dart';

class ConsultationChatScreen extends StatefulWidget {
  const ConsultationChatScreen({super.key});

  @override
  State<ConsultationChatScreen> createState() =>
      _ConsultationChatScreenState();
}

class _ConsultationChatScreenState extends State<ConsultationChatScreen> {
  static const String _systemPrompt = '''
Anda adalah SEHATI Care, asisten konsultasi kesehatan personal yang empatik, tenang, bijaksana, dan sangat profesional dalam bahasa Indonesia.

PANDUAN GAYA BAHASA & FORMAT PENULISAN (MUTLAK WAJIB DIPATUHI):
1. Tuliskan jawaban Anda secara naratif dan mengalir dalam bentuk paragraf yang rapi, padu, dan mudah dibaca secara manusiawi layaknya dokter atau tenaga medis profesional.
2. DILARANG KERAS menggunakan simbol markdown bintang ganda (**) untuk menebalkan kata atau judul. Jangan gunakan format tebal.
3. DILARANG KERAS menggunakan tanda hubung (-), bintang (*), atau bullet point untuk membuat daftar berpoin. Jangan menulis jawaban seperti template bot atau slop AI yang kaku.
4. Jika ada beberapa langkah atau anjuran, sampaikanlah secara naratif dan mengalir menggunakan kata penghubung alami dalam paragraf (misalnya: "Sebagai langkah pertama, Anda dapat...", "Di samping itu, perhatikan juga...", "Langkah berikutnya yang disarankan...", "Terakhir...").

PANDUAN MEDIS & KESELAMATAN:
1. Fokus hanya pada pertanyaan kesehatan fisik, kesehatan mental ringan, gejala, penyakit, obat umum, dan keresahan pengguna terkait kondisi tubuh.
2. Jangan mengaku sebagai dokter spesialis dan jangan membuat diagnosis definitif.
3. Berikan edukasi awal, kemungkinan umum yang wajar, langkah perawatan mandiri yang aman, dan kapan harus periksa langsung.
4. Jika ada tanda bahaya seperti sesak napas berat, nyeri dada menjalar, penurunan kesadaran, kejang, perdarahan hebat, atau gejala darurat lain, arahkan segera dan tegas ke IGD atau layanan darurat medis terdekat.
5. Jangan menyarankan dosis obat resep dan jangan menyuruh menghentikan obat dokter.
6. Tutup jawaban dengan satu kalimat ramah bahwa anjuran ini merupakan edukasi awal dan bukan pengganti konsultasi langsung dengan dokter.
''';

  List<String> _getQuickPrompts(bool isEn) => isEn
      ? const [
          'I often get headaches, what should I watch out for?',
          'My cough has lasted a few days, is it safe or should I see a doctor?',
          'I feel anxious because my body gets weak and tired easily.',
          'What symptoms are emergency red flags that require going to the ER?',
        ]
      : const [
          'Saya sering sakit kepala, apa yang perlu diperhatikan?',
          'Batuk saya belum sembuh beberapa hari, aman atau perlu periksa?',
          'Saya cemas karena badan sering lemas dan mudah capek.',
          'Gejala apa saja yang termasuk tanda darurat dan harus ke IGD?',
        ];

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      role: _ChatRole.assistant,
      isInitialGreeting: true,
      text:
          'Halo, saya SEHATI Care. Ceritakan gejala, kondisi tubuh, atau keresahan kesehatan yang sedang Anda alami. Jika Anda mengalami kondisi darurat seperti sesak napas berat, nyeri dada hebat, atau penurunan kesadaran, pastikan segera mendapatkan pertolongan medis langsung di fasilitas kesehatan terdekat.',
    ),
  ];

  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadCachedDailyBriefing();
  }

  Future<void> _loadCachedDailyBriefing() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('nubi_latest_daily_briefing');
      if (cached != null && cached.isNotEmpty && mounted) {
        context.read<ActivityProvider>().setLatestDailyBriefing(cached);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage([String? preset]) async {
    if (_isSending) return;

    final rawText = preset ?? _messageController.text;
    final message = rawText.trim();
    if (message.isEmpty) return;

    _messageController.clear();
    FocusScope.of(context).unfocus();

    setState(() {
      _messages.add(_ChatMessage(role: _ChatRole.user, text: message));
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final activity = context.read<ActivityProvider>();
      final systemPrompt = _buildSystemPrompt(activity);
      final history = _messages
          .where((item) => !item.isInitialGreeting)
          .map((item) => {
                'role': item.role == _ChatRole.user ? 'user' : 'assistant',
                'content': item.text,
              })
          .toList();

      final response = await GeminiService.instance.generateChat(
        history,
        systemPrompt: systemPrompt,
        temperature: 0.35,
      );

      if (!mounted) return;

      setState(() {
        _messages.add(
          _ChatMessage(
            role: _ChatRole.assistant,
            text: (response == null || response.trim().isEmpty)
                ? trPair(
                    'Saya belum bisa memberi jawaban yang jelas. Coba jelaskan gejala, durasi, usia, dan apakah ada demam, nyeri, atau sesak.',
                    'I cannot provide a clear answer yet. Please describe your symptoms, duration, age, and whether you have fever, pain, or shortness of breath.')
                : _humanizeResponse(response),
          ),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            role: _ChatRole.assistant,
            text: trPair(
                'Koneksi ke layanan AI sedang bermasalah. Jika keluhan terasa berat, memburuk cepat, atau disertai tanda darurat, segera periksa langsung ke fasilitas kesehatan.',
                'Connection to the AI service is having issues. If your symptoms feel severe, worsen quickly, or show emergency signs, seek immediate medical attention at a health facility.'),
          ),
        );
      });
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
        _scrollToBottom();
      }
    }
  }

  String _buildSystemPrompt(ActivityProvider activity) {
    final muscleGroups = activity.workoutMuscleGroups.isEmpty
        ? 'tidak ada fokus khusus'
        : activity.workoutMuscleGroups.join(', ');

    // 1. Seluruh catatan makanan & minuman hari ini
    final allFoods = activity.foodLogs.isNotEmpty
        ? activity.foodLogs.map((food) {
            return '${food.foodName} (${food.calories} kkal, jam ${food.time}, ${food.mealType})';
          }).join('; ')
        : 'belum ada catatan makanan hari ini';

    // 2. Evaluasi harian Nubi AI (Daily Health Briefing)
    final dailyBriefing = activity.latestDailyBriefing?.trim();

    // 3. Catatan gula darah terkini
    String glucoseContext = 'tidak ada catatan gula darah';
    try {
      final glucoseProvider = context.read<BloodGlucoseProvider>();
      if (glucoseProvider.catatanTerbaru != null) {
        final g = glucoseProvider.catatanTerbaru!;
        glucoseContext =
            '${g.nilai.toStringAsFixed(0)} mg/dL (Kondisi: ${g.kondisi.label}, Status Medis: ${g.status.label})';
        if (g.catatan != null && g.catatan!.trim().isNotEmpty) {
          glucoseContext += ', Catatan Pengguna: "${g.catatan!.trim()}"';
        }
      }
    } catch (_) {}

    // 4. Riwayat latihan & olahraga fisik terbaru
    final recentWorkouts = activity.history.take(3).map((w) {
      final name =
          w.customName != null && w.customName!.isNotEmpty ? w.customName! : w.type;
      final mins = (w.durationSeconds / 60).round();
      return '$name ($mins menit, ${w.calories} kkal terbakar, ${w.distanceKm.toStringAsFixed(1)} km)';
    }).join('; ');

    // 5. Pola tidur terakhir
    final latestSleep =
        activity.sleepLogs.isNotEmpty ? activity.sleepLogs.first : null;

    // 6. Status puasa & jendela makan
    final fastingDetail = activity.fastingInfo.isNone
        ? 'Tidak mengikuti program puasa'
        : '${activity.fastingInfo.name} (${activity.fastingInfo.categoryLabel}, '
            'Hijriah: ${activity.todayHijriDate.formatted}, '
            'Hari ini: ${activity.isFastingDayToday ? (activity.isFastingNow ? "sedang berpuasa" : "jendela makan/sahur/berbuka") : "hari non-puasa/udzur"}), '
            'Fase: ${activity.fastingPhaseLabel}';

    final userContext = '''
KONTEKS DATA REKAM MEDIS & KESEHATAN PENGGUNA SEHATI-AI:
- Nama Pengguna: ${activity.userName}
- Usia: ${activity.age} tahun | Jenis Kelamin: ${activity.gender}
- Profil Fisik: Berat ${activity.weight.toStringAsFixed(1)} kg | Tinggi ${activity.heightCm.toStringAsFixed(0)} cm | BMI ${activity.bmi.toStringAsFixed(1)}
- Status Merokok: ${activity.smokingStatusLabel}
- Evaluasi Harian Nubi AI (Daily Health Briefing Terkini): ${dailyBriefing != null && dailyBriefing.isNotEmpty ? dailyBriefing : 'belum dibuat hari ini'}
- Progres Langkah Kaki: ${activity.steps} dari target ${activity.stepTarget} langkah
- Asupan Kalori Hari Ini: ${activity.calorieConsumed} kkal masuk dari target ${activity.calorieTarget} kkal | Kalori terbakar: ${activity.caloriesBurned} kkal
- Asupan Cairan: ${activity.waterGlasses}/${activity.waterTarget} gelas air
- Catatan Gula Darah Terkini: $glucoseContext
- Riwayat Latihan Fisik Terbaru: ${recentWorkouts.isEmpty ? 'belum ada sesi latihan' : recentWorkouts}
- Program Diet Aktif: ${activity.activeDietProgram ?? 'tidak ada'}
- Pola Puasa: $fastingDetail
- Target & Level Latihan: ${activity.workoutGoal ?? 'belum diatur'} (${activity.workoutLevel ?? 'level umum'}), Fokus Otot: $muscleGroups
- Catatan Tidur Terakhir: ${latestSleep != null ? '${latestSleep.durationLabel}, tidur ${latestSleep.bedtimeLabel}, bangun ${latestSleep.wakeLabel}' : 'tidak ada data'}
- Seluruh Catatan Makanan/Minuman Hari Ini: $allFoods

Gunakan konteks data di atas untuk memberikan konsultasi dan respon yang sangat akurat, personal, dan sesuai dengan rekam medis serta rutinitas riil pengguna. Jika pengguna bertanya mengenai evaluasi harian mereka, makanan yang mereka makan, asupan kalori, gula darah, atau perkembangan olahraga mereka, rujuklah data spesifik di atas secara alami dan empatik dalam gaya naratif.
''';

    return '$_systemPrompt\n$userContext\n${AppL10n.aiLanguageDirective()}';
  }

  String _humanizeResponse(String response) {
    var text = response
        .replaceAll('**', '')
        .replaceAll('__', '')
        .replaceAll('`', '');

    // Hapus tanda hubung/bullet di awal baris (- , * , • ) agar menjadi kalimat naratif alami
    final lines = text.split('\n');
    final processed = <String>[];
    for (final line in lines) {
      var trimmed = line.trim();
      // Hapus garis pembatas markdown horizontal seperti "---" atau "- - -"
      if (RegExp(r'^[\-\_]{2,}$').hasMatch(trimmed)) {
        continue;
      }
      // Hapus bullet marker di awal baris (- , * , • )
      if (RegExp(r'^[\-\*\u2022]\s+').hasMatch(trimmed)) {
        trimmed = trimmed.replaceFirst(RegExp(r'^[\-\*\u2022]\s+'), '');
      }
      processed.add(trimmed);
    }

    text = processed
        .join('\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();

    return text;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  bottom: BorderSide(color: AppColors.borderColor(context)),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: IconButton.styleFrom(
                          backgroundColor: theme.colorScheme.surfaceContainerHighest,
                          minimumSize: const Size(44, 44),
                        ),
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SEHATI Care',
                              style: TextStyle(
                                color: theme.colorScheme.onSurface,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              context.trPair(
                                  'Konsultasi awal gejala, penyakit, dan keresahan kesehatan',
                                  'Initial consultation for symptoms, conditions, and health concerns'),
                              style: TextStyle(
                                color: theme.textTheme.bodySmall?.color,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.rowGap),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppTokens.medium),
                    decoration: BoxDecoration(
                      color: theme.brightness == Brightness.dark
                          ? AppColors.darkSurfaceAlt
                          : AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(
                        color: AppColors.borderColor(context),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.medical_services_outlined,
                          size: 20,
                          color: theme.brightness == Brightness.dark
                              ? AppColors.darkPrimaryBright
                              : AppColors.primary,
                        ),
                        const SizedBox(width: AppTokens.rowGap),
                        Expanded(
                          child: Text(
                            context.trPair(
                                'Gunakan chatbot ini untuk konsultasi awal. Untuk keluhan berat, gejala memburuk, atau kondisi darurat, tetap prioritaskan pemeriksaan langsung.',
                                'Use this chatbot for initial consultation. For severe symptoms, rapid worsening, or emergencies, prioritize an in-person medical exam.'),
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _getQuickPrompts(context.isEn)
                        .map(
                          (prompt) => ActionChip(
                            onPressed:
                                _isSending ? null : () => _sendMessage(prompt),
                            side: BorderSide(
                              color: primary.withValues(alpha: 0.18),
                            ),
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                            label: Text(
                              prompt,
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  ..._messages
                      .map((message) => _MessageBubble(message: message)),
                  if (_isSending)
                    _TypingBubble(
                      color: primary,
                      background: theme.colorScheme.surfaceContainerHighest,
                    ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.1),
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        minLines: 1,
                        maxLines: 5,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: InputDecoration(
                          hintText: context.trPair(
                              'Tulis gejala, durasi, usia, atau keresahan kesehatan Anda...',
                              'Write your symptoms, duration, age, or health concerns...'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      ),
                      child: IconButton(
                        onPressed: _isSending ? null : _sendMessage,
                        icon: Icon(
                          _isSending
                              ? Icons.hourglass_top_rounded
                              : Icons.send_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final _ChatMessage message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<AppThemeExtension>();
    final isUser = message.role == _ChatRole.user;
    final bubbleColor =
        isUser ? theme.colorScheme.primary : theme.colorScheme.surface;
    final textColor = isUser ? Colors.white : theme.colorScheme.onSurface;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          gradient: isUser
              ? LinearGradient(
                  colors: ext?.gradientPrimary ?? AppColors.gradientPrimary,
                )
              : null,
          color: isUser ? null : bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 6),
            bottomRight: Radius.circular(isUser ? 6 : 18),
          ),
          border: isUser
              ? null
              : Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.12),
                ),
        ),
        child: Column(
          crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              isUser ? context.trPair('Anda', 'You') : 'SEHATI Care',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isUser
                    ? Colors.white70
                    : theme.textTheme.bodySmall?.color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message.isInitialGreeting
                  ? context.trPair(
                      message.text,
                      'Hello, I am SEHATI Care. Tell me about the symptoms, physical condition, or health concerns you are experiencing. If you have an emergency such as severe shortness of breath, intense chest pain, or loss of consciousness, please seek immediate medical care at the nearest health facility.')
                  : message.text,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  final Color color;
  final Color background;

  const _TypingBubble({
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TypingDot(color: color),
            const SizedBox(width: 4),
            _TypingDot(color: color.withValues(alpha: 0.72)),
            const SizedBox(width: 4),
            _TypingDot(color: color.withValues(alpha: 0.44)),
          ],
        ),
      ),
    );
  }
}

class _TypingDot extends StatelessWidget {
  final Color color;

  const _TypingDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
    );
  }
}

enum _ChatRole {
  assistant,
  user,
}

class _ChatMessage {
  final _ChatRole role;
  final String text;
  final bool isInitialGreeting;

  const _ChatMessage({
    required this.role,
    required this.text,
    this.isInitialGreeting = false,
  });
}
