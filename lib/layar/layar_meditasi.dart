import 'package:flutter/material.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../../inti/tema/design_tokens.dart';
import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:video_player/video_player.dart';

enum _MeditationPhase { ready, paused, inhale, hold, exhale, relax, finished }

class MeditationScreen extends StatefulWidget {
  final Map<String, dynamic> data;

  const MeditationScreen({super.key, required this.data});

  @override
  State<MeditationScreen> createState() => _MeditationScreenState();
}

class _MeditationScreenState extends State<MeditationScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _breathingController;
  late Animation<double> _breathingAnimation;
  VideoPlayerController? _audioController;

  final FlutterTts _flutterTts = FlutterTts();

  bool _isPlaying = false;
  int _initialDurationSeconds = 300;
  int _timeRemaining = 0;
  int _cycleToken = 0;
  Timer? _timer;

  // States info
  _MeditationPhase _phase = _MeditationPhase.ready;

  String _phaseText(BuildContext context, _MeditationPhase phase) {
    switch (phase) {
      case _MeditationPhase.ready:
        return context.trPair(
            "Sentuh Mulai untuk bersiap", "Tap Start to get ready");
      case _MeditationPhase.paused:
        return context.trPair("Sesi Dijeda", "Session Paused");
      case _MeditationPhase.inhale:
        return context.trPair("Tarik Napas...", "Inhale...");
      case _MeditationPhase.hold:
        return context.trPair("Tahan...", "Hold...");
      case _MeditationPhase.exhale:
        return context.trPair("Hembuskan perlahan...", "Exhale slowly...");
      case _MeditationPhase.relax:
        return context.trPair("Rileks...", "Relax...");
      case _MeditationPhase.finished:
        return context.trPair(
            "Sesi Selesai. Tetap damai.", "Session Complete. Stay peaceful.");
    }
  }

  @override
  void initState() {
    super.initState();
    _initTts();
    _initAudio();

    // Parse duration string to seconds
    final durStr = widget.data['duration']?.toString() ?? '5 menit';
    final match = RegExp(r'\d+').firstMatch(durStr);
    int minutes = 5;
    if (match != null) {
      minutes = int.parse(match.group(0)!);
    }
    _initialDurationSeconds = minutes * 60;
    _timeRemaining = _initialDurationSeconds;

    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4), // 4 seconds inhale
    );

    _breathingAnimation = Tween<double>(begin: 0.6, end: 1.2).animate(
      CurvedAnimation(
          parent: _breathingController, curve: Curves.easeInOutSine),
    );
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage(AppL10n.isEnglish ? "en-US" : "id-ID");
    await _flutterTts.setSpeechRate(0.4); // Slower for meditation
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(0.9); // Deeper, calmer voice
  }

  void _initAudio() {
    // Pilih audio lokal terbundel sesuai tema meditasi (100% stabil & offline-ready)
    final titleLower = (widget.data['title']?.toString() ?? '').toLowerCase();
    final assetPath = titleLower.contains('hujan') || titleLower.contains('rain')
        ? 'assets/audio/hujan_rileks.mp3'
        : (titleLower.contains('ombak') ||
                titleLower.contains('ocean') ||
                titleLower.contains('pantai') ||
                titleLower.contains('tidur') ||
                titleLower.contains('sleep')
            ? 'assets/audio/ombak_damai.mp3'
            : 'assets/audio/musik_zen.mp3');

    _audioController = VideoPlayerController.asset(assetPath)
      ..initialize().then((_) {
        if (!mounted) return;
        _audioController?.setLooping(true);
        _audioController?.setVolume(0.35);
        setState(() {});
      }).catchError((_) {
        // Abaikan jika perangkat tidak mendukung pemutaran audio latar
      });
  }

  void _speak(String text) async {
    await _flutterTts.setLanguage(AppL10n.isEnglish ? "en-US" : "id-ID");
    await _flutterTts.speak(text);
  }

  void _togglePlay() {
    if (_isPlaying) {
      // Pause
      _cycleToken++;
      _timer?.cancel();
      _breathingController.stop();
      _flutterTts.stop();
      _audioController?.pause();
      setState(() {
        _isPlaying = false;
        _phase = _MeditationPhase.paused;
      });
    } else {
      // Play atau Replay dari awal bila waktu habis
      if (_timeRemaining <= 0) {
        _timeRemaining = _initialDurationSeconds;
        _breathingController.reset();
        _audioController?.seekTo(Duration.zero);
      }
      _cycleToken++;
      final activeToken = _cycleToken;
      setState(() {
        _isPlaying = true;
      });
      _startBreathingCycle(activeToken);
      if (_audioController?.value.isInitialized == true) {
        _audioController?.play();
      }

      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_timeRemaining > 0) {
          setState(() {
            _timeRemaining--;
          });
        } else {
          _finishSession();
        }
      });
    }
  }

  void _startBreathingCycle(int token) async {
    if (!mounted || !_isPlaying || token != _cycleToken) return;

    setState(() {
      _phase = _MeditationPhase.inhale;
    });
    _speak(trPair("Tarik napas panjang...", "Take a deep breath in..."));

    _breathingController.duration = const Duration(seconds: 4);
    await _breathingController.forward();
    if (!mounted || !_isPlaying || token != _cycleToken) return;

    setState(() {
      _phase = _MeditationPhase.hold;
    });
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted || !_isPlaying || token != _cycleToken) return;

    setState(() {
      _phase = _MeditationPhase.exhale;
    });
    _speak(trPair("Hembuskan perlahan...", "Exhale slowly..."));

    _breathingController.duration = const Duration(seconds: 4);
    await _breathingController.reverse();
    if (!mounted || !_isPlaying || token != _cycleToken) return;

    // Hold empty for 2s
    setState(() {
      _phase = _MeditationPhase.relax;
    });
    await Future.delayed(const Duration(seconds: 2));

    // Loop hanya jika siklus ini masih aktif
    if (mounted && _isPlaying && _timeRemaining > 0 && token == _cycleToken) {
      _startBreathingCycle(token);
    }
  }

  void _finishSession() {
    _cycleToken++;
    _timer?.cancel();
    _breathingController.stop();
    _audioController?.pause();
    if (!mounted) return;
    setState(() {
      _isPlaying = false;
      _timeRemaining = 0;
      _phase = _MeditationPhase.finished;
    });
    _speak(trPair(
        "Sesi meditasi selesai. Terima kasih telah meluangkan waktu untuk diri sendiri.",
        "Meditation session complete. Thank you for taking time for yourself."));
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breathingController.dispose();
    _flutterTts.stop();
    _audioController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<AppThemeExtension>();
    final instructionText = _phaseText(context, _phase);

    return Scaffold(
      backgroundColor:
          theme.scaffoldBackgroundColor, // Light, calm meditation bg
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          context.trPair('Meditasi', 'Meditation'),
          style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxHeight < 680;
            final outerSize = isCompact ? 180.0 : 250.0;
            final midSize = isCompact ? 140.0 : 200.0;
            final innerSize = isCompact ? 110.0 : 150.0;
            final emojiSize = isCompact ? 48.0 : 67.0;
            final timerSize = isCompact ? 38.0 : 51.0;
            final btnSize = isCompact ? 72.0 : 90.0;
            final btnIconSize = isCompact ? 40.0 : 50.0;
            final spacing = isCompact ? 14.0 : 32.0;

            return Column(
              children: [
                SizedBox(height: isCompact ? 8 : 16),
                Text(
                  widget.data['title'] ??
                      context.trPair('Latihan Pernapasan', 'Breathing Exercise'),
                  style: TextStyle(
                    fontSize: isCompact ? 22 : 27,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                    fontFamily: 'Poppins',
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    widget.data['desc'] ??
                        context.trPair('Tenangkan pikiran dan tubuh.',
                            'Calm your mind and body.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: isCompact ? 14 : 16,
                      color: theme.textTheme.bodyMedium?.color,
                      height: 1.4,
                    ),
                  ),
                ),

                Expanded(
                  child: Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Outer glow/ring
                        AnimatedBuilder(
                          animation: _breathingAnimation,
                          builder: (context, child) {
                            return Container(
                              width: outerSize * _breathingAnimation.value,
                              height: outerSize * _breathingAnimation.value,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ext?.info.withValues(alpha: 0.15) ??
                                    const Color(0xFF4FC3F7).withValues(alpha: 0.15),
                              ),
                            );
                          },
                        ),
                        AnimatedBuilder(
                          animation: _breathingAnimation,
                          builder: (context, child) {
                            return Container(
                              width: midSize * _breathingAnimation.value,
                              height: midSize * _breathingAnimation.value,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ext?.info.withValues(alpha: 0.25) ??
                                    const Color(0xFF4FC3F7).withValues(alpha: 0.25),
                              ),
                            );
                          },
                        ),
                        // Inner core
                        Container(
                          width: innerSize,
                          height: innerSize,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  ext?.info.withValues(alpha: 0.7) ??
                                      const Color(0xFF81D4FA),
                                  ext?.info ?? const Color(0xFF29B6F6)
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                    color: ext?.info ?? const Color(0xFF29B6F6),
                                    blurRadius: 30,
                                    spreadRadius: 5)
                              ]),
                          child: Center(
                            child: Text(
                              widget.data['emoji'] ?? '🧘',
                              style: TextStyle(fontSize: emojiSize),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Text Instruction
                AnimatedSwitcher(
                  duration: const Duration(seconds: 1),
                  child: Text(
                    instructionText,
                    key: ValueKey(_phase),
                    style: TextStyle(
                      fontSize: isCompact ? 20 : 25,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                      fontFamily: 'Poppins',
                      letterSpacing: 1.2,
                    ),
                  ),
                ),

                SizedBox(height: spacing),

                // Timer Display
                Text(
                  _formatTime(_timeRemaining),
                  style: TextStyle(
                    fontSize: timerSize,
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.onSurface,
                    fontFamily: 'Courier',
                    letterSpacing: 2,
                  ),
                ),

                SizedBox(height: spacing),

                // Play/Pause Control
                GestureDetector(
                  onTap: _togglePlay,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: btnSize,
                    height: btnSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isPlaying
                          ? theme.colorScheme.primary.withValues(alpha: 0.1)
                          : theme.colorScheme.primary,
                      border: Border.all(
                        color: theme.colorScheme.primary,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.colorScheme.primary.withValues(alpha: 0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        )
                      ],
                    ),
                    child: Icon(
                      _timeRemaining == 0
                          ? Icons.replay_rounded
                          : (_isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded),
                      size: btnIconSize,
                      color: _isPlaying ? theme.colorScheme.primary : Colors.white,
                    ),
                  ),
                ),

                SizedBox(height: isCompact ? 16 : 36),
              ],
            );
          },
        ),
      ),
    );
  }
}
