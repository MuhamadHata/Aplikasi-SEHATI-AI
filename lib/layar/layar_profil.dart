import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../inti/tema/design_tokens.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'dart:io';
import 'package:provider/provider.dart';
import '../../inti/tema/ikon_mapper.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../inti/layanan/layanan_autentikasi.dart';
import '../inti/layanan/layanan_optimasi_baterai.dart';
import '../inti/layanan/layanan_notifikasi.dart';
import '../penyedia/penyedia_aktivitas.dart';
import '../penyedia/penyedia_tema.dart';
import '../komponen/progres_lingkaran.dart';
import '../komponen/dialog_panduan_pengguna.dart';
import '../komponen/pemilih_bahasa_radio.dart';
import '../komponen/kartu_streak_dan_pamer.dart';
import '../komponen/sheet_mode_puasa.dart';
import '../inti/l10n/app_l10n.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notif = true;

  @override
  void initState() {
    super.initState();
    _loadNotifPref();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ActivityProvider>().loadProfile();
    });
  }

  Future<void> _loadNotifPref() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _notif = prefs.getBool('pref_daily_notif_enabled') ?? true;
      });
    }
  }

  Future<void> _toggleNotif(bool val) async {
    setState(() => _notif = val);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pref_daily_notif_enabled', val);
    if (!val) {
      await NotificationService().cancelAllScheduledReminders();
      return;
    }
    if (mounted) {
      await NotificationService().requestPermission();
      if (!mounted) return;
      final ap = context.read<ActivityProvider>();
      await NotificationService().evaluateAndSchedule(
        ap.waterGlasses,
        ap.waterTarget,
        ap.caloriesBurned,
        caloriesConsumed: ap.calorieConsumed,
        steps: ap.steps,
        stepTarget: ap.stepTarget,
        sleepLoggedToday: ap.todaySleepRecord != null,
        streakDays: ap.healthStreak.currentStreak,
        forceReschedule: true,
        fastingMode: ap.fastingMode,
        isFastingDayToday: ap.isFastingDayToday,
        ramadanIftarMinute: ap.ramadanIftarMinute,
        ramadanSuhoorEndMinute: ap.ramadanSuhoorEndMinute,
        ifEatStartMinute: ap.ifEatStartMinute,
        ifEatEndMinute: ap.ifEatEndMinute,
      );
    }
  }

  Future<void> _pickImage() async {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;

    final croppedFile = await ImageCropper().cropImage(
      sourcePath: pickedFile.path,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      compressQuality: 90,
      maxWidth: 512,
      maxHeight: 512,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: tr('Atur Ukuran Foto'),
          toolbarColor: primaryColor,
          toolbarWidgetColor: Colors.white,
          backgroundColor: Colors.black,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
          showCropGrid: true,
        ),
        IOSUiSettings(
          title: tr('Atur Ukuran Foto'),
          aspectRatioLockEnabled: true,
        ),
      ],
    );

    if (croppedFile == null) return;
    if (!mounted) return;

    final file = File(croppedFile.path);
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      final path = '${user.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';
      await Supabase.instance.client.storage.from('avatars').upload(
          path, file,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: true));
      final url = Supabase.instance.client.storage
          .from('avatars')
          .getPublicUrl(path);
      if (!mounted) return;
      await context.read<ActivityProvider>().updateProfile(photoUrl: url);
    }
  }

  void _showEditProfile() {
    final provider = context.read<ActivityProvider>();
    final nameCtrl = TextEditingController(text: provider.userName);
    final wCtrl = TextEditingController(text: provider.weight.toString());
    final hCtrl = TextEditingController(text: provider.heightCm.toString());
    final aCtrl = TextEditingController(text: provider.age.toString());
    String selectedGender = provider.gender;
    String smokingStatus = provider.smokingStatus;

    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom +
                MediaQuery.of(context).padding.bottom +
                20,
            left: 20,
            right: 20,
            top: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('Edit Profil'),
                style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.titleLarge?.color)),
            const SizedBox(height: 16),
            TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                    labelText: context.tr('Nama Lengkap'),
                    labelStyle: TextStyle(
                        color: Theme.of(context).textTheme.bodySmall?.color)),
                style: TextStyle(
                    color: Theme.of(context).textTheme.bodyLarge?.color),
                keyboardType: TextInputType.text),
            const SizedBox(height: 12),
            TextField(
                controller: hCtrl,
                decoration: InputDecoration(
                    labelText: context.tr('Tinggi Badan (cm)'),
                    labelStyle: TextStyle(
                        color: Theme.of(context).textTheme.bodySmall?.color)),
                style: TextStyle(
                    color: Theme.of(context).textTheme.bodyLarge?.color),
                keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            TextField(
                controller: wCtrl,
                decoration: InputDecoration(
                    labelText: context.tr('Berat Badan (kg)'),
                    labelStyle: TextStyle(
                        color: Theme.of(context).textTheme.bodySmall?.color)),
                style: TextStyle(
                    color: Theme.of(context).textTheme.bodyLarge?.color),
                keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            TextField(
                controller: aCtrl,
                decoration: InputDecoration(
                    labelText: context.tr('Usia (Tahun)'),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.cake_outlined, size: 20),
                      tooltip: context.tr('Hitung Usia dari Tanggal Lahir'),
                      onPressed: () async {
                        final now = DateTime.now();
                        final currentAge = int.tryParse(aCtrl.text) ?? 25;
                        final initialYear = (now.year - currentAge).clamp(1910, now.year);
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime(initialYear, now.month, now.day),
                          firstDate: DateTime(1910),
                          lastDate: now,
                          helpText: tr('PILIH TANGGAL LAHIR (ULANG TAHUN)'),
                          confirmText: tr('PILIH'),
                          cancelText: tr('BATAL'),
                        );
                        if (picked != null) {
                          int age = now.year - picked.year;
                          if (now.month < picked.month ||
                              (now.month == picked.month &&
                                  now.day < picked.day)) {
                            age--;
                          }
                          aCtrl.text = age.toString();
                        }
                      },
                    ),
                    labelStyle: TextStyle(
                        color: Theme.of(context).textTheme.bodySmall?.color)),
                style: TextStyle(
                    color: Theme.of(context).textTheme.bodyLarge?.color),
                keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selectedGender,
              decoration: InputDecoration(
                  labelText: context.tr('Jenis Kelamin'),
                  labelStyle: TextStyle(
                      color: Theme.of(context).textTheme.bodySmall?.color)),
              dropdownColor:
                  Theme.of(context).colorScheme.surfaceContainerHighest,
              style: TextStyle(
                  color: Theme.of(context).textTheme.bodyLarge?.color),
              items: ['Pria', 'Wanita'].map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(context.tr(value)),
                );
              }).toList(),
              onChanged: (newValue) {
                if (newValue != null) selectedGender = newValue;
              },
            ),
            const SizedBox(height: 12),
            StatefulBuilder(builder: (ctx, setSt) {
              return DropdownButtonFormField<String>(
                initialValue: smokingStatus,
                decoration: InputDecoration(
                  labelText: ctx.tr('Status Merokok'),
                ),
                items: [
                  DropdownMenuItem(
                    value: ActivityProvider.smokingStatusNone,
                    child: Text(ctx.tr('Tidak merokok')),
                  ),
                  DropdownMenuItem(
                    value: ActivityProvider.smokingStatusActive,
                    child: Text(ctx.tr('Merokok')),
                  ),
                  DropdownMenuItem(
                    value: ActivityProvider.smokingStatusPassive,
                    child: Text(ctx.tr('Sering terpapar asap rokok dari orang lain')),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setSt(() => smokingStatus = value);
                },
              );
            }),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () async {
                  final name = nameCtrl.text;
                  final h = double.tryParse(hCtrl.text) ?? provider.heightCm;
                  final w = double.tryParse(wCtrl.text) ?? provider.weight;
                  final a = int.tryParse(aCtrl.text) ?? provider.age;

                  await context.read<ActivityProvider>().updateProfile(
                        name: name,
                        height: h,
                        weight: w,
                        age: a,
                        gender: selectedGender,
                        smokingStatus: smokingStatus,
                      );

                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                },
                child: const TrText('Simpan',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showSleepLogger() {
    // Default: tidur 22:00, bangun 05:30
    int bedtimeMin = 22 * 60;
    int wakeMin = 5 * 60 + 30;

    String fmt(int totalMin) {
      final h = (totalMin ~/ 60).toString().padLeft(2, '0');
      final m = (totalMin % 60).toString().padLeft(2, '0');
      return '$h:$m';
    }

    double calcDur(int bed, int wake) {
      if (wake > bed) return (wake - bed) / 60.0;
      return ((1440 - bed) + wake) / 60.0;
    }

    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx2, setSt) {
        final dur = calcDur(bedtimeMin, wakeMin);
        final durH = (dur).floor();
        final durM = ((dur - durH) * 60).round();
        final isOk = dur >= 7;

        return Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx2).viewInsets.bottom +
                  MediaQuery.of(ctx2).padding.bottom +
                  16,
              left: 20,
              right: 20,
              top: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TrText('Catat Jam Tidur',
                  enText: 'Log Sleep Time',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                ctx2.trPair('Tekan jam untuk memilih waktu tidur & bangun',
                    'Tap the clock to choose bedtime & wake time'),
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(ctx2).textTheme.bodySmall?.color),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        final h = bedtimeMin ~/ 60;
                        final m = bedtimeMin % 60;
                        final t = await showTimePicker(
                          context: ctx2,
                          initialTime: TimeOfDay(hour: h, minute: m),
                          helpText: trPair('Jam Tidur', 'Bedtime'),
                        );
                        if (t != null) {
                          setSt(() => bedtimeMin = t.hour * 60 + t.minute);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(ctx2)
                              .colorScheme
                              .primary
                              .withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Theme.of(ctx2).colorScheme.primary,
                              width: 1.5),
                        ),
                        child: Column(
                          children: [
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.bedtime_outlined, size: 14),
                                SizedBox(width: 4),
                                TrText('Jam Tidur',
                                    enText: 'Bedtime',
                                    style: TextStyle(
                                        fontSize: 12, fontWeight: FontWeight.w600)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(fmt(bedtimeMin),
                                style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    fontFamily: 'Poppins',
                                    color:
                                        Theme.of(ctx2).colorScheme.primary)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Icon(Icons.arrow_forward, size: 20),
                  const SizedBox(width: 16),
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        final h = wakeMin ~/ 60;
                        final m = wakeMin % 60;
                        final t = await showTimePicker(
                          context: ctx2,
                          initialTime: TimeOfDay(hour: h, minute: m),
                          helpText: trPair('Jam Bangun', 'Wake Time'),
                        );
                        if (t != null) {
                          setSt(() => wakeMin = t.hour * 60 + t.minute);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: const Color(0xFF10B981), width: 1.5),
                        ),
                        child: Column(
                          children: [
                            const TrText('Jam Bangun',
                                enText: 'Wake Time',
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 6),
                            Text(fmt(wakeMin),
                                style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    fontFamily: 'Poppins',
                                    color: Color(0xFF10B981))),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Duration badge
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: (isOk ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(
                        color: isOk
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444)),
                  ),
                  child: Text(
                    isOk
                        ? (ctx2.isEn
                            ? '⭐ ${durH}h ${durM}m — Enough Sleep!'
                            : '⭐ ${durH}j ${durM}m — Tidur Cukup!')
                        : (ctx2.isEn
                            ? '⚠️ ${durH}h ${durM}m — Less than 7 hours'
                            : '⚠️ ${durH}j ${durM}m — Kurang dari 7 jam'),
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: isOk
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor:
                          Theme.of(ctx2).colorScheme.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8))),
                  onPressed: () async {
                    await context
                        .read<ActivityProvider>()
                        .addSleepRecord(bedtimeMin, wakeMin);
                    if (ctx2.mounted) Navigator.pop(ctx2);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(trPair(
                              '✅ Tidur ${durH}j ${durM}m berhasil dicatat!',
                              '✅ Sleep ${durH}h ${durM}m logged!')),
                          backgroundColor: const Color(0xFF10B981),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    }
                  },
                  child: const TrText('Simpan Jam Tidur',
                      enText: 'Save Sleep Time',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ActivityProvider>();
    final userName = provider.userName;
    final photoUrl = provider.photoUrl;
    final weight = provider.weight;
    final heightCm = provider.heightCm;
    final age = provider.age;
    final gender = provider.gender;
    final bmi = provider.bmi;

    // Weekly calories: computed from realtime provider data (Firestore streams + local prefs).
    String ymd(DateTime d) {
      final yyyy = d.year.toString().padLeft(4, '0');
      final mm = d.month.toString().padLeft(2, '0');
      final dd = d.day.toString().padLeft(2, '0');
      return '$yyyy-$mm-$dd';
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final byDate = <String, double>{
      for (final s in provider.dailySummaries)
        s.date: s.caloriesConsumed.toDouble(),
    };

    final weeklyData = List<double>.generate(7, (i) {
      final d = monday.add(Duration(days: i));
      final key = ymd(d);
      if (d == today) return provider.calorieConsumed.toDouble();
      return byDate[key] ?? 0.0;
    });

    final weekDays = context.isEn
        ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
        : const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final maxVal = math.max(weeklyData.reduce(math.max), 1.0);
    final todayIndex = today.weekday - 1; // Sen=0 ... Min=6

    final double idealWeight = gender == 'Pria'
        ? (heightCm - 100) - ((heightCm - 100) * 0.1)
        : (heightCm - 100) - ((heightCm - 100) * 0.15);
    final double weightProgress =
        weight <= 0 ? 0.0 : (idealWeight / weight).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        onRefresh: () => context.read<ActivityProvider>().refresh(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.2),
                    Theme.of(context).scaffoldBackgroundColor
                  ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                ),
                padding: EdgeInsets.fromLTRB(
                  20,
                  MediaQuery.paddingOf(context).top + 16,
                  20,
                  24,
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Avatar with camera/edit badge
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            GestureDetector(
                              onTap: _pickImage,
                              child: Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                      colors: Theme.of(context)
                                              .extension<AppThemeExtension>()
                                              ?.gradientPrimary ??
                                          AppColors.gradientPrimary),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: 0.25),
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withValues(alpha: 0.18),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                  image: photoUrl != null
                                      ? DecorationImage(
                                          image: NetworkImage(photoUrl),
                                          fit: BoxFit.cover)
                                      : null,
                                ),
                                child: photoUrl == null
                                    ? const Center(
                                        child: Icon(Icons.person_rounded,
                                            size: 38, color: Colors.white))
                                    : null,
                              ),
                            ),
                            Positioned(
                              bottom: -2,
                              right: -2,
                              child: GestureDetector(
                                onTap: _pickImage,
                                child: Container(
                                  padding: const EdgeInsets.all(4.5),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Theme.of(context).scaffoldBackgroundColor,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 11,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        // Name and Badges (Email removed as requested)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      userName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.color,
                                        fontFamily: 'Poppins',
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                  if (provider.mbti != null &&
                                      provider.mbti!.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () => Navigator.pushNamed(
                                          context, '/tes-mbti'),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2.5),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                              Theme.of(context)
                                                  .colorScheme
                                                  .secondary,
                                            ],
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Text('🧠 ',
                                                style:
                                                    TextStyle(fontSize: 9)),
                                            Text(
                                              provider.mbti!.toUpperCase(),
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                fontFamily: 'Poppins',
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _BadgeChip(
                                      label: context.trPair(
                                          '🥗 Diet Aktif', '🥗 Active Diet'),
                                      color: Theme.of(context)
                                              .extension<AppThemeExtension>()
                                              ?.success ??
                                          AppColors.success),
                                  GestureDetector(
                                    onTap: () => HealthShowcaseShareModal.show(
                                        context, provider),
                                    child: _BadgeChip(
                                      label: provider.healthStreak.isFlameLit
                                          ? context.trPair(
                                              '🔥 Streak ${provider.healthStreak.currentStreak} Hari',
                                              '🔥 ${provider.healthStreak.currentStreak}-Day Streak')
                                          : provider.healthStreak.currentStreak >
                                                  0
                                              ? context.trPair(
                                                  '🔥 ${provider.healthStreak.currentStreak}/7 Hari Streak',
                                                  '🔥 ${provider.healthStreak.currentStreak}/7 Streak')
                                              : context.trPair(
                                                  '🔥 Mulai Streak',
                                                  '🔥 Start Streak'),
                                      color: Color(provider
                                          .healthStreak.currentTier.primaryHex),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // BRIN Logo & Edit Button
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Theme.of(context)
                                      .dividerColor
                                      .withValues(alpha: 0.12),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Image.asset(
                                'assets/images/logo_brin.webp',
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _showEditProfile,
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 7),
                                  decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: Theme.of(context)
                                              .dividerColor
                                              .withValues(alpha: 0.12))),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.edit_outlined,
                                        size: 13,
                                        color: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.color,
                                      ),
                                      const SizedBox(width: 4),
                                      Text('Edit',
                                          style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: Theme.of(context)
                                                  .textTheme
                                                  .bodyLarge
                                                  ?.color)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                  delegate: SliverChildListDelegate([
                StreakOverviewCard(
                  streak: provider.healthStreak,
                  onShowcasePressed: () =>
                      HealthShowcaseShareModal.show(context, provider),
                ),
                const SizedBox(height: 18),
                // Body stats (Compact, balanced 2x2 grid)
                Row(children: [
                  _BodyStatCard(
                    label: context.trPair('Tinggi', 'Height'),
                    value: '$heightCm',
                    unit: 'cm',
                    emoji: '📏',
                    icon: Icons.straighten_rounded,
                    color: AppColors.primary,
                    onTap: _showEditProfile,
                  ),
                  const SizedBox(width: 10),
                  _BodyStatCard(
                    label: context.trPair('Berat', 'Weight'),
                    value: '$weight',
                    unit: 'kg',
                    emoji: '⚖️',
                    icon: Icons.monitor_weight_outlined,
                    color: AppColors.primary,
                    onTap: _showEditProfile,
                  ),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  _BodyStatCard(
                    label: context.trPair('Usia', 'Age'),
                    value: '$age',
                    unit: context.trPair('thn', 'yrs'),
                    emoji: '🎂',
                    icon: Icons.cake_outlined,
                    color: AppColors.warning,
                    onTap: _showEditProfile,
                  ),
                  const SizedBox(width: 10),
                  _BodyStatCard(
                    label: context.trPair('Gender', 'Gender'),
                    value: context.tr(gender),
                    unit: '',
                    emoji: gender == 'Pria' ? '👨' : '👩',
                    icon: gender == 'Pria'
                        ? Icons.male_rounded
                        : Icons.female_rounded,
                    color: AppColors.primary,
                    onTap: _showEditProfile,
                  ),
                ]),
                const SizedBox(height: 20),
                // BMI
                _SectionTitle(context.trPair('Indeks Massa Tubuh', 'Body Mass Index')),
                Container(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: Theme.of(context)
                                  .extension<AppThemeExtension>()
                                  ?.gradientCard ??
                              AppColors.gradientCard),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Theme.of(context)
                              .dividerColor
                              .withValues(alpha: 0.1))),
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      RingProgress(
                          size: 110,
                          progress: (bmi - 14) / (36 - 14),
                          color: bmi < 18.5
                              ? (Theme.of(context)
                                      .extension<AppThemeExtension>()
                                      ?.info ??
                                  AppColors.info)
                              : bmi < 25
                                  ? (Theme.of(context)
                                          .extension<AppThemeExtension>()
                                          ?.success ??
                                      AppColors.success)
                                  : bmi < 30
                                      ? (Theme.of(context)
                                              .extension<AppThemeExtension>()
                                              ?.warning ??
                                          AppColors.warning)
                                      : Theme.of(context).colorScheme.secondary,
                          strokeWidth: 12,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(bmi.toStringAsFixed(1),
                                  style: TextStyle(
                                      fontSize: 23,
                                      fontWeight: FontWeight.w700,
                                      color: bmi < 18.5
                                          ? (Theme.of(context)
                                                  .extension<
                                                      AppThemeExtension>()
                                                  ?.info ??
                                              AppColors.info)
                                          : bmi < 25
                                              ? (Theme.of(context)
                                                      .extension<
                                                          AppThemeExtension>()
                                                      ?.success ??
                                                  AppColors.success)
                                              : bmi < 30
                                                  ? (Theme.of(context)
                                                          .extension<
                                                              AppThemeExtension>()
                                                          ?.warning ??
                                                      AppColors.warning)
                                                  : Theme.of(context)
                                                      .colorScheme
                                                      .secondary,
                                      fontFamily: 'Poppins')),
                              Text('BMI',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.color)),
                            ],
                          )),
                      const SizedBox(width: 20),
                      Expanded(
                          child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                  color: bmi < 18.5
                                      ? (Theme.of(context)
                                              .extension<AppThemeExtension>()
                                              ?.info ??
                                          AppColors.info)
                                      : bmi < 25
                                          ? (Theme.of(context)
                                                  .extension<
                                                      AppThemeExtension>()
                                                  ?.success ??
                                              AppColors.success)
                                          : bmi < 30
                                              ? (Theme.of(context)
                                                      .extension<
                                                          AppThemeExtension>()
                                                      ?.warning ??
                                                  AppColors.warning)
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .secondary,
                                  shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                  bmi < 18.5
                                      ? 'Underweight'
                                      : bmi < 25
                                          ? 'Normal'
                                          : bmi < 30
                                              ? 'Overweight'
                                              : 'Obese',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w700,
                                    color: bmi < 18.5
                                        ? (Theme.of(context)
                                                .extension<AppThemeExtension>()
                                                ?.info ??
                                            AppColors.info)
                                        : bmi < 25
                                            ? (Theme.of(context)
                                                    .extension<
                                                        AppThemeExtension>()
                                                    ?.success ??
                                                AppColors.success)
                                            : bmi < 30
                                                ? (Theme.of(context)
                                                        .extension<
                                                            AppThemeExtension>()
                                                        ?.warning ??
                                                    AppColors.warning)
                                                : Theme.of(context)
                                                    .colorScheme
                                                    .secondary,
                                    fontFamily: 'Poppins')),
                            ),
                          ]),
                          const SizedBox(height: 10),
                          _BmiRange(
                              label: context.trPair('Kurang', 'Underweight'),
                              range: '< 18.5',
                              color: Theme.of(context)
                                      .extension<AppThemeExtension>()
                                      ?.info ??
                                  AppColors.info),
                          _BmiRange(
                              label: 'Normal',
                              range: '18.5 – 24.9',
                              color: Theme.of(context)
                                      .extension<AppThemeExtension>()
                                      ?.success ??
                                  AppColors.success),
                          _BmiRange(
                              label: context.trPair('Lebih', 'Overweight'),
                              range: '25 – 29.9',
                              color: Theme.of(context)
                                      .extension<AppThemeExtension>()
                                      ?.warning ??
                                  AppColors.warning),
                          _BmiRange(
                              label: 'Obese',
                              range: '≥ 30',
                              color: Theme.of(context).colorScheme.secondary),
                        ],
                      )),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Health Score Card
                const _SectionTitle('Health Score'),
                const _HealthScoreCard(),
                const SizedBox(height: 20),

                // Sleep Logger Card
                _SectionTitle(context.trPair('Catat Jam Tidur', 'Sleep Log')),
                _SleepLogCard(onLog: _showSleepLogger),
                const SizedBox(height: 20),

                // Weekly chart
                _SectionTitle(context.trPair('Kalori Mingguan', 'Weekly Calories')),
                Container(
                  decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Theme.of(context)
                              .dividerColor
                              .withValues(alpha: 0.08)),
                      boxShadow: Theme.of(context).brightness == Brightness.dark
                          ? []
                          : [
                              const BoxShadow(
                                color: Color(0x0A000000),
                                blurRadius: 12,
                                offset: Offset(0, 3),
                              ),
                            ]),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Chart header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            context.trPair(
                                'Avg ${(weeklyData.reduce((a, b) => a + b) / 7).round()} kkal/hari',
                                'Avg ${(weeklyData.reduce((a, b) => a + b) / 7).round()} kcal/day'),
                            style: TextStyle(
                              fontSize: 12,
                              color:
                                  Theme.of(context).textTheme.labelSmall?.color,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Row(children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: AppColors.gradientPrimary,
                                ),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(context.trPair('Hari ini', 'Today'),
                                style: TextStyle(
                                    fontSize: 11,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w600)),
                          ]),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 200,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final safeMax = math.max(maxVal, 100.0);
                            final chartMax = safeMax * 1.3;
                            final yInterval = math.max(
                                (chartMax / 3).ceilToDouble(), 50.0);
                            final rodWidth =
                                ((constraints.maxWidth - 46) / 14)
                                    .clamp(12.0, 22.0);
                            return BarChart(
                              BarChartData(
                                alignment: BarChartAlignment.spaceAround,
                                maxY: chartMax,
                                minY: 0,
                                barGroups: List.generate(7, (i) {
                                  final val = weeklyData[i];
                                  final isToday = i == todayIndex;
                                  final isDark = Theme.of(context).brightness ==
                                      Brightness.dark;
                                  return BarChartGroupData(
                                    x: i,
                                    barRods: [
                                      BarChartRodData(
                                        toY: val,
                                        gradient: LinearGradient(
                                          colors: isToday
                                              ? AppColors.gradientPrimary
                                              : isDark
                                                  ? [
                                                      const Color(0xFF334155),
                                                      const Color(0xFF475569)
                                                    ]
                                                  : [
                                                      const Color(0xFFCBD5E1),
                                                      const Color(0xFFE2E8F0)
                                                    ],
                                          begin: Alignment.bottomCenter,
                                          end: Alignment.topCenter,
                                        ),
                                        width: rodWidth,
                                        borderRadius:
                                            const BorderRadius.vertical(
                                          top: Radius.circular(7),
                                          bottom: Radius.circular(3),
                                        ),
                                        backDrawRodData:
                                            BackgroundBarChartRodData(
                                          show: true,
                                          toY: chartMax,
                                          color: Theme.of(context)
                                              .dividerColor
                                              .withValues(alpha: 0.06),
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                                titlesData: FlTitlesData(
                                  show: true,
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 30,
                                      interval: 1,
                                      getTitlesWidget: (value, meta) {
                                        if ((value - value.roundToDouble())
                                                .abs() >
                                            0.01) {
                                          return const SizedBox.shrink();
                                        }
                                        final i = value.round();
                                        if (i < 0 || i >= weekDays.length) {
                                          return const SizedBox.shrink();
                                        }
                                        final isToday = i == todayIndex;
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(top: 6),
                                          child: Text(
                                            weekDays[i],
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: isToday
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: isToday
                                                  ? Theme.of(context)
                                                      .colorScheme
                                                      .primary
                                                  : Theme.of(context)
                                                      .textTheme
                                                      .labelSmall
                                                      ?.color,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 40,
                                      interval: yInterval,
                                      getTitlesWidget: (value, meta) {
                                        if (value <= 0 ||
                                            value >= meta.max * 0.94) {
                                          return const SizedBox.shrink();
                                        }
                                        return Align(
                                          alignment: Alignment.centerRight,
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                                right: 6),
                                            child: Text(
                                              value >= 1000
                                                  ? '${(value / 1000).toStringAsFixed(1)}k'
                                                  : value.round().toString(),
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w500,
                                                color: Theme.of(context)
                                                    .textTheme
                                                    .labelSmall
                                                    ?.color,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  topTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  rightTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                ),
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: false,
                                  horizontalInterval: yInterval,
                                  getDrawingHorizontalLine: (value) => FlLine(
                                    color: Theme.of(context)
                                        .dividerColor
                                        .withValues(alpha: 0.12),
                                    strokeWidth: 1,
                                    dashArray: [4, 4],
                                  ),
                                ),
                                borderData: FlBorderData(show: false),
                                barTouchData: BarTouchData(
                                  enabled: true,
                                  touchTooltipData: BarTouchTooltipData(
                                    fitInsideHorizontally: true,
                                    fitInsideVertically: true,
                                    getTooltipColor: (_) =>
                                        Theme.of(context).colorScheme.primary,
                                    tooltipRoundedRadius: 8,
                                    tooltipPadding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    getTooltipItem:
                                        (group, groupIndex, rod, rodIndex) {
                                      return BarTooltipItem(
                                        '${rod.toY.round()}\n${trPair('kkal', 'kcal')}',
                                        const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                          fontFamily: 'Poppins',
                                          height: 1.4,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              duration: const Duration(milliseconds: 600),
                              curve: Curves.easeInOutCubic,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Goals
                _SectionTitle(context.trPair('Target Kesehatan', 'Health Goals')),
                _GoalItem(
                    label: context.trPair('Berat Badan Ideal', 'Ideal Body Weight'),
                    sublabel: context.trPair('Target ${idealWeight.round()} kg', 'Target ${idealWeight.round()} kg'),
                    emoji: '⚖️',
                    value: '${idealWeight.round()} kg',
                    progress: weightProgress,
                    color: Theme.of(context).colorScheme.primary,
                    showValueAsSuffix: true),
                const SizedBox(height: 10),
                // ── Langkah Harian (Interaktif) ──
                Builder(builder: (ctx) {
                  final ap = ctx.watch<ActivityProvider>();
                  final stepsDone = ap.steps;
                  final stepGoal = ap.stepTarget;
                  final stepPct = (stepsDone / stepGoal).clamp(0.0, 1.0);
                  return GestureDetector(
                    onTap: () async {
                      final ctrl = TextEditingController(text: '$stepGoal');
                      final result = await showDialog<int>(
                        context: ctx,
                        builder: (_) => AlertDialog(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          title: const TrText('Target Langkah Harian',
                              enText: 'Daily Step Goal',
                              style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w700)),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const TrText('Masukkan target langkah per hari:',
                                  enText: 'Enter daily step target:',
                                  style: TextStyle(
                                      fontFamily: 'Poppins', fontSize: 13)),
                              const SizedBox(height: 12),
                              TextField(
                                controller: ctrl,
                                keyboardType: TextInputType.number,
                                autofocus: true,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  hintText: trPair('Contoh: 10000', 'Example: 10000'),
                                  suffixText: trPair('langkah', 'steps'),
                                ),
                                style: const TextStyle(fontFamily: 'Poppins'),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [2000, 5000, 7000, 10000]
                                    .map(
                                      (v) => ActionChip(
                                        label: Text('${v ~/ 1000}K',
                                            style: const TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 12)),
                                        onPressed: () => ctrl.text = '$v',
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const TrText('Batal'),
                            ),
                            FilledButton(
                              onPressed: () {
                                final v = int.tryParse(ctrl.text);
                                if (v != null) Navigator.pop(ctx, v);
                              },
                              child: const TrText('Simpan'),
                            ),
                          ],
                        ),
                      );
                      if (result != null && ctx.mounted) {
                        await ctx
                            .read<ActivityProvider>()
                            .updateStepTarget(result);
                      }
                    },
                    child: _GoalItem(
                        label: ctx.trPair('Langkah Harian', 'Daily Steps'),
                        sublabel: ctx.trPair(
                            'Target $stepGoal langkah • Ketuk untuk ubah',
                            'Target $stepGoal steps • Tap to change'),
                        emoji: '👟',
                        value: '$stepsDone / $stepGoal',
                        progress: stepPct,
                        color: Theme.of(ctx)
                                .extension<AppThemeExtension>()
                                ?.success ??
                            AppColors.success),
                  );
                }),
                const SizedBox(height: 10),
                // ── Konsumsi Air (Interaktif) ──
                Builder(builder: (ctx) {
                  final ap = ctx.watch<ActivityProvider>();
                  final waterDone = ap.waterGlasses;
                  final waterGoal = ap.waterTarget;
                  final waterPct = (waterDone / waterGoal).clamp(0.0, 1.0);
                  return GestureDetector(
                    onTap: () async {
                      final ctrl = TextEditingController(text: '$waterGoal');
                      final result = await showDialog<int>(
                        context: ctx,
                        builder: (_) => AlertDialog(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          title: const TrText('Target Konsumsi Air',
                              enText: 'Daily Water Target',
                              style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w700)),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const TrText('Masukkan target gelas air per hari:',
                                  enText: 'Enter daily water glass target:',
                                  style: TextStyle(
                                      fontFamily: 'Poppins', fontSize: 13)),
                              const SizedBox(height: 12),
                              TextField(
                                controller: ctrl,
                                keyboardType: TextInputType.number,
                                autofocus: true,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  hintText: trPair('Contoh: 8', 'Example: 8'),
                                  suffixText: trPair('gelas', 'glasses'),
                                ),
                                style: const TextStyle(fontFamily: 'Poppins'),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: [6, 8, 10, 12]
                                    .map(
                                      (v) => ActionChip(
                                        label: Text(
                                            trPair('$v gelas', '$v glasses'),
                                            style: const TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 12)),
                                        onPressed: () => ctrl.text = '$v',
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const TrText('Batal'),
                            ),
                            FilledButton(
                              onPressed: () {
                                final v = int.tryParse(ctrl.text);
                                if (v != null) Navigator.pop(ctx, v);
                              },
                              child: const TrText('Simpan'),
                            ),
                          ],
                        ),
                      );
                      if (result != null && ctx.mounted) {
                        await ctx
                            .read<ActivityProvider>()
                            .updateWaterTarget(result);
                      }
                    },
                    child: _GoalItem(
                        label: ctx.trPair('Konsumsi Air', 'Water Intake'),
                        sublabel: ctx.trPair(
                            'Target $waterGoal gelas • Ketuk untuk ubah',
                            'Target $waterGoal glasses • Tap to change'),
                        emoji: '💧',
                        value: ctx.trPair(
                            '$waterDone / $waterGoal gelas',
                            '$waterDone / $waterGoal glasses'),
                        progress: waterPct,
                        color: Theme.of(ctx)
                                .extension<AppThemeExtension>()
                                ?.info ??
                            AppColors.info),
                  );
                }),
                const SizedBox(height: 20),

                // Settings
                _SectionTitle(context.tr('Pengaturan')),
                const LanguageRadioCard(),
                const SizedBox(height: 8),
                _SettingSwitch(
                    icon: '🔔',
                    label: context.tr('Notifikasi Harian'),
                    value: _notif,
                    onChanged: _toggleNotif),
                const SizedBox(height: 8),
                _SettingSwitch(
                    icon: '🌙',
                    label: context.tr('Mode Gelap'),
                    value: context.watch<ThemeProvider>().isDarkMode,
                    onChanged: (v) =>
                        context.read<ThemeProvider>().toggleTheme(v)),
                const SizedBox(height: 8),
                _SettingAction(
                  icon: '⚡',
                  label: context.tr('Proteksi Langkah & Baterai'),
                  valueText: context.tr('Anti-Kill OS'),
                  onTap: () => BatteryOptimizationService.showOptimizationDialog(context),
                ),
                const SizedBox(height: 8),
                _SettingAction(
                  icon: '🌙',
                  label: context.tr('Mode Puasa'),
                  valueText: _fastingModeLabel(
                    context.watch<ActivityProvider>(),
                    isEn: context.isEn,
                  ),
                  onTap: () => showFastingModeSheet(context),
                ),
                const SizedBox(height: 8),
                _SettingAction(
                  icon: '🧠',
                  label: context.tr('Tipe Kepribadian (MBTI)'),
                  valueText: context.watch<ActivityProvider>().mbti ?? context.tr('Belum Tes'),
                  onTap: () => Navigator.pushNamed(context, '/tes-mbti'),
                ),
                if (context.watch<ActivityProvider>().gender == 'Wanita') ...[
                  const SizedBox(height: 8),
                  _SettingAction(
                    icon: '🌸',
                    label: context.tr('Kalender Kehamilan & Menstruasi'),
                    valueText: context.watch<ActivityProvider>().isPregnancyConfigured
                        ? context.tr('Aktif')
                        : context.tr('Atur'),
                    onTap: () => Navigator.pushNamed(context, '/pregnancy-calendar'),
                  ),
                ],
                const SizedBox(height: 8),
                _SettingAction(
                  icon: '📈',
                  label: context.tr('Tren & Trajektori Kesehatan'),
                  valueText: context.tr('Buka'),
                  onTap: () => Navigator.pushNamed(context, '/health-trends'),
                ),
                const SizedBox(height: 8),
                _SettingAction(
                  icon: '💡',
                  label: context.tr('Panduan Pengguna & Fitur'),
                  valueText: context.tr('Buka'),
                  onTap: () {
                    final ap = context.read<ActivityProvider>();
                    PanduanPenggunaSheet.tampilkan(
                      context,
                      onAddWaterQuick: () => ap.addWater(),
                      onOpenFoodScan: () =>
                          Navigator.pushNamed(context, '/food-scan'),
                      onOpenManualFood: () =>
                          Navigator.pushNamed(context, '/input-manual-makanan'),
                      onOpenAiChat: () =>
                          Navigator.pushNamed(context, '/ai-chat'),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _SettingAction(
                  icon: 'ℹ️',
                  label: context.tr('About'),
                  valueText: context.tr('Paten & Tim'),
                  onTap: () => Navigator.pushNamed(context, '/about'),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () async {
                    final nav = Navigator.of(context);
                    await AuthService().signOut();
                    if (!mounted) return;
                    nav.pushNamedAndRemoveUntil('/auth', (_) => false);
                  },
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .error
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Theme.of(context)
                            .colorScheme
                            .error
                            .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Center(
                        child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.logout_rounded,
                            size: 18,
                            color: Theme.of(context).colorScheme.error),
                        const SizedBox(width: 8),
                        Text(context.tr('Keluar'),
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.error,
                                fontFamily: 'Poppins')),
                      ],
                    )),
                  ),
                ),
                const SizedBox(height: 100),
              ])),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.titleLarge?.color,
                fontFamily: 'Poppins',
                letterSpacing: -0.2)),
      );
}

class _BodyStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final String emoji;
  final IconData? icon;
  final Color? color;
  final VoidCallback? onTap;

  const _BodyStatCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.emoji,
    this.icon,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = color ?? Theme.of(context).colorScheme.primary;
    final effectiveIcon = icon ?? IkonMapper.dariEmoji(emoji);

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Theme.of(context)
                    .dividerColor
                    .withValues(alpha: isDark ? 0.15 : 0.08),
              ),
              boxShadow: isDark
                  ? []
                  : [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Row(
              children: [
                // Themed Icon in tinted rounded container
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: isDark ? 0.22 : 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Icon(
                      effectiveIcon,
                      size: 19,
                      color: primaryColor,
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Value and Label neatly stacked
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: value,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.color,
                                  fontFamily: 'Poppins',
                                  height: 1.1,
                                ),
                              ),
                              if (unit.isNotEmpty)
                                TextSpan(
                                  text: ' $unit',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.color,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BmiRange extends StatelessWidget {
  final String label;
  final String range;
  final Color color;
  const _BmiRange(
      {required this.label, required this.range, required this.color});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).textTheme.bodySmall?.color),
            ),
          ),
          const SizedBox(width: 6),
          Text(range,
              style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).textTheme.labelSmall?.color)),
        ]),
      );
}

