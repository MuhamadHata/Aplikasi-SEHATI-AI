// ==========================================
// KOMPONEN: SHEET PEMILIH & PENGATURAN MODE PUASA
// Mendukung Puasa Wajib (Ramadan, Qadha, Kafarat),
// Puasa Sunnah (Senin-Kamis, Ayyamul Bidh, Syawal, Arafah,
// Tasu'a & Asyura, Daud, Sya'ban & Bulan Haram),
// Intermittent Fasting, serta pengaturan jadwal & koreksi Hijriah.
// ==========================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../inti/l10n/app_l10n.dart';
import '../inti/model/mode_puasa.dart';
import '../inti/tema/design_tokens.dart';
import '../penyedia/penyedia_aktivitas.dart';

Future<void> showFastingModeSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const FastingModeSheet(),
  );
}

class FastingModeSheet extends StatelessWidget {
  const FastingModeSheet({super.key});

  String _fmtMin(int minute) {
    final h = (minute ~/ 60).clamp(0, 23).toString().padLeft(2, '0');
    final m = (minute % 60).clamp(0, 59).toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickTime(
    BuildContext context, {
    required int initialMinute,
    required ValueChanged<int> onSelected,
  }) async {
    final init = TimeOfDay(
      hour: (initialMinute ~/ 60).clamp(0, 23),
      minute: (initialMinute % 60).clamp(0, 59),
    );
    final picked = await showTimePicker(context: context, initialTime: init);
    if (picked == null) return;
    onSelected(picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<ActivityProvider>();
    final current = provider.fastingMode;
    final info = provider.fastingInfo;
    final hijri = provider.todayHijriDate;

    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.nights_stay_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.trPair('Pengaturan Mode Puasa', 'Fasting Mode Settings'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      Text(
                        '${hijri.formatted} • ${info.name}',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.hintColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Scrollable content
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              children: [
                // ── PENGATURAN AKTIF (muncul di atas agar mudah diubah tanpa scroll jauh)
                if (current != FastingModes.none) ...[
                  _ActiveConfigCard(
                    provider: provider,
                    fmtMin: _fmtMin,
                    onPickTime: (initMin, onSel) => _pickTime(
                      context,
                      initialMinute: initMin,
                      onSelected: onSel,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── NONAKTIF ──
                _buildOptionTile(
                  context,
                  provider: provider,
                  info: FastingModes.getInfo(FastingModes.none),
                  accent: theme.hintColor,
                  icon: Icons.do_not_disturb_on_outlined,
                ),
                const SizedBox(height: 14),

                // ── PUASA WAJIB ──
                _SectionTitle(
                  title: context.trPair('Puasa Wajib', 'Obligatory Fasting (Wajib)'),
                  subtitle: context.trPair(
                    'Puasa fardhu sesuai ketentuan syariat',
                    'Obligatory Islamic fasting modes',
                  ),
                  badgeColor: const Color(0xFF0F766E),
                ),
                const SizedBox(height: 8),
                ...FastingModes.wajibModes.map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildOptionTile(
                      context,
                      provider: provider,
                      info: m,
                      accent: const Color(0xFF0F766E),
                      icon: _iconForMode(m.id),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // ── PUASA SUNNAH ──
                _SectionTitle(
                  title: context.trPair('Puasa Sunnah', 'Sunnah Fasting'),
                  subtitle: context.trPair(
                    'Jadwal otomatis mengikuti hari & kalender Hijriah',
                    'Auto-scheduled by weekday & Hijri calendar',
                  ),
                  badgeColor: const Color(0xFF0284C7),
                ),
                const SizedBox(height: 8),
                ...FastingModes.sunnahModes.map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildOptionTile(
                      context,
                      provider: provider,
                      info: m,
                      accent: const Color(0xFF0284C7),
                      icon: _iconForMode(m.id),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // ── PUASA KESEHATAN (INTERMITTENT FASTING) ──
                _SectionTitle(
                  title: context.trPair('Puasa Kesehatan', 'Health Fasting'),
                  subtitle: context.trPair(
                    'Pengaturan jendela makan berbasis waktu',
                    'Time-restricted eating window',
                  ),
                  badgeColor: const Color(0xFF059669),
                ),
                const SizedBox(height: 8),
                _buildOptionTile(
                  context,
                  provider: provider,
                  info: FastingModes.getInfo(FastingModes.intermittent),
                  accent: const Color(0xFF059669),
                  icon: Icons.timer_outlined,
                ),
                const SizedBox(height: 12),

                // Info note
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    context.trPair(
                      'Mode puasa ini menyesuaikan jendela makan & minum, notifikasi sahur/berbuka, kalender Hijriah, serta saran AI personal. Pada hari non-puasa atau saat udzur syar\'i, pencatatan makan & minum tetap terbuka normal.',
                      'Fasting mode adapts your eating & drinking window, suhoor/iftar reminders, Hijri calendar, and personalized AI advice. On non-fasting or exempt days, food & water logging remain open.',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: theme.hintColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Footer CTA
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: theme.dividerColor.withValues(alpha: 0.18),
                ),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  context.trPair('Selesai', 'Done'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForMode(String id) {
    switch (id) {
      case FastingModes.ramadan:
        return Icons.nights_stay_rounded;
      case FastingModes.qadha:
        return Icons.event_repeat_rounded;
      case FastingModes.kafarat:
        return Icons.balance_rounded;
      case FastingModes.seninKamis:
        return Icons.calendar_view_week_rounded;
      case FastingModes.ayyamulBidh:
        return Icons.brightness_3_rounded;
      case FastingModes.syawal:
        return Icons.looks_6_rounded;
      case FastingModes.arafah:
        return Icons.mosque_rounded;
      case FastingModes.tasuaAsyura:
        return Icons.auto_awesome_rounded;
      case FastingModes.daud:
        return Icons.sync_alt_rounded;
      case FastingModes.syabanHaram:
        return Icons.calendar_month_rounded;
      default:
        return Icons.timer_outlined;
    }
  }

  Widget _buildOptionTile(
    BuildContext context, {
    required ActivityProvider provider,
    required FastingTypeInfo info,
    required Color accent,
    required IconData icon,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selected = provider.fastingMode == info.id;

    return InkWell(
      onTap: () => provider.setFastingMode(info.id),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: isDark ? 0.18 : 0.09)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : theme.colorScheme.surface),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? accent
                : theme.dividerColor.withValues(alpha: isDark ? 0.2 : 0.14),
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: selected ? 0.2 : 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          info.name,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      if (selected)
                        Icon(Icons.check_circle_rounded,
                            color: accent, size: 20),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    info.shortDesc,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                  if (!info.isNone) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded,
                            size: 13, color: accent.withValues(alpha: 0.85)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            info.scheduleHint,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color badgeColor;

  const _SectionTitle({
    required this.title,
    required this.subtitle,
    required this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 4,
          height: 28,
          decoration: BoxDecoration(
            color: badgeColor,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                  fontFamily: 'Poppins',
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11.5, color: theme.hintColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActiveConfigCard extends StatelessWidget {
  final ActivityProvider provider;
  final String Function(int) fmtMin;
  final void Function(int initialMinute, ValueChanged<int> onSelected)
      onPickTime;

  const _ActiveConfigCard({
    required this.provider,
    required this.fmtMin,
    required this.onPickTime,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final info = provider.fastingInfo;
    final accent = info.isWajib
        ? const Color(0xFF0F766E)
        : (info.isSunnah
            ? const Color(0xFF0284C7)
            : const Color(0xFF059669));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.14 : 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title + category pill
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  info.categoryLabel,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  info.name,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            info.detailDesc,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
            ),
          ),

          // Waktu Sahur / Berbuka (untuk semua Puasa Wajib & Sunnah)
          if (info.isIslamic) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _TimePillButton(
                    label: context.trPair('Batas Sahur / Imsak', 'Suhoor / Imsak'),
                    time: fmtMin(provider.ramadanSuhoorEndMinute),
                    accent: accent,
                    onTap: () => onPickTime(
                      provider.ramadanSuhoorEndMinute,
                      (m) => provider.setIslamicFastingWindowMinutes(
                        iftarMinute: provider.ramadanIftarMinute,
                        suhoorEndMinute: m,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TimePillButton(
                    label: context.trPair('Waktu Berbuka', 'Iftar / Maghrib'),
                    time: fmtMin(provider.ramadanIftarMinute),
                    accent: accent,
                    onTap: () => onPickTime(
                      provider.ramadanIftarMinute,
                      (m) => provider.setIslamicFastingWindowMinutes(
                        iftarMinute: m,
                        suhoorEndMinute: provider.ramadanSuhoorEndMinute,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Status Hari Ini (Auto / Puasa / Udzur)
            if (!provider.isForbiddenFastingToday) ...[
              const SizedBox(height: 10),
              Text(
                context.trPair('Status Hari Ini:', 'Today\'s Status:'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: Text(
                      context.trPair('Otomatis', 'Auto'),
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: !provider.hasTodayFastingOverride,
                    onSelected: (_) => provider.setFastingTodayOverride(null),
                  ),
                  ChoiceChip(
                    label: Text(
                      context.trPair('Puasa Hari Ini', 'Fasting Today'),
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: provider.todayFastingOverrideActive == true,
                    onSelected: (_) => provider.setFastingTodayOverride(true),
                  ),
                  ChoiceChip(
                    label: Text(
                      context.trPair('Udzur / Tidak Puasa', 'Exempt / Not Fasting'),
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: provider.todayFastingOverrideActive == false,
                    onSelected: (_) => provider.setFastingTodayOverride(false),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 18, color: Colors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        provider.todayHijriDate.forbiddenReason ?? '',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Target Hari (Ramadan / Qadha / Kafarat / Syawal / Ayyamul Bidh / dll)
            if (info.hasDayTarget) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.trPair(
                        'Target Hari: ${provider.fastingCompletedCount}/${provider.fastingTargetDays} hari',
                        'Day Target: ${provider.fastingCompletedCount}/${provider.fastingTargetDays} days',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.remove_circle_outline, size: 20),
                    onPressed: provider.fastingTargetDays > 1
                        ? () => provider
                            .setFastingTargetDays(provider.fastingTargetDays - 1)
                        : null,
                  ),
                  Text(
                    '${provider.fastingTargetDays}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                    onPressed: provider.fastingTargetDays < 90
                        ? () => provider
                            .setFastingTargetDays(provider.fastingTargetDays + 1)
                        : null,
                  ),
                ],
              ),
              if (info.id == FastingModes.kafarat) ...[
                Wrap(
                  spacing: 6,
                  children: [
                    ActionChip(
                      label: Text(context.trPair('3 hr (Sumpah)', '3d (Oath)'),
                          style: const TextStyle(fontSize: 11)),
                      onPressed: () => provider.setFastingTargetDays(3),
                    ),
                    ActionChip(
                      label: Text(context.trPair('10 hr (Haji)', '10d (Hajj)'),
                          style: const TextStyle(fontSize: 11)),
                      onPressed: () => provider.setFastingTargetDays(10),
                    ),
                    ActionChip(
                      label: Text(context.trPair('60 hr (Berat)', '60d (Major)'),
                          style: const TextStyle(fontSize: 11)),
                      onPressed: () => provider.setFastingTargetDays(60),
                    ),
                  ],
                ),
              ],
            ],

            // Pengaturan Tanggal Mulai Puasa Daud
            if (info.id == FastingModes.daud) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.trPair(
                        'Pola Daud dimulai: ${DateFormat('dd MMM yyyy').format(provider.fastingDaudStartDate ?? DateTime.now())}',
                        'Dawud cycle starts: ${DateFormat('dd MMM yyyy').format(provider.fastingDaudStartDate ?? DateTime.now())}',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: provider.fastingDaudStartDate ?? now,
                        firstDate: now.subtract(const Duration(days: 30)),
                        lastDate: now.add(const Duration(days: 30)),
                      );
                      if (picked != null) {
                        provider.setFastingDaudStartDate(picked);
                      }
                    },
                    child: Text(context.trPair('Ubah', 'Change')),
                  ),
                ],
              ),
            ],

            // Koreksi Tanggal Hijriah (Hilal / Sidang Isbat)
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.trPair(
                      'Kalender Hijriah: ${provider.todayHijriDate.formatted}',
                      'Hijri Date: ${provider.todayHijriDate.formatted}',
                    ),
                    style: TextStyle(fontSize: 11.5, color: theme.hintColor),
                  ),
                ),
                ...[-1, 0, 1].map((offset) {
                  final active = provider.hijriDayOffset == offset;
                  final label = offset == 0
                      ? '0'
                      : (offset > 0 ? '+$offset' : '$offset');
                  return Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: InkWell(
                      onTap: () => provider.setHijriDayOffset(offset),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: active
                              ? accent
                              : theme.dividerColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? Colors.white
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),

            // Niat Puasa
            if (info.niatLatin.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.trPair('Niat Puasa:', 'Fasting Intention (Niyyah):'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      info.niatLatin,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontStyle: FontStyle.italic,
                        height: 1.35,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],

          // Pengaturan Intermittent Fasting
          if (info.isIntermittent) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _TimePillButton(
                    label: context.trPair('Mulai Makan', 'Eating Starts'),
                    time: fmtMin(provider.ifEatStartMinute),
                    accent: accent,
                    onTap: () => onPickTime(
                      provider.ifEatStartMinute,
                      (m) => provider.setIfWindowMinutes(
                        startMinute: m,
                        endMinute: provider.ifEatEndMinute,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TimePillButton(
                    label: context.trPair('Selesai Makan', 'Eating Ends'),
                    time: fmtMin(provider.ifEatEndMinute),
                    accent: accent,
                    onTap: () => onPickTime(
                      provider.ifEatEndMinute,
                      (m) => provider.setIfWindowMinutes(
                        startMinute: provider.ifEatStartMinute,
                        endMinute: m,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                ActionChip(
                  label: const Text('16:8 (12:00–20:00)',
                      style: TextStyle(fontSize: 11)),
                  onPressed: () => provider.setIfWindowMinutes(
                    startMinute: 12 * 60,
                    endMinute: 20 * 60,
                  ),
                ),
                ActionChip(
                  label: const Text('14:10 (10:00–20:00)',
                      style: TextStyle(fontSize: 11)),
                  onPressed: () => provider.setIfWindowMinutes(
                    startMinute: 10 * 60,
                    endMinute: 20 * 60,
                  ),
                ),
                ActionChip(
                  label: const Text('18:6 (13:00–19:00)',
                      style: TextStyle(fontSize: 11)),
                  onPressed: () => provider.setIfWindowMinutes(
                    startMinute: 13 * 60,
                    endMinute: 19 * 60,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TimePillButton extends StatelessWidget {
  final String label;
  final String time;
  final Color accent;
  final VoidCallback onTap;

  const _TimePillButton({
    required this.label,
    required this.time,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: theme.hintColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.schedule_rounded, size: 18, color: accent),
          ],
        ),
      ),
    );
  }
}
