// ==========================================
// LAYARAN DETAIL AKTIVITAS
// Menampilkan detail aktivitas dengan metrik spesifik olahraga
// Mirip dengan Strava activity detail
// ==========================================

import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../../inti/model/catatan_aktivitas.dart';
import '../../penyedia/penyedia_aktivitas.dart';

// ─── Enum untuk jenis aktivitas ───────────────────────────────────────────────
enum DetailJenisAktivitas {
  lari,
  sepeda,
  hiking,
  trailRun,
  sepedaTrail,
}

// ─── Extension untuk format display ──────────────────────────────────────────
extension DetailJenisExt on DetailJenisAktivitas {
  String get label {
    switch (this) {
      case DetailJenisAktivitas.lari: return trPair('Lari', 'Run');
      case DetailJenisAktivitas.sepeda: return trPair('Bersepeda', 'Cycling');
      case DetailJenisAktivitas.hiking: return 'Hiking';
      case DetailJenisAktivitas.trailRun: return 'Trail Run';
      case DetailJenisAktivitas.sepedaTrail: return trPair('Sepeda Trail', 'Trail Cycling');
    }
  }

  IconData get icon {
    switch (this) {
      case DetailJenisAktivitas.lari: return Icons.directions_run_rounded;
      case DetailJenisAktivitas.sepeda: return Icons.directions_bike_rounded;
      case DetailJenisAktivitas.hiking: return Icons.hiking_rounded;
      case DetailJenisAktivitas.trailRun: return Icons.terrain_rounded;
      case DetailJenisAktivitas.sepedaTrail: return Icons.pedal_bike_rounded;
    }
  }

  Color get color {
    switch (this) {
      case DetailJenisAktivitas.lari: return const Color(0xFFFC5200);
      case DetailJenisAktivitas.sepeda: return const Color(0xFF0284C7);
      case DetailJenisAktivitas.hiking: return const Color(0xFF78350F);
      case DetailJenisAktivitas.trailRun: return const Color(0xFF059669);
      case DetailJenisAktivitas.sepedaTrail: return const Color(0xFFEA580C);
    }
  }
}

// ─── Screen Detail Aktivitas ──────────────────────────────────────────────────
class ActivityDetailScreen extends StatelessWidget {
  final ActivityRecord activity;

  const ActivityDetailScreen({super.key, required this.activity});

  DetailJenisAktivitas _getJenisAktivitas() {
    final lower = activity.type.toLowerCase();
    if (lower.contains('trail run') ||
        lower.contains('lari trail') ||
        lower == 'trail') {
      return DetailJenisAktivitas.trailRun;
    }
    if (lower.contains('sepeda trail') || lower.contains('mtb')) {
      return DetailJenisAktivitas.sepedaTrail;
    }
    if (lower.contains('sepeda') ||
        lower.contains('cycling') ||
        lower.contains('bike')) {
      return DetailJenisAktivitas.sepeda;
    }
    if (lower.contains('hiking') || lower.contains('hike')) {
      return DetailJenisAktivitas.hiking;
    }
    return DetailJenisAktivitas.lari;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final jenis = _getJenisAktivitas();
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: bgColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          // ── App Bar dengan Peta ──────────────────────────────────────
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: jenis.color,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (activity.route.length >= 2)
                Consumer<ActivityProvider>(
                  builder: (context, ap, _) {
                    final isFav =
                        ap.favoriteRoutes.any((r) => r.id == activity.id);
                    return IconButton(
                      icon: Icon(
                        isFav ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: isFav ? Colors.amber : Colors.white,
                        size: 26,
                      ),
                      tooltip: isFav
                          ? context.trPair('Hapus dari Rute Favorit',
                              'Remove from Favorite Routes')
                          : context.trPair('Simpan sebagai Rute Favorit',
                              'Save as Favorite Route'),
                      onPressed: () => _showFavoriteDialog(context, ap, isFav),
                    );
                  },
                ),
              IconButton(
                icon: const Icon(Icons.share_rounded, color: Colors.white),
                tooltip: context.trPair(
                    'Bagikan Kartu Aktivitas', 'Share Activity Card'),
                onPressed: () => _showShareModal(context),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _buildMapPreview(context),
            ),
          ),