class _GoalItem extends StatelessWidget {
  final String label;
  final String sublabel;
  final String emoji;
  final String value;
  final double progress;
  final Color color;
  final bool showValueAsSuffix;
  const _GoalItem(
      {required this.label,
      this.sublabel = '',
      required this.emoji,
      required this.value,
      required this.progress,
      required this.color,
      this.showValueAsSuffix = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pct = (progress * 100).round();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: Theme.of(context)
                  .dividerColor
                  .withValues(alpha: isDark ? 0.15 : 0.08)),
          boxShadow: isDark
              ? []
              : [
                  const BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  )
                ]),
      child: Column(
        children: [
          Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Center(
                  child: Icon(IkonMapper.dariEmoji(emoji), size: 19, color: Theme.of(context).colorScheme.primary)),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color:
                              Theme.of(context).textTheme.titleMedium?.color)),
                  if (sublabel.isNotEmpty)
                    Text(sublabel,
                        style: TextStyle(
                            fontSize: 11,
                            color:
                                Theme.of(context).textTheme.labelSmall?.color)),
                ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(showValueAsSuffix ? value : '$pct%',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w800, color: color)),
            ),
          ]),
          const SizedBox(height: 12),
          // Progress bar
          Stack(children: [
            // Background track
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            // Filled portion
            FractionallySizedBox(
              widthFactor: progress.clamp(0.0, 1.0),
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      color.withValues(alpha: 0.7),
                      color,
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  final String icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SettingSwitch(
      {required this.icon,
      required this.label,
      required this.value,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: Theme.of(context)
                  .dividerColor
                  .withValues(alpha: isDark ? 0.15 : 0.08)),
          boxShadow: isDark
              ? []
              : [
                  const BoxShadow(
                    color: Color(0x08000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  )
                ]),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color:
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(9),
          ),
          child:
              Center(child: Text(icon, style: const TextStyle(fontSize: 17))),
        ),
        const SizedBox(width: 12),
        Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).textTheme.bodyLarge?.color))),
        Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: Theme.of(context).colorScheme.primary),
      ]),
    );
  }
}

