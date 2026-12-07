// ==========================================
// BAGIAN: MODEL MODE PUASA & KALENDER HIJRIAH
// Mendukung seluruh jenis Puasa Wajib, Puasa Sunnah, dan Intermittent Fasting
// dengan kalkulasi kalender Hijriah presisi, deteksi hari tasyrik/hari raya,
// serta penjadwalan otomatis (Senin-Kamis, Ayyamul Bidh, Daud, Arafah, dll).
// ==========================================

import '../l10n/app_l10n.dart';

/// Kategori besar mode puasa
enum FastingCategory {
  none,
  wajib,
  sunnah,
  health,
}

/// Representasi tanggal Hijriah (perhitungan astronomis/tabular Kuwaiti)
class HijriDate {
  final int year;
  final int month; // 1 = Muharram .. 12 = Zulhijah
  final int day;

  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
  });

  static const List<String> monthNamesId = [
    'Muharram',
    'Safar',
    'Rabiul Awal',
    'Rabiul Akhir',
    'Jumadil Awal',
    'Jumadil Akhir',
    'Rajab',
    "Sya'ban",
    'Ramadan',
    'Syawal',
    'Zulkaidah',
    'Zulhijah',
  ];

  static const List<String> monthNamesEn = [
    'Muharram',
    'Safar',
    'Rabi al-Awwal',
    'Rabi al-Thani',
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qi'dah",
    'Dhu al-Hijjah',
  ];

  String get monthName => AppL10n.isEnglish
      ? monthNamesEn[(month - 1).clamp(0, 11)]
      : monthNamesId[(month - 1).clamp(0, 11)];

  String get formatted => '$day $monthName $year H';

  /// Bulan-bulan haram: Zulkaidah (11), Zulhijah (12), Muharram (1), Rajab (7)
  bool get isHaramMonth =>
      month == 1 || month == 7 || month == 11 || month == 12;

  /// Bulan Sya'ban (8) atau salah satu bulan haram
  bool get isSyabanOrHaramMonth => month == 8 || isHaramMonth;

  /// Hari yang diharamkan berpuasa:
  /// - 1 Syawal (Idul Fitri)
  /// - 10 Zulhijah (Idul Adha)
  /// - 11, 12, 13 Zulhijah (Hari Tasyrik)
  bool get isForbiddenFastingDay {
    if (month == 10 && day == 1) return true; // Idul Fitri
    if (month == 12 && (day == 10 || day == 11 || day == 12 || day == 13)) {
      return true; // Idul Adha & Hari Tasyrik
    }
    return false;
  }

  String? get forbiddenReason {
    if (month == 10 && day == 1) {
      return trPair(
        'Hari Raya Idul Fitri (1 Syawal) — diharamkan berpuasa.',
        'Eid al-Fitr (1 Shawwal) — fasting is prohibited.',
      );
    }
    if (month == 12 && day == 10) {
      return trPair(
        'Hari Raya Idul Adha (10 Zulhijah) — diharamkan berpuasa.',
        'Eid al-Adha (10 Dhu al-Hijjah) — fasting is prohibited.',
      );
    }
    if (month == 12 && (day == 11 || day == 12 || day == 13)) {
      return trPair(
        'Hari Tasyrik ($day Zulhijah) — diharamkan berpuasa.',
        'Days of Tashreeq ($day Dhu al-Hijjah) — fasting is prohibited.',
      );
    }
    return null;
  }

  /// Konversi Gregorian ke Hijriah (algoritma Kuwaiti / civil tabular dengan koreksi hilal)
  /// [dayOffset] dapat diset -2..+2 untuk menyesuaikan rukyatul hilal / Sidang Isbat.
  static HijriDate fromGregorian(DateTime date, {int dayOffset = 0}) {
    final adjusted = DateTime(date.year, date.month, date.day)
        .add(Duration(days: dayOffset));
    final jd = _gregorianToJulianDay(adjusted.year, adjusted.month, adjusted.day);
    return _julianDayToHijri(jd);
  }

  static int _gregorianToJulianDay(int year, int month, int day) {
    int y = year;
    int m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = y ~/ 100;
    final b = 2 - a + (a ~/ 4);
    return ((365.25 * (y + 4716)).floor() +
            (30.6001 * (m + 1)).floor() +
            day +
            b -
            1524);
  }

  static HijriDate _julianDayToHijri(int jd) {
    // Standard Islamic tabular calendar epoch: JD 1948439 (16 July 622 CE)
    int l = jd - 1948440 + 10632;
    final n = ((l - 1) ~/ 10631);
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final month = (24 * l) ~/ 709;
    final day = l - (709 * month) ~/ 24;
    final year = 30 * n + j - 30;
    return HijriDate(
      year: year,
      month: month.clamp(1, 12),
      day: day.clamp(1, 30),
    );
  }
}