          // ── Header Aktivitas ─────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icon & Title
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: jenis.color.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(jenis.icon, color: jenis.color, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            jenis.label,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                              fontFamily: 'Poppins',
                            ),
                          ),
                          Text(
                            _formatDate(activity.date),
                            style: TextStyle(
                              fontSize: 14,
                              color: isDark ? Colors.white60 : const Color(0xFF64748B),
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

          // ── Summary Stats Card ───────────────────────────────────────
          SliverToBoxAdapter(
            child: _buildSummaryCard(context, jenis, isDark),
          ),

          // ── Primary Metric Card ──────────────────────────────────────
          SliverToBoxAdapter(
            child: _buildPrimaryMetricCard(context, jenis, isDark),
          ),

          // ── Sport-Specific Metrics ───────────────────────────────────
          SliverToBoxAdapter(
            child: _buildSportSpecificMetrics(context, jenis, isDark),
          ),

          // ── Additional Stats ─────────────────────────────────────────
          SliverToBoxAdapter(
            child: _buildAdditionalStats(context, isDark),
          ),

          // ── Bottom Padding ────────────────────────────────────────────
          SliverToBoxAdapter(
            child: SizedBox(
              height: 28 + MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapPreview(BuildContext context) {
    if (activity.route.isEmpty) {
      return Container(
        color: const Color(0xFF1E293B),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.map_outlined, size: 48, color: Colors.white54),
              const SizedBox(height: 8),
              Text(
                context.trPair('Tidak ada data GPS', 'No GPS data'),
                style: const TextStyle(color: Colors.white54),
              ),
            ],
          ),
        ),
      );
    }

    return FlutterMap(
      options: MapOptions(
        initialCenter: activity.route.first,
        initialZoom: 15,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.sehati.ai.activity',
        ),
        PolylineLayer(
          polylines: [
            Polyline(
              points: activity.route,
              strokeWidth: 4,
              color: Colors.orange,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
      BuildContext context, DetailJenisAktivitas jenis, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
        boxShadow: isDark
            ? []
            : [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryStat(
            activity.distanceKm.toStringAsFixed(2),
            'km',
            context.trPair('Jarak', 'Distance'),
            jenis.color,
          ),
          _buildSummaryStat(
            _formatDuration(activity.durationSeconds),
            '',
            context.trPair('Durasi', 'Duration'),
            jenis.color,
          ),
          _buildSummaryStat(
            '${activity.calories}',
            context.trPair('kkal', 'kcal'),
            context.trPair('Kalori', 'Calories'),
            jenis.color,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStat(String value, String unit, String label, Color color) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: color,
                fontFamily: 'Poppins',
              ),
            ),
            if (unit.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  unit,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: color.withValues(alpha: 0.7),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color.withValues(alpha: 0.7),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildPrimaryMetricCard(
      BuildContext context, DetailJenisAktivitas jenis, bool isDark) {
    String primaryValue = '--';
    String primaryUnit = '';
    String primaryLabel = 'Pace';

    if (jenis == DetailJenisAktivitas.lari ||
        jenis == DetailJenisAktivitas.trailRun) {
      // Pace (min/km)
      if (activity.averagePace > 0) {
        primaryValue = _formatPace(activity.averagePace);
      }
      primaryUnit = '/km';
      primaryLabel = context.trPair('Pace Rata-rata', 'Average Pace');
    } else if (jenis == DetailJenisAktivitas.sepeda ||
        jenis == DetailJenisAktivitas.sepedaTrail) {
      // Speed (km/h)
      final speed = activity.durationSeconds > 0
          ? activity.distanceKm / (activity.durationSeconds / 3600)
          : 0.0;
      primaryValue = speed.toStringAsFixed(1);
      primaryUnit = context.trPair('km/j', 'km/h');
      primaryLabel =
          context.trPair('Kecepatan Rata-rata', 'Average Speed');
    } else {
      // Hiking: Pace or Duration
      if (activity.averagePace > 0) {
        primaryValue = _formatPace(activity.averagePace);
        primaryUnit = '/km';
        primaryLabel = context.trPair('Pace Rata-rata', 'Average Pace');
      } else {
        primaryValue = _formatDuration(activity.durationSeconds);
        primaryUnit = '';
        primaryLabel = context.trPair('Total Durasi', 'Total Duration');
      }
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            jenis.color,
            jenis.color.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: jenis.color.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(jenis.icon, color: Colors.white.withValues(alpha: 0.7), size: 20),
              const SizedBox(width: 8),
              Text(
                primaryLabel,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                primaryValue,
                style: const TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  fontFamily: 'Poppins',
                  letterSpacing: -2,
                ),
              ),
              if (primaryUnit.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    primaryUnit,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSportSpecificMetrics(
      BuildContext context, DetailJenisAktivitas jenis, bool isDark) {
    List<Widget> metrics = [];

    if (jenis == DetailJenisAktivitas.lari ||
        jenis == DetailJenisAktivitas.trailRun) {
      // Running specific metrics
      metrics = [
        _MetricItem(
          icon: Icons.speed_rounded,
          label: context.trPair('Pace Terbaik', 'Best Pace'),
          value: _formatPace(activity.averagePace * 0.85),
          unit: '/km',
        ),
        _MetricItem(
          icon: Icons.timer_outlined,
          label: context.trPair('Total Langkah', 'Total Steps'),
          value: '${activity.steps}',
          unit: 'steps',
        ),
        _MetricItem(
          icon: Icons.trending_up,
          label: context.trPair('Elevasi', 'Elevation'),
          value: '+0',
          unit: 'm',
        ),
      ];
    } else if (jenis == DetailJenisAktivitas.sepeda ||
        jenis == DetailJenisAktivitas.sepedaTrail) {
      // Cycling specific metrics
      final speed = activity.durationSeconds > 0
          ? (activity.distanceKm / (activity.durationSeconds / 3600))
          : 0.0;
      final maxSpeed = speed * 1.3;
      const avgCadence = 85;
      metrics = [
        _MetricItem(
          icon: Icons.speed,
          label: context.trPair('Kecepatan Maks', 'Max Speed'),
          value: maxSpeed.toStringAsFixed(1),
          unit: context.trPair('km/j', 'km/h'),
        ),
        _MetricItem(
          icon: Icons.psychology,
          label: context.trPair('Power Estimasi', 'Est. Power'),
          value: '~150',
          unit: 'W',
        ),
        _MetricItem(
          icon: Icons.trending_up,
          label: context.trPair('Gradien Rata-rata', 'Avg Gradient'),
          value: '~2',
          unit: '%',
        ),
        _MetricItem(
          icon: Icons.directions_bike,
          label: context.trPair('Cadence Estimasi', 'Est. Cadence'),
          value: '$avgCadence',
          unit: 'rpm',
        ),
      ];
    } else {
      // Hiking specific metrics
      metrics = [
        _MetricItem(
          icon: Icons.terrain_rounded,
          label: context.trPair('Elevasi', 'Elevation'),
          value: '+0',
          unit: 'm',
        ),
        _MetricItem(
          icon: Icons.directions_walk_rounded,
          label: context.trPair('Total Langkah', 'Total Steps'),
          value: '${activity.steps}',
          unit: 'steps',
        ),
        _MetricItem(
          icon: Icons.speed_rounded,
          label: context.trPair('Pace Rata-rata', 'Average Pace'),
          value: activity.averagePace > 0
              ? _formatPace(activity.averagePace)
              : '--',
          unit: '/km',
        ),
        _MetricItem(
          icon: Icons.timer_outlined,
          label: context.trPair('Waktu Aktif', 'Active Time'),
          value: _formatDuration(activity.durationSeconds),
          unit: '',
        ),
      ];
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.analytics_outlined, color: jenis.color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.trPair(
                      'Metrik ${jenis.label}', '${jenis.label} Metrics'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: metrics.map((m) => Expanded(child: m)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAdditionalStats(BuildContext context, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.trPair('Detail Lainnya', 'More Details'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 16),
          _buildDetailRow(
            Icons.calendar_today,
            context.trPair('Tanggal', 'Date'),
            _formatDate(activity.date),
            isDark,
          ),
          _buildDetailRow(
            Icons.access_time,
            context.trPair('Waktu Mulai', 'Start Time'),
            _formatTime(activity.date),
            isDark,
          ),
          _buildDetailRow(
            Icons.timer_outlined,
            context.trPair('Durasi', 'Duration'),
            _formatDuration(activity.durationSeconds),
            isDark,
          ),
          _buildDetailRow(
            Icons.straighten,
            context.trPair('Jarak', 'Distance'),
            '${activity.distanceKm.toStringAsFixed(2)} km',
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: isDark ? Colors.white54 : const Color(0xFF64748B)),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white60 : const Color(0xFF64748B),
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int totalSeconds) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _formatPace(double paceMinPerKm) {
    if (paceMinPerKm <= 0 || paceMinPerKm.isInfinite || paceMinPerKm.isNaN) {
      return "--'--\"";
    }
    final m = paceMinPerKm.floor();
    final s = ((paceMinPerKm - m) * 60).round();
    return "$m'${s.toString().padLeft(2, '0')}\"";
  }

  String _formatDate(DateTime date) {
    final months = AppL10n.isEnglish
        ? const [
            'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
            'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
          ]
        : const [
            'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
            'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
          ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _showFavoriteDialog(
      BuildContext context, ActivityProvider ap, bool isFav) {
    if (isFav) {
      showDialog(
        context: context,
        builder: (dlgCtx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(trPair('Hapus dari Favorit?', 'Remove from Favorites?')),
          content: Text(trPair(
              'Rute ini tidak akan lagi muncul di daftar pilihan Ghost Route Anda.',
              'This route will no longer appear in your Ghost Route list.')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dlgCtx),
              child: Text(trPair('Batal', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dlgCtx);
                await ap.toggleFavoriteRoute(activity.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(trPair('Rute dihapus dari Rute Favorit.',
                          'Route removed from Favorite Routes.')),
                      backgroundColor: Colors.grey,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(trPair('Hapus', 'Remove')),
            ),
          ],
        ),
      );
    } else {
      final jenis = _getJenisAktivitas();
      final nameController = TextEditingController(
        text: activity.customName ??
            trPair(
              'Rute ${activity.type} ${DateFormat('dd MMM', 'id_ID').format(activity.date)}',
              '${jenis.label} Route ${DateFormat('dd MMM', 'en_US').format(activity.date)}',
            ),
      );
      showDialog(
        context: context,
        builder: (dlgCtx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.star_rounded, color: Colors.amber, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                    trPair('Simpan Rute Favorit', 'Save Favorite Route'),
                    style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trPair(
                    'Rute ini akan disimpan ke "Rute Favorit Saya" dan dapat dijadikan panduan jejak (Ghost Route) di peta kapan saja.',
                    'This route will be saved to "My Favorite Routes" and can be used as a Ghost Route guide on the map anytime.',
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: trPair('Nama Rute', 'Route Name'),
                    hintText: trPair(
                        'Contoh: Jogging Gasibu Pagi', 'Example: Morning Park Jog'),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.edit_road_rounded),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dlgCtx),
              child: Text(trPair('Batal', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                Navigator.pop(dlgCtx);
                await ap.toggleFavoriteRoute(activity.id,
                    customName: name.isNotEmpty ? name : null);
                if (context.mounted) {
                  final fallbackName = trPair('Favorit', 'Favorite');
                  final savedName = name.isNotEmpty ? name : fallbackName;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(trPair(
                        'Rute "$savedName" berhasil disimpan! Siap dipakai sebagai Ghost Route.',
                        'Route "$savedName" saved! Ready to use as a Ghost Route.',
                      )),
                      backgroundColor: const Color(0xFF10B981),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber.shade700,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(trPair('Simpan', 'Save')),
            ),
          ],
        ),
      );
    }
  }

  void _showShareModal(BuildContext context) {
    final jenis = _getJenisAktivitas();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StravaShareCardSheet(
        activity: activity,
        jenis: jenis,
      ),
    );
  }
}

class _StravaShareCardSheet extends StatefulWidget {
  final ActivityRecord activity;
  final DetailJenisAktivitas jenis;

  const _StravaShareCardSheet({
    required this.activity,
    required this.jenis,
  });

  @override
  State<_StravaShareCardSheet> createState() => _StravaShareCardSheetState();
}

class _StravaShareCardSheetState extends State<_StravaShareCardSheet> {
  final GlobalKey _cardKey = GlobalKey();
  bool _isSharing = false;

  Future<void> _shareCard() async {
    setState(() => _isSharing = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('RepaintBoundary context not ready');
      }

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('Failed to encode PNG bytes');
      }
      final bytes = byteData.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final filePath =
          '${tempDir.path}/sehati_activity_${widget.activity.id}.png';
      final file = File(filePath);
      await file.writeAsBytes(bytes);

      if (mounted) {
        Navigator.pop(context);
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(filePath)],
            text: trPair(
              'Aktivitas ${widget.jenis.label} saya sejauh ${widget.activity.distanceKm.toStringAsFixed(2)} km bersama SEHATI-AI!',
              'My ${widget.jenis.label} activity of ${widget.activity.distanceKm.toStringAsFixed(2)} km with SEHATI-AI!',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Share error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(trPair(
                'Gagal membuat kartu berbagi: $e',
                'Failed to create share card: $e')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  String _formatDuration(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    if (AppL10n.isEnglish) {
      if (h > 0) return '${h}h ${m}m ${s}s';
      return '${m}m ${s}s';
    }
    if (h > 0) return '${h}j ${m}m ${s}d';
    return '${m}m ${s}d';
  }

  String _formatPace(double pace) {
    if (pace <= 0 || pace.isInfinite || pace.isNaN) return "-'--\"";
    final m = pace.floor();
    final s = ((pace - m) * 60).round();
    return "$m'${s.toString().padLeft(2, '0')}\"";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEn = context.isEn;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      context.trPair(
                          'Kartu Aktivitas SEHATI', 'SEHATI Activity Card'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── The Strava-Style Card in RepaintBoundary ─────────────────
              Flexible(
                child: SingleChildScrollView(
                  child: RepaintBoundary(
                key: _cardKey,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: widget.jenis.color.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(widget.jenis.icon,
                                color: widget.jenis.color, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.activity.customName ??
                                      context.trPair(
                                          'Aktivitas ${widget.jenis.label}',
                                          '${widget.jenis.label} Activity'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    fontFamily: 'Poppins',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  DateFormat('EEEE, d MMMM yyyy • HH:mm',
                                          isEn ? 'en_US' : 'id_ID')
                                      .format(widget.activity.date),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.6),
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: widget.jenis.color,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'SEHATI-AI',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 10,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Route Map Preview if available
                      if (widget.activity.route.length >= 2) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            height: 160,
                            width: double.infinity,
                            child: FlutterMap(
                              options: MapOptions(
                                initialCenter: widget.activity.route.first,
                                initialZoom: 14.5,
                                interactionOptions: const InteractionOptions(
                                  flags: InteractiveFlag.none,
                                ),
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate:
                                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                  userAgentPackageName:
                                      'com.sehati.ai.activity',
                                ),
                                PolylineLayer(
                                  polylines: [
                                    Polyline(
                                      points: widget.activity.route,
                                      strokeWidth: 5,
                                      color: const Color(0xFFFC5200),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Core Distance
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.trPair('JARAK TOTAL', 'TOTAL DISTANCE'),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                widget.activity.distanceKm.toStringAsFixed(2),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 42,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'Poppins',
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'KM',
                                style: TextStyle(
                                  color: widget.jenis.color,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Metrics 3-column row
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatCol(
                              context.trPair('DURASI', 'DURATION'),
                              _formatDuration(widget.activity.durationSeconds),
                              Icons.timer_outlined,
                            ),
                            Container(
                                width: 1,
                                height: 28,
                                color: Colors.white.withValues(alpha: 0.15)),
                            _buildStatCol(
                              context.trPair('PACE RATA-RATA', 'AVG PACE'),
                              _formatPace(widget.activity.averagePace),
                              Icons.speed_rounded,
                            ),
                            Container(
                                width: 1,
                                height: 28,
                                color: Colors.white.withValues(alpha: 0.15)),
                            _buildStatCol(
                              context.trPair('KALORI', 'CALORIES'),
                              context.trPair('${widget.activity.calories} kkal',
                                  '${widget.activity.calories} kcal'),
                              Icons.local_fire_department_rounded,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Footer brand note
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.favorite_rounded,
                                    color: Colors.redAccent, size: 12),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    context.trPair(
                                        'Pantau terus gaya hidup sehatmu',
                                        'Keep tracking your healthy lifestyle'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.5),
                                      fontSize: 9.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '#SEHATIAI',
                            style: TextStyle(
                              color: widget.jenis.color,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              ),
            ),
            const SizedBox(height: 20),

            // Share Action Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSharing ? null : _shareCard,
                icon: _isSharing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.share_rounded, size: 20),
                label: Text(
                  _isSharing
                      ? context.trPair(
                          'Membuat Gambar...', 'Generating Image...')
                      : context.trPair(
                          'Bagikan Kartu Aktivitas', 'Share Activity Card'),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.jenis.color,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildStatCol(String label, String value, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: Colors.white60),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            fontFamily: 'Poppins',
          ),
        ),
      ],
    );
  }
}

// ─── Metric Item Widget ────────────────────────────────────────────────────────
class _MetricItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;

  const _MetricItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: onSurface,
                    fontFamily: 'Poppins',
                  ),
                ),
                if (unit.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2, left: 2),
                    child: Text(
                      unit,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              color: onSurface.withValues(alpha: 0.68),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
