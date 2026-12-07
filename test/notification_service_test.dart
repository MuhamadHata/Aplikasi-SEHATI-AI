import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sehati_ai/inti/layanan/layanan_notifikasi.dart';
import 'package:sehati_step_notif/sehati_step_notif.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  const stepChannel = MethodChannel('com.sehati.ai/step_notification');
  final List<MethodCall> recordedCalls = [];
  final List<MethodCall> stepChannelCalls = [];

  setUp(() {
    recordedCalls.clear();
    stepChannelCalls.clear();
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      recordedCalls.add(call);
      if (call.method == 'pendingNotificationRequests') {
        return <Map<String, dynamic>>[];
      }
      if (call.method == 'initialize') {
        return true;
      }
      if (call.method == 'requestNotificationsPermission') {
        return true;
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(stepChannel, (MethodCall call) async {
      stepChannelCalls.add(call);
      if (call.method == 'showOrUpdate' ||
          call.method == 'ensureVisible' ||
          call.method == 'cancelAndDisable' ||
          call.method == 'startStepService' ||
          call.method == 'stopStepService' ||
          call.method == 'flushSensor') {
        return true;
      }
      if (call.method == 'syncFromFlutter' || call.method == 'getSnapshot') {
        return <String, dynamic>{
          'steps': 2450,
          'confirmedSteps': 2445,
          'lastSensorTotal': 18450,
          'target': 10000,
          'calories': 98,
          'date': '2026-11-28',
          'enabled': true,
        };
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(stepChannel, null);
  });

  test('Daily step notification initializes lazily and handles edge values cleanly',
      () async {
    final service = NotificationService();

    // Uji dengan nilai negatif/ekstrem & tanpa memanggil init() eksplisit terlebih dahulu
    await service.updateDailyStepNotification(
      steps: -5,
      targetSteps: 0,
      calories: -10,
    );
    await service.updateDailyStepNotification(
      steps: 4500,
      targetSteps: 10000,
      calories: 180,
      distanceKm: 3.15,
    );
    await service.ensureDailyStepNotificationVisible();
    await service.cancelDailyStepNotification();

    expect(
      recordedCalls.any((c) => c.method == 'show') ||
          stepChannelCalls.any((c) => c.method == 'showOrUpdate'),
      true,
    );
    expect(
      recordedCalls.any((c) => c.method == 'cancel') ||
          stepChannelCalls.any((c) => c.method == 'cancelAndDisable'),
      true,
    );
  });

  test('Tracking notification and step milestone trigger without duplicates',
      () async {
    final service = NotificationService();
    service.resetMilestones();

    await service.showTrackingNotification(
      activityType: 'Lari',
      seconds: 65,
      steps: 120,
      calories: 15,
    );
    await service.updateTrackingNotification(
      activityType: 'Lari',
      seconds: 120,
      steps: 260,
      calories: 32,
      isPaused: true,
    );
    await service.cancelTrackingNotification();

    await service.checkAndShowStepMilestone(5200, targetSteps: 10000);
    await service.checkAndShowStepMilestone(5200, targetSteps: 10000);

    // Hanya 1 notifikasi milestone ID 8000+2500 (atau 1 milestone break per pemanggilan) yang dikirim sekali untuk 2500
    final milestoneCalls = recordedCalls
        .where((c) =>
            c.method == 'show' &&
            (c.arguments as Map?)?['id'] == 8000 + 2500)
        .toList();
    expect(milestoneCalls.length, 1);
  });

  test('evaluateAndSchedule respects pref_daily_notif_enabled and schedules all reminders',
      () async {
    final service = NotificationService();

    // Saat aktif (default true) & caloriesConsumed == 0 -> jadwalkan id 5010 pengingat kalori
    await service.evaluateAndSchedule(2, 8, 0,
        caloriesConsumed: 0, forceReschedule: true, fastingMode: 'none');
    expect(
      recordedCalls.any((c) =>
          c.method == 'zonedSchedule' && (c.arguments as Map?)?['id'] == 5010),
      true,
    );

    // Saat sudah ada kalori masuk -> id 5010 tidak dijadwalkan
    recordedCalls.clear();
    await service.evaluateAndSchedule(2, 8, 0,
        caloriesConsumed: 450, forceReschedule: true, fastingMode: 'none');
    expect(
      recordedCalls.any((c) =>
          c.method == 'zonedSchedule' && (c.arguments as Map?)?['id'] == 5010),
      false,
    );

    // Saat mode Ramadan
    recordedCalls.clear();
    await service.evaluateAndSchedule(1, 8, 0,
        caloriesConsumed: 0, forceReschedule: true, fastingMode: 'ramadan');
    expect(recordedCalls.any((c) => c.method == 'zonedSchedule'), true);

    // Saat dimatikan oleh user
    recordedCalls.clear();
    SharedPreferences.setMockInitialValues({'pref_daily_notif_enabled': false});
    await service.evaluateAndSchedule(0, 8, 0);
    expect(recordedCalls.any((c) => c.method == 'zonedSchedule'), false);

    // Instant notification
    await service.showNotification(
      id: 7777,
      title: 'Tes',
      body: 'Notifikasi lancar',
    );
    expect(
      recordedCalls.any(
          (c) => c.method == 'show' && (c.arguments as Map?)?['id'] == 7777),
      true,
    );
  });

  test('SehatiStepNotif syncs native step service and parses snapshot cleanly',
      () async {
    final started = await SehatiStepNotif.startStepService();
    final flushed = await SehatiStepNotif.flushSensor();
    final snap = await SehatiStepNotif.syncFromFlutter(
      steps: 1200,
      lastSensorTotal: 17200,
      target: 10000,
      calories: 48,
    );
    final latest = await SehatiStepNotif.getSnapshot();

    expect(started, true);
    expect(flushed, true);
    expect(snap?.steps, 2450);
    expect(snap?.lastSensorTotal, 18450);
    expect(latest?.confirmedSteps, 2445);

    stepChannelCalls.clear();
    await NotificationService().ensureDailyStepNotificationVisible();
    expect(stepChannelCalls.any((c) => c.method == 'startStepService'), true);
    expect(stepChannelCalls.any((c) => c.method == 'flushSensor'), true);
    expect(stepChannelCalls.any((c) => c.method == 'ensureVisible'), true);
  });

  test('checkAndFireMissingDataNudges triggers timely reminders and deduplicates same day',
      () async {
    final service = NotificationService();

    // 1. Morning 10:30 with 0 calories -> immediate morning zero-calorie nudge (5011)
    recordedCalls.clear();
    await service.checkAndFireMissingDataNudges(
      caloriesConsumed: 0,
      steps: 100,
      stepTarget: 10000,
      caloriesBurned: 0,
      waterGlasses: 2,
      waterTarget: 8,
      sleepLoggedToday: true,
      streakDays: 3,
      nowOverride: DateTime(2026, 11, 28, 10, 30),
    );
    expect(
      recordedCalls.any(
          (c) => c.method == 'show' && (c.arguments as Map?)?['id'] == 5011),
      true,
    );

    // 2. Same-day afternoon 14:00: steps (2011), sleep (3013), water (4011), zero-cal afternoon (5014)
    recordedCalls.clear();
    await service.checkAndFireMissingDataNudges(
      caloriesConsumed: 0,
      steps: 0,
      stepTarget: 10000,
      caloriesBurned: 0,
      waterGlasses: 1,
      waterTarget: 8,
      sleepLoggedToday: false,
      streakDays: 3,
      nowOverride: DateTime(2026, 11, 28, 14, 0),
    );
    final afternoonIds = recordedCalls
        .where((c) => c.method == 'show')
        .map((c) => (c.arguments as Map?)?['id'])
        .toSet();
    expect(afternoonIds.containsAll([5014, 2011, 3013, 4011]), true);

    // 3. Re-running at same time should deduplicate (0 repeated notifications!)
    recordedCalls.clear();
    await service.checkAndFireMissingDataNudges(
      caloriesConsumed: 0,
      steps: 0,
      stepTarget: 10000,
      caloriesBurned: 0,
      waterGlasses: 1,
      waterTarget: 8,
      sleepLoggedToday: false,
      streakDays: 3,
      nowOverride: DateTime(2026, 11, 28, 14, 5),
    );
    expect(recordedCalls.where((c) => c.method == 'show').isEmpty, true);

    // 4. Evening 20:30 with active 7-day streak -> streak saver (7011), evening zero-cal (5015), evening steps (2012), workout (1013)
    recordedCalls.clear();
    await service.checkAndFireMissingDataNudges(
      caloriesConsumed: 0,
      steps: 1200,
      stepTarget: 10000,
      caloriesBurned: 0,
      waterGlasses: 6,
      waterTarget: 8,
      sleepLoggedToday: true,
      streakDays: 7,
      nowOverride: DateTime(2026, 11, 28, 20, 30),
    );
    final eveningIds = recordedCalls
        .where((c) => c.method == 'show')
        .map((c) => (c.arguments as Map?)?['id'])
        .toSet();
    expect(eveningIds.containsAll([5015, 2012, 1013, 7011]), true);
  });

  test('checkAndFireMissingDataNudges respects Ramadan fasting hours for daytime food/water',
      () async {
    final service = NotificationService();

    // At 13:00 during Ramadan, do NOT fire zero-cal food or afternoon water nudges
    await service.checkAndFireMissingDataNudges(
      caloriesConsumed: 0,
      steps: 4000,
      stepTarget: 10000,
      caloriesBurned: 0,
      waterGlasses: 2,
      waterTarget: 8,
      sleepLoggedToday: true,
      fastingMode: 'ramadan',
      nowOverride: DateTime(2026, 11, 28, 13, 0),
    );
    final daytimeIds = recordedCalls
        .where((c) => c.method == 'show')
        .map((c) => (c.arguments as Map?)?['id'])
        .toSet();
    expect(daytimeIds.contains(5014), false);
    expect(daytimeIds.contains(4011), false);
  });
}
