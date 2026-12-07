import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:math' as math;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:sehati_step_notif/sehati_step_notif.dart';
import '../inti/layanan/layanan_pedometer_latar.dart';
import '../inti/model/catatan_aktivitas.dart';
import '../inti/layanan/layanan_notifikasi.dart';
import '../inti/layanan/konfigurasi_layanan_latar.dart';
import '../inti/ml/gait_quality_index.dart';
import '../inti/l10n/app_l10n.dart';
import '../inti/model/streak_kesehatan.dart';
import '../inti/model/mode_puasa.dart';

class ActivityProvider extends ChangeNotifier {
  static const String smokingStatusNone = 'tidak_merokok';
  static const String smokingStatusActive = 'merokok';
  static const String smokingStatusPassive = 'terpapar_asap';

  // ── Debounce & Sync Status ────────────────────────────────────────────────
  Timer? _syncDebounceTimer;
  static const _syncDebounceDelay = Duration(seconds: 5);
  bool _isSyncing = false;
  bool _isOnline = true;
  String? _lastSyncError;

  bool get isSyncing => _isSyncing;
  bool get isOnline => _isOnline;
  String? get lastSyncError => _lastSyncError;

  double _runningDistance = 0.0; // in km
  double _walkingDistance = 0.0; // in km
  int _waterGlasses = 0;
  double _weight = 70.0;
  double _heightCm = 173.0;
  double _bmi = 22.0;
  int _age = 25; // Default age
  String _gender = 'Pria'; // Default gender
  String _userName = 'User';
  String _userEmail = '';
  String? _photoUrl;

  // Status merokok
  String _smokingStatus = smokingStatusNone;
  bool _isSmoker = false;
  DateTime? _smokeFreeSince;
  bool _stressManaged = true;
  bool _sleepAdequateHabit = true;
  int _moderateActivityMinutesPerWeek = 150;
  int _sugaryDrinksPerWeek = 2;

  // Log tidur harian
  List<SleepRecord> _sleepLogs = [];

  String? _workoutGoal;
  String? _workoutLevel;
  List<String> _workoutMuscleGroups = [];
  String? _workoutEquipment;
  int? _workoutFrequency;
  String? _activeDietProgram; // Tracks the name of the active diet
  int? _activeDietCalories; // Tracks the target calories of the active diet
  String _fastingMode = FastingModes.none; // none | ramadan | qadha | kafarat | senin_kamis | ayyamul_bidh | syawal | arafah | tasua_asyura | daud | syaban_haram | if
  int _ramadanIftarMinute = 18 * 60; // default 18:00 (Maghrib)
  int _ramadanSuhoorEndMinute = 4 * 60 + 30; // default 04:30 (Imsak/Subuh)
  int _ifEatStartMinute = 12 * 60; // default 12:00
  int _ifEatEndMinute = 20 * 60; // default 20:00
  int _fastingTargetDays = 0; // Target hari (Ramadan=30, Qadha, Kafarat, Syawal=6, dll)
  Set<String> _fastingCompletedDates = {}; // Tanggal selesai puasa (yyyy-MM-dd)
  DateTime? _fastingDaudStartDate; // Tanggal mulai acuan Puasa Daud
  int _hijriDayOffset = 0; // Koreksi hilal / Sidang Isbat (-2..+2)
  String? _fastingTodayOverrideDate; // Tanggal override manual (yyyy-MM-dd)
  bool? _fastingTodayOverrideActive; // true=puasa hari ini, false=udzur/tidak puasa hari ini

  int _waterTarget = 8;
  int _stepTarget = 10000;
  final int _baseCalorieTarget = 2100;

  int get waterTarget => _waterTarget > 0 ? _waterTarget : 8;
  int get stepTarget => _stepTarget > 0 ? _stepTarget : 10000;

  int get calorieTarget =>
      (_activeDietCalories != null && _activeDietCalories! > 0)
          ? _activeDietCalories!
          : _baseCalorieTarget;
  int _calorieConsumed = 0; // Dynamic now

  List<ActivityRecord> _history = [];
  List<DailySummary> _dailySummaries = [];
  List<FoodLog> _foodLogs = [];
  String? _latestDailyBriefing;
  Set<String> _qualifiedStreakDates = {};
  Set<String> _celebratedStreakDates = {};
  int _longestStreak = 0;
  StreakCelebrationEvent? _pendingStreakCelebration;

  String? get latestDailyBriefing => _latestDailyBriefing;

  void setLatestDailyBriefing(String text) {
    if (_latestDailyBriefing == text) return;
    _latestDailyBriefing = text;
    notifyListeners();
  }

  StreamSubscription<List<Map<String, dynamic>>>? _sleepLogsSubscription;

  // Pedometer passive states
  int _passiveSteps = 0;
  int _initialStepCount = -1;
  int _lastKnownTotalSteps = -1;
  StreamSubscription<StepCount>? _stepSubscription;
  StreamSubscription? _bgServiceSubscription;
  StreamSubscription<NativeStepSnapshot>? _nativeStepSubscription;

  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _todayStatsSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _dailySummariesSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _foodLogsSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _historySubscription;

  ActivityProvider() {
    // Run init in a safe async block
    _safeInit();
  }

