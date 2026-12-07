// ==========================================
// BAGIAN: LAYANAN (SERVICES)
// Layanan Latar Belakang Terpadu (Background Service & Pedometer)
// - Menghitung langkah 24/7 di latar belakang
// - Menampilkan notifikasi persisten status bar (ID 100) dengan progress bar
// - Mencegah notifikasi terhapus / dismiss oleh sistem atau user
// - Update langkah otomatis di latar belakang tanpa harus buka aplikasi
// - Tracking GPS & durasi olahraga saat sesi aktif
// ==========================================

import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:sehati_step_notif/sehati_step_notif.dart';
import 'layanan_notifikasi.dart';
import '../l10n/app_l10n.dart';

/// Konfigurasi dan kontrol Flutter Background Service untuk:
/// - Penghitung langkah persisten 24/7 di status bar
/// - GPS tracking tetap berjalan saat app ditutup saat sesi olahraga
/// - Notifikasi tunggal terpadu yang anti-terhapus dan update real-time
class BackgroundServiceConfig {
  static const String channelId = 'sehati_step_persistent';
  static const int stepNotifId = NotificationService.stepNotificationId; // 100

  /// Inisialisasi konfigurasi background service
  static Future<void> initialize() async {
    final service = FlutterBackgroundService();

    // Hapus notifikasi ID 888 lama jika masih menggantung di sistem
    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();
    try {
      await flutterLocalNotificationsPlugin.cancel(888);
      await flutterLocalNotificationsPlugin.cancel(9999);
    } catch (_) {}

    // Buat channel notifikasi langkah persisten
    final AndroidNotificationChannel channel = AndroidNotificationChannel(
      channelId,
      trPair('Penghitung Langkah Aktif', 'Active Step Counter'),
      description: trPair(
        'Memantau jumlah langkah dan kalori hari ini secara real-time',
        'Monitors daily steps and calories in real time',
      ),
      importance: Importance.low,
      playSound: false,
      enableVibration: false,
      showBadge: false,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        autoStartOnBoot: true,
        isForegroundMode: true,
        notificationChannelId: channelId,
        initialNotificationTitle: trPair(
          'Layanan Langkah Aktif',
          'Step Service Active',
        ),
        initialNotificationContent: trPair(
          'Memantau jumlah langkah dan kalori hari ini...',
          'Monitoring today\'s steps and calories...',
        ),
        foregroundServiceNotificationId: stepNotifId,
        foregroundServiceTypes: [
          AndroidForegroundType.health,
          AndroidForegroundType.location,
        ],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  }

  /// Mulai background tracking langkah secara terus-menerus
  static Future<void> startContinuousPedometerTracking({
    required String userPrefix,
    int? stepTarget,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('bg_user_prefix', userPrefix);
    if (stepTarget != null && stepTarget > 0) {
      await prefs.setInt('bg_step_target', stepTarget);
      await prefs.setInt('global_step_target', stepTarget);
      await prefs.setInt('${userPrefix}stepTarget', stepTarget);
    }
    await prefs.setBool('bg_pedo_auto_start', true);
    await prefs.setBool('bg_pedo_enabled', true);

    try {
      final activityGranted = await Permission.activityRecognition.isGranted;
      if (activityGranted) {
        // Mulai layanan sensor langkah native bertipe 'health' (real-time tanpa perlu izin lokasi)
        await SehatiStepNotif.startStepService();
        await SehatiStepNotif.flushSensor();
      }

      // Pada Android 14+, BackgroundService mendeklarasikan foregroundServiceType="location|health"
      // sehingga membutuhkan izin aktivitas dan lokasi sebelum startService() dipanggil.
      final locationGranted = await Permission.location.isGranted ||
          await Permission.locationWhenInUse.isGranted;
      if (!activityGranted || !locationGranted) {
        debugPrint(
            '[BackgroundService] Menunggu izin aktivitas ($activityGranted) & lokasi ($locationGranted) sebelum memulai FlutterBackgroundService (layanan langkah native tetap aktif=$activityGranted)');
        return;
      }

      final service = FlutterBackgroundService();
      final isRunning = await service.isRunning();
      if (!isRunning) {
        await service.startService();
      }
      service.invoke('updatePrefix', {'prefix': userPrefix});
      if (stepTarget != null && stepTarget > 0) {
        service.invoke('updateTarget', {'target': stepTarget});
      }
      service.invoke(
          'startPedometer', {'prefix': userPrefix, 'target': stepTarget});
      debugPrint(
          '[BackgroundService] Continuous pedometer tracking active for $userPrefix with target $stepTarget');
    } catch (e) {
      debugPrint('[BackgroundService] Gagal memulai pedometer service: $e');
    }
  }

  /// Stop background service sepenuhnya
  static Future<void> stopContinuousPedometerTracking() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('bg_pedo_auto_start', false);
    await prefs.setBool('bg_pedo_enabled', false);
    await SehatiStepNotif.stopStepService();

    try {
      final service = FlutterBackgroundService();
      service.invoke('stopService');
    } catch (e) {
      debugPrint('[BackgroundService] stopService warning: $e');
    }
  }

  /// Mulai sesi workout (Lari/Jalan)
  static Future<void> startService({
    required String activityType,
  }) async {
    try {
      final service = FlutterBackgroundService();
      final isRunning = await service.isRunning();
      if (!isRunning) {
        final locationGranted = await Permission.location.isGranted ||
            await Permission.locationWhenInUse.isGranted;
        final activityGranted = await Permission.activityRecognition.isGranted;
        if (!locationGranted || !activityGranted) {
          debugPrint(
              '[BackgroundService] Skip startService tanpa izin lengkap');
          return;
        }
        await service.startService();
      }
      service.invoke('startTracking', {
        'type': activityType,
      });
    } catch (e) {
      debugPrint('[BackgroundService] startService warning: $e');
    }
  }

  /// Pause sesi workout
  static Future<void> pauseService() async {
    FlutterBackgroundService().invoke('pauseTracking');
  }

  /// Resume sesi workout
  static Future<void> resumeService() async {
    FlutterBackgroundService().invoke('resumeTracking');
  }

  /// Stop sesi workout (JANGAN matikan layanan pedometer latar)
  static Future<void> stopTracking() async {
    FlutterBackgroundService().invoke('stopTracking');
  }

  /// Alias stopService agar backward compatible
  static Future<void> stopService() async {
    await stopTracking();
  }

  /// Cek apakah service sedang berjalan
  static Future<bool> isRunning() async {
    return await FlutterBackgroundService().isRunning();
  }

  static bool get isAvailable => true;
}

/// Entry point background service (Android & iOS foreground)
@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();