/// Definisi lengkap setiap jenis puasa yang didukung SEHATI-AI
class FastingTypeInfo {
  final String id;
  final FastingCategory category;
  final String nameId;
  final String nameEn;
  final String shortDescId;
  final String shortDescEn;
  final String detailDescId;
  final String detailDescEn;
  final String scheduleHintId;
  final String scheduleHintEn;
  final String niatLatin;
  final bool hasDayTarget;
  final int defaultTargetDays;
  final bool isAutoScheduled; // Jadwal ditentukan otomatis oleh kalender/hari
  final bool allowFlexibleTodayToggle; // User dapat menyalakan/mematikan puasa hari ini

  const FastingTypeInfo({
    required this.id,
    required this.category,
    required this.nameId,
    required this.nameEn,
    required this.shortDescId,
    required this.shortDescEn,
    required this.detailDescId,
    required this.detailDescEn,
    required this.scheduleHintId,
    required this.scheduleHintEn,
    this.niatLatin = '',
    this.hasDayTarget = false,
    this.defaultTargetDays = 0,
    this.isAutoScheduled = false,
    this.allowFlexibleTodayToggle = true,
  });

  String get name => AppL10n.isEnglish ? nameEn : nameId;
  String get shortDesc => AppL10n.isEnglish ? shortDescEn : shortDescId;
  String get detailDesc => AppL10n.isEnglish ? detailDescEn : detailDescId;
  String get scheduleHint => AppL10n.isEnglish ? scheduleHintEn : scheduleHintId;

  bool get isIslamic =>
      category == FastingCategory.wajib || category == FastingCategory.sunnah;
  bool get isWajib => category == FastingCategory.wajib;
  bool get isSunnah => category == FastingCategory.sunnah;
  bool get isIntermittent => id == FastingModes.intermittent;
  bool get isNone => id == FastingModes.none;

  String get categoryLabel {
    switch (category) {
      case FastingCategory.wajib:
        return trPair('Puasa Wajib', 'Obligatory Fast');
      case FastingCategory.sunnah:
        return trPair('Puasa Sunnah', 'Sunnah Fast');
      case FastingCategory.health:
        return trPair('Puasa Kesehatan', 'Health Fast');
      case FastingCategory.none:
        return trPair('Nonaktif', 'Off');
    }
  }
}

/// Konstanta ID & katalog lengkap seluruh jenis puasa
class FastingModes {
  FastingModes._();

  // Off
  static const String none = 'none';

  // Puasa Wajib
  static const String ramadan = 'ramadan';
  static const String qadha = 'qadha';
  static const String kafarat = 'kafarat';

  // Puasa Sunnah
  static const String seninKamis = 'senin_kamis';
  static const String ayyamulBidh = 'ayyamul_bidh';
  static const String syawal = 'syawal';
  static const String arafah = 'arafah';
  static const String tasuaAsyura = 'tasua_asyura';
  static const String daud = 'daud';
  static const String syabanHaram = 'syaban_haram';

  // Puasa Kesehatan
  static const String intermittent = 'if';