String _fastingModeLabel(ActivityProvider provider, {bool isEn = false}) {
  final info = provider.fastingInfo;
  if (info.isNone) {
    return isEn ? 'Off' : 'Nonaktif';
  }
  final name = isEn ? info.nameEn : info.nameId;
  if (info.isIntermittent) return name;
  final cat = info.isWajib
      ? (isEn ? 'Wajib' : 'Wajib')
      : (isEn ? 'Sunnah' : 'Sunnah');
  if (info.hasDayTarget && provider.fastingTargetDays > 0) {
    return '$name ($cat • ${provider.fastingCompletedCount}/${provider.fastingTargetDays} hr)';
  }
  return '$name ($cat)';
}

class _SettingAction extends StatelessWidget {
  final String icon;
  final String label;
  final String valueText;
  final VoidCallback onTap;

  const _SettingAction(
      {required this.icon,
      required this.label,
      required this.valueText,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: Theme.of(context)
                    .dividerColor
                    .withValues(alpha: isDark ? 0.15 : 0.08)),
            boxShadow: isDark
                ? []
                : [
                    const BoxShadow(
                      color: Color(0x08000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    )
                  ]),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: Text(icon,
                  style: const TextStyle(
                      fontSize: 13, height: 1.0, fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).textTheme.bodyLarge?.color)),
                const SizedBox(height: 2),
                Text(valueText,
                    style: TextStyle(
                        fontSize: 12, color: Theme.of(context).hintColor)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: Theme.of(context).hintColor),
        ]),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String label;
  final Color color;
  const _BadgeChip({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.4))),
        child: Text(label,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: color)),
      );
}