  if (service is AndroidServiceInstance) {
    service.setAsForegroundService();
  }

  final notifService = NotificationService();
  await notifService.init();

  // Hapus notifikasi ID 888 jika ada yang tersisa
  try {
    await notifService.flutterLocalNotificationsPlugin.cancel(888);
  } catch (_) {}

  final prefs = await SharedPreferences.getInstance();
  try {
    await prefs.reload();
  } catch (_) {}
  AppL10n.setLanguageCode(prefs.getString('app_language') ?? 'id');

  String userPrefix = prefs.getString('bg_user_prefix') ?? 'guest_';
  int cachedStepTarget = prefs.getInt('bg_step_target') ??
      prefs.getInt('global_step_target') ??
      prefs.getInt('${userPrefix}stepTarget') ??
      10000;

  // Helper untuk refresh notifikasi langkah harian (ID 100)
  Future<void> refreshStepNotification() async {
    try {
      await prefs.reload();
    } catch (_) {}
    AppL10n.setLanguageCode(prefs.getString('app_language') ?? 'id');
    final currentPrefix = prefs.getString('bg_user_prefix') ?? userPrefix;
    final steps = prefs.getInt('${currentPrefix}passiveSteps') ??
        prefs.getInt('bg_pedo_passive') ??
        0;
    final target = prefs.getInt('bg_step_target') ??
        prefs.getInt('global_step_target') ??
        prefs.getInt('${currentPrefix}stepTarget') ??
        cachedStepTarget;
    cachedStepTarget = target > 0 ? target : 10000;
    final rDist = prefs.getDouble('${currentPrefix}runningDistance') ?? 0.0;
    final wDist = prefs.getDouble('${currentPrefix}walkingDistance') ?? 0.0;
    final totalSteps = steps + ((rDist + wDist) * 1400).round();
    final calories = ((rDist * 60) + (wDist * 45) + (steps * 0.04)).round();
    final distKm = rDist + wDist + (steps * 0.0007);

    await notifService.updateDailyStepNotification(
      steps: totalSteps,
      targetSteps: cachedStepTarget,
      calories: calories,
      distanceKm: distKm,
    );
  }

