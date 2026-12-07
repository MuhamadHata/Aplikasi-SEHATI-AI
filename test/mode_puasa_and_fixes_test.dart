import 'package:flutter_test/flutter_test.dart';
import 'package:sehati_ai/inti/model/mode_puasa.dart';
import 'package:sehati_ai/inti/layanan/layanan_rute_cerdas.dart';

void main() {
  group('FastingModes catalog & categories', () {
    test('contains all 3 Puasa Wajib and 7 Puasa Sunnah plus IF & none', () {
      expect(FastingModes.wajibModes.map((e) => e.id).toList(), [
        FastingModes.ramadan,
        FastingModes.qadha,
        FastingModes.kafarat,
      ]);

      expect(FastingModes.sunnahModes.map((e) => e.id).toList(), [
        FastingModes.seninKamis,
        FastingModes.ayyamulBidh,
        FastingModes.syawal,
        FastingModes.arafah,
        FastingModes.tasuaAsyura,
        FastingModes.daud,
        FastingModes.syabanHaram,
      ]);

      expect(FastingModes.isValid(FastingModes.none), isTrue);
      expect(FastingModes.isValid(FastingModes.intermittent), isTrue);
      expect(FastingModes.isValid('unknown_mode'), isFalse);
    });
  });

  group('HijriDate & Forbidden Fasting Days', () {
    test('correctly identifies forbidden Eid and Tashreeq days', () {
      const idulFitri = HijriDate(year: 1447, month: 10, day: 1);
      const idulAdha = HijriDate(year: 1447, month: 12, day: 10);
      const tasyrik11 = HijriDate(year: 1447, month: 12, day: 11);
      const tasyrik13 = HijriDate(year: 1447, month: 12, day: 13);
      const arafah = HijriDate(year: 1447, month: 12, day: 9);
      const syawal2 = HijriDate(year: 1447, month: 10, day: 2);

      expect(idulFitri.isForbiddenFastingDay, isTrue);
      expect(idulAdha.isForbiddenFastingDay, isTrue);
      expect(tasyrik11.isForbiddenFastingDay, isTrue);
      expect(tasyrik13.isForbiddenFastingDay, isTrue);
      expect(arafah.isForbiddenFastingDay, isFalse);
      expect(syawal2.isForbiddenFastingDay, isFalse);
    });

    test('identifies Syaban and 4 Haram months accurately', () {
      expect(const HijriDate(year: 1447, month: 1, day: 5).isHaramMonth, isTrue); // Muharram
      expect(const HijriDate(year: 1447, month: 7, day: 5).isHaramMonth, isTrue); // Rajab
      expect(const HijriDate(year: 1447, month: 11, day: 5).isHaramMonth, isTrue); // Zulkaidah
      expect(const HijriDate(year: 1447, month: 12, day: 5).isHaramMonth, isTrue); // Zulhijah
      expect(const HijriDate(year: 1447, month: 8, day: 15).isSyabanOrHaramMonth, isTrue); // Sya'ban
      expect(const HijriDate(year: 1447, month: 2, day: 10).isSyabanOrHaramMonth, isFalse); // Safar
    });

    test('converts known Gregorian date to reasonable Hijri date and applies offset', () {
      final d = DateTime(2026, 3, 1); // Ramadan 1447 H
      final h0 = HijriDate.fromGregorian(d, dayOffset: 0);
      final hPlus1 = HijriDate.fromGregorian(d, dayOffset: 1);
      expect(h0.year, 1447);
      expect(h0.month, 9); // Ramadan
      expect(hPlus1.day != h0.day || hPlus1.month != h0.month, isTrue);
    });
  });

  group('FastingModes scheduling', () {
    test('Senin & Kamis schedules only Mondays and Thursdays', () {
      // 2026-01-05 is Monday, 2026-01-08 is Thursday
      expect(
        FastingModes.isScheduledFastingDate(
          FastingModes.seninKamis,
          DateTime(2026, 1, 5),
        ),
        isTrue,
      );
      expect(
        FastingModes.isScheduledFastingDate(
          FastingModes.seninKamis,
          DateTime(2026, 1, 6), // Tuesday
        ),
        isFalse,
      );
      expect(
        FastingModes.isScheduledFastingDate(
          FastingModes.seninKamis,
          DateTime(2026, 1, 8), // Thursday
        ),
        isTrue,
      );
    });

    test('Puasa Daud alternates every other day from start date', () {
      final start = DateTime(2026, 1, 10);
      expect(
        FastingModes.isScheduledFastingDate(
          FastingModes.daud,
          DateTime(2026, 1, 10),
          daudStartDate: start,
        ),
        isTrue,
      );
      expect(
        FastingModes.isScheduledFastingDate(
          FastingModes.daud,
          DateTime(2026, 1, 11),
          daudStartDate: start,
        ),
        isFalse,
      );
      expect(
        FastingModes.isScheduledFastingDate(
          FastingModes.daud,
          DateTime(2026, 1, 12),
          daudStartDate: start,
        ),
        isTrue,
      );
    });

    test('findNextScheduledDate finds upcoming Arafah and Tasua/Asyura dates', () {
      final nextArafah = FastingModes.findNextScheduledDate(
        FastingModes.arafah,
        DateTime(2026, 1, 1),
      );
      expect(nextArafah, isNotNull);
      final hArafah = HijriDate.fromGregorian(nextArafah!);
      expect(hArafah.month, 12);
      expect(hArafah.day, 9);

      final nextTasua = FastingModes.findNextScheduledDate(
        FastingModes.tasuaAsyura,
        DateTime(2026, 1, 1),
      );
      expect(nextTasua, isNotNull);
      final hTasua = HijriDate.fromGregorian(nextTasua!);
      expect(hTasua.month, 1);
      expect(hTasua.day, 9);
    });
  });

  group('SmartRouteService coordinates sanity check', () {
    test('Gunung Merbabu and Gunung Prau are in Central Java (~109.9-110.5 lng)', () {
      final merbabu = SmartRouteService.verifiedDestinations
          .firstWhere((d) => d.id == 'gn_merbabu');
      final prau = SmartRouteService.verifiedDestinations
          .firstWhere((d) => d.id == 'gn_prau');

      expect(merbabu.lng, closeTo(110.44, 0.1));
      expect(prau.lng, closeTo(109.92, 0.1));
    });
  });
}