  static const List<FastingTypeInfo> all = [
    FastingTypeInfo(
      id: none,
      category: FastingCategory.none,
      nameId: 'Nonaktif',
      nameEn: 'Off',
      shortDescId: 'Jadwal makan, minum, dan notifikasi normal.',
      shortDescEn: 'Normal eating, drinking, and notification schedule.',
      detailDescId: 'Tidak ada pembatasan jendela makan atau puasa.',
      detailDescEn: 'No eating window or fasting restrictions active.',
      scheduleHintId: 'Jadwal normal',
      scheduleHintEn: 'Normal schedule',
      allowFlexibleTodayToggle: false,
    ),

    // ── PUASA WAJIB ──────────────────────────────────────────────────────────
    FastingTypeInfo(
      id: ramadan,
      category: FastingCategory.wajib,
      nameId: 'Puasa Ramadan',
      nameEn: 'Ramadan Fasting',
      shortDescId: 'Dilakukan sebulan penuh di bulan Ramadan.',
      shortDescEn: 'Observed for the full month of Ramadan.',
      detailDescId:
          'Puasa wajib sebulan penuh di bulan Ramadan dari terbit fajar (Subuh/Imsak) hingga terbenam matahari (Maghrib).',
      detailDescEn:
          'Obligatory full-month fasting during Ramadan from dawn (Fajr/Imsak) until sunset (Maghrib).',
      scheduleHintId: 'Setiap hari selama bulan Ramadan (30 hari)',
      scheduleHintEn: 'Daily throughout Ramadan (30 days)',
      niatLatin:
          "Nawaitu shauma ghadin 'an ada'i fardhi syahri Ramadhana hadzihis sanati lillahi ta'ala.",
      hasDayTarget: true,
      defaultTargetDays: 30,
      isAutoScheduled: false,
      allowFlexibleTodayToggle: true,
    ),
    FastingTypeInfo(
      id: qadha,
      category: FastingCategory.wajib,
      nameId: 'Puasa Qadha',
      nameEn: 'Qadha Fasting',
      shortDescId:
          "Mengganti puasa Ramadan yang ditinggalkan karena alasan syar'i (haid, sakit, atau safar).",
      shortDescEn:
          'Making up missed Ramadan fasts due to valid reasons (menstruation, illness, or travel).',
      detailDescId:
          "Puasa wajib untuk mengganti jumlah hari puasa Ramadan yang terlewat karena uzur syar'i seperti haid, nifas, sakit, atau bepergian jauh (safar).",
      detailDescEn:
          'Obligatory make-up fast for Ramadan days missed due to menstruation, illness, or travel. Track your remaining make-up days easily.',
      scheduleHintId: 'Fleksibel sesuai target hari hutang puasa',
      scheduleHintEn: 'Flexible according to remaining make-up days',
      niatLatin:
          "Nawaitu shauma ghadin 'an qadha'i fardhi syahri Ramadhana lillahi ta'ala.",
      hasDayTarget: true,
      defaultTargetDays: 7,
      isAutoScheduled: false,
      allowFlexibleTodayToggle: true,
    ),
    FastingTypeInfo(
      id: kafarat,
      category: FastingCategory.wajib,
      nameId: 'Puasa Kafarat',
      nameEn: 'Kafarat (Expiation) Fasting',
      shortDescId:
          'Puasa denda atau penebus atas pelanggaran tertentu (sumpah, ihram/haji, dll).',
      shortDescEn:
          'Expiation fasting for specific violations (broken oath, ihram/hajj rules, etc.).',
      detailDescId:
          'Puasa denda/penebus atas pelanggaran syariat tertentu, seperti 3 hari untuk melanggar sumpah, 10 hari untuk dam haji, atau 60 hari berturut-turut sesuai ketentuan fikih.',
      detailDescEn:
          'Expiation fast for specific vows or rulings (e.g., 3 days for a broken oath, 10 days for Hajj dam, or 60 consecutive days per jurisprudence).',
      scheduleHintId: 'Sesuai target kafarat (3 / 10 / 60 hari)',
      scheduleHintEn: 'Per expiation target (3 / 10 / 60 days)',
      niatLatin:
          "Nawaitu shauma ghadin li ada'i kaffarati fardhan lillahi ta'ala.",
      hasDayTarget: true,
      defaultTargetDays: 3,
      isAutoScheduled: false,
      allowFlexibleTodayToggle: true,
    ),

    // ── PUASA SUNNAH ─────────────────────────────────────────────────────────
    FastingTypeInfo(
      id: seninKamis,
      category: FastingCategory.sunnah,
      nameId: 'Puasa Senin & Kamis',
      nameEn: 'Monday & Thursday Fasting',
      shortDescId: 'Puasa sunnah rutin setiap hari Senin dan Kamis.',
      shortDescEn: 'Regular Sunnah fasting every Monday and Thursday.',
      detailDescId:
          'Puasa sunnah mingguan pada setiap hari Senin dan Kamis. Di luar hari Senin/Kamis, pencatatan makan dan minum berjalan normal.',
      detailDescEn:
          'Weekly Sunnah fast every Monday and Thursday. On other days, food and hydration logging remain unrestricted.',
      scheduleHintId: 'Otomatis setiap Senin & Kamis',
      scheduleHintEn: 'Automatic every Monday & Thursday',
      niatLatin:
          "Nawaitu shauma yaumil itsnaini / yaumil khamisi sunnatan lillahi ta'ala.",
      hasDayTarget: false,
      isAutoScheduled: true,
      allowFlexibleTodayToggle: true,
    ),
    FastingTypeInfo(
      id: ayyamulBidh,
      category: FastingCategory.sunnah,
      nameId: 'Puasa Ayyamul Bidh',
      nameEn: 'Ayyamul Bidh Fasting',
      shortDescId: 'Setiap tanggal 13, 14, dan 15 bulan Hijriah.',
      shortDescEn: 'On the 13th, 14th, and 15th of every Hijri month.',
      detailDescId:
          'Puasa sunnah pertengahan bulan Hijriah (13, 14, dan 15 setiap bulan, kecuali 13 Zulhijah yang merupakan Hari Tasyrik). Jadwal dihitung otomatis mengikuti kalender Hijriah.',
      detailDescEn:
          'Mid-lunar-month Sunnah fast on the 13th, 14th, and 15th of each Hijri month (excluding 13 Dhu al-Hijjah, a Day of Tashreeq).',
      scheduleHintId: 'Otomatis tgl 13, 14, 15 Hijriah',
      scheduleHintEn: 'Automatic on 13th, 14th, 15th Hijri',
      niatLatin:
          "Nawaitu shauma ayyamil bidhi sunnatan lillahi ta'ala.",
      hasDayTarget: true,
      defaultTargetDays: 3,
      isAutoScheduled: true,
      allowFlexibleTodayToggle: true,
    ),
    FastingTypeInfo(
      id: syawal,
      category: FastingCategory.sunnah,
      nameId: 'Puasa Syawal',
      nameEn: 'Shawwal Fasting',
      shortDescId: 'Enam hari di bulan Syawal.',
      shortDescEn: 'Six days of Sunnah fasting in Shawwal.',
      detailDescId:
          'Puasa sunnah enam hari di bulan Syawal (mulai 2 Syawal hingga akhir bulan, dapat berurutan atau terpisah).',
      detailDescEn:
          'Six days of Sunnah fasting during Shawwal (from 2 Shawwal onward, consecutive or separate).',
      scheduleHintId: 'Target 6 hari di bulan Syawal (mulai 2 Syawal)',
      scheduleHintEn: 'Target 6 days in Shawwal (from 2 Shawwal)',
      niatLatin:
          "Nawaitu shauma ghadin 'an sittatin min syawalin sunnatan lillahi ta'ala.",
      hasDayTarget: true,
      defaultTargetDays: 6,
      isAutoScheduled: false,
      allowFlexibleTodayToggle: true,
    ),
    FastingTypeInfo(
      id: arafah,
      category: FastingCategory.sunnah,
      nameId: 'Puasa Arafah',
      nameEn: 'Arafah Fasting',
      shortDescId: 'Tanggal 9 Zulhijah (bagi yang tidak berhaji).',
      shortDescEn: 'On 9 Dhu al-Hijjah (for non-pilgrims).',
      detailDescId:
          'Puasa sunnah utama pada tanggal 9 Zulhijah bagi umat Islam yang tidak sedang menunaikan ibadah haji.',
      detailDescEn:
          'Highly recommended Sunnah fast on the 9th of Dhu al-Hijjah for those not performing Hajj.',
      scheduleHintId: 'Otomatis tanggal 9 Zulhijah',
      scheduleHintEn: 'Automatic on 9 Dhu al-Hijjah',
      niatLatin:
          "Nawaitu shauma 'Arafata sunnatan lillahi ta'ala.",
      hasDayTarget: true,
      defaultTargetDays: 1,
      isAutoScheduled: true,
      allowFlexibleTodayToggle: true,
    ),
    FastingTypeInfo(
      id: tasuaAsyura,
      category: FastingCategory.sunnah,
      nameId: "Puasa Tasu'a & Asyura",
      nameEn: "Tasu'a & Ashura Fasting",
      shortDescId: 'Tanggal 9 dan 10 Muharram.',
      shortDescEn: 'On the 9th and 10th of Muharram.',
      detailDescId:
          "Puasa sunnah pada tanggal 9 Muharram (Tasu'a) dan 10 Muharram (Asyura). Jadwal aktif otomatis berdasarkan kalender Hijriah.",
      detailDescEn:
          "Sunnah fast on the 9th (Tasu'a) and 10th (Ashura) of Muharram, automatically scheduled by the Hijri calendar.",
      scheduleHintId: 'Otomatis tanggal 9 & 10 Muharram',
      scheduleHintEn: 'Automatic on 9th & 10th Muharram',
      niatLatin:
          "Nawaitu shauma tasu'a / 'asyura sunnatan lillahi ta'ala.",
      hasDayTarget: true,
      defaultTargetDays: 2,
      isAutoScheduled: true,
      allowFlexibleTodayToggle: true,
    ),
    FastingTypeInfo(
      id: daud,
      category: FastingCategory.sunnah,
      nameId: 'Puasa Daud',
      nameEn: 'Dawud (Alternate-Day) Fasting',
      shortDescId: 'Berpuasa selang-seling (sehari puasa, sehari berbuka).',
      shortDescEn: 'Alternate-day Sunnah fasting (one day fast, one day eat).',
      detailDescId:
          'Puasa sunnah dengan pola sehari berpuasa dan sehari berbuka secara bergantian. Jadwal dihitung otomatis dari tanggal mulai yang Anda pilih.',
      detailDescEn:
          'Sunnah fasting pattern alternating one day of fasting with one day of normal eating, calculated automatically from your chosen start date.',
      scheduleHintId: 'Otomatis selang-seling (1 hari puasa, 1 hari buka)',
      scheduleHintEn: 'Automatic alternate days (1 day fast, 1 day eat)',
      niatLatin: "Nawaitu shauma Dawuda sunnatan lillahi ta'ala.",
      hasDayTarget: false,
      isAutoScheduled: true,
      allowFlexibleTodayToggle: true,
    ),
    FastingTypeInfo(
      id: syabanHaram,
      category: FastingCategory.sunnah,
      nameId: "Puasa Sya'ban & Bulan Haram",
      nameEn: "Sha'ban & Sacred Months Fasting",
      shortDescId:
          "Puasa di bulan Sya'ban atau bulan haram (Zulkaidah, Zulhijah, Muharram, Rajab).",
      shortDescEn:
          "Fasting in Sha'ban or sacred months (Dhu al-Qi'dah, Dhu al-Hijjah, Muharram, Rajab).",
      detailDescId:
          "Puasa sunnah di bulan Sya'ban atau empat bulan haram (Rajab, Zulkaidah, Zulhijah kecuali Idul Adha & Hari Tasyrik, serta Muharram). Anda bisa menandai hari puasa secara fleksibel.",
      detailDescEn:
          "Sunnah fasting during Sha'ban or the four sacred months (Rajab, Dhu al-Qi'dah, Dhu al-Hijjah excluding Eid/Tashreeq, and Muharram). Toggle fasting days flexibly.",
      scheduleHintId: "Bulan Sya'ban, Rajab, Zulkaidah, Zulhijah, Muharram",
      scheduleHintEn: "Sha'ban, Rajab, Dhu al-Qi'dah, Dhu al-Hijjah, Muharram",
      niatLatin: "Nawaitu shauma ghadin sunnatan lillahi ta'ala.",
      hasDayTarget: false,
      isAutoScheduled: false,
      allowFlexibleTodayToggle: true,
    ),

    // ── PUASA KESEHATAN ──────────────────────────────────────────────────────
    FastingTypeInfo(
      id: intermittent,
      category: FastingCategory.health,
      nameId: 'Intermittent Fasting (IF)',
      nameEn: 'Intermittent Fasting (IF)',
      shortDescId: 'Puasa berbasis jendela makan (air putih tetap boleh).',
      shortDescEn: 'Time-restricted eating window (plain water allowed).',
      detailDescId:
          'Pola makan berbasis jendela waktu seperti 16:8 (puasa 16 jam, jendela makan 8 jam). Air putih dan minuman tanpa kalori tetap diperbolehkan saat jendela puasa.',
      detailDescEn:
          'Time-restricted eating such as 16:8 (16-hour fast, 8-hour eating window). Plain water and zero-calorie drinks remain allowed.',
      scheduleHintId: 'Setiap hari sesuai jam jendela makan',
      scheduleHintEn: 'Daily per eating window hours',
      allowFlexibleTodayToggle: false,
    ),
  ];