  // Tampilkan notifikasi langkah awal seketika
  await refreshStepNotification();

  // ── Listener Pedometer Hardware Sensor ──────────────────────────────────
  StreamSubscription<StepCount>? stepSub;
  final savedLastTotal = prefs.getInt('bg_pedo_last_total') ?? -1;
  int lastSensorSteps = savedLastTotal >= 0
      ? savedLastTotal
      : (prefs.getInt('${userPrefix}lastKnownTotalSteps') ?? -1);

  void startPedometer() {
    stepSub?.cancel();
    try {
      stepSub = Pedometer.stepCountStream.listen(
        (StepCount event) async {
          try {
        await prefs.reload();
        final now = DateTime.now();
        final currentToday = DateFormat('yyyy-MM-dd').format(now);
        final currentPrefix = prefs.getString('bg_user_prefix') ?? userPrefix;
        final lastSavedDate = prefs.getString('bg_pedo_date') ?? '';
        final currentPassive = prefs.getInt('${currentPrefix}passiveSteps') ?? 0;

        // 1. Cek pergantian hari (Midnight rollover)
        if (lastSavedDate.isNotEmpty && lastSavedDate != currentToday) {
          _archiveYesterdaySummary(
              prefs, currentPrefix, lastSavedDate, currentPassive);

          await prefs.setString('bg_pedo_date', currentToday);
          await prefs.setInt('bg_pedo_passive', 0);
          await prefs.setInt('${currentPrefix}passiveSteps', 0);
          await prefs.setInt('bg_pedo_last_total', event.steps);
          await prefs.setInt('${currentPrefix}lastKnownTotalSteps', event.steps);
          lastSensorSteps = event.steps;

          await refreshStepNotification();
          service.invoke('pedometerUpdate', {
            'passiveSteps': 0,
            'totalSteps': 0,
            'calories': 0,
            'distanceKm': 0.0,
            'sensorSteps': event.steps,
          });
          return;
        }

        if (lastSavedDate.isEmpty) {
          await prefs.setString('bg_pedo_date', currentToday);
        }

        // 2. Inisialisasi sensor pertama kali
        if (lastSensorSteps < 0) {
          lastSensorSteps = event.steps;
          await prefs.setInt('bg_pedo_last_total', event.steps);
          await prefs.setInt('${currentPrefix}lastKnownTotalSteps', event.steps);
          return;
        }

        final delta = event.steps - lastSensorSteps;

        // 3. Deteksi reboot perangkat (sensor reset ke angka lebih kecil)
        if (delta < 0) {
          lastSensorSteps = event.steps;
          await prefs.setInt('bg_pedo_last_total', event.steps);
          await prefs.setInt('${currentPrefix}lastKnownTotalSteps', event.steps);
          return;
        }

        // 4. Filter jika tidak ada langkah baru atau anomali lonjakan data
        if (delta == 0 || delta > 10000) {
          if (delta > 10000) {
            lastSensorSteps = event.steps;
            await prefs.setInt('bg_pedo_last_total', event.steps);
          }
          return;
        }

        // 5. Update langkah tervalidasi
        final newPassive = currentPassive + delta;
        lastSensorSteps = event.steps;

        await prefs.setInt('bg_pedo_passive', newPassive);
        await prefs.setInt('bg_pedo_last_total', event.steps);
        await prefs.setInt('${currentPrefix}passiveSteps', newPassive);
        await prefs.setInt('${currentPrefix}lastKnownTotalSteps', event.steps);

        final target = prefs.getInt('bg_step_target') ??
            prefs.getInt('global_step_target') ??
            prefs.getInt('${currentPrefix}stepTarget') ??
            cachedStepTarget;
        final rDist = prefs.getDouble('${currentPrefix}runningDistance') ?? 0.0;
        final wDist = prefs.getDouble('${currentPrefix}walkingDistance') ?? 0.0;
        final totalSteps = newPassive + ((rDist + wDist) * 1400).round();
        final calories =
            ((rDist * 60) + (wDist * 45) + (newPassive * 0.04)).round();
        final distKm = rDist + wDist + (newPassive * 0.0007);

        // Tampilkan / perbarui notifikasi persisten ber-progress bar + auto-respawn (ID 100)
        await notifService.updateDailyStepNotification(
          steps: totalSteps,
          targetSteps: target,
          calories: calories,
          distanceKm: distKm,
        );

        // Cek milestone selebrasi jika target langkah tercapai
        await notifService.checkAndShowStepMilestone(totalSteps, targetSteps: target);

        // Kirim update ke UI jika aplikasi sedang terbuka
        service.invoke('pedometerUpdate', {
          'passiveSteps': newPassive,
          'totalSteps': totalSteps,
          'calories': calories,
          'distanceKm': distKm,
          'sensorSteps': event.steps,
        });
          } catch (e) {
            debugPrint('[BackgroundService] Step event error: $e');
          }
        },
        onError: (e) => debugPrint('[BackgroundService] Pedometer error: $e'),
        cancelOnError: false,
      );
    } catch (e) {
      debugPrint('[BackgroundService] Gagal memulai pedometer stream: $e');
    }
  }

