import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sehati_ai/inti/model/catatan_aktivitas.dart';
import 'package:sehati_ai/inti/model/streak_kesehatan.dart';
import 'package:sehati_ai/komponen/kartu_streak_dan_pamer.dart';
import 'package:sehati_ai/penyedia/penyedia_aktivitas.dart';
import 'package:sehati_ai/penyedia/penyedia_bahasa.dart';
import 'package:sehati_ai/penyedia/penyedia_tema.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const notifChannel = MethodChannel('dexterous.com/flutter/local_notifications');
  const stepChannel = MethodChannel('com.sehati.ai/step_notification');

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notifChannel, (call) async {
      if (call.method == 'pendingNotificationRequests') {
        return <Map<String, dynamic>>[];
      }
      if (call.method == 'initialize' ||
          call.method == 'requestNotificationsPermission') {
        return true;
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(stepChannel, (_) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notifChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(stepChannel, null);
  });

  group('HealthStreakCalculator unit logic', () {
    test('isDayQualified activates when at least 3 of 5 sections are filled, even below target', () {
      // Only 2 sections filled (water + sleep) fails
      expect(
        HealthStreakCalculator.isDayQualified(
          caloriesConsumed: 0,
          steps: 0,
          stepTarget: 10000,
          waterGlasses: 8,
          waterTarget: 8,
          caloriesBurned: 0,
          sleepHours: 7.5,
        ),
        false,
      );

      // 3 sections filled with poor/below-target values (150 kcal, 1 glass water, 3.5h sleep) passes
      expect(
        HealthStreakCalculator.isDayQualified(
          caloriesConsumed: 150,
          steps: 0,
          stepTarget: 10000,
          waterGlasses: 1,
          waterTarget: 8,
          caloriesBurned: 0,
          sleepHours: 3.5,
        ),
        true,
      );

      // 3 sections filled via low steps (250) + low burn (8 kcal) + 1 glass water passes
      expect(
        HealthStreakCalculator.isDayQualified(
          caloriesConsumed: 0,
          steps: 250,
          stepTarget: 10000,
          waterGlasses: 1,
          waterTarget: 8,
          caloriesBurned: 8,
          sleepHours: 0.0,
        ),
        true,
      );

      // Only 2 sections filled (calories + steps) fails
      expect(
        HealthStreakCalculator.isDayQualified(
          caloriesConsumed: 1500,
          steps: 5000,
          stepTarget: 10000,
          waterGlasses: 0,
          waterTarget: 8,
          caloriesBurned: 0,
          sleepHours: 0.0,
        ),
        false,
      );
    });

    test('Streak stays warming up for days 1..6 and ignites flame at day 7', () {
      final now = DateTime(2026, 11, 28, 20, 0);

      // 6 consecutive previous days + today not met yet -> 6 days warming up
      final sixPrevDates = List.generate(6, (i) {
        return HealthStreakCalculator.formatDateKey(
          DateTime(now.year, now.month, now.day).subtract(Duration(days: i + 1)),
        );
      }).toSet();

      final day6State = HealthStreakCalculator.compute(
        now: now,
        storedQualifiedDates: sixPrevDates,
        storedLongestStreak: 6,
        caloriesConsumed: 0,
        calorieTarget: 2000,
        steps: 0,
        stepTarget: 10000,
        waterGlasses: 1,
        waterTarget: 8,
        caloriesBurned: 0,
        sleepHours: 0,
        healthScore: 25,
        healthScoreLabel: 'Perlu Ditingkatkan',
        smokingPoints: 25,
      );

      expect(day6State.currentStreak, 6);
      expect(day6State.isWarmingUp, true);
      expect(day6State.isFlameLit, false);
      expect(day6State.nextMilestone.days, 7);
      expect(day6State.daysRemainingToNextMilestone, 1);

      // Today completes target -> 7-day flame ignites and next milestone becomes 14!
      final day7State = HealthStreakCalculator.compute(
        now: now,
        storedQualifiedDates: sixPrevDates,
        storedLongestStreak: 6,
        caloriesConsumed: 1900,
        calorieTarget: 2000,
        steps: 8500,
        stepTarget: 10000,
        waterGlasses: 7,
        waterTarget: 8,
        caloriesBurned: 260,
        sleepHours: 7.5,
        healthScore: 88,
        healthScoreLabel: 'Sangat Baik',
        smokingPoints: 25,
      );

      expect(day7State.currentStreak, 7);
      expect(day7State.isTodayQualified, true);
      expect(day7State.isFlameLit, true);
      expect(day7State.currentTier.days, 7);
      expect(day7State.nextMilestone.days, 14);
      expect(day7State.longestStreak, 7);
    });

    test('Streak advances through 30, 60, 90, 180, 365+ milestone tiers', () {
      final now = DateTime(2026, 11, 28, 12, 0);
      Set<String> consecutiveDates(int count) => List.generate(count, (i) {
            return HealthStreakCalculator.formatDateKey(
              DateTime(now.year, now.month, now.day).subtract(Duration(days: i + 1)),
            );
          }).toSet();

      final s30 = HealthStreakCalculator.compute(
        now: now,
        storedQualifiedDates: consecutiveDates(29),
        storedLongestStreak: 29,
        caloriesConsumed: 1800,
        calorieTarget: 2000,
        steps: 7000,
        stepTarget: 10000,
        waterGlasses: 6,
        waterTarget: 8,
        caloriesBurned: 150,
        sleepHours: 7.0,
        healthScore: 90,
        healthScoreLabel: 'Prima',
        smokingPoints: 25,
      );
      expect(s30.currentStreak, 30);
      expect(s30.isFlameLit, true);
      expect(s30.currentTier.days, 30);
      expect(s30.nextMilestone.days, 60);

      expect(HealthStreakCalculator.tierForStreak(95).days, 90);
      expect(HealthStreakCalculator.nextMilestoneForStreak(95).days, 180);
      expect(HealthStreakCalculator.tierForStreak(400).days, 365);
    });

    test('Streak resets to 0 on missed day gap and buildShareSummary includes details', () {
      final now = DateTime(2026, 11, 28, 10, 0);
      // Last qualified date was 3 days ago -> broken streak
      final brokenDates = {
        HealthStreakCalculator.formatDateKey(
          DateTime(now.year, now.month, now.day).subtract(const Duration(days: 3)),
        ),
      };

      final broken = HealthStreakCalculator.compute(
        now: now,
        storedQualifiedDates: brokenDates,
        storedLongestStreak: 12,
        caloriesConsumed: 0,
        calorieTarget: 2000,
        steps: 0,
        stepTarget: 10000,
        waterGlasses: 0,
        waterTarget: 8,
        caloriesBurned: 0,
        sleepHours: 0,
        healthScore: 25,
        healthScoreLabel: 'Perlu Ditingkatkan',
        smokingPoints: 25,
      );
      expect(broken.currentStreak, 0);
      expect(broken.longestStreak, 12);

      // Check share text includes breakdown in both Indonesian & English
      final streak10 = HealthStreakCalculator.compute(
        now: now,
        storedQualifiedDates: List.generate(9, (i) {
          return HealthStreakCalculator.formatDateKey(
            DateTime(now.year, now.month, now.day).subtract(Duration(days: i + 1)),
          );
        }).toSet(),
        storedLongestStreak: 9,
        caloriesConsumed: 1950,
        calorieTarget: 2000,
        steps: 9200,
        stepTarget: 10000,
        waterGlasses: 8,
        waterTarget: 8,
        caloriesBurned: 320,
        sleepHours: 8.0,
        healthScore: 96,
        healthScoreLabel: 'Prima',
        smokingPoints: 25,
      );

      final shareId = streak10.buildShareSummary(
        userName: 'Budi',
        isEn: false,
        smokingStatusLabel: 'Tidak Merokok',
        smokingPoints: 25,
      );
      final shareEn = streak10.buildShareSummary(
        userName: 'Budi',
        isEn: true,
        smokingStatusLabel: 'Non-Smoker',
        smokingPoints: 25,
      );

      expect(shareId, contains('STREAK 10 HARI MENYALA'));
      expect(shareId, contains('Skor Kesehatan: 96 / 100'));
      expect(shareId, contains('Bebas Rokok'));
      expect(shareEn, contains('10-DAY STREAK LIT'));
      expect(shareEn, contains('Health Score: 96 / 100'));
      expect(shareEn, contains('Smoke-Free'));
    });

    test('isSummaryQualified delegates to isDayQualified thresholds cleanly', () {
      final qualified = DailySummary(
        date: '2026-11-27',
        caloriesConsumed: 1850,
        caloriesBurned: 200,
        steps: 8500,
        waterGlasses: 7,
        sleepHours: 7.0,
      );
      final empty = DailySummary(
        date: '2026-11-26',
        caloriesConsumed: 0,
        caloriesBurned: 0,
        steps: 0,
        waterGlasses: 0,
      );
      expect(HealthStreakCalculator.isSummaryQualified(qualified), true);
      expect(HealthStreakCalculator.isSummaryQualified(empty), false);
    });
  });

  group('Streak widgets responsiveness (320x568 and 390x844)', () {
    Widget buildWrapper(
      Widget child, {
      Size screenSize = const Size(320, 568),
      ActivityProvider? activityProvider,
    }) {
      return MultiProvider(
        providers: [
          if (activityProvider != null)
            ChangeNotifierProvider.value(value: activityProvider)
          else
            ChangeNotifierProvider(create: (_) => ActivityProvider(), lazy: false),
          ChangeNotifierProvider(create: (_) => ThemeProvider(initialDark: false)),
          ChangeNotifierProvider(create: (_) => LanguageProvider(initialCode: 'id')),
        ],
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: screenSize,
              padding: const EdgeInsets.only(top: 24, bottom: 48),
            ),
            child: Scaffold(body: child),
          ),
        ),
      );
    }

    for (final size in [const Size(320, 568), const Size(390, 844)]) {
      testWidgets(
        'StreakOverviewCard & HealthShowcaseShareModal render without overflow at ${size.width}x${size.height}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final now = DateTime.now();
          final dates = List.generate(
            14,
            (i) => HealthStreakCalculator.formatDateKey(
              DateTime(now.year, now.month, now.day).subtract(Duration(days: i)),
            ),
          ).toSet();

          final streak = HealthStreakCalculator.compute(
            now: now,
            storedQualifiedDates: dates,
            storedLongestStreak: 14,
            caloriesConsumed: 1800,
            calorieTarget: 2000,
            steps: 8500,
            stepTarget: 10000,
            waterGlasses: 7,
            waterTarget: 8,
            caloriesBurned: 280,
            sleepHours: 7.5,
            healthScore: 91,
            healthScoreLabel: 'Prima',
            smokingPoints: 25,
          );

          final ap = ActivityProvider();

          await tester.pumpWidget(
            buildWrapper(
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    StreakOverviewCard(
                      streak: streak,
                      onShowcasePressed: () {},
                      onChecklistTap: () {},
                    ),
                    const SizedBox(height: 16),
                    HealthShowcaseShareModal(activity: ap),
                  ],
                ),
              ),
              screenSize: size,
              activityProvider: ap,
            ),
          );
          await tester.pump(const Duration(milliseconds: 250));

          expect(find.byType(StreakOverviewCard), findsOneWidget);
          expect(find.byType(HealthShowcaseShareModal), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox.shrink());
          ap.dispose();
        },
      );
    }

    testWidgets(
      'StreakFlameEmblem renders extinguished (0d) and lit (1d) states cleanly with flame smaller than mascot',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  StreakFlameEmblem(streakDays: 0, size: 80),
                  StreakFlameEmblem(streakDays: 1, size: 80),
                ],
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byType(StreakFlameEmblem), findsNWidgets(2));
        final images = tester.widgetList<Image>(
          find.descendant(
            of: find.byType(StreakFlameEmblem),
            matching: find.byType(Image),
          ),
        ).toList();
        expect(
          images.any((img) =>
              img.image is AssetImage &&
              (img.image as AssetImage).assetName ==
                  'assets/images/maskot_nubi_streak_lesu_anim.webp'),
          true,
        );
        expect(
          images.any((img) =>
              img.image is AssetImage &&
              (img.image as AssetImage).assetName ==
                  'assets/images/maskot_nubi_streak_lit_anim.webp'),
          true,
        );
        final paints = tester.widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(StreakFlameEmblem),
            matching: find.byType(CustomPaint),
          ),
        );
        expect(paints.length, greaterThanOrEqualTo(2));
        for (final cp in paints) {
          expect(cp.size.width, lessThanOrEqualTo(80 * 1.10));
          expect(cp.size.height, lessThanOrEqualTo(80 * 1.10));
        }
        expect(tester.takeException(), isNull);
      },
    );
  });
}