  static final Map<String, FastingTypeInfo> _byId = {
    for (final info in all) info.id: info,
  };

  static bool isValid(String mode) => _byId.containsKey(mode.trim().toLowerCase());

  static FastingTypeInfo getInfo(String mode) {
    final normalized = mode.trim().toLowerCase();
    return _byId[normalized] ?? _byId[none]!;
  }

  static List<FastingTypeInfo> get wajibModes =>
      all.where((m) => m.category == FastingCategory.wajib).toList();

  static List<FastingTypeInfo> get sunnahModes =>
      all.where((m) => m.category == FastingCategory.sunnah).toList();

  /// Cek apakah secara jadwal kalender (tanpa override user), tanggal [date] adalah hari puasa
  static bool isScheduledFastingDate(
    String mode,
    DateTime date, {
    DateTime? daudStartDate,
    int hijriDayOffset = 0,
  }) {
    final info = getInfo(mode);
    if (info.isNone) return false;
    if (info.isIntermittent) return true;

    final hijri = HijriDate.fromGregorian(date, dayOffset: hijriDayOffset);
    // Semua puasa syar'i dilarang pada hari raya & hari tasyrik
    if (hijri.isForbiddenFastingDay) return false;

    switch (info.id) {
      case ramadan:
      case qadha:
      case kafarat:
        // Aktif setiap hari (kecuali hari haram puasa) saat pengguna memilih mode ini;
        // pengguna dapat menandai udzur / libur hari ini kapan saja.
        return true;

      case seninKamis:
        return date.weekday == DateTime.monday ||
            date.weekday == DateTime.thursday;

      case ayyamulBidh:
        return hijri.day == 13 || hijri.day == 14 || hijri.day == 15;

      case syawal:
        // Di bulan Syawal (selain 1 Syawal), otomatis siap puasa;
        // di luar Syawal pengguna masih bisa mengaktifkan manual jika perlu.
        return hijri.month == 10 && hijri.day >= 2;

      case arafah:
        return hijri.month == 12 && hijri.day == 9;

      case tasuaAsyura:
        return hijri.month == 1 && (hijri.day == 9 || hijri.day == 10);

      case daud:
        final base = daudStartDate ?? date;
        final d0 = DateTime(base.year, base.month, base.day);
        final d1 = DateTime(date.year, date.month, date.day);
        final diffDays = d1.difference(d0).inDays;
        return diffDays.abs() % 2 == 0;

      case syabanHaram:
        return hijri.isSyabanOrHaramMonth;

      default:
        return false;
    }
  }