  // Mulai pantau pedometer
  startPedometer();

  // Watchdog berkala setiap 10 detik: flush sensor native, sinkronkan prefs & pastikan notifikasi langkah tetap muncul
  Timer.periodic(const Duration(seconds: 10), (_) async {
    try {
      await SehatiStepNotif.flushSensor();
      await prefs.reload();
      final now = DateTime.now();
      final currentToday = DateFormat('yyyy-MM-dd').format(now);
      final lastSavedDate = prefs.getString('bg_pedo_date') ?? '';
      final currentPrefix = prefs.getString('bg_user_prefix') ?? userPrefix;

      if (lastSavedDate.isNotEmpty && lastSavedDate != currentToday) {
        final currentPassive = prefs.getInt('${currentPrefix}passiveSteps') ?? 0;
        _archiveYesterdaySummary(
            prefs, currentPrefix, lastSavedDate, currentPassive);

        await prefs.setString('bg_pedo_date', currentToday);
        await prefs.setInt('bg_pedo_passive', 0);
        await prefs.setInt('${currentPrefix}passiveSteps', 0);
        await refreshStepNotification();
      } else {
        final nativeSnap = await SehatiStepNotif.getSnapshot();
        if (nativeSnap != null &&
            (nativeSnap.date.isEmpty || nativeSnap.date == currentToday)) {
          final rDist = prefs.getDouble('${currentPrefix}runningDistance') ?? 0.0;
          final wDist = prefs.getDouble('${currentPrefix}walkingDistance') ?? 0.0;
          final active = ((rDist + wDist) * 1400).round();
          final nativePassive = (nativeSnap.steps - active).clamp(0, 1000000);
          final storedPassive = prefs.getInt('${currentPrefix}passiveSteps') ?? 0;
          if (nativePassive > storedPassive) {
            await prefs.setString('bg_pedo_date', currentToday);
            await prefs.setInt('bg_pedo_passive', nativePassive);
            await prefs.setInt('${currentPrefix}passiveSteps', nativePassive);
            if (nativeSnap.lastSensorTotal >= 0) {
              lastSensorSteps = nativeSnap.lastSensorTotal;
              await prefs.setInt('bg_pedo_last_total', nativeSnap.lastSensorTotal);
              await prefs.setInt(
                  '${currentPrefix}lastKnownTotalSteps', nativeSnap.lastSensorTotal);
            }
            service.invoke('pedometerUpdate', {
              'passiveSteps': nativePassive,
              'totalSteps': nativeSnap.steps,
              'calories': nativeSnap.calories,
              'sensorSteps': nativeSnap.lastSensorTotal,
            });
          }
        }
        await notifService.ensureDailyStepNotificationVisible();
      }
    } catch (e) {
      debugPrint('[BackgroundService] Periodic refresh error: $e');
    }
  });