  Future<void> _safeInit() async {
    try {
      await _init();
      _authSubscription =
          Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        final AuthChangeEvent event = data.event;
        final user = data.session?.user;
        if (event == AuthChangeEvent.signedIn ||
            event == AuthChangeEvent.initialSession) {
          if (user != null) {
            _init(); // Reload data with correct prefix
            loadProfile();
          }
        } else if (event == AuthChangeEvent.signedOut) {
          _resetInMemoryStateOnSignOut();
        }
      }, onError: (e) => debugPrint('Auth subscription error: $e'));
    } catch (e) {
      debugPrint('ActivityProvider critical init error: $e');
    }
  }

  /// Bersihkan seluruh state in-memory & stream saat user sign out agar data tidak bocor antar akun
  void _resetInMemoryStateOnSignOut() {
    _cancelFirestoreStreams();
    _syncDebounceTimer?.cancel();
    _runningDistance = 0.0;
    _walkingDistance = 0.0;
    _waterGlasses = 0;
    _calorieConsumed = 0;
    _passiveSteps = 0;
    _userName = 'User';
    _userEmail = '';
    _photoUrl = null;
    _history = [];
    _dailySummaries = [];
    _foodLogs = [];
    _sleepLogs = [];
    _qualifiedStreakDates = {};
    _celebratedStreakDates = {};
    _longestStreak = 0;
    _latestDailyBriefing = null;
    _activeDietProgram = null;
    _activeDietCalories = null;
    _fastingMode = FastingModes.none;
    _fastingTargetDays = 0;
    _fastingCompletedDates = {};
    _fastingDaudStartDate = null;
    _fastingTodayOverrideDate = null;
    _fastingTodayOverrideActive = null;
    _mbti = null;
    _pregnancyLmpDate = null;
    _isPregnancyConfigured = false;
    notifyListeners();
  }

  User? get _currentUserSafe {
    try {
      return Supabase.instance.client.auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  /// Public getter for user prefix (for background service)
  String get userPrefix {
    final user = _currentUserSafe;
    return user != null ? '${user.id}_' : 'guest_';
  }

  String get _prefix {
    final user = _currentUserSafe;
    return user != null ? '${user.id}_' : 'guest_';
  }

  void _syncDailyStepNotification() {
    try {
      final totalSteps = steps;
      final distKm = (_runningDistance + _walkingDistance + (_passiveSteps * 0.0007));
      NotificationService().updateDailyStepNotification(
        steps: totalSteps,
        targetSteps: _stepTarget,
        calories: caloriesBurned,
        distanceKm: distKm,
      );
    } catch (e) {
      debugPrint('[ActivityProvider] Error updating step notification: $e');
    }
  }

  Future<void> _init() async {
    await initializeDateFormatting('id_ID', null);
    await initializeDateFormatting('en_US', null);
    if (_isDisposed) return;
    await _loadData();
    if (_isDisposed) return;
    _syncDailyStepNotification();
    _initPedometer();
    _cancelFirestoreStreams();
    _setupFirestoreStreams();
    _startMidnightCheckTimer();
  }

  int _stepsAtLastSave = 0;

  void _applyNativeSnapshot(
    NativeStepSnapshot snapshot, {
    bool saveIfChanged = true,
  }) {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (snapshot.date.isNotEmpty && snapshot.date != todayStr) return;

    final candidatePassive = math.max(0, snapshot.steps - activeSteps);
    bool changed = false;

    if (candidatePassive > _passiveSteps) {
      _passiveSteps = candidatePassive;
      changed = true;
    }

    if (snapshot.lastSensorTotal >= 0 &&
        snapshot.lastSensorTotal > _lastKnownTotalSteps) {
      _lastKnownTotalSteps = snapshot.lastSensorTotal;
      if (_initialStepCount != -1 &&
          snapshot.lastSensorTotal > _initialStepCount) {
        _initialStepCount = snapshot.lastSensorTotal;
      }
      changed = true;
    }

    if (changed) {
      if (saveIfChanged && (_passiveSteps - _stepsAtLastSave).abs() >= 3) {
        _stepsAtLastSave = _passiveSteps;
        _saveData();
      }
      notifyListeners();
    }
  }

  /// Segarkan langkah terbaru langsung dari layanan sensor native Android (tanpa tunggu buka ulang).
  Future<void> refreshFromNativeSteps() async {
    try {
      await SehatiStepNotif.flushSensor();
      final snapshot = await SehatiStepNotif.getSnapshot();
      if (snapshot != null) {
        _applyNativeSnapshot(snapshot, saveIfChanged: false);
        await _saveData();
      }
      final status = await Permission.activityRecognition.status;
      if (status.isGranted) {
        await SehatiStepNotif.startStepService();
      }
    } catch (e) {
      debugPrint('[ActivityProvider] refreshFromNativeSteps warning: $e');
    }
  }

  Future<void> _initPedometer() async {
    // Cancel existing if any
    await _stepSubscription?.cancel();
    _stepsAtLastSave = _passiveSteps;
    // BUGFIX: Reset _initialStepCount so the first event after re-init
    // triggers the recovery logic (recover steps taken while app was closed).
    _initialStepCount = -1;

    final status = await Permission.activityRecognition.status;
    if (status.isGranted) {
      // 1. Subscribe langsung ke stream sensor native Android (maxReportLatency=0 + flush berkala)
      await _nativeStepSubscription?.cancel();
      _nativeStepSubscription = SehatiStepNotif.stepEventsStream.listen(
        (snapshot) {
          _applyNativeSnapshot(snapshot);
        },
        onError: (e) => debugPrint('[ActivityProvider] Native step stream error: $e'),
      );

      // 2. Pastikan layanan foreground native bertipe 'health' aktif (tidak butuh izin lokasi)
      bool nativeStarted = false;
      try {
        nativeStarted = await SehatiStepNotif.startStepService();
        if (nativeStarted) {
          await SehatiStepNotif.flushSensor();
          final snap = await SehatiStepNotif.getSnapshot();
          if (snap != null) {
            _applyNativeSnapshot(snap, saveIfChanged: false);
          }
        }
      } catch (e) {
        debugPrint('[ActivityProvider] Native step service start warning: $e');
      }

      // 3. Auto-start background service terpadu jika izin lokasi juga tersedia (GPS/workout)
      try {
        await PedometerBackgroundService.startContinuousTracking(
          userPrefix: _prefix,
          stepTarget: _stepTarget,
        );
      } catch (e) {
        debugPrint('[ActivityProvider] Auto-start continuous tracking warning: $e');
      }

      // Listen to background service updates for real-time synchronization
      _bgServiceSubscription?.cancel();
      try {
        final service = FlutterBackgroundService();
        _bgServiceSubscription = service.on('pedometerUpdate').listen((data) {
          if (data != null && data['passiveSteps'] != null) {
            final bgSteps = data['passiveSteps'] as int;
            if (bgSteps > _passiveSteps) {
              _passiveSteps = bgSteps;
              if (!nativeStarted) {
                _syncDailyStepNotification();
              }
              notifyListeners();
            }
            // Karena background service aktif mengalirkan data langkah,
            // batalkan listener lokal untuk menghindari duplikasi perhitungan
            if (_stepSubscription != null) {
              _stepSubscription?.cancel();
              _stepSubscription = null;
            }
          }
        });
      } catch (_) {}

      if (nativeStarted) {
        await _stepSubscription?.cancel();
        _stepSubscription = null;
        return;
      }

      _stepSubscription = Pedometer.stepCountStream.listen(
        (StepCount event) {
          debugPrint('Pedometer Event: ${event.steps} steps');
          if (_initialStepCount == -1) {
            // First event since app opened/provider initialized
            if (_lastKnownTotalSteps != -1 &&
                event.steps > _lastKnownTotalSteps) {
              // Recover steps taken while app was closed
              final delta = event.steps - _lastKnownTotalSteps;
              _passiveSteps += delta;
              debugPrint('Recovered $delta steps from background');
              _syncDailyStepNotification();
            }
            _initialStepCount = event.steps;
            _lastKnownTotalSteps = event.steps;
            _saveData();
            _syncDailyStepNotification();
            notifyListeners();
          } else {
            final delta = event.steps - _initialStepCount;
            if (delta > 0) {
              _passiveSteps += delta;
              _initialStepCount = event.steps;
              _lastKnownTotalSteps = event.steps;

              _syncDailyStepNotification();

              // Save every 3 steps so data persists reliably across updates/restarts
              if ((_passiveSteps - _stepsAtLastSave).abs() >= 3) {
                _saveData();
                _stepsAtLastSave = _passiveSteps;
              }
              notifyListeners();
            } else if (delta < 0) {
              // Device rebooted, reset counters
              debugPrint('Pedometer reset detected (reboot?)');
              _initialStepCount = event.steps;
              _lastKnownTotalSteps = event.steps;
              _saveData();
              _syncDailyStepNotification();
            }
          }
        },
        onError: (error) => debugPrint('Pedometer Error: $error'),
      );
    }
  }

  Future<bool> requestActivityPermissions() async {
    // Request multiple permissions at once
    final statuses = await [
      Permission.activityRecognition,
      Permission.location,
      Permission.sensors,
      Permission.notification,
    ].request();
    await NotificationService().requestPermission();

    final isGranted =
        statuses[Permission.activityRecognition]?.isGranted ?? false;
    if (isGranted) {
      await _initPedometer();
      try {
        await PedometerBackgroundService.startContinuousTracking(
          userPrefix: _prefix,
          stepTarget: _stepTarget,
        );
      } catch (_) {}
    }
    notifyListeners();
    return isGranted;
  }

  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    _midnightCheckTimer?.cancel();
    _authSubscription?.cancel();
    _stepSubscription?.cancel();
    _bgServiceSubscription?.cancel();
    _nativeStepSubscription?.cancel();
    _syncDebounceTimer?.cancel();
    _cancelFirestoreStreams();
    super.dispose();
  }

  // ── Firestore Real-time Streams ──────────────────────────────────────────

  void _cancelFirestoreStreams() {
    _todayStatsSubscription?.cancel();
    _dailySummariesSubscription?.cancel();
    _foodLogsSubscription?.cancel();
    _historySubscription?.cancel();
    _sleepLogsSubscription?.cancel();
    _todayStatsSubscription = null;
    _dailySummariesSubscription = null;
    _foodLogsSubscription = null;
    _historySubscription = null;
    _sleepLogsSubscription = null;
  }

  void _setupFirestoreStreams() {
    final user = _currentUserSafe;
    if (user == null) return;

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    // Stream 1: today's daily stats (water, calories, steps, distance)
    try {
      _todayStatsSubscription = Supabase.instance.client
          .from('daily_stats')
          .stream(primaryKey: ['user_id', 'date'])
          .eq('user_id', user.id)
          .listen((docs) {
            final todayDocs = docs.where((d) => d['date'] == todayStr).toList();
            if (todayDocs.isEmpty) return;
            final data = todayDocs.first;
            bool changed = false;
            final w = (data['water_glasses'] as int?) ?? _waterGlasses;
            final c = (data['calorie_consumed'] as int?) ?? _calorieConsumed;
            final s = (data['passive_steps'] as int?) ?? _passiveSteps;
            final r = (data['running_distance'] as num?)?.toDouble() ??
                _runningDistance;
            final wk = (data['walking_distance'] as num?)?.toDouble() ??
                _walkingDistance;

            if (w != _waterGlasses) {
              _waterGlasses = w;
              changed = true;
            }
            // BUGFIX: Hanya update _calorieConsumed dari server jika nilainya
            // LEBIH BESAR dari lokal. Ini mencegah data stale (calorie_consumed: 0)
            // dari server menimpa kalori yang sudah dihitung lokal — terutama
            // karena sync ke daily_stats pakai debounce 5 detik setelah addFoodLog.
            if (c > _calorieConsumed) {
              _calorieConsumed = c;
              changed = true;
            }
            // BUGFIX: Hanya update _passiveSteps dari Supabase jika nilainya
            // lebih besar dari nilai lokal saat ini. Langkah tidak bisa berkurang
            // dalam satu hari tanpa reset — ini mencegah data stale dari server
            // menimpa langkah yang sudah dihitung oleh pedometer lokal.
            if (s > _passiveSteps) {
              _passiveSteps = s;
              changed = true;
            }
            if (r != _runningDistance) {
              _runningDistance = r;
              changed = true;
            }
            if (wk != _walkingDistance) {
              _walkingDistance = wk;
              changed = true;
            }
            if (changed) notifyListeners();
          }, onError: (e) {
            debugPrint('TodayStats stream error: $e');
            // Don't close, let it try to reconnect or fallback to local
          });
    } catch (e) {
      debugPrint('TodayStats stream setup error: $e');
    }

    // Stream 2: daily summaries collection (last 30 days, real-time history)
    try {
      _dailySummariesSubscription = Supabase.instance.client
          .from('daily_summaries')
          .stream(primaryKey: ['user_id', 'date'])
          .eq('user_id', user.id)
          .order('date', ascending: false)
          .limit(30)
          .listen((docs) {
            if (docs.isEmpty) return;
            try {
              final fetched = docs
                  .map((d) => DailySummary.fromJson(Map<String, dynamic>.from(d)))
                  .toList();
              _mergeDailySummaries(fetched);
              notifyListeners();
            } catch (e) {
              debugPrint('DailySummaries parse error: $e');
            }
          }, onError: (e) => debugPrint('DailySummaries stream error: $e'));
    } catch (e) {
      debugPrint('DailySummaries stream setup error: $e');
    }

    // Stream 3: today's food logs
    try {
      _foodLogsSubscription = Supabase.instance.client
          .from('food_logs')
          .stream(primaryKey: ['user_id', 'date'])
          .eq('user_id', user.id)
          .listen((docs) {
            try {
              final todayDocs = docs.where((d) => d['date'] == todayStr).toList();
              if (todayDocs.isEmpty) {
                // BUG FIX: Jika tidak ada data hari ini di server (hari baru / belum ada),
                // jangan langsung return — tetap notify agar UI konsisten dengan state lokal.
                // Jangan reset _foodLogs di sini karena lokal sudah benar (addFoodLog
                // sudah update lokal sebelum sync ke server).
                return;
              }
              final data = todayDocs.first;
              final items = data['items'] as List<dynamic>?;
              if (items == null) return;
              final fetched = items
                  .whereType<Map>()
                  .map((e) => FoodLog.fromJson(Map<String, dynamic>.from(e)))
                  .toList();
              // Hanya update jika data dari server lebih banyak/baru dari lokal
              // (mencegah overwrite data lokal yang belum tersync)
              if (fetched.length >= _foodLogs.length) {
                _foodLogs = fetched;
                // BUGFIX: Recalculate _calorieConsumed dari food logs setelah sync.
                // Ini memastikan kalori yang tampil di beranda selalu konsisten
                // dengan daftar makanan, meskipun daily_stats belum ter-sync.
                final totalCalFromLogs =
                    fetched.fold<int>(0, (sum, f) => sum + f.calories);
                if (totalCalFromLogs > _calorieConsumed) {
                  _calorieConsumed = totalCalFromLogs;
                }
                notifyListeners();
              }
            } catch (e) {
              debugPrint('FoodLogs parse error: $e');
            }
          }, onError: (e) => debugPrint('FoodLogs stream error: $e'));
    } catch (e) {
      debugPrint('FoodLogs stream setup error: $e');
    }

    // Stream 4: activity history
    try {
      _historySubscription = Supabase.instance.client
          .from('activity_history')
          .stream(primaryKey: ['id'])
          .eq('user_id', user.id)
          .order('date', ascending: false)
          .limit(100)
          .listen((docs) {
            if (docs.isEmpty) return;
            try {
              final fetched = docs
                  .map((d) =>
                      ActivityRecord.fromJson(Map<String, dynamic>.from(d)))
                  .toList();
              _history = fetched;
              notifyListeners();
            } catch (e) {
              debugPrint('History parse error: $e');
            }
          }, onError: (e) => debugPrint('History stream error: $e'));
    } catch (e) {
      debugPrint('History stream setup error: $e');
    }

    // Stream 5: sleep logs
    try {
      _sleepLogsSubscription = Supabase.instance.client
          .from('sleep_logs')
          .stream(primaryKey: ['user_id', 'date'])
          .eq('user_id', user.id)
          .order('date', ascending: false)
          .limit(60)
          .listen((docs) {
            if (docs.isEmpty) return;
            try {
              final fetched = docs
                  .map((d) => SleepRecord.fromJson(Map<String, dynamic>.from(d)))
                  .toList();
              _sleepLogs = fetched;
              notifyListeners();
            } catch (e) {
              debugPrint('SleepLogs parse error: $e');
            }
          }, onError: (e) => debugPrint('SleepLogs stream error: $e'));
    } catch (e) {
      debugPrint('SleepLogs stream setup error: $e');
    }
  }

  Future<void> _syncDailySummaryToFirestore(DailySummary summary) async {
    final user = _currentUserSafe;
    if (user == null) return;
    try {
      final summaryJson = summary.toSupabaseJson(user.id);
      await Supabase.instance.client
          .from('daily_summaries')
          .upsert(summaryJson, onConflict: 'user_id, date');
    } catch (e) {
      debugPrint('DailySummary Supabase sync error: $e');
    }
  }

  void _mergeDailySummaries(List<DailySummary> incoming) {
    if (incoming.isEmpty) return;
    final Map<String, DailySummary> map = {};
    for (final s in _dailySummaries) {
      map[s.date] = s;
    }
    for (final s in incoming) {
      if (!map.containsKey(s.date)) {
        map[s.date] = s;
      } else {
        final existing = map[s.date]!;
        final maxSteps = math.max(existing.steps, s.steps);
        final maxCalBurned =
            math.max(existing.caloriesBurned, s.caloriesBurned);
        final maxCalConsumed =
            math.max(existing.caloriesConsumed, s.caloriesConsumed);
        final maxWater = math.max(existing.waterGlasses, s.waterGlasses);
        final maxSleep = math.max(existing.sleepHours, s.sleepHours);
        final food = s.foodLogs.length >= existing.foodLogs.length
            ? s.foodLogs
            : existing.foodLogs;
        map[s.date] = DailySummary(
          date: s.date,
          caloriesConsumed: maxCalConsumed,
          caloriesBurned: maxCalBurned,
          steps: maxSteps,
          waterGlasses: maxWater,
          sleepHours: maxSleep,
          isSmoker: s.isSmoker || existing.isSmoker,
          foodLogs: food,
        );
      }
    }
    _dailySummaries = map.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date)); // newest first
    if (_dailySummaries.length > 30) {
      _dailySummaries = _dailySummaries.sublist(0, 30);
    }
    _saveDailySummariesToPrefs();
  }

  Future<void> _saveDailySummariesToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '${_prefix}dailySummaries',
        jsonEncode(_dailySummaries.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Error saving dailySummaries to prefs: $e');
    }
  }

  Future<void> _backfillGapSummaries(DateTime fromDate, DateTime toDate) async {
    final user = _currentUserSafe;
    final fromStr = DateFormat('yyyy-MM-dd').format(fromDate);
    final toStr = DateFormat('yyyy-MM-dd').format(toDate);

    final existingDates = _dailySummaries.map((s) => s.date).toSet();
    final List<DailySummary> recoveredList = [];

    final Map<String, Map<String, dynamic>> serverStatsMap = {};
    final Map<String, List<FoodLog>> serverFoodLogsMap = {};
    if (user != null) {
      try {
        final statsDocs = await Supabase.instance.client
            .from('daily_stats')
            .select()
            .eq('user_id', user.id)
            .gte('date', fromStr)
            .lte('date', toStr);
        for (final doc in statsDocs) {
          if (doc['date'] != null) {
            serverStatsMap[doc['date'].toString()] =
                Map<String, dynamic>.from(doc);
          }
        }
      } catch (e) {
        debugPrint('Backfill stats query error: $e');
      }

      try {
        final foodDocs = await Supabase.instance.client
            .from('food_logs')
            .select()
            .eq('user_id', user.id)
            .gte('date', fromStr)
            .lte('date', toStr);
        for (final doc in foodDocs) {
          final d = doc['date']?.toString();
          final items = doc['items'] as List<dynamic>?;
          if (d != null && items != null) {
            serverFoodLogsMap[d] = items
                .whereType<Map>()
                .map((e) => FoodLog.fromJson(Map<String, dynamic>.from(e)))
                .toList();
          }
        }
      } catch (e) {
        debugPrint('Backfill food logs query error: $e');
      }
    }

    DateTime cur = fromDate.add(const Duration(days: 1));
    final endDay = DateTime(toDate.year, toDate.month, toDate.day);

    while (cur.isBefore(endDay)) {
      final dateKey = DateFormat('yyyy-MM-dd').format(cur);
      if (!existingDates.contains(dateKey)) {
        final stat = serverStatsMap[dateKey];
        final food = serverFoodLogsMap[dateKey] ?? [];

        if (stat != null) {
          final pSteps = (stat['passive_steps'] as int?) ?? 0;
          final rDist = (stat['running_distance'] as num?)?.toDouble() ?? 0.0;
          final wDist = (stat['walking_distance'] as num?)?.toDouble() ?? 0.0;
          final wGlasses = (stat['water_glasses'] as int?) ?? 0;
          final calConsumed = (stat['calorie_consumed'] as int?) ?? 0;
          final calBurned = (rDist * 60 + wDist * 45 + pSteps * 0.03).round();
          final totalSteps = pSteps + ((rDist + wDist) * 1400).round();

          final recovered = DailySummary(
            date: dateKey,
            caloriesConsumed: calConsumed,
            caloriesBurned: calBurned,
            steps: totalSteps,
            waterGlasses: wGlasses,
            foodLogs: food,
          );
          recoveredList.add(recovered);
          _syncDailySummaryToFirestore(recovered);
        } else {
          final placeholder = DailySummary(
            date: dateKey,
            caloriesConsumed: 0,
            caloriesBurned: 0,
            steps: 0,
            waterGlasses: 0,
            foodLogs: food,
          );
          recoveredList.add(placeholder);
          _syncDailySummaryToFirestore(placeholder);
        }
      }
      cur = cur.add(const Duration(days: 1));
    }

    if (recoveredList.isNotEmpty) {
      _mergeDailySummaries(recoveredList);
      notifyListeners();
      debugPrint(
          '[ActivityProvider] Backfilled ${recoveredList.length} missing daily summaries');
    }
  }

  Timer? _midnightCheckTimer;

  void _startMidnightCheckTimer() {
    if (_isDisposed) return;
    _midnightCheckTimer?.cancel();
    _midnightCheckTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (_isDisposed) {
        _midnightCheckTimer?.cancel();
        return;
      }
      checkDateRollover();
    });
  }

  Future<void> checkDateRollover() async {
    final prefs = await SharedPreferences.getInstance();
    final lastDateStr = prefs.getString('${_prefix}lastDate');
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    if (lastDateStr != null && lastDateStr != todayStr) {
      debugPrint(
          '[ActivityProvider] Date rollover detected in real-time ($lastDateStr -> $todayStr)');
      await _loadData();
      notifyListeners();
    }
  }

  Future<void> _syncFoodLogsToFirestore() async {
    final user = _currentUserSafe;
    if (user == null) return;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    try {
      await Supabase.instance.client.from('food_logs').upsert({
        'user_id': user.id,
        'date': todayStr,
        'items': _foodLogs.map((e) => e.toJson()).toList(),
        'last_update': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id, date');

      // Update langsung kalori di daily_stats agar server segera konsisten tanpa menunggu debounce
      await Supabase.instance.client.from('daily_stats').upsert({
        'user_id': user.id,
        'date': todayStr,
        'calorie_consumed': _calorieConsumed,
        'last_update': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id, date');
    } catch (e) {
      debugPrint('FoodLogs Supabase sync error: $e');
    }
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      await prefs.reload();
    } catch (_) {}

    // ── Persistent User Profile & Targets (NEVER reset on date rollover) ──
    final savedName = prefs.getString('${_prefix}userName') ??
        prefs.getString('global_user_name');
    if (savedName != null &&
        savedName.trim().isNotEmpty &&
        savedName.trim().toLowerCase() != 'user') {
      _userName = savedName.trim();
    }

    _stepTarget = prefs.getInt('bg_step_target') ??
        prefs.getInt('${_prefix}stepTarget') ??
        prefs.getInt('global_step_target') ??
        10000;
    _waterTarget = prefs.getInt('${_prefix}waterTarget') ?? 8;
    _bmi = prefs.getDouble('${_prefix}bmi') ?? 22.4;
    _age = prefs.getInt('${_prefix}age') ?? 25;
    _gender = prefs.getString('${_prefix}gender') ?? 'Pria';
    _smokingStatus = _normalizeSmokingStatus(
      prefs.getString('${_prefix}smokingStatus'),
      legacyIsSmoker: prefs.getBool('${_prefix}isSmoker'),
    );
    _isSmoker = _smokingStatus == smokingStatusActive;
    _stressManaged =
        prefs.getBool('${_prefix}lifestyleStressManaged') ?? true;
    _sleepAdequateHabit =
        prefs.getBool('${_prefix}lifestyleSleepAdequate') ?? true;
    _moderateActivityMinutesPerWeek =
        prefs.getInt('${_prefix}lifestyleActivityMinutesPerWeek') ?? 150;
    _sugaryDrinksPerWeek =
        prefs.getInt('${_prefix}lifestyleSugaryDrinksPerWeek') ?? 2;
    _workoutGoal = prefs.getString('${_prefix}workoutGoal');
    _workoutLevel = prefs.getString('${_prefix}workoutLevel');
    final muscleGroupsJson = prefs.getString('${_prefix}workoutMuscleGroups');
    if (muscleGroupsJson != null) {
      try {
        final List<dynamic> mg = jsonDecode(muscleGroupsJson);
        _workoutMuscleGroups = mg.map((e) => e.toString()).toList();
      } catch (_) {}
    }
    _workoutEquipment = prefs.getString('${_prefix}workoutEquipment');
    _workoutFrequency = prefs.getInt('${_prefix}workoutFrequency');
    _activeDietProgram = prefs.getString('${_prefix}activeDietProgram');
    _activeDietCalories = prefs.getInt('${_prefix}activeDietCalories');
    final savedFastingMode =
        prefs.getString('${_prefix}fastingMode') ?? FastingModes.none;
    _fastingMode = FastingModes.isValid(savedFastingMode)
        ? savedFastingMode.trim().toLowerCase()
        : FastingModes.none;
    _ramadanIftarMinute =
        prefs.getInt('${_prefix}ramadanIftarMinute') ?? _ramadanIftarMinute;
    _ramadanSuhoorEndMinute =
        prefs.getInt('${_prefix}ramadanSuhoorEndMinute') ??
            _ramadanSuhoorEndMinute;
    _ifEatStartMinute =
        prefs.getInt('${_prefix}ifEatStartMinute') ?? _ifEatStartMinute;
    _ifEatEndMinute =
        prefs.getInt('${_prefix}ifEatEndMinute') ?? _ifEatEndMinute;
    _fastingTargetDays = prefs.getInt('${_prefix}fastingTargetDays') ??
        FastingModes.getInfo(_fastingMode).defaultTargetDays;
    final completedRaw =
        prefs.getStringList('${_prefix}fastingCompletedDates') ?? const [];
    _fastingCompletedDates = completedRaw.toSet();
    final daudIso = prefs.getString('${_prefix}fastingDaudStartDate');
    _fastingDaudStartDate =
        daudIso != null ? DateTime.tryParse(daudIso) : null;
    _hijriDayOffset =
        (prefs.getInt('${_prefix}hijriDayOffset') ?? 0).clamp(-2, 2);
    _fastingTodayOverrideDate =
        prefs.getString('${_prefix}fastingTodayOverrideDate');
    _fastingTodayOverrideActive =
        prefs.containsKey('${_prefix}fastingTodayOverrideActive')
            ? prefs.getBool('${_prefix}fastingTodayOverrideActive')
            : null;

    _latestDailyBriefing = prefs.getString('nubi_latest_daily_briefing');

    final historyListJson = prefs.getString('${_prefix}dailySummaries');
    if (historyListJson != null) {
      try {
        final List<dynamic> mapped = jsonDecode(historyListJson);
        _dailySummaries = mapped.map((e) => DailySummary.fromJson(e)).toList();
      } catch (_) {}
    }

    // Load sleep logs from prefs
    final sleepLogsJson = prefs.getString('${_prefix}sleepLogs');
    if (sleepLogsJson != null) {
      try {
        final List<dynamic> sl = jsonDecode(sleepLogsJson);
        _sleepLogs = sl.map((e) => SleepRecord.fromJson(e)).toList();
      } catch (_) {}
    }

    // Load & reconstruct qualified streak dates (dipertahankan >30 hari)
    final savedStreakDates = prefs.getStringList('${_prefix}streakDates') ?? [];
    final savedCelebrated =
        prefs.getStringList('${_prefix}celebratedStreakDates') ?? [];
    _qualifiedStreakDates = savedStreakDates.toSet();
    _celebratedStreakDates = savedCelebrated.toSet();
    _longestStreak = prefs.getInt('${_prefix}longestStreak') ?? 0;

    final savedSmokeFreeSince = prefs.getString('${_prefix}smokeFreeSince');
    if (savedSmokeFreeSince != null) {
      _smokeFreeSince = DateTime.tryParse(savedSmokeFreeSince);
    }
    if (_smokingStatus == smokingStatusNone && _smokeFreeSince == null) {
      DateTime earliest = DateTime.now();
      for (final s in _dailySummaries) {
        final dt = DateTime.tryParse(s.date);
        if (dt != null && dt.isBefore(earliest)) earliest = dt;
      }
      for (final slp in _sleepLogs) {
        final dt = DateTime.tryParse(slp.date);
        if (dt != null && dt.isBefore(earliest)) earliest = dt;
      }
      _smokeFreeSince = earliest;
      prefs.setString('${_prefix}smokeFreeSince', earliest.toIso8601String());
    }

    final sleepByDate = <String, double>{
      for (final slp in _sleepLogs) slp.date: slp.durationHours,
    };
    for (final s in _dailySummaries) {
      if (HealthStreakCalculator.isSummaryQualified(
        s,
        stepTarget: _stepTarget,
        waterTarget: _waterTarget,
        sleepHoursOverride: sleepByDate[s.date] ?? 0.0,
      )) {
        _qualifiedStreakDates.add(s.date);
      }
    }

    // Reset daily Check
    final lastDateStr = prefs.getString('${_prefix}lastDate');
    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);

    if (lastDateStr != null && lastDateStr != todayStr) {
      // Save yesterday's summary before resetting
      final summary = DailySummary(
        date: lastDateStr,
        caloriesConsumed: prefs.getInt('${_prefix}calorieConsumed') ?? 0,
        caloriesBurned:
            ((prefs.getDouble('${_prefix}runningDistance') ?? 0.0) * 60 +
                    (prefs.getDouble('${_prefix}walkingDistance') ?? 0.0) * 45 +
                    (prefs.getInt('${_prefix}passiveSteps') ?? 0) * 0.03)
                .round(),
        steps: (prefs.getInt('${_prefix}passiveSteps') ?? 0) +
            (((prefs.getDouble('${_prefix}runningDistance') ?? 0.0) +
                        (prefs.getDouble('${_prefix}walkingDistance') ?? 0.0)) *
                    1400)
                .round(),
        waterGlasses: prefs.getInt('${_prefix}waterGlasses') ?? 0,
        isSmoker: _smokingStatus != smokingStatusNone,
        foodLogs: List<FoodLog>.from(_foodLogs), // Capture food logs
      );

      _mergeDailySummaries([summary]);
      _syncDailySummaryToFirestore(summary); // persist to Supabase for realtime

      _runningDistance = 0.0;
      _walkingDistance = 0.0;
      _waterGlasses = 0;
      _calorieConsumed = 0;
      _passiveSteps = 0;
      _foodLogs = [];
      _initialStepCount = -1; // reset for new day
      prefs.setString('${_prefix}lastDate', todayStr);
      prefs.remove('${_prefix}foodLogs'); // Clear prefs too

      try {
        final nativeSnap = await SehatiStepNotif.getSnapshot();
        if (nativeSnap != null &&
            nativeSnap.date == todayStr &&
            nativeSnap.steps > 0) {
          _passiveSteps = nativeSnap.steps;
          if (nativeSnap.lastSensorTotal >= 0) {
            _lastKnownTotalSteps = nativeSnap.lastSensorTotal;
          }
        } else {
          await SehatiStepNotif.syncFromFlutter(
            steps: 0,
            lastSensorTotal: _lastKnownTotalSteps,
            target: _stepTarget,
            calories: 0,
            isEnglish: AppL10n.isEnglish,
            forceReset: true,
          );
        }
      } catch (_) {}

      _saveData();

      // Check for multi-day gap (e.g. 28 Aug -> 6 Sep)
      final lastDateParsed = DateTime.tryParse(lastDateStr);
      if (lastDateParsed != null) {
        final daysDiff = now
            .difference(DateTime(lastDateParsed.year,
                lastDateParsed.month, lastDateParsed.day))
            .inDays;
        if (daysDiff > 1) {
          _backfillGapSummaries(lastDateParsed, now);
        }
      }
    } else {
      if (lastDateStr == null) {
        prefs.setString('${_prefix}lastDate', todayStr);
      }
      _runningDistance = prefs.getDouble('${_prefix}runningDistance') ?? 0.0;
      _walkingDistance = prefs.getDouble('${_prefix}walkingDistance') ?? 0.0;
      _waterGlasses = prefs.getInt('${_prefix}waterGlasses') ?? 0;
      _calorieConsumed = prefs.getInt('${_prefix}calorieConsumed') ?? 0;
      _passiveSteps = prefs.getInt('${_prefix}passiveSteps') ?? 0;
      _lastKnownTotalSteps =
          prefs.getInt('${_prefix}lastKnownTotalSteps') ?? -1;

      // Pulihkan langkah hari ini dari background service jika belum sempat tersalin
      final bgDate = prefs.getString('bg_pedo_date') ?? '';
      final bgPrefix = prefs.getString('bg_user_prefix');
      final bgPassive = prefs.getInt('bg_pedo_passive') ?? 0;
      if (bgDate == todayStr &&
          bgPassive > _passiveSteps &&
          (bgPrefix == null || bgPrefix == _prefix || bgPrefix == 'guest_')) {
        _passiveSteps = bgPassive;
        prefs.setInt('${_prefix}passiveSteps', _passiveSteps);
      }

      // Sinkronkan juga dengan snapshot layanan sensor native (menangani progres saat app ditutup tanpa izin lokasi)
      try {
        final nativeSnap = await SehatiStepNotif.syncFromFlutter(
          steps: steps,
          lastSensorTotal: _lastKnownTotalSteps,
          target: _stepTarget,
          calories: caloriesBurned,
          isEnglish: AppL10n.isEnglish,
        );
        if (nativeSnap != null) {
          _applyNativeSnapshot(nativeSnap, saveIfChanged: false);
          if (nativeSnap.steps > 0) {
            prefs.setInt('${_prefix}passiveSteps', _passiveSteps);
            if (_lastKnownTotalSteps >= 0) {
              prefs.setInt('${_prefix}lastKnownTotalSteps', _lastKnownTotalSteps);
            }
          }
        }
      } catch (_) {}

      // Load food logs
      final foodLogsJson = prefs.getString('${_prefix}foodLogs');
      if (foodLogsJson != null) {
        try {
          final List<dynamic> fl = jsonDecode(foodLogsJson);
          _foodLogs = fl
              .whereType<Map>()
              .map((e) => FoodLog.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          // BUGFIX: Pastikan _calorieConsumed konsisten dengan food logs yang tersimpan.
          // Ini menangani kasus di mana calorieConsumed di prefs = 0 (misal karena crash
          // atau race condition saat sync) tapi food_logs masih punya data.
          final totalCalFromLogs =
              _foodLogs.fold<int>(0, (sum, f) => sum + f.calories);
          if (totalCalFromLogs > _calorieConsumed) {
            _calorieConsumed = totalCalFromLogs;
          }
        } catch (e) {
          debugPrint('Error loading foodLogs: $e');
        }
      }
    }

    // Check if newest existing summary is older than yesterday, and backfill gaps
    final yesterday = now.subtract(const Duration(days: 1));
    final yesterdayStr = DateFormat('yyyy-MM-dd').format(yesterday);
    if (_dailySummaries.isNotEmpty) {
      final newestDateStr = _dailySummaries.first.date;
      if (newestDateStr.compareTo(yesterdayStr) < 0) {
        final newestDate = DateTime.tryParse(newestDateStr);
        if (newestDate != null) {
          _backfillGapSummaries(newestDate, now);
        }
      }
    } else {
      // If daily summaries is empty, recover from Supabase daily_stats for past 30 days
      _backfillGapSummaries(now.subtract(const Duration(days: 30)), now);
    }

    final historyJson = prefs.getString('${_prefix}activityHistory');
    if (historyJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(historyJson);
        _history = decoded
            .map((e) => ActivityRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        _history.sort((a, b) => b.date.compareTo(a.date));
      } catch (e) {
        debugPrint('Error loading activityHistory: $e');
      }
    }

    // Load MBTI
    _mbti = prefs.getString('${_prefix}mbti');

    // Load Pregnancy Configuration
    final pregnancyLmpStr = prefs.getString('${_prefix}pregnancyLmp');
    if (pregnancyLmpStr != null && pregnancyLmpStr.isNotEmpty) {
      _pregnancyLmpDate = DateTime.tryParse(pregnancyLmpStr);
      _isPregnancyConfigured = _pregnancyLmpDate != null;
    } else {
      _pregnancyLmpDate = null;
      _isPregnancyConfigured = false;
    }

    // Try Supabase fallback if local data or passive steps are empty (e.g. after update/reinstall)
    if ((_runningDistance == 0 && _walkingDistance == 0 && _history.isEmpty) ||
        _passiveSteps == 0) {
      await _tryFirestoreFallback();
    }

    // Pastikan _calorieConsumed selalu konsisten dengan food logs yang tersimpan setelah fallback
    final totalCalFromLogsAfterFallback =
        _foodLogs.fold<int>(0, (sum, f) => sum + f.calories);
    if (totalCalFromLogsAfterFallback > _calorieConsumed) {
      _calorieConsumed = totalCalFromLogsAfterFallback;
    }

    // Re-evaluasi status streak hari ini dari semua data yang berhasil dimuat
    _refreshStreakState(prefs: prefs, now: now, suppressCelebration: true);
    prefs.setString('bg_data_date', todayStr);
    prefs.setInt('bg_calorie_consumed', _calorieConsumed);
    prefs.setInt('bg_calorie_target', calorieTarget);
    prefs.setInt('bg_calories_burned', caloriesBurned);
    prefs.setInt('bg_water_glasses', _waterGlasses);
    prefs.setInt('bg_water_target', _waterTarget);
    prefs.setBool('bg_sleep_logged_today', todaySleepRecord != null);
    prefs.setInt('bg_streak_days', healthStreak.currentStreak);
    prefs.setBool('bg_is_english', AppL10n.isEnglish);
    prefs.setString('bg_fasting_mode', _fastingMode);
    prefs.setBool('bg_fasting_is_day_today', isFastingDayToday);

    // After loading everything, evaluate notifications & fire timely missing-data reminders
    try {
      final notifService = NotificationService();
      await notifService.evaluateAndSchedule(
          _waterGlasses, waterTarget, caloriesBurned,
          caloriesConsumed: _calorieConsumed,
          steps: steps,
          stepTarget: _stepTarget,
          sleepLoggedToday: todaySleepRecord != null,
          streakDays: healthStreak.currentStreak,
          fastingMode: _fastingMode,
          isFastingDayToday: isFastingDayToday,
          ramadanIftarMinute: _ramadanIftarMinute,
          ramadanSuhoorEndMinute: _ramadanSuhoorEndMinute,
          ifEatStartMinute: _ifEatStartMinute,
          ifEatEndMinute: _ifEatEndMinute);
      await notifService.checkAndFireMissingDataNudges(
        caloriesConsumed: _calorieConsumed,
        steps: steps,
        stepTarget: _stepTarget,
        caloriesBurned: caloriesBurned,
        waterGlasses: _waterGlasses,
        waterTarget: _waterTarget,
        sleepLoggedToday: todaySleepRecord != null,
        streakDays: healthStreak.currentStreak,
        fastingMode: _fastingMode,
        isFastingDayToday: isFastingDayToday,
      );
      _syncDailyStepNotification();
    } catch (e) {
      debugPrint("Notification Error: $e");
    }

    notifyListeners();
  }

  Future<void> _tryFirestoreFallback() async {
    final user = _currentUserSafe;
    if (user == null) return;

    try {
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final data = await Supabase.instance.client
          .from('daily_stats')
          .select()
          .eq('user_id', user.id)
          .eq('date', todayStr)
          .maybeSingle();

      if (data != null) {
        final r = (data['running_distance'] as num?)?.toDouble() ?? 0.0;
        if (r > _runningDistance) _runningDistance = r;
        final wk = (data['walking_distance'] as num?)?.toDouble() ?? 0.0;
        if (wk > _walkingDistance) _walkingDistance = wk;
        final w = (data['water_glasses'] as int?) ?? 0;
        if (w > _waterGlasses) _waterGlasses = w;

        final serverCal = (data['calorie_consumed'] as int?) ?? 0;
        final localFoodCal =
            _foodLogs.fold<int>(0, (sum, f) => sum + f.calories);
        // JANGAN menimpa nilai lokal dengan nilai server yang lebih kecil/stale
        _calorieConsumed = [serverCal, _calorieConsumed, localFoodCal]
            .reduce((a, b) => a > b ? a : b);

        final s = (data['passive_steps'] as int?) ?? 0;
        if (s > _passiveSteps) _passiveSteps = s;
      }

      // Load profile info
      final mainDoc = await Supabase.instance.client
          .from('users')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      if (mainDoc != null) {
        _age = mainDoc['age'] ?? _age;
        _gender = mainDoc['gender'] ?? _gender;
        _bmi = (mainDoc['bmi'] as num?)?.toDouble() ?? _bmi;
      }
    } catch (e) {
      debugPrint("Supabase Fallback Error: $e");
    }
  }

  /// Jadwalkan sync ke Supabase dengan debounce 5 detik.
  /// Ini mencegah spam API saat pedometer aktif (setiap 10 langkah).
  void _scheduleDebouncedSync() {
    _syncDebounceTimer?.cancel();
    _syncDebounceTimer = Timer(_syncDebounceDelay, () {
      _syncToFirestore();
    });
  }

  Future<void> _syncToFirestore() async {
    final user = _currentUserSafe;
    if (user == null) return;
    if (_isSyncing) return; // Hindari concurrent sync

    _isSyncing = true;
    _lastSyncError = null;
    notifyListeners();

    try {
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      await Supabase.instance.client.from('daily_stats').upsert({
        'user_id': user.id,
        'date': todayStr,
        'running_distance': _runningDistance,
        'walking_distance': _walkingDistance,
        'water_glasses': _waterGlasses,
        'calorie_consumed': _calorieConsumed,
        'passive_steps': _passiveSteps,
        'last_update': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id, date');

      await Supabase.instance.client.from('users').update({
        'age': _age,
        'gender': _gender,
        'bmi': _bmi,
        'weight': _weight,
        'height': _heightCm,
        'is_smoker': isSmoker,
      }).eq('id', user.id);

      await Supabase.instance.client.auth.updateUser(UserAttributes(data: {
        'smokingStatus': _smokingStatus,
        'lifestyleStressManaged': _stressManaged,
        'lifestyleSleepAdequate': _sleepAdequateHabit,
        'lifestyleActivityMinutesPerWeek': _moderateActivityMinutesPerWeek,
        'lifestyleSugaryDrinksPerWeek': _sugaryDrinksPerWeek,
        'workoutGoal': _workoutGoal,
        'workoutLevel': _workoutLevel,
        'workoutMuscleGroups': _workoutMuscleGroups,
        'workoutEquipment': _workoutEquipment,
        'workoutFrequency': _workoutFrequency,
        'activeDietProgram': _activeDietProgram,
        'activeDietCalories': _activeDietCalories,
        'fastingMode': _fastingMode,
        'ramadanIftarMinute': _ramadanIftarMinute,
        'ramadanSuhoorEndMinute': _ramadanSuhoorEndMinute,
        'ifEatStartMinute': _ifEatStartMinute,
        'ifEatEndMinute': _ifEatEndMinute,
        'fastingTargetDays': _fastingTargetDays,
        'fastingCompletedDates': _fastingCompletedDates.toList(),
        'fastingDaudStartDate': _fastingDaudStartDate?.toIso8601String(),
        'hijriDayOffset': _hijriDayOffset,
      }));

      _isOnline = true;
      _lastSyncError = null;
    } catch (e) {
      debugPrint('Supabase Sync Error: $e');
      _lastSyncError = e.toString();
      // Cek apakah error karena offline
      if (e.toString().toLowerCase().contains('socket') ||
          e.toString().toLowerCase().contains('network') ||
          e.toString().toLowerCase().contains('connection')) {
        _isOnline = false;
      }
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setDouble('${_prefix}runningDistance', _runningDistance);
    prefs.setDouble('${_prefix}walkingDistance', _walkingDistance);
    prefs.setInt('${_prefix}waterGlasses', _waterGlasses);
    prefs.setInt('${_prefix}calorieConsumed', _calorieConsumed);
    prefs.setInt('${_prefix}waterTarget', _waterTarget);
    prefs.setInt('${_prefix}stepTarget', _stepTarget);
    prefs.setInt('global_step_target', _stepTarget);
    prefs.setInt('bg_step_target', _stepTarget);
    if (_userName.isNotEmpty && _userName.toLowerCase() != 'user') {
      prefs.setString('${_prefix}userName', _userName);
      prefs.setString('global_user_name', _userName);
    }
    prefs.setDouble('${_prefix}bmi', _bmi);
    prefs.setInt('${_prefix}age', _age);
    prefs.setString('${_prefix}gender', _gender);
    prefs.setInt('${_prefix}passiveSteps', _passiveSteps);
    prefs.setInt('${_prefix}lastKnownTotalSteps', _lastKnownTotalSteps);
    if (_lastKnownTotalSteps >= 0) {
      prefs.setInt('bg_pedo_last_total', _lastKnownTotalSteps);
    }
    final todayStrSave = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final bgPassiveExisting = prefs.getInt('bg_pedo_passive') ?? 0;
    if ((prefs.getString('bg_pedo_date') ?? '') != todayStrSave ||
        _passiveSteps >= bgPassiveExisting) {
      prefs.setString('bg_pedo_date', todayStrSave);
      prefs.setInt('bg_pedo_passive', _passiveSteps);
    }
    prefs.setString('${_prefix}smokingStatus', _smokingStatus);
    prefs.setBool('${_prefix}isSmoker', isSmoker);
    if (_smokeFreeSince != null) {
      prefs.setString('${_prefix}smokeFreeSince', _smokeFreeSince!.toIso8601String());
    } else {
      prefs.remove('${_prefix}smokeFreeSince');
    }
    prefs.setBool('${_prefix}lifestyleStressManaged', _stressManaged);
    prefs.setBool('${_prefix}lifestyleSleepAdequate', _sleepAdequateHabit);
    prefs.setInt('${_prefix}lifestyleActivityMinutesPerWeek',
        _moderateActivityMinutesPerWeek);
    prefs.setInt(
        '${_prefix}lifestyleSugaryDrinksPerWeek', _sugaryDrinksPerWeek);
    prefs.setString('${_prefix}fastingMode', _fastingMode);
    prefs.setString(
      '${_prefix}sleepLogs',
      jsonEncode(_sleepLogs.map((e) => e.toJson()).toList()),
    );
    prefs.setInt('${_prefix}ramadanIftarMinute', _ramadanIftarMinute);
    prefs.setInt('${_prefix}ramadanSuhoorEndMinute', _ramadanSuhoorEndMinute);
    prefs.setInt('${_prefix}ifEatStartMinute', _ifEatStartMinute);
    prefs.setInt('${_prefix}ifEatEndMinute', _ifEatEndMinute);
    prefs.setInt('${_prefix}fastingTargetDays', _fastingTargetDays);
    prefs.setStringList(
        '${_prefix}fastingCompletedDates', _fastingCompletedDates.toList());
    if (_fastingDaudStartDate != null) {
      prefs.setString('${_prefix}fastingDaudStartDate',
          _fastingDaudStartDate!.toIso8601String());
    } else {
      prefs.remove('${_prefix}fastingDaudStartDate');
    }
    prefs.setInt('${_prefix}hijriDayOffset', _hijriDayOffset);
    if (_fastingTodayOverrideDate != null &&
        _fastingTodayOverrideActive != null) {
      prefs.setString(
          '${_prefix}fastingTodayOverrideDate', _fastingTodayOverrideDate!);
      prefs.setBool(
          '${_prefix}fastingTodayOverrideActive', _fastingTodayOverrideActive!);
    } else {
      prefs.remove('${_prefix}fastingTodayOverrideDate');
      prefs.remove('${_prefix}fastingTodayOverrideActive');
    }
    if (_workoutGoal != null) {
      prefs.setString('${_prefix}workoutGoal', _workoutGoal!);
    }
    if (_workoutLevel != null) {
      prefs.setString('${_prefix}workoutLevel', _workoutLevel!);
    }
    prefs.setString(
        '${_prefix}workoutMuscleGroups', jsonEncode(_workoutMuscleGroups));
    if (_workoutEquipment != null) {
      prefs.setString('${_prefix}workoutEquipment', _workoutEquipment!);
    }
    if (_workoutFrequency != null) {
      prefs.setInt('${_prefix}workoutFrequency', _workoutFrequency!);
    }

    if (_activeDietProgram != null) {
      prefs.setString('${_prefix}activeDietProgram', _activeDietProgram!);
    } else {
      prefs.remove('${_prefix}activeDietProgram');
    }

    if (_activeDietCalories != null) {
      prefs.setInt('${_prefix}activeDietCalories', _activeDietCalories!);
    } else {
      prefs.remove('${_prefix}activeDietCalories');
    }

    if (_mbti != null && _mbti!.isNotEmpty) {
      prefs.setString('${_prefix}mbti', _mbti!);
    } else {
      prefs.remove('${_prefix}mbti');
    }

    if (_pregnancyLmpDate != null) {
      prefs.setString('${_prefix}pregnancyLmp', _pregnancyLmpDate!.toIso8601String());
    } else {
      prefs.remove('${_prefix}pregnancyLmp');
    }

    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    if (!prefs.containsKey('${_prefix}lastDate')) {
      prefs.setString('${_prefix}lastDate', todayStr);
    }

    // Perbarui streak & simpan state ringkas latar untuk Workmanager/notifikasi tepat waktu
    _refreshStreakState(prefs: prefs, now: now);
    prefs.setString('bg_data_date', todayStr);
    prefs.setInt('bg_calorie_consumed', _calorieConsumed);
    prefs.setInt('bg_calorie_target', calorieTarget);
    prefs.setInt('bg_calories_burned', caloriesBurned);
    prefs.setInt('bg_water_glasses', _waterGlasses);
    prefs.setInt('bg_water_target', _waterTarget);
    prefs.setBool('bg_sleep_logged_today', todaySleepRecord != null);
    prefs.setInt('bg_streak_days', healthStreak.currentStreak);
    prefs.setBool('bg_is_english', AppL10n.isEnglish);
    prefs.setString('bg_fasting_mode', _fastingMode);
    prefs.setBool('bg_fasting_is_day_today', isFastingDayToday);

    _scheduleDebouncedSync(); // Debounced — tidak langsung sync tiap perubahan kecil

    try {
      final notifService = NotificationService();
      await notifService.evaluateAndSchedule(
          _waterGlasses, waterTarget, caloriesBurned,
          caloriesConsumed: _calorieConsumed,
          steps: steps,
          stepTarget: _stepTarget,
          sleepLoggedToday: todaySleepRecord != null,
          streakDays: healthStreak.currentStreak,
          fastingMode: _fastingMode,
          isFastingDayToday: isFastingDayToday,
          ramadanIftarMinute: _ramadanIftarMinute,
          ramadanSuhoorEndMinute: _ramadanSuhoorEndMinute,
          ifEatStartMinute: _ifEatStartMinute,
          ifEatEndMinute: _ifEatEndMinute);
    } catch (e) {
      debugPrint("Notification Error: $e");
    }
  }

  List<ActivityRecord> get history => _history;
  List<DailySummary> get dailySummaries => _dailySummaries;

  /// Ringkasan hari ini (live progress)
  DailySummary get todaySummary => DailySummary(
        date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
        caloriesConsumed: calorieConsumed,
        caloriesBurned: caloriesBurned,
        steps: steps,
        waterGlasses: waterGlasses,
        sleepHours: todaySleepRecord?.durationHours ?? 0.0,
        isSmoker: isSmoker,
        foodLogs: List<FoodLog>.from(_foodLogs),
      );

  /// Ringkasan harian lengkap termasuk progress live hari ini (terbaru di index 0)
  List<DailySummary> get dailySummariesWithToday {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final hasToday = _dailySummaries.any((s) => s.date == todayStr);
    if (hasToday) return _dailySummaries;
    return [todaySummary, ..._dailySummaries];
  }
  bool get isSmoker => _isSmoker;
  bool get hasSmokingExposure => _smokingStatus != smokingStatusNone;
  String get smokingStatus => _smokingStatus;
  String get smokingStatusLabel => smokingStatusLabelOf(_smokingStatus);
  bool get stressManaged => _stressManaged;
  bool get sleepAdequateHabit => _sleepAdequateHabit;
  int get moderateActivityMinutesPerWeek => _moderateActivityMinutesPerWeek;
  int get sugaryDrinksPerWeek => _sugaryDrinksPerWeek;
  List<SleepRecord> get sleepLogs => _sleepLogs;

  /// Catatan tidur khusus hari ini (jika sudah diinput pengguna)
  SleepRecord? get todaySleepRecord {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    for (final s in _sleepLogs) {
      if (s.date == today) return s;
    }
    return null;
  }

  /// Rekam tidur terakhir (hari ini atau sebelumnya)
  SleepRecord? get lastSleepRecord =>
      _sleepLogs.isNotEmpty ? _sleepLogs.first : null;

  /// Health Score 0-100 berdasarkan faktor gaya hidup hari ini
  /// Transparan: tidak merokok (+25), langkah (+20), air (+20), tidur (+20), kalori bakar (+15)
  int get healthScore {
    var score = 0;

    score += smokingHealthPoints;

    // Langkah kaki: maksimal +20 poin proporsional terhadap target
    final stepRatio = (steps / _stepTarget).clamp(0.0, 1.0);
    score += (stepRatio * 20).round();

    // Konsumsi air: maksimal +20 poin proporsional terhadap target
    final waterRatio = (_waterGlasses / _waterTarget).clamp(0.0, 1.0);
    score += (waterRatio * 20).round();

    // Tidur cukup: +20 jika ≥7 jam (dari log tidur hari ini)
    final sleep = todaySleepRecord;
    if (sleep != null && sleep.isAdequate) {
      score += 20;
    } else if (sleep != null) {
      score += ((sleep.durationHours / 7.0) * 20).round().clamp(0, 20);
    } else {
      // Jam tidur kosong / belum diinput hari ini: 0 poin
      score += 0;
    }

    // Kalori dibakar: +15 jika ada aktivitas hari ini
    if (caloriesBurned > 0) score += 15;

    return score.clamp(0, 100);
  }

  /// Label kualitas Health Score
  String get healthScoreLabel {
    final s = healthScore;
    if (s >= 80) return trPair('Luar Biasa! 🌟', 'Excellent! 🌟');
    if (s >= 65) return trPair('Baik 👍', 'Good 👍');
    if (s >= 50) return trPair('Cukup ✅', 'Fair ✅');
    if (s >= 30) return trPair('Perlu Perbaikan ⚠️', 'Needs Improvement ⚠️');
    return trPair('Kritis 🚨', 'Critical 🚨');
  }

  /// Status Streak Konsistensi Target Harian (7 hari menyala, 30, 60, 90, 180, 365+ hari)
  PillarStreakHighlights get pillarHighlights {
    final sleepByDate = <String, double>{
      for (final slp in _sleepLogs) slp.date: slp.durationHours,
    };
    return HealthStreakCalculator.computePillarHighlights(
      now: DateTime.now(),
      dailySummaries: _dailySummaries,
      sleepByDate: sleepByDate,
      todayWaterGlasses: _waterGlasses,
      todaySleepHours: todaySleepRecord?.durationHours ?? 0.0,
      smokingPoints: smokingHealthPoints,
      smokeFreeSince: _smokeFreeSince,
      qualifiedDates: _qualifiedStreakDates,
    );
  }

  HealthStreakState get healthStreak => HealthStreakCalculator.compute(
        now: DateTime.now(),
        storedQualifiedDates: _qualifiedStreakDates,
        storedLongestStreak: _longestStreak,
        caloriesConsumed: _calorieConsumed,
        calorieTarget: calorieTarget,
        steps: steps,
        stepTarget: _stepTarget,
        waterGlasses: _waterGlasses,
        waterTarget: _waterTarget,
        caloriesBurned: caloriesBurned,
        sleepHours: todaySleepRecord?.durationHours ?? 0.0,
        healthScore: healthScore,
        healthScoreLabel: healthScoreLabel,
        smokingPoints: smokingHealthPoints,
      );

  bool get hasPendingStreakCelebration => _pendingStreakCelebration != null;

  StreakCelebrationEvent? consumePendingStreakCelebration() {
    final ev = _pendingStreakCelebration;
    _pendingStreakCelebration = null;
    return ev;
  }

  void _refreshStreakState({
    SharedPreferences? prefs,
    DateTime? now,
    bool suppressCelebration = false,
  }) {
    final currentNow = now ?? DateTime.now();
    final todayKey = HealthStreakCalculator.formatDateKey(currentNow);
    final wasTodayQualified = _qualifiedStreakDates.contains(todayKey);

    final prevStreak = HealthStreakCalculator.compute(
      now: currentNow,
      storedQualifiedDates: _qualifiedStreakDates,
      storedLongestStreak: _longestStreak,
      caloriesConsumed: 0,
      calorieTarget: calorieTarget,
      steps: 0,
      stepTarget: _stepTarget,
      waterGlasses: 0,
      waterTarget: _waterTarget,
      caloriesBurned: 0,
      sleepHours: 0.0,
      healthScore: healthScore,
      healthScoreLabel: healthScoreLabel,
      smokingPoints: smokingHealthPoints,
    ).currentStreak;

    final nextState = HealthStreakCalculator.compute(
      now: currentNow,
      storedQualifiedDates: _qualifiedStreakDates,
      storedLongestStreak: _longestStreak,
      caloriesConsumed: _calorieConsumed,
      calorieTarget: calorieTarget,
      steps: steps,
      stepTarget: _stepTarget,
      waterGlasses: _waterGlasses,
      waterTarget: _waterTarget,
      caloriesBurned: caloriesBurned,
      sleepHours: todaySleepRecord?.durationHours ?? 0.0,
      healthScore: healthScore,
      healthScoreLabel: healthScoreLabel,
      smokingPoints: smokingHealthPoints,
    );

    if (nextState.isTodayQualified) {
      _qualifiedStreakDates.add(todayKey);
    } else {
      _qualifiedStreakDates.remove(todayKey);
    }
    if (nextState.longestStreak > _longestStreak) {
      _longestStreak = nextState.longestStreak;
    }

    // Pertahankan hingga 400 tanggal terurut terbaru agar streak 365+ hari aman tersimpan
    if (_qualifiedStreakDates.length > 400) {
      final sorted = _qualifiedStreakDates.toList()..sort((a, b) => b.compareTo(a));
      _qualifiedStreakDates = sorted.take(400).toSet();
    }

    final newlyQualifiedToday =
        !wasTodayQualified && nextState.isTodayQualified;
    final hitMilestone = HealthStreakCalculator.tiers
        .map((t) => t.days)
        .contains(nextState.currentStreak);

    if (!suppressCelebration &&
        nextState.isTodayQualified &&
        (newlyQualifiedToday || hitMilestone) &&
        !_celebratedStreakDates.contains(todayKey)) {
      _celebratedStreakDates.add(todayKey);
      _pendingStreakCelebration = StreakCelebrationEvent(
        date: todayKey,
        newStreak: nextState.currentStreak,
        previousStreak: prevStreak,
        ignitedSevenDayFlame:
            prevStreak < 7 && nextState.currentStreak >= 7,
        hitMilestoneDays: hitMilestone ? nextState.currentStreak : null,
        milestone: nextState.currentTier,
      );
      prefs?.setStringList(
        '${_prefix}celebratedStreakDates',
        _celebratedStreakDates.toList(),
      );
    }

    if (prefs != null) {
      prefs.setStringList(
        '${_prefix}streakDates',
        _qualifiedStreakDates.toList(),
      );
      prefs.setInt('${_prefix}longestStreak', _longestStreak);
    }
  }

  // ── Smoking Status ──────────────────────────────────────────────────────────

  int get smokingHealthPoints {
    switch (_smokingStatus) {
      case smokingStatusActive:
        return 0;
      case smokingStatusPassive:
        return 10;
      default:
        return 25;
    }
  }

  static String smokingStatusLabelOf(String status) {
    switch (status) {
      case smokingStatusActive:
        return trPair('Merokok', 'Active smoker');
      case smokingStatusPassive:
        return trPair(
          'Sering terpapar asap rokok dari orang lain',
          'Frequently exposed to secondhand smoke',
        );
      default:
        return trPair('Tidak merokok', 'Non-smoker');
    }
  }

  String _normalizeSmokingStatus(String? raw, {bool? legacyIsSmoker}) {
    switch (raw) {
      case smokingStatusActive:
      case smokingStatusPassive:
      case smokingStatusNone:
        return raw!;
      default:
        return (legacyIsSmoker ?? false)
            ? smokingStatusActive
            : smokingStatusNone;
    }
  }

  Future<void> setSmokingStatus(String value) async {
    final normalized = _normalizeSmokingStatus(value);
    if (_smokingStatus == normalized) return;
    _smokingStatus = normalized;
    _isSmoker = normalized == smokingStatusActive;
    _smokeFreeSince =
        normalized == smokingStatusNone ? DateTime.now() : null;
    notifyListeners();
    await _saveData();
    // Sync ke Supabase
    final user = _currentUserSafe;
    if (user != null) {
      try {
        await Supabase.instance.client
            .from('users')
            .update({'is_smoker': _isSmoker}).eq('id', user.id);
        await Supabase.instance.client.auth.updateUser(
          UserAttributes(data: {'smokingStatus': _smokingStatus}),
        );
      } catch (e) {
        debugPrint('Sync smoking status error: $e');
      }
    }
  }

  Future<void> updateLifestyleAgingPreferences({
    bool? stressManaged,
    bool? sleepAdequate,
    int? activityMinutesPerWeek,
    int? sugaryDrinksPerWeek,
  }) async {
    var changed = false;

    if (stressManaged != null && _stressManaged != stressManaged) {
      _stressManaged = stressManaged;
      changed = true;
    }
    if (sleepAdequate != null && _sleepAdequateHabit != sleepAdequate) {
      _sleepAdequateHabit = sleepAdequate;
      changed = true;
    }
    if (activityMinutesPerWeek != null &&
        _moderateActivityMinutesPerWeek != activityMinutesPerWeek) {
      _moderateActivityMinutesPerWeek =
          activityMinutesPerWeek.clamp(0, 300).toInt();
      changed = true;
    }
    if (sugaryDrinksPerWeek != null &&
        _sugaryDrinksPerWeek != sugaryDrinksPerWeek) {
      _sugaryDrinksPerWeek = sugaryDrinksPerWeek.clamp(0, 14).toInt();
      changed = true;
    }

    if (!changed) return;
    notifyListeners();
    await _saveData();
  }

  // ── Sleep Record ────────────────────────────────────────────────────────────

  /// Catat jam tidur. [bedtimeMinute] dan [wakeMinute] dalam menit dari tengah malam (0-1439).
  Future<void> addSleepRecord(int bedtimeMinute, int wakeMinute) async {
    // Hitung durasi dalam jam, menghitung cross-midnight
    late double durationHours;
    if (wakeMinute > bedtimeMinute) {
      durationHours = (wakeMinute - bedtimeMinute) / 60.0;
    } else {
      // Tidur melewati tengah malam
      durationHours = ((1440 - bedtimeMinute) + wakeMinute) / 60.0;
    }

    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final record = SleepRecord(
      date: today,
      bedtimeMinute: bedtimeMinute,
      wakeMinute: wakeMinute,
      durationHours: durationHours,
    );

    // Update atau tambahkan ke list lokal (satu per hari)
    final existingIdx = _sleepLogs.indexWhere((s) => s.date == today);
    if (existingIdx >= 0) {
      _sleepLogs[existingIdx] = record;
    } else {
      _sleepLogs.insert(0, record);
    }
    notifyListeners();
    await _saveData();

    // Sync ke Supabase
    final user = _currentUserSafe;
    if (user != null) {
      try {
        await Supabase.instance.client.from('sleep_logs').upsert({
          'user_id': user.id,
          'date': today,
          'bedtime_minute': bedtimeMinute,
          'wake_minute': wakeMinute,
          'duration_hours': durationHours,
        }, onConflict: 'user_id, date');
      } catch (e) {
        debugPrint('Sync sleep record error: $e');
      }
    }
  }

  double get runningDistance => _runningDistance;
  double get walkingDistance => _walkingDistance;
  int get waterGlasses => _waterGlasses;
  double get weight => _weight;
  double get heightCm => _heightCm;
  double get bmi => _bmi;
  int get age => _age;
  String get gender => _gender;
  String get userName => _userName;
  String get userEmail => _userEmail;
  String? get photoUrl => _photoUrl;
  int get calorieConsumed {
    final localFoodCal = _foodLogs.fold<int>(0, (sum, f) => sum + f.calories);
    return localFoodCal > _calorieConsumed ? localFoodCal : _calorieConsumed;
  }
  String? get workoutGoal => _workoutGoal;
  String? get workoutLevel => _workoutLevel;
  List<String> get workoutMuscleGroups => _workoutMuscleGroups;
  String? get workoutEquipment => _workoutEquipment;
  int? get workoutFrequency => _workoutFrequency;
  String get fastingMode => _fastingMode;
  FastingTypeInfo get fastingInfo => FastingModes.getInfo(_fastingMode);
  bool get isIslamicFasting => fastingInfo.isIslamic;
  String get fastingModeDisplayName => fastingInfo.name;
  int get ramadanIftarMinute => _ramadanIftarMinute;
  int get ramadanSuhoorEndMinute => _ramadanSuhoorEndMinute;
  int get ifEatStartMinute => _ifEatStartMinute;
  int get ifEatEndMinute => _ifEatEndMinute;
  int get fastingTargetDays => _fastingTargetDays > 0
      ? _fastingTargetDays
      : fastingInfo.defaultTargetDays;
  Set<String> get fastingCompletedDates =>
      Set.unmodifiable(_fastingCompletedDates);
  int get fastingCompletedCount => _fastingCompletedDates.length;
  bool get isTodayFastingCompleted => _fastingCompletedDates
      .contains(DateFormat('yyyy-MM-dd').format(DateTime.now()));
  DateTime? get fastingDaudStartDate => _fastingDaudStartDate;
  int get hijriDayOffset => _hijriDayOffset;
  HijriDate get todayHijriDate =>
      HijriDate.fromGregorian(DateTime.now(), dayOffset: _hijriDayOffset);
  bool get isForbiddenFastingToday =>
      isIslamicFasting && todayHijriDate.isForbiddenFastingDay;
  bool get hasTodayFastingOverride =>
      _fastingTodayOverrideDate ==
          DateFormat('yyyy-MM-dd').format(DateTime.now()) &&
      _fastingTodayOverrideActive != null;
  bool? get todayFastingOverrideActive =>
      hasTodayFastingOverride ? _fastingTodayOverrideActive : null;

  // Tracking Getters
  bool get isTracking => _isTracking;
  bool get isPaused => _isPaused;
  String get activeType => _activeType;
  int get activeSeconds => _activeSeconds;
  double get activeDistanceKm => _activeDistanceKm;
  List<LatLng> get activeRoute => _activeRoute;
  int get secondsSinceLastMove => _secondsSinceLastMove;
  bool get isAutoPausePopupOpen => _isAutoPausePopupOpen;
  double get currentSpeedKmh => _currentSpeedKmh;
  double get maxSpeedKmh => _maxSpeedKmh;
  double get averageSpeedKmh =>
      _activeSeconds > 0 ? (_activeDistanceKm / (_activeSeconds / 3600.0)) : 0.0;
  double get livePaceMinPerKm =>
      _currentSpeedKmh > 0.5 ? (60.0 / _currentSpeedKmh) : 0.0;
  double get averagePaceMinPerKm => _calcPace(_activeDistanceKm, _activeSeconds);
  int get activeEstimatedSteps =>
      _activeType.toLowerCase().contains('sepeda')
          ? 0
          : (_activeDistanceKm * 1400).round();
  int get activeCalories =>
      _calcCaloriesForSession(_activeType, _activeSeconds, _activeDistanceKm);
  bool get hasWorkoutPreferences => _workoutGoal != null;
  String? get activeDietProgram => _activeDietProgram;
  int? get activeDietCalories => _activeDietCalories;
  int get calories => calorieConsumed;
  List<FoodLog> get foodLogs => _foodLogs;

  // ── Health Trajectory Longitudinal ──────────────────────────────────────────
  List<HealthTrajectoryPoint> get healthTrajectoryPoints {
    final list = <HealthTrajectoryPoint>[];
    final now = DateTime.now();

    // Map existing summaries by date
    final summaryMap = <String, DailySummary>{};
    for (final s in _dailySummaries) {
      summaryMap[s.date] = s;
    }

    final sleepMap = <String, SleepRecord>{};
    for (final s in _sleepLogs) {
      sleepMap[s.date] = s;
    }

    // Generate 30 days history leading up to yesterday
    for (int i = 30; i >= 1; i--) {
      final date = now.subtract(Duration(days: i));
      final dateKey = DateFormat('yyyy-MM-dd').format(date);
      final summary = summaryMap[dateKey];
      final sleep = sleepMap[dateKey];

      if (summary != null) {
        list.add(HealthTrajectoryPoint(
          date: date,
          steps: summary.steps,
          gqiScore: 80.0 + ((summary.steps / 2000).clamp(0, 15)),
          agingScore: 75.0 + ((summary.waterGlasses / 8 * 10).clamp(0, 15)),
          sleepHours: sleep?.durationHours ?? 7.0,
          stressManaged: true,
          waterGlasses: summary.waterGlasses,
          waterTarget: _waterTarget,
          caloriesConsumed: summary.caloriesConsumed,
          calorieTarget: calorieTarget,
          caloriesBurned: summary.caloriesBurned,
        ));
      } else {
        final idx = 30 - i;
        final s = (5600 + (idx * 110)).clamp(4000, 9500);
        final w = (5 + (idx % 4)).clamp(4, 8);
        list.add(HealthTrajectoryPoint(
          date: date,
          steps: s,
          gqiScore: 78.0 + (idx % 8),
          agingScore: 72.0 + (idx % 6),
          sleepHours: sleep?.durationHours ?? (6.5 + (idx % 3) * 0.5),
          stressManaged: idx % 4 != 0,
          waterGlasses: w,
          waterTarget: _waterTarget,
          caloriesConsumed: 1950 + (idx % 5) * 40,
          calorieTarget: calorieTarget,
          caloriesBurned: 320 + (s ~/ 28),
        ));
      }
    }

    // Today's 100% LIVE Point
    final todaySleep = todaySleepRecord;
    list.add(HealthTrajectoryPoint(
      date: now,
      steps: steps,
      gqiScore: _history.isNotEmpty ? 85.0 : 78.0,
      agingScore: healthScore.toDouble(),
      sleepHours: todaySleep?.durationHours ?? 0.0,
      stressManaged: _stressManaged,
      waterGlasses: _waterGlasses,
      waterTarget: _waterTarget,
      caloriesConsumed: _calorieConsumed,
      calorieTarget: calorieTarget,
      caloriesBurned: caloriesBurned,
    ));

    return list;
  }

  /// Skor Kesehatan Komposit Realtime — dihitung langsung dari data yang diinput user
  double get currentCompositeScore {
    final todaySleep = todaySleepRecord;
    final todayPoint = HealthTrajectoryPoint(
      date: DateTime.now(),
      steps: steps,
      gqiScore: _history.isNotEmpty ? 85.0 : 78.0,
      agingScore: healthScore.toDouble(),
      sleepHours: todaySleep?.durationHours ?? 0.0,
      stressManaged: _stressManaged,
      waterGlasses: _waterGlasses,
      waterTarget: _waterTarget,
      caloriesConsumed: _calorieConsumed,
      calorieTarget: calorieTarget,
      caloriesBurned: caloriesBurned,
    );
    return todayPoint.compositeScore;
  }

  TrajectoryTrend get compositeTrend {
    final analyzer = HealthTrajectoryAnalyzer();
    for (final p in healthTrajectoryPoints) {
      analyzer.addPoint(p);
    }
    return analyzer.trend;
  }

  /// Returns a short activity recommendation based on the active diet program
  String? get dietActivityRecommendation {
    if (_activeDietProgram == null) return null;
    final prog = _activeDietProgram!.toLowerCase();
    if (prog.contains('mediterania') || prog.contains('mediterranean')) {
      return trPair(
        'Jalan cepat 30–40 menit atau bersepeda santai untuk optimalkan kesehatan jantung & kolesterol.',
        '30–40 min brisk walk or light cycling to boost heart and lipid health.',
      );
    } else if (prog.contains('keto')) {
      return trPair(
        'Jalan kaki 30 menit + latihan kekuatan ringan (hindari kardio intensitas tinggi saat adaptasi).',
        '30-min walk + light strength training (avoid heavy HIIT during adaptation).',
      );
    } else if (prog.contains('intermittent') || prog.contains('fasting')) {
      return trPair(
        'Jalan santai atau yoga 20–30 menit saat puasa, lalu latihan kekuatan saat jendela makan.',
        '20–30 min light walk or yoga while fasting, then strength work in your eating window.',
      );
    } else if (prog.contains('whole food') || prog.contains('plant')) {
      return trPair(
        'Lari ringan 25 menit + peregangan penuh atau latihan mobilitas 15 menit.',
        '25-min light jog + 15-min full-body mobility & stretching.',
      );
    } else if (prog.contains('defisit') || prog.contains('diet')) {
      return trPair(
        'Jalan cepat 45 menit untuk membakar kalori secara stabil',
        '45-min brisk walk to steadily burn calories',
      );
    } else if (prog.contains('bulking') || prog.contains('massa')) {
      return trPair(
        'Workout beban, target 2500+ kkal hari ini',
        'Strength workout, target 2500+ kcal today',
      );
    } else if (prog.contains('sehat') || prog.contains('balanced')) {
      return trPair(
        'Lari 20 menit + jalan 20 menit',
        '20-min run + 20-min walk',
      );
    }
    return trPair(
      'Aktif bergerak 30 menit sesuai program: $_activeDietProgram',
      'Stay active 30 min with your program: $_activeDietProgram',
    );
  }

  /// Returns curated food recommendations matching the active diet program
  String? get dietFoodRecommendation {
    if (_activeDietProgram == null) return null;
    final prog = _activeDietProgram!.toLowerCase();
    if (prog.contains('mediterania') || prog.contains('mediterranean')) {
      return trPair(
        'Ikan panggang (salmon/kembung), tumis sayur minyak zaitun, nasi merah secukupnya, tahu/tempe, dan buah utuh.',
        'Grilled fish (salmon/mackerel), olive-oil sautéed greens, modest brown rice, tofu/tempeh & whole fruit.',
      );
    } else if (prog.contains('keto')) {
      return trPair(
        'Telur rebus/dadar, ayam panggang, ikan berlemak, alpukat, bayam/brokoli; hindari nasi, mie, & minuman manis.',
        'Eggs, grilled chicken, fatty fish, avocado, spinach/broccoli; avoid rice, noodles & sugary drinks.',
      );
    } else if (prog.contains('intermittent') || prog.contains('fasting')) {
      return trPair(
        'Utamakan protein tanpa lemak, sayur tinggi serat, dan karbo kompleks saat jendela makan; minum air putih/teh tawar.',
        'Prioritize lean protein, high-fiber veggies & complex carbs in your eating window; hydrate with water/unsweetened tea.',
      );
    } else if (prog.contains('whole food') || prog.contains('plant')) {
      return trPair(
        'Tempe, tahu, edamame, gado-gado/pecel sayur, oat/umbi rebus, serta buah segar tinggi serat.',
        'Tempeh, tofu, edamame, vegetable dishes, oats/steamed tubers & fiber-rich whole fruits.',
      );
    } else if (prog.contains('bulking') || prog.contains('massa')) {
      return trPair(
        'Dada ayam, telur, ikan, nasi/kentang porsi cukup, dan kacang-kacangan untuk pemulihan otot.',
        'Chicken breast, eggs, fish, balanced rice/potatoes & nuts for muscle recovery.',
      );
    }
    return trPair(
      'Kombinasikan 1 porsi protein, 1 porsi sayur-buah berserat, dan batasi gula tambahan.',
      'Combine lean protein, high-fiber vegetables & whole fruits while limiting added sugar.',
    );
  }

  /// Evaluates a scanned/logged meal against the user's active diet program
  String? evaluateFoodForActiveDiet({
    required String foodName,
    required int calories,
    required double carbs,
    required double protein,
    required double fat,
    required double fiber,
    required double sugar,
  }) {
    if (_activeDietProgram == null) return null;
    final prog = _activeDietProgram!.toLowerCase();
    final nLow = foodName.toLowerCase();

    if (prog.contains('keto')) {
      if (carbs > 25 || sugar > 10 || nLow.contains('nasi') || nLow.contains('mie') || nLow.contains('roti')) {
        return trPair(
          'Kurang sesuai untuk Keto: karbohidrat (${carbs.toStringAsFixed(0)}g) cukup tinggi. Ganti nasi/mie dengan alpukat, telur, atau sayuran hijau.',
          'Not ideal for Keto: carbs (${carbs.toStringAsFixed(0)}g) are relatively high. Swap rice/noodles for avocado, eggs, or leafy greens.',
        );
      }
      return trPair(
        'Cocok untuk Keto! Rendah karbo (${carbs.toStringAsFixed(0)}g) dengan protein ${protein.toStringAsFixed(0)}g & lemak ${fat.toStringAsFixed(0)}g.',
        'Great for Keto! Low carbs (${carbs.toStringAsFixed(0)}g) with ${protein.toStringAsFixed(0)}g protein & ${fat.toStringAsFixed(0)}g fat.',
      );
    }

    if (prog.contains('whole food') || prog.contains('plant')) {
      if (nLow.contains('daging') || nLow.contains('sapi') || nLow.contains('ayam') || nLow.contains('bebek')) {
        return trPair(
          'Catatan Whole Food Plant: menu ini mengandung protein hewani. Di menu berikutnya, padukan tempe, tahu, edamame, sayur & buah.',
          'Whole Food Plant note: includes animal meat. For your next meal, prioritize tempeh, tofu, edamame, vegetables & whole fruits.',
        );
      }
      if (fiber >= 3.0) {
        return trPair(
          'Selaras dengan Whole Food Plant! Kaya serat nabati (${fiber.toStringAsFixed(1)}g).',
          'Great Whole Food Plant fit! Rich in plant fiber (${fiber.toStringAsFixed(1)}g).',
        );
      }
    }

    if (prog.contains('mediterania') || prog.contains('mediterranean')) {
      if (sugar > 18) {
        return trPair(
          'Saran Diet Mediterania: gula cukup tinggi (${sugar.toStringAsFixed(0)}g). Seimbangkan dengan air putih, sayur hijau, dan buah segar.',
          'Mediterranean tip: sugar is a bit high (${sugar.toStringAsFixed(0)}g). Balance with water, greens & whole fruit.',
        );
      }
      return trPair(
        'Selaras dengan Diet Mediterania: lengkapi dengan sayur hijau, ikan/protein bersih, dan minyak sehat.',
        'Fits Mediterranean principles: pair with fresh greens, lean fish/protein & healthy oils.',
      );
    }

    if (calories > (calorieTarget * 0.45)) {
      return trPair(
        'Porsi cukup padat untuk $_activeDietProgram ($calories kkal). Imbangi dengan jalan cepat 30–40 menit dan makan malam lebih ringan.',
        'Calorie-dense for $_activeDietProgram ($calories kcal). Balance with a 30–40 min brisk walk & a lighter next meal.',
      );
    }
    return trPair(
      'Menu ini seimbang untuk $_activeDietProgram ($calories kkal). Pastikan hidrasi tercukupi & tambah sayur/buah bila perlu.',
      'Well-balanced for $_activeDietProgram ($calories kcal). Stay hydrated & add veggies/fruit if needed.',
    );
  }

  /// Monthly summaries (last 30 days)
  List<DailySummary> get monthlySummaries => _dailySummaries;

  String get waterIntakeExplanation {
    return trPair(
      'Konsumsi air putih yang cukup sangat penting untuk metabolisme. '
          '8 gelas per hari (sekitar 2 liter) adalah rekomendasi rata-rata untuk menjaga hidrasi sel, '
          'konsentrasi, dan membantu ginjal membuang racun. Target 8 gelas Anda hari ini '
          'membantu menjaga keseimbangan cairan tubuh optimal.',
      'Adequate water intake is essential for metabolism. '
          '8 glasses per day (around 2 liters) is the average recommendation to maintain cellular hydration, '
          'focus, and help your kidneys flush out toxins. Your 8-glass target today '
          'helps maintain optimal body fluid balance.',
    );
  }

  String get currentDateFormatted {
    final now = DateTime.now();
    try {
      return DateFormat(
              'EEEE, d MMMM yyyy', AppL10n.isEnglish ? 'en_US' : 'id_ID')
          .format(now);
    } catch (_) {
      return DateFormat('yyyy-MM-dd').format(now);
    }
  }

  int get activeSteps {
    return ((_runningDistance + _walkingDistance) * 1400).round();
  }

  int get steps {
    return _passiveSteps + activeSteps;
  }

  int get caloriesBurned {
    // Calculate calories from recorded activity sessions for today
    int sessionCalories = 0;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    for (var act in _history) {
      if (DateFormat('yyyy-MM-dd').format(act.date) == todayStr) {
        sessionCalories += act.calories;
      }
    }

    // Hanya tambahkan kalori dari langkah kaki pasif (sensor pedometer)
    // Jarak (running/walking) tidak ditambahkan lagi karena sudah dihitung di sessionCalories
    return sessionCalories + (_passiveSteps * 0.03).round();
  }

  /// Picu sinkronisasi manual ke Supabase (untuk tombol "Coba Ulang" di UI).
  Future<void> syncNow() => _syncToFirestore();

  // Updates
  void updateDistance({required double diff, required bool isRunning}) {
    if (isRunning) {
      _runningDistance += diff;
    } else {
      _walkingDistance += diff;
    }
    _saveData();
    notifyListeners();
  }

  /// Update target langkah harian
  Future<void> updateStepTarget(int newTarget) async {
    if (newTarget < 1000 || newTarget > 100000) return;
    _stepTarget = newTarget;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('${_prefix}stepTarget', newTarget);
    await prefs.setInt('global_step_target', newTarget);
    await prefs.setInt('bg_step_target', newTarget);
    await _saveData();
    notifyListeners();
    // Sync to Supabase
    final user = _currentUserSafe;
    if (user != null) {
      try {
        await Supabase.instance.client.from('users').update({
          'step_target': newTarget,
        }).eq('id', user.id);
      } catch (e) {
        debugPrint('Error updating step target: $e');
      }
    }
    // Update background service notification target
    try {
      final service = FlutterBackgroundService();
      service.invoke('updateTarget', {'target': newTarget});
    } catch (_) {}
    _syncDailyStepNotification();
  }

  /// Update target konsumsi air harian
  Future<void> updateWaterTarget(int newTarget) async {
    if (newTarget < 1 || newTarget > 30) return;
    _waterTarget = newTarget;
    await _saveData();
    notifyListeners();
    // Sync to Supabase
    final user = _currentUserSafe;
    if (user != null) {
      try {
        await Supabase.instance.client.from('users').update({
          'water_target': newTarget,
        }).eq('id', user.id);
      } catch (e) {
        debugPrint('Error updating water target: $e');
      }
    }
  }

  bool addWater() {
    // In Ramadan mode, this is restricted to eating window. IF allows water.
    if (!canDrinkWaterNow) return false;
    if (_waterGlasses >= _waterTarget) return false;
    _waterGlasses++;
    _saveData();
    notifyListeners();
    return true;
  }

  void removeWater() {
    if (_waterGlasses > 0) {
      _waterGlasses--;
      _saveData();
      notifyListeners();
    }
  }

  void addFoodCalories(int cal) {
    if (cal > 0) {
      _calorieConsumed += cal;
      _saveData();
      notifyListeners();
    }
  }

  bool addFoodLog(
    String name,
    int calories, {
    String emoji = '🍽️',
    double protein = 0.0,
    double carbs = 0.0,
    double fat = 0.0,
    double fiber = 0.0,
    double sugarGrams = 0.0,
    int caffeineMg = 0,
    String? photoPath,
    String? serving,
    List<String>? ingredients,
    String? category,
    String mealType = 'camilan',
  }) {
    if (calories <= 0) return false;
    if (!canLogFoodNow) {
      // Block food logging during active Islamic fasting hours.
      return false;
    }
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    _foodLogs.insert(
        0,
        FoodLog(
          foodName: name.trim(),
          calories: calories,
          time: timeStr,
          emoji: emoji,
          protein: protein,
          carbs: carbs,
          fat: fat,
          fiber: fiber,
          sugarGrams: sugarGrams,
          caffeineMg: caffeineMg,
          photoPath: photoPath,
          serving: serving,
          ingredients: ingredients,
          category: category,
          mealType: mealType,
        ));
    _calorieConsumed = _foodLogs.fold<int>(0, (sum, f) => sum + f.calories);
    _saveFoodLogs();
    _syncFoodLogsToFirestore(); // sync to Supabase for database persistence
    _saveData();
    notifyListeners();
    return true;
  }

  Future<void> _saveFoodLogs() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(
      '${_prefix}foodLogs',
      jsonEncode(_foodLogs.map((e) => e.toJson()).toList()),
    );
  }

  /// Menghapus satu entri food log. Kalori yang terkait dikurangi dari total.
  void removeFoodLog(FoodLog log) {
    final idx = _foodLogs.indexWhere(
      (l) => l.foodName == log.foodName && l.time == log.time,
    );
    if (idx == -1) return;
    _foodLogs.removeAt(idx);
    _calorieConsumed = _foodLogs.fold<int>(0, (sum, f) => sum + f.calories);
    _saveFoodLogs();
    _syncFoodLogsToFirestore();
    _saveData();
    notifyListeners();
  }

  void updateBMI(double newBmi) {
    _bmi = newBmi;
    _saveData();
    notifyListeners();
  }

  void updateAge(int newAge) {
    if (_age != newAge) {
      _age = newAge;
      _saveData();
      notifyListeners();
    }
  }

  void updateGender(String newGender) {
    if (_gender != newGender) {
      _gender = newGender;
      _saveData();
      notifyListeners();
    }
  }

  void updateWorkoutPreferences(
    String goal, {
    String? level,
    List<String>? muscleGroups,
    String? equipment,
    int? frequency,
  }) {
    _workoutGoal = goal;
    _workoutLevel = level ?? 'Adaptif (BMI & Aktivitas)';
    if (muscleGroups != null) _workoutMuscleGroups = muscleGroups;
    if (equipment != null) _workoutEquipment = equipment;
    if (frequency != null) _workoutFrequency = frequency;
    _saveData();
    notifyListeners();
  }

  void setActiveDietProgram(String programName, int targetCalories) {
    _activeDietProgram = programName;
    _activeDietCalories = targetCalories;
    _saveData();
    notifyListeners();
  }

  void stopDietProgram() {
    _activeDietProgram = null;
    _activeDietCalories = null;
    _saveData();
    notifyListeners();
  }

  void cancelDietProgram() => stopDietProgram();

  // Tracking State
  bool _isTracking = false;
  bool _isPaused = false;
  String _activeType = 'Lari';
  int _activeSeconds = 0;
  double _activeDistanceKm = 0.0;
  double _currentSpeedKmh = 0.0;
  double _maxSpeedKmh = 0.0;
  List<LatLng> _activeRoute = [];
  Position? _lastPos;
  int _secondsSinceLastMove = 0;
  bool _isAutoPausePopupOpen = false;

  Timer? _trackingTimer;
  StreamSubscription<Position>? _posSubscription;

  Future<void> saveActivitySession(ActivityRecord session) async {
    _history.add(session);
    _history.sort((a, b) => b.date.compareTo(a.date));

    // Sync with daily distance totals
    if (session.type.toLowerCase().contains('lari')) {
      _runningDistance += session.distanceKm;
    } else if (session.type.toLowerCase().contains('sepeda')) {
      // cycling distance
    } else {
      _walkingDistance += session.distanceKm;
    }

    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> jsonList =
        _history.map((e) => e.toJson()).toList();
    prefs.setString('${_prefix}activityHistory', jsonEncode(jsonList));
    prefs.setString(
        '${_prefix}activityHistoryRaw', jsonEncode(jsonList)); // fallback

    await _saveData();
    _syncHistoryToFirestore(session);
    notifyListeners();
  }

  Future<void> _syncHistoryToFirestore(ActivityRecord session) async {
    final user = _currentUserSafe;
    if (user == null) return;
    try {
      final docData = session.toSupabaseJson(user.id);
      await Supabase.instance.client.from('activity_history').upsert(docData);
    } catch (e) {
      debugPrint('History Supabase sync error: $e');
    }
  }

  /// Daftar rute favorit yang pernah disimpan oleh pengguna
  List<ActivityRecord> get favoriteRoutes =>
      _history.where((a) => a.isFavorite && a.route.length >= 2).toList();

  /// Mengubah status favorit sebuah rekaman rute aktivitas
  Future<void> toggleFavoriteRoute(String activityId, {String? customName}) async {
    final idx = _history.indexWhere((a) => a.id == activityId);
    if (idx == -1) return;

    final current = _history[idx];
    final updated = current.copyWith(
      isFavorite: !current.isFavorite,
      customName: customName ?? current.customName,
    );
    _history[idx] = updated;

    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> jsonList =
        _history.map((e) => e.toJson()).toList();
    await prefs.setString('${_prefix}activityHistory', jsonEncode(jsonList));
    await prefs.setString('${_prefix}activityHistoryRaw', jsonEncode(jsonList));

    final user = _currentUserSafe;
    if (user != null) {
      try {
        await Supabase.instance.client
            .from('activity_history')
            .update({
              'is_favorite': updated.isFavorite,
              'custom_name': updated.customName,
            })
            .eq('id', activityId)
            .eq('user_id', user.id);
      } catch (e) {
        debugPrint('Supabase toggle favorite route error: $e');
      }
    }

    notifyListeners();
  }

  /// Memperbarui nama kustom rute favorit
  Future<void> renameFavoriteRoute(String activityId, String newName) async {
    final idx = _history.indexWhere((a) => a.id == activityId);
    if (idx == -1) return;

    final current = _history[idx];
    final updated = current.copyWith(
      isFavorite: true,
      customName: newName,
    );
    _history[idx] = updated;

    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> jsonList =
        _history.map((e) => e.toJson()).toList();
    await prefs.setString('${_prefix}activityHistory', jsonEncode(jsonList));
    await prefs.setString('${_prefix}activityHistoryRaw', jsonEncode(jsonList));

    final user = _currentUserSafe;
    if (user != null) {
      try {
        await Supabase.instance.client
            .from('activity_history')
            .update({
              'is_favorite': true,
              'custom_name': newName,
            })
            .eq('id', activityId)
            .eq('user_id', user.id);
      } catch (e) {
        debugPrint('Supabase rename favorite route error: $e');
      }
    }

    notifyListeners();
  }

  // Tracking Methods
  bool _isIndoorActivity(String type) {
    final lower = type.toLowerCase();
    return lower.contains('gym') ||
        lower.contains('yoga') ||
        lower.contains('zumba') ||
        lower.contains('pilates') ||
        lower.contains('crossfit') ||
        lower.contains('lompat tali') ||
        lower.contains('skipping') ||
        lower.contains('fitness') ||
        lower.contains('angkat beban');
  }

  // Tracking Methods
  void startTracking(String type) {
    if (_isTracking) return;
    _isTracking = true;
    _isPaused = false;
    _activeType = type;
    _activeSeconds = 0;
    _activeDistanceKm = 0.0;
    _currentSpeedKmh = 0.0;
    _maxSpeedKmh = 0.0;
    _activeRoute = [];
    _lastPos = null;
    _secondsSinceLastMove = 0;
    _isAutoPausePopupOpen = false;

    // Reset milestone state
    final notifService = NotificationService();
    notifService.resetMilestones();

    // Mulai background service jika tersedia
    try {
      BackgroundServiceConfig.startService(activityType: type);
    } catch (e) {
      debugPrint('Background service start warning: $e');
    }

    // Timer di foreground
    _trackingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isPaused) {
        _activeSeconds++;
        _secondsSinceLastMove++;

        // Update notifikasi setiap 3 detik agar hemat baterai
        if (_activeSeconds % 3 == 0) {
          final steps = _activeType.toLowerCase().contains('sepeda') ||
                  _isIndoorActivity(_activeType)
              ? 0
              : (_activeDistanceKm * 1400).round();
          final calories = _calcCaloriesForSession(
            _activeType,
            _activeSeconds,
            _activeDistanceKm,
          );
          notifService.updateTrackingNotification(
            activityType: _activeType,
            seconds: _activeSeconds,
            steps: steps,
            calories: calories,
            isPaused: _isPaused,
          );

          // Cek milestone langkah (hanya untuk aktivitas jalan/lari)
          if (!_activeType.toLowerCase().contains('sepeda') &&
              !_isIndoorActivity(_activeType)) {
            final totalSteps = this.steps;
            notifService.checkAndShowStepMilestone(totalSteps);
          }
        }

        notifyListeners();
      }
    });

    // Tampilkan notifikasi awal
    notifService.showTrackingNotification(activityType: type);

    // Hanya dengarkan GPS jika bukan aktivitas indoor murni
    if (!_isIndoorActivity(type)) {
      try {
        _posSubscription = Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            distanceFilter: 3,
          ),
        ).listen(
          (Position pos) {
            if (_isPaused) return;
            final newPos = LatLng(pos.latitude, pos.longitude);

            // Kecepatan instan dari sensor GPS
            if (pos.speed > 0 && !pos.speed.isNaN && !pos.speed.isInfinite) {
              final speed = pos.speed * 3.6;
              _currentSpeedKmh = speed;
              if (speed > _maxSpeedKmh) {
                _maxSpeedKmh = speed;
              }
            }

            if (_lastPos != null) {
              final dist = Geolocator.distanceBetween(
                _lastPos!.latitude,
                _lastPos!.longitude,
                pos.latitude,
                pos.longitude,
              );
              // Filter jitter GPS (< 2m) dan teleportasi anomali (> 500m)
              if (dist > 2 && dist < 500) {
                _activeDistanceKm += dist / 1000;
                _activeRoute.add(newPos);
                _secondsSinceLastMove = 0;
                notifyListeners();
              }
            } else {
              _activeRoute.add(newPos);
              notifyListeners();
            }
            _lastPos = pos;
          },
          onError: (e) {
            debugPrint('ActivityProvider position stream error: $e');
          },
          cancelOnError: false,
        );
      } catch (e) {
        debugPrint('Failed to initialize position stream: $e');
      }
    }

    notifyListeners();
  }

  void pauseTracking() {
    _isPaused = true;
    try {
      BackgroundServiceConfig.pauseService();
    } catch (e) {
      debugPrint('Background service pause warning: $e');
    }
    final steps = _activeType.toLowerCase().contains('sepeda') ||
            _isIndoorActivity(_activeType)
        ? 0
        : (_activeDistanceKm * 1400).round();
    final calories = _calcCaloriesForSession(
      _activeType,
      _activeSeconds,
      _activeDistanceKm,
    );
    NotificationService().updateTrackingNotification(
      activityType: _activeType,
      seconds: _activeSeconds,
      steps: steps,
      calories: calories,
      isPaused: true,
    );
    notifyListeners();
  }

  void resumeTracking() {
    _isPaused = false;
    _secondsSinceLastMove = 0;
    try {
      BackgroundServiceConfig.resumeService();
    } catch (e) {
      debugPrint('Background service resume warning: $e');
    }
    notifyListeners();
  }

  void setAutoPausePopupOpen(bool isOpen) {
    _isAutoPausePopupOpen = isOpen;
    if (!isOpen) {
      _secondsSinceLastMove = 0;
    }
    notifyListeners();
  }

  Future<void> stopTracking() async {
    _trackingTimer?.cancel();
    _posSubscription?.cancel();

    // Hentikan sesi tracking di background service tanpa mematikan pedometer harian
    try {
      await BackgroundServiceConfig.stopTracking();
    } catch (e) {
      debugPrint('Background service stop tracking warning: $e');
    }

    // Hapus tracking notification
    await NotificationService().cancelTrackingNotification();

    // Simpan sesi jika ada pergerakan jarak ATAU durasi >= 10 detik (untuk olahraga indoor/stationary)
    if (_activeDistanceKm > 0 || _activeSeconds >= 10) {
      final session = ActivityRecord(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: _activeType,
        distanceKm: _activeDistanceKm,
        durationSeconds: _activeSeconds,
        calories: _calcCaloriesForSession(
          _activeType,
          _activeSeconds,
          _activeDistanceKm,
        ),
        date: DateTime.now(),
        steps: _activeType.toLowerCase().contains('sepeda') ||
                _isIndoorActivity(_activeType)
            ? 0
            : (_activeDistanceKm * 1400).round(),
        averagePace: _calcPace(_activeDistanceKm, _activeSeconds),
        route: List<LatLng>.from(_activeRoute),
      );
      await saveActivitySession(session);
    }

    _isTracking = false;
    _isPaused = false;
    _activeSeconds = 0;
    _activeDistanceKm = 0.0;
    _currentSpeedKmh = 0.0;
    _maxSpeedKmh = 0.0;
    _activeRoute = [];
    _lastPos = null;
    notifyListeners();
  }

  int _calcCaloriesForSession(String type, int seconds, double distanceKm) {
    if (seconds <= 0) return 0;
    final lower = type.toLowerCase();
    double met = 4.0;
    if (lower.contains('crossfit')) {
      met = 12.0;
    } else if (lower.contains('skipping') || lower.contains('lompat tali')) {
      met = 11.8;
    } else if (lower.contains('trail run') || lower.contains('lari trail')) {
      met = 10.5;
    } else if (lower.contains('sepeda trail') || lower.contains('mtb')) {
      met = 9.5;
    } else if (lower.contains('lari') || lower.contains('run')) {
      met = 9.0;
    } else if (lower.contains('berenang') || lower.contains('swim')) {
      met = 8.0;
    } else if (lower.contains('basket') || lower.contains('futsal')) {
      met = 8.0;
    } else if (lower.contains('sepeda') ||
        lower.contains('bersepeda') ||
        lower.contains('cycling') ||
        lower.contains('bike')) {
      met = 7.5;
    } else if (lower.contains('tennis') || lower.contains('zumba')) {
      met = 7.3;
    } else if (lower.contains('rowing')) {
      met = 7.0;
    } else if (lower.contains('hiking')) {
      met = 6.0;
    } else if (lower.contains('badminton')) {
      met = 5.5;
    } else if (lower.contains('gym') ||
        lower.contains('fitness') ||
        lower.contains('angkat beban')) {
      met = 5.0;
    } else if (lower.contains('pilates')) {
      met = 3.8;
    } else if (lower.contains('jalan') || lower.contains('walk')) {
      met = 3.5;
    } else if (lower.contains('yoga')) {
      met = 2.5;
    }
    return (met * _weight * (seconds / 3600)).round();
  }

  double _calcPace(double dist, int seconds) {
    if (dist <= 0 || seconds <= 0) return 0;
    return (seconds / 60) / dist;
  }

  // Profile Methods
  Future<void> loadProfile() async {
    User? user;
    try {
      user = Supabase.instance.client.auth.currentUser;
    } catch (_) {
      return;
    }
    if (user != null) {
      _userEmail = user.email ?? '';
      try {
        final data = await Supabase.instance.client
            .from('users')
            .select()
            .eq('id', user.id)
            .maybeSingle();

        // Fallback untuk antisipasi race condition dengan trigger Supabase
        final metaName = user.userMetadata?['full_name'] ??
            user.userMetadata?['name'] ??
            'User';

        final rawName = data?['name']?.toString().trim();
        final rawMeta = (metaName != 'User' && metaName.trim().isNotEmpty)
            ? metaName.trim()
            : null;

        if (rawName != null &&
            rawName.isNotEmpty &&
            rawName.toLowerCase() != 'user') {
          _userName = rawName;
        } else if (rawMeta != null) {
          _userName = rawMeta;
        }

        if (_userName.isNotEmpty && _userName.toLowerCase() != 'user') {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('${_prefix}userName', _userName);
          await prefs.setString('global_user_name', _userName);
        }

        if (data != null) {
          _weight = (data['weight'] as num?)?.toDouble() ?? 70.0;
          _heightCm = (data['height'] as num?)?.toDouble() ?? 173.0;
          _age = (data['age'] as num?)?.round() ?? 25;
          _gender = data['gender']?.toString() ?? 'Pria';
          _photoUrl = data['photo_url']?.toString();
          final cloudWaterTarget = (data['water_target'] as num?)?.round();
          if (cloudWaterTarget != null && cloudWaterTarget > 0) {
            _waterTarget = cloudWaterTarget;
          }
          final cloudStepTarget = (data['step_target'] as num?)?.round();
          if (cloudStepTarget != null && cloudStepTarget > 0) {
            if (_stepTarget != cloudStepTarget) {
              _stepTarget = cloudStepTarget;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setInt('${_prefix}stepTarget', _stepTarget);
              await prefs.setInt('global_step_target', _stepTarget);
              await prefs.setInt('bg_step_target', _stepTarget);
              try {
                FlutterBackgroundService()
                    .invoke('updateTarget', {'target': _stepTarget});
              } catch (_) {}
              _syncDailyStepNotification();
            }
          }
          _smokingStatus = _normalizeSmokingStatus(
            data['smoking_status']?.toString(),
            legacyIsSmoker: data['is_smoker'] as bool?,
          );
          _isSmoker = _smokingStatus == smokingStatusActive;
        } else {
          _userName = metaName;
        }

        // Load sync preferences from user metadata
        final metaData = user.userMetadata ?? {};
        if (metaData.containsKey('workoutGoal')) {
          _workoutGoal = metaData['workoutGoal'];
        }
        if (metaData.containsKey('workoutLevel')) {
          _workoutLevel = metaData['workoutLevel'];
        }
        if (metaData.containsKey('smokingStatus')) {
          _smokingStatus = _normalizeSmokingStatus(
            metaData['smokingStatus']?.toString(),
            legacyIsSmoker: _isSmoker,
          );
          _isSmoker = _smokingStatus == smokingStatusActive;
        }
        if (metaData.containsKey('lifestyleStressManaged')) {
          _stressManaged = metaData['lifestyleStressManaged'] == true;
        }
        if (metaData.containsKey('lifestyleSleepAdequate')) {
          _sleepAdequateHabit = metaData['lifestyleSleepAdequate'] == true;
        }
        if (metaData.containsKey('lifestyleActivityMinutesPerWeek')) {
          _moderateActivityMinutesPerWeek =
              (metaData['lifestyleActivityMinutesPerWeek'] as num?)?.round() ??
                  _moderateActivityMinutesPerWeek;
        }
        if (metaData.containsKey('lifestyleSugaryDrinksPerWeek')) {
          _sugaryDrinksPerWeek =
              (metaData['lifestyleSugaryDrinksPerWeek'] as num?)?.round() ??
                  _sugaryDrinksPerWeek;
        }
        if (metaData.containsKey('workoutMuscleGroups')) {
          final dynList = metaData['workoutMuscleGroups'] as List<dynamic>?;
          if (dynList != null) {
            _workoutMuscleGroups = dynList.map((e) => e.toString()).toList();
          }
        }
        if (metaData.containsKey('workoutEquipment')) {
          _workoutEquipment = metaData['workoutEquipment'];
        }
        if (metaData.containsKey('workoutFrequency')) {
          _workoutFrequency = metaData['workoutFrequency'];
        }
        if (metaData.containsKey('activeDietProgram')) {
          _activeDietProgram = metaData['activeDietProgram']?.toString();
        }
        if (metaData.containsKey('activeDietCalories')) {
          final parsedDietCal =
              (metaData['activeDietCalories'] as num?)?.round();
          if (parsedDietCal != null && parsedDietCal > 0) {
            _activeDietCalories = parsedDietCal;
          }
        }
        if (metaData.containsKey('fastingMode')) {
          final remoteMode = metaData['fastingMode']?.toString() ?? '';
          if (FastingModes.isValid(remoteMode)) {
            _fastingMode = remoteMode.trim().toLowerCase();
          }
        }
        if (metaData.containsKey('ramadanIftarMinute')) {
          _ramadanIftarMinute =
              (metaData['ramadanIftarMinute'] as num?)?.toInt() ??
                  _ramadanIftarMinute;
        }
        if (metaData.containsKey('ramadanSuhoorEndMinute')) {
          _ramadanSuhoorEndMinute =
              (metaData['ramadanSuhoorEndMinute'] as num?)?.toInt() ??
                  _ramadanSuhoorEndMinute;
        }
        if (metaData.containsKey('ifEatStartMinute')) {
          _ifEatStartMinute =
              (metaData['ifEatStartMinute'] as num?)?.toInt() ??
                  _ifEatStartMinute;
        }
        if (metaData.containsKey('ifEatEndMinute')) {
          _ifEatEndMinute =
              (metaData['ifEatEndMinute'] as num?)?.toInt() ?? _ifEatEndMinute;
        }
        if (metaData.containsKey('fastingTargetDays')) {
          _fastingTargetDays =
              (metaData['fastingTargetDays'] as num?)?.toInt() ??
                  _fastingTargetDays;
        }
        if (metaData['fastingCompletedDates'] is List) {
          _fastingCompletedDates = (metaData['fastingCompletedDates'] as List)
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toSet();
        }
        if (metaData['fastingDaudStartDate'] != null) {
          _fastingDaudStartDate =
              DateTime.tryParse(metaData['fastingDaudStartDate'].toString());
        }
        if (metaData.containsKey('hijriDayOffset')) {
          _hijriDayOffset =
              ((metaData['hijriDayOffset'] as num?)?.toInt() ?? 0).clamp(-2, 2);
        }
      } catch (e) {
        debugPrint("Error loading profile: $e");
      }
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    String? name,
    double? weight,
    double? height,
    int? age,
    String? gender,
    String? smokingStatus,
    String? photoUrl,
  }) async {
    final user = _currentUserSafe;

    final updates = <String, dynamic>{};
    if (name != null && name.trim().isNotEmpty) {
      final trimmedName = name.trim();
      updates['name'] = trimmedName;
      _userName = trimmedName;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('${_prefix}userName', _userName);
      await prefs.setString('global_user_name', _userName);
    }
    if (weight != null) {
      updates['weight'] = weight;
      _weight = weight;
    }
    if (height != null) {
      updates['height'] = height;
      _heightCm = height;
    }
    if (age != null) {
      updates['age'] = age;
      _age = age;
    }
    if (gender != null) {
      updates['gender'] = gender;
      _gender = gender;
    }
    if (smokingStatus != null) {
      _smokingStatus = _normalizeSmokingStatus(smokingStatus);
      _isSmoker = _smokingStatus == smokingStatusActive;
      updates['is_smoker'] = _isSmoker;
    }
    if (photoUrl != null) {
      updates['photo_url'] = photoUrl;
      _photoUrl = photoUrl;
    }

    if (user != null && updates.isNotEmpty) {
      try {
        await Supabase.instance.client
            .from('users')
            .update(updates)
            .eq('id', user.id);
      } catch (e) {
        debugPrint('Supabase profile update warning: $e');
      }
    }

    await _saveData();
    notifyListeners();
  }

  Future<void> refresh() async {
    await _loadData();
    await loadProfile();
  }

  Future<void> setFastingMode(String mode) async {
    final m = mode.trim().toLowerCase();
    if (!FastingModes.isValid(m)) return;
    final previousMode = _fastingMode;
    _fastingMode = m;
    final info = FastingModes.getInfo(m);
    if (previousMode != m) {
      // Reset override harian & atur target hari bawaan jenis puasa baru
      _fastingTodayOverrideDate = null;
      _fastingTodayOverrideActive = null;
      _fastingCompletedDates = {};
      _fastingTargetDays = info.defaultTargetDays;
      if (m == FastingModes.daud && _fastingDaudStartDate == null) {
        final now = DateTime.now();
        _fastingDaudStartDate = DateTime(now.year, now.month, now.day);
      }
    }
    await _saveData();
    notifyListeners();
  }

  Future<void> setFastingTargetDays(int days) async {
    _fastingTargetDays = days.clamp(1, 90);
    await _saveData();
    notifyListeners();
  }

  Future<void> setFastingDaudStartDate(DateTime date) async {
    _fastingDaudStartDate = DateTime(date.year, date.month, date.day);
    // Hapus override hari ini agar mengikuti anchor baru
    _fastingTodayOverrideDate = null;
    _fastingTodayOverrideActive = null;
    await _saveData();
    notifyListeners();
  }

  Future<void> setHijriDayOffset(int offset) async {
    _hijriDayOffset = offset.clamp(-2, 2);
    await _saveData();
    notifyListeners();
  }

  /// Override status puasa khusus hari ini (misal: sedang udzur syar'i / haid / sakit,
  /// atau ingin tetap berpuasa sunnah hari ini). Kirim `null` untuk kembali ke jadwal otomatis.
  Future<void> setFastingTodayOverride(bool? isFastingToday) async {
    if (isFastingToday == null) {
      _fastingTodayOverrideDate = null;
      _fastingTodayOverrideActive = null;
    } else {
      _fastingTodayOverrideDate =
          DateFormat('yyyy-MM-dd').format(DateTime.now());
      _fastingTodayOverrideActive = isFastingToday;
    }
    await _saveData();
    notifyListeners();
  }

  /// Tandai atau batalkan pencapaian puasa hari ini (untuk tracker Qadha, Kafarat, Syawal, Ramadan, dll)
  Future<void> toggleTodayFastingCompleted() async {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (_fastingCompletedDates.contains(todayStr)) {
      _fastingCompletedDates.remove(todayStr);
    } else {
      _fastingCompletedDates.add(todayStr);
    }
    await _saveData();
    notifyListeners();
  }

  Future<void> resetFastingProgress() async {
    _fastingCompletedDates.clear();
    await _saveData();
    notifyListeners();
  }

  int _minuteOfDay(DateTime dt) => dt.hour * 60 + dt.minute;

  bool _inWindow(int minute, int start, int end) {
    if (start == end) return true; // treat as always open
    if (start < end) return minute >= start && minute < end;
    // wraps midnight
    return minute >= start || minute < end;
  }

  /// Apakah hari ini dijadwalkan / aktif berpuasa?
  /// Mempertimbangkan hari raya/tasyrik, override manual hari ini, dan jadwal kalender
  /// (Senin-Kamis, Ayyamul Bidh, Daud, Arafah, Tasu'a/Asyura, Syawal, Sya'ban/Bulan Haram).
  bool get isFastingDayToday {
    final info = fastingInfo;
    if (info.isNone) return false;
    if (info.isIntermittent) return true;

    // Hari Raya & Hari Tasyrik diharamkan berpuasa
    if (todayHijriDate.isForbiddenFastingDay) return false;

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (_fastingTodayOverrideDate == todayStr &&
        _fastingTodayOverrideActive != null) {
      return _fastingTodayOverrideActive!;
    }

    return FastingModes.isScheduledFastingDate(
      _fastingMode,
      DateTime.now(),
      daudStartDate: _fastingDaudStartDate,
      hijriDayOffset: _hijriDayOffset,
    );
  }

  /// True jika sedang menjalankan puasa syar'i (Wajib/Sunnah) pada hari ini
  bool get isStrictFastingToday => isIslamicFasting && isFastingDayToday;

  DateTime? get nextFastingDate => FastingModes.findNextScheduledDate(
        _fastingMode,
        DateTime.now(),
        daudStartDate: _fastingDaudStartDate,
        hijriDayOffset: _hijriDayOffset,
        includeToday: false,
      );

  bool get isEatingWindowNow {
    final info = fastingInfo;
    if (info.isNone) return true;
    if (!isFastingDayToday) return true;

    final minute = _minuteOfDay(DateTime.now());
    if (info.isIntermittent) {
      return _inWindow(minute, _ifEatStartMinute, _ifEatEndMinute);
    }
    // Seluruh jenis Puasa Wajib & Sunnah: jendela makan dari Maghrib/berbuka sampai Imsak/Subuh (melintasi tengah malam).
    return _inWindow(minute, _ramadanIftarMinute, _ramadanSuhoorEndMinute);
  }

  bool get isFastingNow {
    if (_fastingMode == FastingModes.none) return false;
    if (!isFastingDayToday) return false;
    return !isEatingWindowNow;
  }

  bool get canDrinkWaterNow {
    // IF mengizinkan air putih; Puasa Wajib & Sunnah hanya mengizinkan minum saat jendela berbuka–sahur pada hari puasa.
    if (isStrictFastingToday) return isEatingWindowNow;
    return true;
  }

  bool get canLogFoodNow {
    if (isStrictFastingToday) return isEatingWindowNow;
    return true;
  }

  String get fastingPhaseLabel {
    final info = fastingInfo;
    if (info.isNone) return trPair('Tidak puasa', 'Not fasting');
    if (info.isIntermittent) {
      return isEatingWindowNow
          ? trPair('Jendela makan (IF)', 'Eating window (IF)')
          : trPair('Jendela puasa (IF)', 'Fasting window (IF)');
    }
    if (todayHijriDate.isForbiddenFastingDay) {
      return todayHijriDate.forbiddenReason ??
          trPair('Hari tidak diperbolehkan puasa', 'Fasting prohibited today');
    }
    if (!isFastingDayToday) {
      if (hasTodayFastingOverride && _fastingTodayOverrideActive == false) {
        return trPair('Udzur / Tidak puasa hari ini', 'Exempt / Not fasting today');
      }
      return trPair('Hari berbuka (tidak jadwal puasa)', 'Non-fasting day');
    }

    final minute = _minuteOfDay(DateTime.now());
    if (_inWindow(
        minute, _ramadanIftarMinute, (_ramadanIftarMinute + 120) % 1440)) {
      return trPair('Waktu berbuka', 'Iftar time');
    }
    if (_inWindow(minute, (_ramadanSuhoorEndMinute + 1440 - 120) % 1440,
        _ramadanSuhoorEndMinute)) {
      return trPair('Waktu sahur', 'Suhoor time');
    }
    return isEatingWindowNow
        ? trPair('Waktu makan (malam)', 'Eating window (night)')
        : trPair('Sedang berpuasa (${info.nameId})', 'Fasting (${info.nameEn})');
  }

  Future<void> setIslamicFastingWindowMinutes(
      {required int iftarMinute, required int suhoorEndMinute}) async {
    await setRamadanWindowMinutes(
      iftarMinute: iftarMinute,
      suhoorEndMinute: suhoorEndMinute,
    );
  }

  Future<void> setRamadanWindowMinutes(
      {required int iftarMinute, required int suhoorEndMinute}) async {
    _ramadanIftarMinute = iftarMinute.clamp(0, 1439);
    _ramadanSuhoorEndMinute = suhoorEndMinute.clamp(0, 1439);
    await _saveData();
    notifyListeners();
  }

  Future<void> setIfWindowMinutes(
      {required int startMinute, required int endMinute}) async {
    _ifEatStartMinute = startMinute.clamp(0, 1439);
    _ifEatEndMinute = endMinute.clamp(0, 1439);
    await _saveData();
    notifyListeners();
  }

  String? _mbti;
  String? get mbti => _mbti;
  Future<void> updateMBTI(String value) async {
    _mbti = value;
    await _saveData();
    notifyListeners();
  }

  bool _isPregnancyConfigured = false;
  DateTime? _pregnancyLmpDate;

  bool get isPregnancyConfigured => _isPregnancyConfigured && _pregnancyLmpDate != null;
  DateTime? get pregnancyLmpDate => _pregnancyLmpDate;

  Future<void> configurePregnancy(DateTime lmp) async {
    _pregnancyLmpDate = lmp;
    _isPregnancyConfigured = true;
    await _saveData();
    notifyListeners();
  }

  Future<void> resetPregnancy() async {
    _pregnancyLmpDate = null;
    _isPregnancyConfigured = false;
    await _saveData();
    notifyListeners();
  }

}