  /// Cari tanggal puasa berikutnya dalam 370 hari ke depan (untuk info jadwal di UI)
  static DateTime? findNextScheduledDate(
    String mode,
    DateTime fromDate, {
    DateTime? daudStartDate,
    int hijriDayOffset = 0,
    bool includeToday = false,
  }) {
    final info = getInfo(mode);
    if (info.isNone || info.isIntermittent) return null;

    final startOffset = includeToday ? 0 : 1;
    final baseDay = DateTime(fromDate.year, fromDate.month, fromDate.day);
    for (int i = startOffset; i <= 370; i++) {
      final candidate = baseDay.add(Duration(days: i));
      if (isScheduledFastingDate(
        mode,
        candidate,
        daudStartDate: daudStartDate,
        hijriDayOffset: hijriDayOffset,
      )) {
        return candidate;
      }
    }
    return null;
  }

  /// Label nama hari singkat dalam bahasa Indonesia / Inggris
  static String weekdayLabel(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return trPair('Senin', 'Monday');
      case DateTime.tuesday:
        return trPair('Selasa', 'Tuesday');
      case DateTime.wednesday:
        return trPair('Rabu', 'Wednesday');
      case DateTime.thursday:
        return trPair('Kamis', 'Thursday');
      case DateTime.friday:
        return trPair('Jumat', 'Friday');
      case DateTime.saturday:
        return trPair('Sabtu', 'Saturday');
      case DateTime.sunday:
        return trPair('Minggu', 'Sunday');
      default:
        return '';
    }
  }
}