  // ── Workout Tracking State (Sesi Olahraga) ──────────────────────────────────
  bool isWorkoutTracking = false;
  bool isWorkoutPaused = false;
  String workoutType = 'Lari';
  int workoutSeconds = 0;
  double workoutDistKm = 0.0;
  double lastLat = 0, lastLon = 0;
  bool hasLastPos = false;
  StreamSubscription<Position>? gpsSub;
  Timer? workoutTimer;

  void sendWorkoutUpdate() {
    service.invoke('trackingUpdate', {
      'seconds': workoutSeconds,
      'distanceKm': workoutDistKm,
      'isPaused': isWorkoutPaused,
      'isTracking': isWorkoutTracking,
      'activityType': workoutType,
    });
  }

  void startWorkoutGps() {
    gpsSub?.cancel();
    try {
      gpsSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 3,
        ),
      ).listen(
        (Position pos) {
          if (!isWorkoutTracking || isWorkoutPaused) return;

          if (hasLastPos) {
            final dist = Geolocator.distanceBetween(
              lastLat,
              lastLon,
              pos.latitude,
              pos.longitude,
            );
            if (dist > 2 && dist < 500) {
              workoutDistKm += dist / 1000;
              service.invoke('gpsUpdate', {
                'lat': pos.latitude,
                'lon': pos.longitude,
                'distanceKm': workoutDistKm,
              });
            }
          }
          lastLat = pos.latitude;
          lastLon = pos.longitude;
          hasLastPos = true;
        },
        onError: (e) =>
            debugPrint('[BackgroundService] GPS stream error: $e'),
        cancelOnError: false,
      );
    } catch (e) {
      debugPrint('[BackgroundService] Failed to start GPS stream: $e');
    }
  }

  service.on('startTracking').listen((data) {
    if (data != null) {
      workoutType = data['type'] ?? 'Lari';
    }
    isWorkoutTracking = true;
    isWorkoutPaused = false;
    workoutSeconds = 0;
    workoutDistKm = 0.0;
    hasLastPos = false;
    startWorkoutGps();
    workoutTimer?.cancel();
    workoutTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isWorkoutTracking && !isWorkoutPaused) {
        workoutSeconds++;
        sendWorkoutUpdate();
      }
    });
    sendWorkoutUpdate();
  });

  service.on('pauseTracking').listen((_) {
    isWorkoutPaused = true;
    sendWorkoutUpdate();
  });

  service.on('resumeTracking').listen((_) {
    isWorkoutPaused = false;
    sendWorkoutUpdate();
  });

  service.on('stopTracking').listen((_) {
    isWorkoutTracking = false;
    isWorkoutPaused = false;
    workoutTimer?.cancel();
    gpsSub?.cancel();
    hasLastPos = false;
    sendWorkoutUpdate();
    // PERINGATAN: Jangan panggil service.stopSelf()! Layanan pedometer langkah harian tetap berlanjut.
  });

  service.on('updatePrefix').listen((data) async {
    try {
      await prefs.reload();
    } catch (_) {}
    if (data != null && data['prefix'] != null) {
      userPrefix = data['prefix'];
      await prefs.setString('bg_user_prefix', userPrefix);
      final t = prefs.getInt('bg_step_target') ??
          prefs.getInt('global_step_target') ??
          prefs.getInt('${userPrefix}stepTarget');
      if (t != null && t > 0) {
        cachedStepTarget = t;
      }
      await refreshStepNotification();
    }
  });

  service.on('updateTarget').listen((data) async {
    try {
      await prefs.reload();
    } catch (_) {}
    if (data != null && data['target'] != null) {
      final t = (data['target'] as num).toInt();
      if (t > 0) {
        cachedStepTarget = t;
        await prefs.setInt('bg_step_target', t);
        await prefs.setInt('global_step_target', t);
        final currentPrefix = prefs.getString('bg_user_prefix') ?? userPrefix;
        await prefs.setInt('${currentPrefix}stepTarget', t);
      }
    } else {
      final currentPrefix = prefs.getString('bg_user_prefix') ?? userPrefix;
      final t = prefs.getInt('bg_step_target') ??
          prefs.getInt('global_step_target') ??
          prefs.getInt('${currentPrefix}stepTarget');
      if (t != null && t > 0) {
        cachedStepTarget = t;
      }
    }
    await refreshStepNotification();
  });

  service.on('startPedometer').listen((data) async {
    try {
      await prefs.reload();
    } catch (_) {}
    if (data != null) {
      if (data['prefix'] != null) {
        userPrefix = data['prefix'];
        await prefs.setString('bg_user_prefix', userPrefix);
      }
      if (data['target'] != null) {
        final t = (data['target'] as num).toInt();
        if (t > 0) {
          cachedStepTarget = t;
          await prefs.setInt('bg_step_target', t);
          await prefs.setInt('global_step_target', t);
          await prefs.setInt('${userPrefix}stepTarget', t);
        }
      }
    }
    startPedometer();
    await refreshStepNotification();
  });

  service.on('stopService').listen((_) async {
    stepSub?.cancel();
    gpsSub?.cancel();
    workoutTimer?.cancel();
    await service.stopSelf();
  });

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((_) {
      service.setAsForegroundService();
    });
    service.on('setAsBackground').listen((_) {
      service.setAsBackgroundService();
    });
  }
}