// ─── Health Score Card ─────────────────────────────────────────────────────────
class _HealthScoreCard extends StatelessWidget {
  const _HealthScoreCard();

  Color _scoreColor(int score) {
    if (score >= 75) return const Color(0xFF10B981);
    if (score >= 50) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  @override
  Widget build(BuildContext context) {
    final ap = context.watch<ActivityProvider>();
    final score = ap.healthScore;
    final label = ap.healthScoreLabel;
    final color = _scoreColor(score);
    final theme = Theme.of(context);
    final smokingStatus = ap.smokingStatus;
    final smokingPoints = ap.smokingHealthPoints;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: theme.extension<AppThemeExtension>()?.gradientCard ??
              AppColors.gradientCard,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RingProgress(
                size: 90,
                progress: score / 100,
                color: color,
                strokeWidth: 10,
                child: Text(
                  '$score',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: color,
                      fontFamily: 'Poppins'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: color,
                            fontFamily: 'Poppins')),
                    const SizedBox(height: 6),
                    Text(
                        context.trPair('Skor gaya hidup harian (0-100)',
                            'Daily lifestyle score (0-100)'),
                        style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Breakdown
          _ScoreRow(
              icon: '',
              label: context.trPair(
                  'Paparan rokok: ${ap.smokingStatusLabel} (${smokingPoints >= 0 ? '+' : ''}$smokingPoints)',
                  'Smoke exposure: ${ap.smokingStatusLabel} (${smokingPoints >= 0 ? '+' : ''}$smokingPoints)'),
              isGood: smokingStatus == ActivityProvider.smokingStatusNone),
          _ScoreRow(
              icon: ap.isSmoker ? '🚬' : '🚭',
              label: ap.isSmoker ? 'Merokok (−25)' : 'Tidak Merokok (+25)',
              isGood: !ap.isSmoker),
          _ScoreRow(
              icon: '👟',
              label: context.trPair(
                  'Langkah: ${ap.steps} / ${ap.stepTarget}',
                  'Steps: ${ap.steps} / ${ap.stepTarget}'),
              isGood: ap.steps >= ap.stepTarget),
          _ScoreRow(
              icon: '💧',
              label: context.trPair(
                  'Air: ${ap.waterGlasses} / ${ap.waterTarget} gelas',
                  'Water: ${ap.waterGlasses} / ${ap.waterTarget} glasses'),
              isGood: ap.waterGlasses >= ap.waterTarget),
          _ScoreRow(
              icon: '😴',
              label: ap.lastSleepRecord != null
                  ? context.trPair(
                      'Tidur: ${ap.lastSleepRecord!.durationLabel}',
                      'Sleep: ${ap.lastSleepRecord!.durationLabel}')
                  : context.trPair(
                      'Tidur: Belum dicatat',
                      'Sleep: Not logged yet'),
              isGood: ap.lastSleepRecord?.isAdequate ?? false),
          const SizedBox(height: 16),
          _HealthAdvice(
            smokingStatus: smokingStatus,
            stepsDone: ap.steps >= ap.stepTarget,
            waterDone: ap.waterGlasses >= ap.waterTarget,
            sleepDone: ap.lastSleepRecord?.isAdequate ?? false,
          ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  final String icon;
  final String label;
  final bool isGood;
  const _ScoreRow(
      {required this.icon, required this.label, required this.isGood});

  @override
  Widget build(BuildContext context) {
    if (label.startsWith('Merokok (') || label.startsWith('Tidak Merokok (')) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          if (icon.isNotEmpty) ...[
            Text(icon, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.8))),
          ),
          Icon(
            isGood ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 16,
            color: isGood ? const Color(0xFF10B981) : const Color(0xFFEF4444),
          ),
        ],
      ),
    );
  }
}

