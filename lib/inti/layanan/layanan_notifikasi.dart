// ==========================================
// BAGIAN: LAYANAN (SERVICES)
// Berisi logika bisnis, pemanggilan API, dan fungsi inti aplikasi.
// ==========================================

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:sehati_step_notif/sehati_step_notif.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../l10n/app_l10n.dart';
import '../model/mode_puasa.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Channel Identifiers
  static const String _mainChannelId = 'sehati_main_channel_v3';
  static const String _pushChannelId = 'sehati_push';
  static const String _trackingChannelId = 'nubi_tracking_realtime';
  static const String _milestoneChannelId = 'sehati_milestone_v3';
  static const String _waterChannelId = 'sehati_water_v3';
  static const String _exerciseChannelId = 'sehati_exercise_v3';
  static const String _stepPersistentChannelId = 'sehati_step_persistent';
  static const String _stepReminderChannelId = 'sehati_steps_nudge_v3';
  static const String _sleepChannelId = 'sehati_sleep_v3';
  static const String _mealChannelId = 'sehati_meal_v3';
  static const String _calorieChannelId = 'sehati_calorie_v3';
  static const String _stretchChannelId = 'sehati_stretch_v3';
  static const String _streakChannelId = 'sehati_streak_v3';

  // Fixed Notification IDs
  static const int stepNotificationId = 100;
  static const int trackingNotificationId = 999;

  bool _initialized = false;
  Future<void>? _initFuture;
  String? _lastScheduleSignature;
  DateTime? _lastScheduleAt;

  Future<void> ensureInitialized() => init();

  Future<void> init() async {
    if (_initialized) return;
    if (_initFuture != null) {
      await _initFuture;
      return;
    }
    _initFuture = _performInit();
    await _initFuture;
  }

  Future<void> _performInit() async {
    try {
      await _configureLocalTimeZone();

      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);

      await flutterLocalNotificationsPlugin.initialize(initializationSettings);

      // Daftarkan semua Notification Channels ke Android OS
      final androidPlugin = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin != null) {
        // Hapus notifikasi tracking ID 888 lama agar tidak menumpuk
        try {
          await flutterLocalNotificationsPlugin.cancel(888);
          await flutterLocalNotificationsPlugin.cancel(9999);
        } catch (_) {}

        // 0. Channel Peringatan & Pop-up Utama (Heads-up pop-up dengan suara dan getaran)
        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            _mainChannelId,
            trPair(
              'SEHATI-AI Notifikasi & Peringatan',
              'SEHATI-AI Notifications & Alerts',
            ),
            description: trPair(
              'Notifikasi penting, pengingat kesehatan, dan informasi aplikasi',
              'Important notifications, health reminders, and app updates',
            ),
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            showBadge: true,
          ),
        );

        // 0b. Channel FCM Push Default (sesuai AndroidManifest sehati_push)
        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            _pushChannelId,
            trPair(
              'SEHATI-AI Info & Pembaruan',
              'SEHATI-AI Updates & Alerts',
            ),
            description: trPair(
              'Pemberitahuan dan pembaruan layanan SEHATI-AI',
              'SEHATI-AI service alerts and updates',
            ),
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
            showBadge: true,
          ),
        );

      // 1. Channel Langkah Persisten (Ongoing di status bar, silent)
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          _stepPersistentChannelId,
          trPair('Penghitung Langkah Aktif', 'Active Step Counter'),
          description: trPair(
            'Memantau jumlah langkah dan pembakaran kalori hari ini secara real-time',
            'Monitors daily steps and calories burned in real time',
          ),
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
          showBadge: false,
        ),
      );

      // 2. Channel Tracking Olahraga Real-Time
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          _trackingChannelId,
          trPair('Tracking Aktivitas', 'Activity Tracking'),
          description: trPair(
            'Update langkah dan kalori saat sesi olahraga berjalan',
            'Updates steps and calories during active workout sessions',
          ),
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
          showBadge: true,
        ),
      );

      // 3. Channel Milestone Langkah
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          _milestoneChannelId,
          trPair('Pencapaian Target', 'Goal Achievements'),
          description: trPair(
            'Notifikasi selebrasi saat target langkah tercapai',
            'Celebration notification when your step goal is reached',
          ),
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );

      // 4. Channel Tidur & Pemulihan (Circadian Rhythm)
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          _sleepChannelId,
          trPair('Waktu Tidur & Istirahat', 'Sleep & Rest Schedule'),
          description: trPair(
            'Pengingat tidur malam dan evaluasi pemulihan energi pagi hari',
            'Bedtime reminders and morning energy recovery check-ins',
          ),
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );

      // 5. Channel Hidrasi (Air Minum)
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          _waterChannelId,
          trPair('Pengingat Hidrasi', 'Hydration Reminders'),
          description: trPair(
            'Jadwal minum air mineral untuk mencegah dehidrasi',
            'Water intake reminders to prevent dehydration',
          ),
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );

      // 6. Channel Pola Makan Sehat (Isi Piringku)
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          _mealChannelId,
          trPair('Jadwal Makan Bergizi', 'Healthy Meal Schedule'),
          description: trPair(
            'Pengingat waktu sarapan, makan siang, dan makan malam sehat',
            'Reminders for healthy breakfast, lunch, and dinner times',
          ),
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );

      // 7. Channel Peregangan (Anti-Sedentary)
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          _stretchChannelId,
          trPair('Peregangan & Postur', 'Stretching & Posture'),
          description: trPair(
            'Pengingat berdiri dan meregangkan tubuh saat duduk lama',
            'Reminders to stand up and stretch after prolonged sitting',
          ),
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );

        // 8. Channel Olahraga Harian
        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            _exerciseChannelId,
            trPair('Pengingat Olahraga', 'Workout Reminders'),
            description: trPair(
              'Pengingat untuk berolahraga dan tetap aktif bergerak',
              'Reminders to exercise and stay physically active',
            ),
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
            showBadge: true,
          ),
        );

        // 9. Channel Pengingat Kalori Masuk (Priority Max agar tidak terlambat)
        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            _calorieChannelId,
            trPair('Pengingat Kalori Harian', 'Daily Calorie Reminders'),
            description: trPair(
              'Mengingatkan jika belum ada catatan makanan dan kalori harian yang masuk',
              'Reminds you when no daily food or calories have been logged yet',
            ),
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            showBadge: true,
          ),
        );

        // 10. Channel Pengingat Langkah Harian
        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            _stepReminderChannelId,
            trPair('Pengingat Target Langkah', 'Daily Step Target Reminders'),
            description: trPair(
              'Mengingatkan jika jumlah langkah harian masih sedikit atau belum tercatat',
              'Reminds you when daily steps are low or not yet logged',
            ),
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            showBadge: true,
          ),
        );

        // 11. Channel Pelindung Streak Harian
        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            _streakChannelId,
            trPair('Pelindung Streak Kesehatan', 'Health Streak Saver'),
            description: trPair(
              'Peringatan tepat waktu sebelum hari berakhir untuk menjaga streak tetap menyala',
              'Timely alerts before day ends to keep your healthy streak burning',
            ),
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            showBadge: true,
          ),
        );
      }
    } catch (e) {
      debugPrint('[NotificationService] Init warning: $e');
    } finally {
      _initialized = true;
    }
  }

  /// Konfigurasi Timezone Lokal secara akurat (WIB, WITA, WIT atau Global)
  Future<void> _configureLocalTimeZone() async {
    tz.initializeTimeZones();
    try {
      final offset = DateTime.now().timeZoneOffset;
      String locationName = 'Asia/Jakarta';

      if (offset.inHours == 8) {
        locationName = 'Asia/Makassar'; // WITA
      } else if (offset.inHours == 9) {
        locationName = 'Asia/Jayapura'; // WIT
      } else if (offset.inHours == 7) {
        locationName = 'Asia/Jakarta'; // WIB
      } else {
        // Fallback pencarian offset di database timezone
        final locations = tz.timeZoneDatabase.locations;
        for (final entry in locations.entries) {
          if (entry.value.currentTimeZone.offset == offset.inMilliseconds) {
            locationName = entry.key;
            break;
          }
        }
      }

      tz.setLocalLocation(tz.getLocation(locationName));
      debugPrint(
          '[NotificationService] Timezone terkonfigurasi: $locationName (UTC+${offset.inHours})');
    } catch (e) {
      debugPrint(
          '[NotificationService] Gagal deteksi timezone, fallback ke Asia/Jakarta: $e');
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      } catch (_) {}
    }
  }

  Future<void> requestPermission() async {
    try {
      await ensureInitialized();
      final androidPlugin = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      final canExact =
          await androidPlugin?.canScheduleExactNotifications() ?? true;
      if (!canExact) {
        await androidPlugin?.requestExactAlarmsPermission();
      }
    } catch (e) {
      debugPrint('[NotificationService] requestPermission warning: $e');
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  // 1. NOTIFIKASI LANGKAH PERSISTEN (ONGOING FOREGROUND STATUS BAR)
  // ════════════════════════════════════════════════════════════════════════════

  /// Menampilkan / Memperbarui notifikasi langkah harian yang terus-menerus ada di status bar
  Future<void> updateDailyStepNotification({
    required int steps,
    required int targetSteps,
    required int calories,
    double distanceKm = 0.0,
    bool forceReset = false,
  }) async {
    await ensureInitialized();
    int effectiveTarget = targetSteps;
    if (effectiveTarget <= 0) {
      try {
        final prefs = await SharedPreferences.getInstance();
        effectiveTarget = prefs.getInt('bg_step_target') ??
            prefs.getInt('global_step_target') ??
            10000;
      } catch (_) {}
    }
    final safeSteps = steps < 0 ? 0 : steps;
    final safeCalories = calories < 0 ? 0 : calories;
    final validTarget = effectiveTarget > 0 ? effectiveTarget : 10000;
    final remainingSteps =
        (validTarget - safeSteps) > 0 ? (validTarget - safeSteps) : 0;

    final formatter =
        NumberFormat.decimalPattern(AppL10n.isEnglish ? 'en_US' : 'id_ID');
    final stepsFormatted = formatter.format(safeSteps);
    final targetFormatted = formatter.format(validTarget);
    final remainingFormatted = formatter.format(remainingSteps);
    final caloriesFormatted = formatter.format(safeCalories);

    final title = remainingSteps > 0
        ? trPair('$remainingFormatted langkah lagi', '$remainingFormatted steps to go')
        : trPair('Target langkah tercapai', 'Step goal reached');
    final body = trPair(
      '$stepsFormatted / $targetFormatted langkah • $caloriesFormatted kkal terbuang',
      '$stepsFormatted / $targetFormatted steps • $caloriesFormatted kcal burned',
    );

    final handledNatively = await SehatiStepNotif.showOrUpdate(
      steps: safeSteps,
      target: validTarget,
      calories: safeCalories,
      title: title,
      body: body,
      isEnglish: AppL10n.isEnglish,
      forceReset: forceReset,
    );
    if (handledNatively) return;

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      _stepPersistentChannelId,
      trPair('Penghitung Langkah Aktif', 'Active Step Counter'),
      channelDescription: trPair(
        'Memantau jumlah langkah dan kalori hari ini secara real-time',
        'Monitors daily steps and calories burned in real time',
      ),
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true, // Tidak bisa di-swipe manual, selalu ada
      autoCancel: false,
      showProgress: true,
      maxProgress: validTarget,
      progress: safeSteps.clamp(0, validTarget),
      playSound: false,
      enableVibration: false,
      icon: '@mipmap/ic_launcher',
      category: AndroidNotificationCategory.status,
      onlyAlertOnce: true,
      visibility: NotificationVisibility.public,
    );

    try {
      await flutterLocalNotificationsPlugin.show(
        stepNotificationId,
        title,
        body,
        NotificationDetails(android: androidDetails),
      );
    } catch (e) {
      debugPrint('[NotificationService] updateDailyStepNotification warning: $e');
    }
  }

  /// Pastikan notifikasi langkah harian masih muncul di status bar (jika terhapus, tampilkan ulang)
  Future<void> ensureDailyStepNotificationVisible() async {
    try {
      await ensureInitialized();
      await SehatiStepNotif.startStepService();
      await SehatiStepNotif.flushSensor();
      await SehatiStepNotif.ensureVisible();
    } catch (e) {
      debugPrint(
          '[NotificationService] ensureDailyStepNotificationVisible warning: $e');
    }
  }

  /// Menghapus notifikasi langkah harian
  Future<void> cancelDailyStepNotification() async {
    try {
      await ensureInitialized();
      await SehatiStepNotif.cancelAndDisable();
      await flutterLocalNotificationsPlugin.cancel(stepNotificationId);
    } catch (e) {
      debugPrint('[NotificationService] cancelDailyStepNotification warning: $e');
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  // 2. NOTIFIKASI TRACKING OLAHRAGA (LARI / JALAN / SEPEDA)
  // ════════════════════════════════════════════════════════════════════════════

  Future<void> showTrackingNotification({
    required String activityType,
    int seconds = 0,
    int steps = 0,
    int calories = 0,
  }) async {
    await ensureInitialized();
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    final emoji = activityType == 'Lari' ? '🏃' : '🚶';

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      _trackingChannelId,
      trPair('Tracking Aktivitas', 'Activity Tracking'),
      channelDescription: trPair(
        'Update langkah dan kalori saat aktivitas berjalan',
        'Updates steps and calories during active workout',
      ),
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      showProgress: false,
      channelShowBadge: true,
      icon: '@mipmap/ic_launcher',
      category: AndroidNotificationCategory.workout,
    );

    try {
      await flutterLocalNotificationsPlugin.show(
        trackingNotificationId,
        '$emoji SEHATI-AI $activityType ${trPair('Aktif', 'Active')}',
        '$mins:$secs • $steps ${trPair('langkah', 'steps')} • $calories ${trPair('kkal', 'kcal')}',
        NotificationDetails(android: androidDetails),
      );
    } catch (e) {
      debugPrint('[NotificationService] showTrackingNotification warning: $e');
    }
  }

  Future<void> updateTrackingNotification({
    required String activityType,
    required int seconds,
    required int steps,
    required int calories,
    bool isPaused = false,
  }) async {
    await ensureInitialized();
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    final emoji = activityType == 'Lari' ? '🏃' : '🚶';
    final statusText = isPaused ? trPair(' (Dijeda)', ' (Paused)') : '';

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      _trackingChannelId,
      trPair('Tracking Aktivitas', 'Activity Tracking'),
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      showProgress: false,
      channelShowBadge: false,
      icon: '@mipmap/ic_launcher',
      category: AndroidNotificationCategory.workout,
    );

    try {
      await flutterLocalNotificationsPlugin.show(
        trackingNotificationId,
        '$emoji SEHATI-AI $activityType$statusText',
        '$mins:$secs • $steps ${trPair('langkah', 'steps')} • $calories ${trPair('kkal', 'kcal')}',
        NotificationDetails(android: androidDetails),
      );
    } catch (e) {
      debugPrint('[NotificationService] updateTrackingNotification warning: $e');
    }
  }

  Future<void> cancelTrackingNotification() async {
    try {
      await ensureInitialized();
      await flutterLocalNotificationsPlugin.cancel(trackingNotificationId);
    } catch (e) {
      debugPrint('[NotificationService] cancelTrackingNotification warning: $e');
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  // 3. MILESTONE TARGET LANGKAH
  // ════════════════════════════════════════════════════════════════════════════

  final Set<int> _shownMilestones = {};
  String _shownMilestoneDate = '';

  void resetMilestones() {
    _shownMilestones.clear();
  }

  Future<void> checkAndShowStepMilestone(int totalSteps, {int? targetSteps}) async {
    await ensureInitialized();
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (_shownMilestoneDate != todayStr) {
      _shownMilestoneDate = todayStr;
      _shownMilestones.clear();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedDate = prefs.getString('shown_step_milestones_date') ?? '';
      if (savedDate == todayStr) {
        final savedList =
            prefs.getStringList('shown_step_milestones_ids') ?? const [];
        for (final s in savedList) {
          final parsed = int.tryParse(s);
          if (parsed != null) _shownMilestones.add(parsed);
        }
      } else {
        await prefs.setString('shown_step_milestones_date', todayStr);
        await prefs.setStringList('shown_step_milestones_ids', const []);
      }
    } catch (_) {}

    final effectiveTarget = (targetSteps != null && targetSteps > 0) ? targetSteps : 10000;
    final milestones = <int>{2500, 5000, 7500, 10000, 15000, 20000};
    milestones.add(effectiveTarget);
    final sortedMilestones = milestones.toList()..sort();

    for (final milestone in sortedMilestones) {
      if (totalSteps >= milestone && !_shownMilestones.contains(milestone)) {
        _shownMilestones.add(milestone);
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('shown_step_milestones_date', todayStr);
          await prefs.setStringList(
            'shown_step_milestones_ids',
            _shownMilestones.map((m) => m.toString()).toList(),
          );
        } catch (_) {}

        final formatter = NumberFormat.decimalPattern(
            AppL10n.isEnglish ? 'en_US' : 'id_ID');
        final milestoneFormatted = formatter.format(milestone);

        String title;
        String body;

        if (milestone == effectiveTarget) {
          title = trPair('Target Harian Tercapai!', 'Daily Goal Reached!');
          body = trPair(
            '$milestoneFormatted langkah hari ini tercapai. Tubuhmu berterima kasih!',
            '$milestoneFormatted steps reached today. Your body thanks you!',
          );
        } else if (milestone >= 15000) {
          title = trPair('Pencapaian Luar Biasa!', 'Outstanding Achievement!');
          body = trPair(
            '$milestoneFormatted langkah hari ini. Kebugaranmu sangat luar biasa!',
            '$milestoneFormatted steps today. Your fitness level is extraordinary!',
          );
        } else if (milestone == 5000) {
          title = trPair('Setengah Perjalanan!', 'Halfway There!');
          body = trPair(
            '$milestoneFormatted langkah tercapai hari ini. Tetap bergerak!',
            '$milestoneFormatted steps reached today. Keep moving!',
          );
        } else {
          title = trPair('Pencapaian Langkah!', 'Step Milestone!');
          body = trPair(
            '$milestoneFormatted langkah tercapai hari ini!',
            '$milestoneFormatted steps reached today!',
          );
        }

        try {
          await flutterLocalNotificationsPlugin.show(
            8000 + milestone,
            title,
            body,
            NotificationDetails(
              android: AndroidNotificationDetails(
                _milestoneChannelId,
                trPair('Pencapaian Target', 'Goal Achievements'),
                channelDescription: trPair(
                  'Notifikasi saat target langkah tercapai',
                  'Notification when your step goal is reached',
                ),
                importance: Importance.max,
                priority: Priority.high,
                playSound: true,
                enableVibration: true,
                channelShowBadge: true,
                icon: '@mipmap/ic_launcher',
                category: AndroidNotificationCategory.event,
              ),
            ),
          );
        } catch (e) {
          debugPrint('[NotificationService] Milestone show warning: $e');
        }

        break;
      }
    }
  }

  /// Membatalkan seluruh pengingat terjadwal (kecuali notifikasi langkah & tracking aktif)
  Future<void> cancelAllScheduledReminders() async {
    _lastScheduleSignature = null;
    _lastScheduleAt = null;
    try {
      await ensureInitialized();
      final pendingNotifs =
          await flutterLocalNotificationsPlugin.pendingNotificationRequests();
      for (final notif in pendingNotifs) {
        if (notif.id != stepNotificationId &&
            notif.id != trackingNotificationId) {
          await flutterLocalNotificationsPlugin.cancel(notif.id);
        }
      }
      const knownReminderIds = <int>[
        1003,
        1004,
        1005,
        2001,
        2002,
        3001,
        3002,
        3003,
        4001,
        4002,
        4003,
        4004,
        4005,
        5001,
        5002,
        5003,
        5010,
        5012,
        5013,
        6001,
        6002,
        7001,
      ];
      for (final id in knownReminderIds) {
        await flutterLocalNotificationsPlugin.cancel(id);
      }
    } catch (e) {
      debugPrint('[NotificationService] cancelAllScheduledReminders warning: $e');
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  // 4. JADWAL LENGKAP KESEHATAN (TIDUR, MAKAN, HIDRASI, LANGKAH, OLAHRAGA, STREAK)
  // ════════════════════════════════════════════════════════════════════════════

  Future<void> evaluateAndSchedule(
    int waterConsumed,
    int waterTarget,
    int caloriesBurned, {
    int caloriesConsumed = 0,
    int? steps,
    int? stepTarget,
    bool sleepLoggedToday = false,
    int streakDays = 0,
    bool forceReschedule = false,
    String fastingMode = 'none',
    bool? isFastingDayToday,
    int ramadanIftarMinute = 18 * 60,
    int ramadanSuhoorEndMinute = 4 * 60 + 30,
    int ifEatStartMinute = 12 * 60,
    int ifEatEndMinute = 20 * 60,
  }) async {
    await ensureInitialized();
    try {
      final prefs = await SharedPreferences.getInstance();
      final isEnabled = prefs.getBool('pref_daily_notif_enabled') ?? true;
      if (!isEnabled) {
        await cancelAllScheduledReminders();
        return;
      }
    } catch (_) {}

    final now = tz.TZDateTime.now(tz.local);
    final effStepTarget = (stepTarget != null && stepTarget > 0) ? stepTarget : 10000;
    final stepsBucket = steps == null
        ? 'na'
        : (steps == 0
            ? '0'
            : (steps < (effStepTarget * 0.6).round() ? 'low' : 'ok'));
    final fastingInfo = FastingModes.getInfo(fastingMode);
    final bool activeIslamicFastToday = fastingInfo.isIslamic &&
        (isFastingDayToday ??
            FastingModes.isScheduledFastingDate(fastingMode, now));
    final signature =
        '${now.year}-${now.month}-${now.day}|${AppL10n.isEnglish}|$waterConsumed/$waterTarget|burn=${caloriesBurned == 0}|in=${caloriesConsumed == 0}|st=$stepsBucket|sl=$sleepLoggedToday|stk=$streakDays|$fastingMode|$activeIslamicFastToday|$ramadanIftarMinute|$ramadanSuhoorEndMinute|$ifEatStartMinute|$ifEatEndMinute';
    if (!forceReschedule &&
        _lastScheduleSignature == signature &&
        _lastScheduleAt != null &&
        DateTime.now().difference(_lastScheduleAt!).inSeconds < 30) {
      return;
    }

    // Batalkan hanya pengingat berkala agar tidak dobel (JANGAN batalkan ID 100 dan 999)
    await cancelAllScheduledReminders();
    _lastScheduleSignature = signature;
    _lastScheduleAt = DateTime.now();

    tz.TZDateTime nextAtHourMinute(int hour, int minute) {
      var t = tz.TZDateTime(
          tz.local, now.year, now.month, now.day, hour, minute, 0);
      if (!t.isAfter(now)) {
        t = t.add(const Duration(days: 1));
      }
      return t;
    }

    tz.TZDateTime? todayIfRemainingAtHourMinute(int hour, int minute) {
      final t = tz.TZDateTime(
          tz.local, now.year, now.month, now.day, hour, minute, 0);
      return t.isAfter(now) ? t : null;
    }

    // ── A. PENGINGAT TIDUR & SIRKADIAN (Bedtime & Recovery) ───────────────────
    await _scheduleNotification(
      id: 3001,
      title: trPair(
        '🌙 Waktunya Istirahat & Relaksasi',
        '🌙 Time to Rest & Unwind',
      ),
      body: trPair(
        'Kurangi paparan layar gawai sekarang. Beri waktu tubuhmu melepaskan melatonin agar tidur nyenyak 7-8 jam.',
        'Reduce screen exposure now. Give your body time to release melatonin for 7-8 hours of deep sleep.',
      ),
      scheduledTime: nextAtHourMinute(21, 30),
      channelId: _sleepChannelId,
      channelName: trPair('Waktu Tidur & Istirahat', 'Sleep & Rest Schedule'),
      category: AndroidNotificationCategory.reminder,
      repeatDaily: true,
    );

    await _scheduleNotification(
      id: 3002,
      title: trPair(
        '☀️ Selamat Pagi! Bagaimana Tidurmu?',
        '☀️ Good Morning! How Did You Sleep?',
      ),
      body: trPair(
        'Yuk evaluasi durasi tidur semalam untuk memantau pemulihan energi dan kesiapan tubuh hari ini.',
        'Log last night\'s sleep duration to track your energy recovery and readiness for today.',
      ),
      scheduledTime: nextAtHourMinute(6, 30),
      channelId: _sleepChannelId,
      channelName: trPair('Waktu Tidur & Istirahat', 'Sleep & Rest Schedule'),
      category: AndroidNotificationCategory.reminder,
      repeatDaily: true,
    );

    // Pengingat khusus jika belum mencatat jam tidur hari ini (09:00 one-shot hari ini)
    if (!sleepLoggedToday) {
      final sleepCheckTime = todayIfRemainingAtHourMinute(9, 0);
      if (sleepCheckTime != null) {
        await _scheduleNotification(
          id: 3003,
          title: trPair(
            '😴 Belum Ada Catatan Tidur Hari Ini',
            '😴 Sleep Not Logged Yet Today',
          ),
          body: trPair(
            'Catat jam tidurmu semalam agar Skor Kesehatan & Streak harianmu langsung bertambah!',
            'Log last night\'s sleep so your Health Score & daily Streak update right away!',
          ),
          scheduledTime: sleepCheckTime,
          channelId: _sleepChannelId,
          channelName: trPair('Waktu Tidur & Istirahat', 'Sleep & Rest Schedule'),
          repeatDaily: false,
        );
      }
    }

    // ── B. PENGINGAT POLA MAKAN BERGIZI (Isi Piringku) ────────────────────────
    final mealChannelName = trPair('Jadwal Makan Bergizi', 'Healthy Meal Schedule');
    if (activeIslamicFastToday) {
      final suhoorMinute = (ramadanSuhoorEndMinute - 45 + 1440) % 1440;
      await _scheduleNotification(
        id: 5001,
        title: trPair(
          '🌙 Waktunya Sahur (${fastingInfo.nameId})',
          '🌙 Time for Suhoor (${fastingInfo.nameEn})',
        ),
        body: trPair(
          'Pilih karbohidrat kompleks, protein tinggi, dan perbanyak air putih untuk energi puasa yang tahan lama.',
          'Choose complex carbs, high protein, and plenty of water for lasting fasting energy.',
        ),
        scheduledTime: nextAtHourMinute(suhoorMinute ~/ 60, suhoorMinute % 60),
        channelId: _mealChannelId,
        channelName: mealChannelName,
        repeatDaily: false,
      );
      await _scheduleNotification(
        id: 5002,
        title: trPair(
          '🌴 Waktunya Berbuka (${fastingInfo.nameId})',
          '🌴 Time to Break Your Fast (${fastingInfo.nameEn})',
        ),
        body: trPair(
          'Awali dengan air putih dan buah manis alami (kurma). Hindari makan berlebih sekaligus.',
          'Start with plain water and natural sweet fruits like dates. Avoid overeating all at once.',
        ),
        scheduledTime: nextAtHourMinute(
            ramadanIftarMinute ~/ 60, ramadanIftarMinute % 60),
        channelId: _mealChannelId,
        channelName: mealChannelName,
        repeatDaily: false,
      );
    } else {
      await _scheduleNotification(
        id: 5001,
        title: trPair('🥗 Waktunya Sarapan Sehat', '🥗 Time for a Healthy Breakfast'),
        body: trPair(
          'Awali hari dengan kombinasi protein dan serat untuk energi stabil tanpa lonjakan gula darah.',
          'Start your day with protein and fiber for steady energy without blood sugar spikes.',
        ),
        scheduledTime: nextAtHourMinute(7, 15),
        channelId: _mealChannelId,
        channelName: mealChannelName,
        repeatDaily: true,
      );

      await _scheduleNotification(
        id: 5002,
        title: trPair('🍱 Waktunya Makan Siang Sehat', '🍱 Time for a Healthy Lunch'),
        body: trPair(
          'Terapkan konsep "Isi Piringku": 1/2 piring sayur & buah, 1/4 karbohidrat, 1/4 protein.',
          'Follow the balanced plate rule: 1/2 veggies & fruit, 1/4 carbs, 1/4 protein.',
        ),
        scheduledTime: nextAtHourMinute(12, 15),
        channelId: _mealChannelId,
        channelName: mealChannelName,
        repeatDaily: true,
      );

      await _scheduleNotification(
        id: 5003,
        title: trPair('🍲 Waktunya Makan Malam Ringan', '🍲 Time for a Light Dinner'),
        body: trPair(
          'Pilih porsi lebih ringan sebelum jam 20:00 agar pencernaan tenang menjelang waktu istirahat.',
          'Choose a lighter portion before 8:00 PM so digestion settles smoothly before bedtime.',
        ),
        scheduledTime: nextAtHourMinute(18, 30),
        channelId: _mealChannelId,
        channelName: mealChannelName,
        repeatDaily: true,
      );
    }

    // ── C. PENGINGAT PEREGANGAN & POSTUR (Anti-Sedentary) ─────────────────────
    final stretchChannelName = trPair('Peregangan & Postur', 'Stretching & Posture');
    await _scheduleNotification(
      id: 6001,
      title: trPair('🧘 Waktunya Berdiri & Peregangan!', '🧘 Time to Stand & Stretch!'),
      body: trPair(
        'Sudah lebih dari 1 jam kamu duduk. Berdirilah sejenak, putar bahu, dan jalan santai 2 menit.',
        'You have been sitting for over an hour. Stand up, roll your shoulders, and take a 2-minute walk.',
      ),
      scheduledTime: nextAtHourMinute(10, 30),
      channelId: _stretchChannelId,
      channelName: stretchChannelName,
      repeatDaily: true,
    );

    await _scheduleNotification(
      id: 6002,
      title: trPair('🚶 Segarkan Postur Tubuh', '🚶 Refresh Your Posture'),
      body: trPair(
        'Hindari lelah dan kaku leher. Tarik napas dalam, regangkan punggung, dan minum segelas air.',
        'Prevent fatigue and neck stiffness. Take a deep breath, stretch your back, and drink a glass of water.',
      ),
      scheduledTime: nextAtHourMinute(14, 30),
      channelId: _stretchChannelId,
      channelName: stretchChannelName,
      repeatDaily: true,
    );

    // ── D. PENGINGAT HIDRASI (ONE-SHOT KONDISIONAL HARI INI) ──────────────────
    final List<MapEntry<int, int>> waterSchedule = activeIslamicFastToday
        ? [
            MapEntry((ramadanIftarMinute + 15) % 1440, 2),
            MapEntry((ramadanIftarMinute + 120) % 1440, 4),
            const MapEntry(21 * 60, 6),
            MapEntry((ramadanSuhoorEndMinute + 1440 - 30) % 1440, 8),
          ]
        : const [
            MapEntry(8 * 60 + 30, 1),
            MapEntry(11 * 60 + 30, 3),
            MapEntry(14 * 60, 5),
            MapEntry(16 * 60 + 30, 7),
            MapEntry(19 * 60 + 30, 8),
          ];

    int waterIdx = 0;
    for (final entry in waterSchedule) {
      waterIdx++;
      final minuteOfDay = entry.key;
      final expectedGlasses = entry.value;

      final proportion = expectedGlasses / 8.0;
      final actualExpected = (waterTarget * proportion).ceil();

      if (waterConsumed < actualExpected) {
        final h = (minuteOfDay ~/ 60).clamp(0, 23);
        final m = (minuteOfDay % 60).clamp(0, 59);
        final t = todayIfRemainingAtHourMinute(h, m);
        if (t != null) {
          await _scheduleNotification(
            id: 4000 + waterIdx,
            title: trPair('💧 Waktunya Minum Air Mineral', '💧 Time to Drink Water'),
            body: trPair(
              'Jaga hidrasi optimal! Pastikan kamu sudah meminum minimal $actualExpected gelas hari ini ($waterConsumed/$waterTarget tercatat).',
              'Stay optimally hydrated! Aim for at least $actualExpected glasses today ($waterConsumed/$waterTarget logged).',
            ),
            scheduledTime: t,
            channelId: _waterChannelId,
            channelName: trPair('Pengingat Hidrasi', 'Hydration Reminders'),
            repeatDaily: false,
          );
        }
      }
    }

    // ── E. PENGINGAT OLAHRAGA / GERAK HARIAN ──────────────────────────────────
    if (caloriesBurned < 50) {
      final exerciseChannelName = trPair('Pengingat Olahraga', 'Workout Reminders');
      if (activeIslamicFastToday) {
        final iftarPlusHour = (ramadanIftarMinute + 90) % 1440;
        await _scheduleNotification(
          id: 1004,
          title: trPair('🏃 Aktivitas Ringan Malam', '🏃 Light Evening Activity'),
          body: trPair(
            'Setelah berbuka, luangkan 15-20 menit untuk jalan santai atau peregangan agar riwayat olahraga tercatat.',
            'After breaking your fast, spend 15-20 minutes walking or stretching to record your daily exercise.',
          ),
          scheduledTime: nextAtHourMinute(
              iftarPlusHour ~/ 60, iftarPlusHour % 60),
          channelId: _exerciseChannelId,
          channelName: exerciseChannelName,
          repeatDaily: false,
        );
      } else {
        await _scheduleNotification(
          id: 1003,
          title: trPair('🏃 Belum Ada Olahraga Hari Ini', '🏃 No Workout Logged Today'),
          body: trPair(
            'Luangkan 15–30 menit untuk jalan cepat, lari ringan, atau workout gym agar target bakar kalori & streak aman!',
            'Take 15–30 minutes for a brisk walk, light run, or gym workout to boost your calorie burn & streak!',
          ),
          scheduledTime: nextAtHourMinute(16, 45),
          channelId: _exerciseChannelId,
          channelName: exerciseChannelName,
          repeatDaily: false,
        );
        final eveningWorkoutTime = todayIfRemainingAtHourMinute(19, 15);
        if (eveningWorkoutTime != null) {
          await _scheduleNotification(
            id: 1005,
            title: trPair('💪 Gerak Ringan Malam Hari', '💪 Quick Evening Workout'),
            body: trPair(
              'Belum sempat olahraga hari ini? Stretching atau jalan santai 15 menit sudah cukup masuk catatan harian!',
              'No workout today yet? 15 minutes of stretching or walking counts toward today\'s log & streak!',
            ),
            scheduledTime: eveningWorkoutTime,
            channelId: _exerciseChannelId,
            channelName: exerciseChannelName,
            repeatDaily: false,
          );
        }
      }
    }

    // ── F. PENGINGAT LANGKAH HARIAN (SAAT LANGKAH 0 / KURANG DARI TARGET) ─────
    if (steps != null && steps < effStepTarget) {
      final stepChanName = trPair('Pengingat Target Langkah', 'Daily Step Target Reminders');
      final noonStepTime = todayIfRemainingAtHourMinute(11, 45);
      if (noonStepTime != null && steps < (effStepTarget * 0.4).round()) {
        await _scheduleNotification(
          id: 2001,
          title: trPair(
            '👣 Langkah Hari Ini Masih $steps/$effStepTarget',
            '👣 Steps Today Still $steps/$effStepTarget',
          ),
          body: trPair(
            'Yuk jalan santai beberapa menit! Data langkahmu masuk otomatis ke riwayat & menaikkan Skor Kesehatan.',
            'Take a short walk! Your step count automatically feeds your daily history & Health Score.',
          ),
          scheduledTime: noonStepTime,
          channelId: _stepReminderChannelId,
          channelName: stepChanName,
          repeatDaily: false,
        );
      }
      final afternoonStepTime = todayIfRemainingAtHourMinute(17, 30);
      if (afternoonStepTime != null && steps < (effStepTarget * 0.7).round()) {
        await _scheduleNotification(
          id: 2002,
          title: trPair(
            '🚶 Kejar Target Langkah Sorem Ini!',
            '🚶 Catch Up on Your Afternoon Steps!',
          ),
          body: trPair(
            'Tercatat $steps dari $effStepTarget langkah. Tambah gerak sebentar agar target harian tercapai!',
            'Currently at $steps of $effStepTarget steps. Add a short walk to hit today\'s step goal!',
          ),
          scheduledTime: afternoonStepTime,
          channelId: _stepReminderChannelId,
          channelName: stepChanName,
          repeatDaily: false,
        );
      }
    }

    // ── G. PENGINGAT JIKA BELUM ADA KALORI HARIAN MASUK ─────────────────────────
    if (caloriesConsumed == 0) {
      tz.TZDateTime nextCalorieReminderTime() {
        if (activeIslamicFastToday) {
          final m = (ramadanIftarMinute + 45) % 1440;
          return nextAtHourMinute(m ~/ 60, m % 60);
        }
        if (fastingMode == 'if') {
          final m = (ifEatStartMinute + 60) % 1440;
          return nextAtHourMinute(m ~/ 60, m % 60);
        }
        const checkpoints = [
          [10, 0],
          [13, 0],
          [19, 0],
        ];
        for (final cp in checkpoints) {
          final candidate = tz.TZDateTime(
              tz.local, now.year, now.month, now.day, cp[0], cp[1], 0);
          if (candidate.isAfter(now)) return candidate;
        }
        return nextAtHourMinute(10, 0);
      }

      final calTitle = trPair(
        '🍽️ Belum Ada Kalori Masuk Hari Ini',
        '🍽️ No Daily Calories Logged Today',
      );
      final calBody = trPair(
        'Hari ini kamu belum mencatat makanan atau minuman (0 kkal). Isi Piring/Gelas Manual atau Scan agar data history & streak lengkap!',
        'You haven\'t logged any food or drinks today (0 kcal). Use Visual Input or Food Scan to record today\'s nutrition!',
      );
      final calChanName = trPair('Pengingat Kalori Harian', 'Daily Calorie Reminders');

      await _scheduleNotification(
        id: 5010,
        title: calTitle,
        body: calBody,
        scheduledTime: nextCalorieReminderTime(),
        channelId: _calorieChannelId,
        channelName: calChanName,
        repeatDaily: false,
      );

      // Tambahan checkpoint siang & malam agar tidak terlewat bila checkpoint pagi sudah di-dismiss
      if (!activeIslamicFastToday && fastingMode != 'if') {
        final lunchCal = todayIfRemainingAtHourMinute(13, 0);
        if (lunchCal != null && lunchCal != nextCalorieReminderTime()) {
          await _scheduleNotification(
            id: 5012,
            title: calTitle,
            body: calBody,
            scheduledTime: lunchCal,
            channelId: _calorieChannelId,
            channelName: calChanName,
            repeatDaily: false,
          );
        }
        final dinnerCal = todayIfRemainingAtHourMinute(19, 0);
        if (dinnerCal != null && dinnerCal != nextCalorieReminderTime()) {
          await _scheduleNotification(
            id: 5013,
            title: calTitle,
            body: calBody,
            scheduledTime: dinnerCal,
            channelId: _calorieChannelId,
            channelName: calChanName,
            repeatDaily: false,
          );
        }
      }
    }

    // ── H. PENGINGAT PENYELAMAT STREAK MALAM HARI (20:30) ───────────────────────
    final missingList = <String>[];
    var filledCount = 0;
    if (caloriesConsumed > 0) {
      filledCount++;
    } else {
      missingList.add(trPair('kalori makanan', 'meals'));
    }
    if ((steps ?? 0) > 0) {
      filledCount++;
    } else {
      missingList.add(trPair('langkah', 'steps'));
    }
    if (waterConsumed > 0) {
      filledCount++;
    } else {
      missingList.add(trPair('air minum', 'water'));
    }
    if (caloriesBurned > 0) {
      filledCount++;
    } else {
      missingList.add(trPair('olahraga', 'workout'));
    }
    if (sleepLoggedToday) {
      filledCount++;
    } else {
      missingList.add(trPair('tidur', 'sleep'));
    }
    if (filledCount < 3 && missingList.isNotEmpty) {
      final streakKeeperTime = todayIfRemainingAtHourMinute(20, 30);
      if (streakKeeperTime != null) {
        await _scheduleNotification(
          id: 7001,
          title: streakDays > 0
              ? trPair(
                  '🔥 Jaga Streak $streakDays Harimu Malam Ini!',
                  '🔥 Keep Your $streakDays-Day Streak Alive Tonight!',
                )
              : trPair(
                  '🔥 Lengkapi Data Harian untuk Streak!',
                  '🔥 Fill Today\'s Logs to Start a Streak!',
                ),
          body: trPair(
            'Data belum lengkap: ${missingList.join(', ')}. Isi minimal 3 bagian sebelum pergantian hari agar streak menyala!',
            'Still missing today: ${missingList.join(', ')}. Fill at least 3 sections before midnight to keep your streak lit!',
          ),
          scheduledTime: streakKeeperTime,
          channelId: _streakChannelId,
          channelName: trPair('Pelindung Streak Kesehatan', 'Health Streak Saver'),
          repeatDaily: false,
        );
      }
    }
  }

  /// Evaluasi tepat waktu dari background WorkManager (membaca prefs & sensor native)
  Future<void> checkAndFireBackgroundNudgesFromPrefs() async {
    try {
      await ensureInitialized();
      final prefs = await SharedPreferences.getInstance();
      try {
        await prefs.reload();
      } catch (_) {}

      final isEnabled = prefs.getBool('pref_daily_notif_enabled') ?? true;
      if (!isEnabled) return;

      AppL10n.setLanguageCode(
        prefs.getString('app_language') ??
            ((prefs.getBool('bg_is_english') ?? false) ? 'en' : 'id'),
      );

      final now = DateTime.now();
      final todayStr = DateFormat('yyyy-MM-dd').format(now);
      final dataDate = prefs.getString('bg_data_date') ?? '';
      final isTodayData = dataDate == todayStr;

      int steps = prefs.getInt('bg_pedo_passive') ?? 0;
      if ((prefs.getString('bg_pedo_date') ?? '') != todayStr) {
        steps = 0;
      }
      try {
        final nativeSnap = await SehatiStepNotif.getSnapshot();
        if (nativeSnap != null &&
            nativeSnap.date == todayStr &&
            nativeSnap.steps > steps) {
          steps = nativeSnap.steps;
        }
      } catch (_) {}

      final stepTarget = prefs.getInt('bg_step_target') ??
          prefs.getInt('global_step_target') ??
          10000;
      final caloriesConsumed =
          isTodayData ? (prefs.getInt('bg_calorie_consumed') ?? 0) : 0;
      final caloriesBurned =
          isTodayData ? (prefs.getInt('bg_calories_burned') ?? 0) : 0;
      final waterGlasses =
          isTodayData ? (prefs.getInt('bg_water_glasses') ?? 0) : 0;
      final waterTarget = prefs.getInt('bg_water_target') ?? 8;
      final sleepLoggedToday =
          isTodayData ? (prefs.getBool('bg_sleep_logged_today') ?? false) : false;
      final streakDays = prefs.getInt('bg_streak_days') ?? 0;
      final fastingMode = prefs.getString('bg_fasting_mode') ?? 'none';
      final isFastingDayToday = isTodayData
          ? prefs.getBool('bg_fasting_is_day_today')
          : null;

      await checkAndFireMissingDataNudges(
        caloriesConsumed: caloriesConsumed,
        steps: steps,
        stepTarget: stepTarget,
        caloriesBurned: caloriesBurned,
        waterGlasses: waterGlasses,
        waterTarget: waterTarget,
        sleepLoggedToday: sleepLoggedToday,
        streakDays: streakDays,
        fastingMode: fastingMode,
        isFastingDayToday: isFastingDayToday,
        nowOverride: now,
      );
    } catch (e) {
      debugPrint('[NotificationService] checkAndFireBackgroundNudgesFromPrefs warning: $e');
    }
  }

  /// Evaluasi langsung kondisi data user hari ini; kirim notifikasi tanpa delay saat memasuki jam pengingat
  /// namun tetap terdeduplikasi rapi per hari & per jendela waktu agar tidak spam.
  Future<void> checkAndFireMissingDataNudges({
    required int caloriesConsumed,
    required int steps,
    required int stepTarget,
    required int caloriesBurned,
    required int waterGlasses,
    required int waterTarget,
    required bool sleepLoggedToday,
    int streakDays = 0,
    String fastingMode = 'none',
    bool? isFastingDayToday,
    DateTime? nowOverride,
  }) async {
    try {
      await ensureInitialized();
      final prefs = await SharedPreferences.getInstance();
      final isEnabled = prefs.getBool('pref_daily_notif_enabled') ?? true;
      if (!isEnabled) return;

      final now = nowOverride ?? DateTime.now();
      final todayStr = DateFormat('yyyy-MM-dd').format(now);
      final hour = now.hour;
      final effStepTarget = stepTarget > 0 ? stepTarget : 10000;
      final effWaterTarget = waterTarget > 0 ? waterTarget : 8;
      final bool isStrictFastingDay =
          FastingModes.getInfo(fastingMode).isIslamic &&
              (isFastingDayToday ??
                  FastingModes.isScheduledFastingDate(fastingMode, now));

      Future<void> fireOncePerKey({
        required String dedupKey,
        required int id,
        required String title,
        required String body,
        required String channelId,
        required String channelName,
      }) async {
        final prefKey = 'nudge_${dedupKey}_$todayStr';
        if (prefs.getBool(prefKey) == true) return;
        await prefs.setBool(prefKey, true);
        await flutterLocalNotificationsPlugin.show(
          id,
          title,
          body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              channelId,
              channelName,
              channelDescription: trPair(
                'Pengingat data kesehatan harian yang belum terisi',
                'Reminders for missing daily health logs',
              ),
              importance: Importance.max,
              priority: Priority.max,
              playSound: true,
              enableVibration: true,
              channelShowBadge: true,
              icon: '@mipmap/ic_launcher',
              category: AndroidNotificationCategory.reminder,
            ),
          ),
        );
      }

      // 1. Belum ada kalori makanan hari ini (cek pagi >=10, siang >=13, malam >=19)
      if (caloriesConsumed == 0 && (!isStrictFastingDay || hour >= 18)) {
        String? slotKey;
        int slotId = 5011;
        if (hour >= 19) {
          slotKey = 'zero_cal_evening';
          slotId = 5015;
        } else if (hour >= 13) {
          slotKey = 'zero_cal_afternoon';
          slotId = 5014;
        } else if (hour >= 10) {
          slotKey = 'zero_cal_morning';
          slotId = 5011;
        }
        if (slotKey != null) {
          if (slotKey == 'zero_cal_morning') {
            if (prefs.getString('zero_cal_nudge_date') != todayStr) {
              await prefs.setString('zero_cal_nudge_date', todayStr);
              await fireOncePerKey(
                dedupKey: slotKey,
                id: slotId,
                title: trPair(
                  '🍽️ Belum Ada Kalori Masuk Hari Ini',
                  '🍽️ No Daily Calories Logged Today',
                ),
                body: trPair(
                  'Catatan makanan masih 0 kkal. Yuk rakit Piring/Gelas Manual atau Scan makananmu agar riwayat & streak tercatat!',
                  'Your food log is still 0 kcal. Use Visual Plate/Drink Log or Food Scan to record today\'s meal!',
                ),
                channelId: _calorieChannelId,
                channelName: trPair(
                    'Pengingat Kalori Harian', 'Daily Calorie Reminders'),
              );
            }
          } else {
            await fireOncePerKey(
              dedupKey: slotKey,
              id: slotId,
              title: trPair(
                '🍽️ Jangan Lupa Catat Asupan Hari Ini',
                '🍽️ Remember to Log Today\'s Meals',
              ),
              body: trPair(
                'Asupan kalori hari ini masih 0 kkal. Segera catat makanan atau minumanmu!',
                'Today\'s calories are still 0 kcal. Log your meals or drinks now!',
              ),
              channelId: _calorieChannelId,
              channelName:
                  trPair('Pengingat Kalori Harian', 'Daily Calorie Reminders'),
            );
          }
        }
      }

      // 2. Langkah masih 0 / jauh di bawah target (>= 11:30 & >= 17:30)
      if (hour >= 17 && steps < (effStepTarget * 0.65).round()) {
        await fireOncePerKey(
          dedupKey: 'steps_evening',
          id: 2012,
          title: trPair(
            '👣 Langkah Baru $steps/$effStepTarget',
            '👣 Steps Still $steps/$effStepTarget',
          ),
          body: trPair(
            'Masih ada waktu sebelum malam! Tambah jalan kaki agar target langkahmu tercapai.',
            'Still time left today! Add a walk to hit your daily step target.',
          ),
          channelId: _stepReminderChannelId,
          channelName:
              trPair('Pengingat Target Langkah', 'Daily Step Target Reminders'),
        );
      } else if (hour >= 11 && steps < (effStepTarget * 0.25).round()) {
        await fireOncePerKey(
          dedupKey: 'steps_noon',
          id: 2011,
          title: trPair(
            steps == 0
                ? '👣 Belum Ada Langkah Tercatat Hari Ini'
                : '👣 Langkah Masih Rendah ($steps/$effStepTarget)',
            steps == 0
                ? '👣 No Steps Recorded Today Yet'
                : '👣 Steps Still Low ($steps/$effStepTarget)',
          ),
          body: trPair(
            'Ayo bergerak sejenak! Langkah kakimu otomatis direkam untuk history kesehatan dan streak harian.',
            'Let\'s move a bit! Your steps are tracked automatically for health history & your daily streak.',
          ),
          channelId: _stepReminderChannelId,
          channelName:
              trPair('Pengingat Target Langkah', 'Daily Step Target Reminders'),
        );
      }

      // 3. Belum ada olahraga / aktivitas pembakaran (>= 16:45)
      if (hour >= 16 && caloriesBurned < 50 && (!isStrictFastingDay || hour >= 19)) {
        await fireOncePerKey(
          dedupKey: 'workout_missing',
          id: 1013,
          title: trPair(
            '🏋️ Belum Ada Olahraga / Bakar Kalori Hari Ini',
            '🏋️ No Workout Logged Today',
          ),
          body: trPair(
            'Luangkan 15 menit jalan cepat atau latihan OpenGym agar target kebugaran & streak hari ini terpenuhi.',
            'Spare 15 minutes for a brisk walk or workout session to lock in today\'s fitness target!',
          ),
          channelId: _exerciseChannelId,
          channelName: trPair('Pengingat Olahraga', 'Workout Reminders'),
        );
      }

      // 4. Belum catat tidur (>= 09:00)
      if (hour >= 9 && !sleepLoggedToday) {
        await fireOncePerKey(
          dedupKey: 'sleep_missing',
          id: 3013,
          title: trPair(
            '😴 Jangan Lupa Catat Jam Tidur',
            '😴 Remember to Log Your Sleep',
          ),
          body: trPair(
            'Catatan tidur semalam masih kosong. Catat sekarang untuk mendapatkan hingga +20 poin Skor Kesehatan!',
            'Last night\'s sleep log is empty. Log it now to earn up to +20 Health Score points!',
          ),
          channelId: _sleepChannelId,
          channelName:
              trPair('Waktu Tidur & Istirahat', 'Sleep & Rest Schedule'),
        );
      }

      // 5. Kekurangan hidrasi siang-sore (>= 14:00)
      if (hour >= 14 &&
          !isStrictFastingDay &&
          waterGlasses < (effWaterTarget * 0.5).round()) {
        await fireOncePerKey(
          dedupKey: 'water_afternoon',
          id: 4011,
          title: trPair(
            '💧 Minum Air Baru $waterGlasses/$effWaterTarget Gelas',
            '💧 Only $waterGlasses/$effWaterTarget Glasses of Water Today',
          ),
          body: trPair(
            'Yuk minum segelas air mineral sekarang untuk menjaga fokus dan hidrasi tubuh.',
            'Drink a glass of water now to stay focused and hydrated.',
          ),
          channelId: _waterChannelId,
          channelName: trPair('Pengingat Hidrasi', 'Hydration Reminders'),
        );
      }

      // 6. Penyelamat Streak Malam (>= 20:00)
      if (hour >= 20) {
        final missing = <String>[];
        if (caloriesConsumed == 0) missing.add(trPair('kalori', 'meals'));
        if (steps < (effStepTarget * 0.6).round()) {
          missing.add(trPair('langkah', 'steps'));
        }
        if (caloriesBurned < 80) missing.add(trPair('olahraga', 'workout'));
        if (missing.isNotEmpty) {
          await fireOncePerKey(
            dedupKey: 'streak_saver',
            id: 7011,
            title: streakDays > 0
                ? trPair(
                    '🔥 Jaga Streak $streakDays Harimu Sebelum Tengah Malam!',
                    '🔥 Save Your $streakDays-Day Streak Before Midnight!',
                  )
                : trPair(
                    '🔥 Lengkapi Data Harian Hari Ini',
                    '🔥 Complete Today\'s Health Logs',
                  ),
            body: trPair(
              'Masih kurang: ${missing.join(', ')}. Lengkapi sekarang supaya masuk riwayat & streak.',
              'Still needed: ${missing.join(', ')}. Complete now so it saves to history & streak.',
            ),
            channelId: _streakChannelId,
            channelName: trPair(
                'Pelindung Streak Kesehatan', 'Health Streak Saver'),
          );
        }
      }
    } catch (e) {
      debugPrint('[NotificationService] checkAndFireMissingDataNudges warning: $e');
    }
  }

  /// Kirim pengingat langsung sekali per hari bila sudah lewat jam 10:00 dan kalori masuk masih 0
  Future<void> checkZeroCalorieNudge(int caloriesConsumed) async {
    if (caloriesConsumed > 0) return;
    final now = DateTime.now();
    if (now.hour < 10) return;
    try {
      await ensureInitialized();
      final prefs = await SharedPreferences.getInstance();
      final isEnabled = prefs.getBool('pref_daily_notif_enabled') ?? true;
      if (!isEnabled) return;
      final todayStr = DateFormat('yyyy-MM-dd').format(now);
      if (prefs.getString('zero_cal_nudge_date') == todayStr) return;
      await prefs.setString('zero_cal_nudge_date', todayStr);

      await flutterLocalNotificationsPlugin.show(
        5011,
        trPair(
          '🍽️ Belum Ada Kalori Masuk Hari Ini',
          '🍽️ No Daily Calories Logged Today',
        ),
        trPair(
          'Catatan makanan hari ini masih 0 kkal. Jangan lupa catat sarapan, makan siang, atau camilanmu!',
          'Today\'s food log is still 0 kcal. Don\'t forget to log your meals or snacks!',
        ),
        NotificationDetails(
          android: AndroidNotificationDetails(
            _calorieChannelId,
            trPair('Pengingat Kalori Harian', 'Daily Calorie Reminders'),
            channelDescription: trPair(
              'Mengingatkan jika belum ada catatan makanan dan kalori harian yang masuk',
              'Reminds you when no daily food or calories have been logged yet',
            ),
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            channelShowBadge: true,
            icon: '@mipmap/ic_launcher',
            category: AndroidNotificationCategory.reminder,
          ),
        ),
      );
    } catch (e) {
      debugPrint('[NotificationService] checkZeroCalorieNudge warning: $e');
    }
  }

  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledTime,
    required String channelId,
    required String channelName,
    AndroidNotificationCategory? category,
    bool repeatDaily = true,
  }) async {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: trPair(
          'Jadwal pengingat kesehatan berkala SEHATI-AI',
          'Periodic SEHATI-AI health reminder schedule',
        ),
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        channelShowBadge: true,
        icon: '@mipmap/ic_launcher',
        category: category ?? AndroidNotificationCategory.reminder,
      ),
    );

    final modes = <AndroidScheduleMode>[
      AndroidScheduleMode.exactAllowWhileIdle,
      AndroidScheduleMode.alarmClock,
      AndroidScheduleMode.inexactAllowWhileIdle,
    ];

    for (final mode in modes) {
      try {
        await flutterLocalNotificationsPlugin.zonedSchedule(
          id,
          title,
          body,
          scheduledTime,
          details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents:
              repeatDaily ? DateTimeComponents.time : null,
        );
        return;
      } catch (e) {
        debugPrint(
            '[NotificationService] Mode ${mode.name} gagal untuk notif $id: $e');
      }
    }
  }

  /// Tampilkan notifikasi instan biasa (pop-up) dengan nada dering dan getaran
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    await ensureInitialized();
    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      _mainChannelId,
      trPair(
        'SEHATI-AI Notifikasi & Peringatan',
        'SEHATI-AI Notifications & Alerts',
      ),
      channelDescription: trPair(
        'Saluran notifikasi utama aplikasi SEHATI-AI',
        'Main notification channel for SEHATI-AI',
      ),
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      channelShowBadge: true,
      icon: '@mipmap/ic_launcher',
      category: AndroidNotificationCategory.reminder,
    );
    final NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);
    try {
      await flutterLocalNotificationsPlugin.show(
        id,
        title,
        body,
        platformChannelSpecifics,
      );
    } catch (e) {
      debugPrint('[NotificationService] showNotification warning: $e');
    }
  }

  /// Menguji suara dan getaran notifikasi secara langsung
  Future<void> showTestNotification() async {
    await showNotification(
      id: 7777,
      title: trPair(
        '🔔 Uji Suara & Getaran SEHATI-AI',
        '🔔 SEHATI-AI Sound & Vibration Test',
      ),
      body: trPair(
        'Jika terdengar nada dering dan terasa getaran, sistem notifikasi Anda berfungsi sempurna!',
        'If you hear the ringtone and feel the vibration, your notification system is working properly!',
      ),
    );
  }
}