/// Arsipkan ringkasan langkah hari kemarin agar tidak hilang
void _archiveYesterdaySummary(
    SharedPreferences prefs, String prefix, String date, int steps) {
  if (steps <= 0) return;
  try {
    final historyJson = prefs.getString('${prefix}dailySummaries');
    List<dynamic> list = [];
    if (historyJson != null) {
      final decoded = jsonDecode(historyJson);
      if (decoded is List) list = decoded;
    }
    final bool alreadyExists = list.any((e) => e is Map && e['date'] == date);
    if (!alreadyExists) {
      final calConsumed = prefs.getInt('${prefix}calorieConsumed') ?? 0;
      final water = prefs.getInt('${prefix}waterGlasses') ?? 0;
      final calBurned = (steps * 0.04).round();
      list.insert(0, {
        'date': date,
        'steps': steps,
        'caloriesBurned': calBurned,
        'caloriesConsumed': calConsumed,
        'waterGlasses': water,
        'sleepHours': 0.0,
        'isSmoker': false,
        'foodLogs': [],
      });
      if (list.length > 30) list = list.sublist(0, 30);
      prefs.setString('${prefix}dailySummaries', jsonEncode(list));
      debugPrint(
          '[BackgroundService] Berhasil mengarsipkan $steps langkah untuk tanggal $date');
    }
  } catch (e) {
    debugPrint('[BackgroundService] Gagal mengarsipkan riwayat kemarin: $e');
  }
}

/// iOS background handler
@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  return true;
}