class _HealthAdvice extends StatelessWidget {
  final String smokingStatus;
  final bool stepsDone;
  final bool waterDone;
  final bool sleepDone;

  const _HealthAdvice({
    required this.smokingStatus,
    required this.stepsDone,
    required this.waterDone,
    required this.sleepDone,
  });

  @override
  Widget build(BuildContext context) {
    if (smokingStatus == ActivityProvider.smokingStatusNone &&
        stepsDone &&
        waterDone &&
        sleepDone) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          children: [
            Icon(Icons.celebration_rounded, size: 24, color: Color(0xFF10B981)),
            SizedBox(width: 12),
            Expanded(
              child: TrText(
                'Luar biasa! Semua target kesehatan Anda terpenuhi hari ini. Pertahankan gaya hidup sehat Anda!',
                enText:
                    'Awesome! All of your health goals are met today. Keep up your healthy lifestyle!',
                style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    final isEn = context.isEn;
    final advices = <String>[];
    final isSmoker = smokingStatus == ActivityProvider.smokingStatusActive;
    if (smokingStatus == ActivityProvider.smokingStatusPassive) {
      advices.add(isEn
          ? 'Environmental smoke exposure should be reduced as it still affects breathing quality and body recovery.'
          : 'Paparan asap rokok dari lingkungan sebaiknya dikurangi karena tetap memengaruhi kualitas napas dan pemulihan tubuh.');
    }
    if (isSmoker) {
      advices.add(isEn
          ? '• Limit or quit smoking to improve breathing quality.'
          : '• Batasi atau berhenti merokok untuk memperbaiki kualitas pernapasan.');
    }
    if (!stepsDone) {
      advices.add(isEn
          ? '• Walk more or stay active to reach your daily step goal.'
          : '• Perbanyak jalan kaki atau aktivitas untuk mencapai target langkah harian.');
    }
    if (!waterDone) {
      advices.add(isEn
          ? '• Drink more water to stay hydrated and avoid dehydration.'
          : '• Minum lebih banyak air putih untuk memenuhi hidrasi agar tidak dehidrasi.');
    }
    if (!sleepDone) {
      advices.add(isEn
          ? '• Aim for 7–8 hours of sleep so your body can recover properly.'
          : '• Usahakan tidur 7-8 jam agar tubuh memiliki waktu memulihkan diri.');
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, size: 18, color: Color(0xFFF59E0B)),
              SizedBox(width: 8),
              TrText('Saran untuk Anda:',
                  enText: 'Tips for You:',
                  style: TextStyle(color: Color(0xFFF59E0B), fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 8),
          ...advices.map((a) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(a, style: const TextStyle(fontSize: 12, color: Color(0xFFF59E0B))),
          )),
        ],
      ),
    );
  }
}

// ─── Sleep Log Card ────────────────────────────────────────────────────────────
class _SleepLogCard extends StatelessWidget {
  final VoidCallback onLog;
  const _SleepLogCard({required this.onLog});

  @override
  Widget build(BuildContext context) {
    final ap = context.watch<ActivityProvider>();
    final last = ap.lastSleepRecord;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(8),
        border:
            Border.all(color: theme.dividerColor.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (last != null) ...[
            Row(
              children: [
                Icon(Icons.bedtime_outlined,
                    size: 28,
                    color: last.isAdequate
                        ? const Color(0xFF10B981)
                        : const Color(0xFFF59E0B)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        last.durationLabel,
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Poppins',
                            color: last.isAdequate
                                ? const Color(0xFF10B981)
                                : const Color(0xFFF59E0B)),
                      ),
                      Text(
                        '${last.bedtimeLabel} → ${last.wakeLabel}  •  ${last.date}',
                        style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (last.isAdequate
                            ? const Color(0xFF10B981)
                            : const Color(0xFFF59E0B))
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: last.isAdequate
                            ? const Color(0xFF10B981)
                            : const Color(0xFFF59E0B)),
                  ),
                  child: Text(
                    last.isAdequate
                        ? context.trPair('Cukup ✓', 'Enough ✓')
                        : context.trPair('Kurang', 'Short'),
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: last.isAdequate
                            ? const Color(0xFF10B981)
                            : const Color(0xFFF59E0B)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ] else
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                context.trPair('😴 Belum ada catatan tidur hari ini.',
                    '😴 No sleep log recorded today.'),
                style: TextStyle(
                    fontSize: 13,
                    color:
                        theme.colorScheme.onSurface.withValues(alpha: 0.6)),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onLog,
              icon: const Icon(Icons.bedtime_rounded, size: 18),
              label: Text(last != null
                  ? context.trPair('Perbarui Jam Tidur', 'Update Sleep Time')
                  : context.trPair('Catat Jam Tidur', 'Log Sleep Time')),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.primary,
                side: BorderSide(
                    color: theme.colorScheme.primary, width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
