// ==========================================
// BAGIAN: LAYANAN (SERVICES)
// Layanan Pengelolaan Proteksi Baterai & Anti-Kill OS
// Membantu memastikan penghitung langkah & GPS tidak
// dimatikan oleh sistem manajemen daya agresif OEM (Xiaomi, Samsung, Oppo, Vivo)
// ==========================================

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_l10n.dart';

class BatteryOptimizationService {
  static const String _keyDismissedBanner = 'battery_opt_banner_dismissed';

  /// Memeriksa apakah aplikasi sudah diizinkan berjalan bebas tanpa batasan baterai
  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (!Platform.isAndroid) return true;
    try {
      final status = await Permission.ignoreBatteryOptimizations.status;
      return status.isGranted;
    } catch (e) {
      debugPrint('[BatteryOptimizationService] Cek status baterai error: $e');
      return true;
    }
  }

  /// Meminta izin kepada pengguna untuk mengabaikan optimasi baterai
  static Future<bool> requestIgnoreBatteryOptimizations() async {
    if (!Platform.isAndroid) return true;
    try {
      final status = await Permission.ignoreBatteryOptimizations.request();
      return status.isGranted;
    } catch (e) {
      debugPrint('[BatteryOptimizationService] Request baterai error: $e');
      return false;
    }
  }

  /// Cek apakah banner pengingat pernah ditutup sementara oleh pengguna
  static Future<bool> isBannerDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyDismissedBanner) ?? false;
  }

  /// Tandai banner pengingat ditutup
  static Future<void> dismissBanner() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDismissedBanner, true);
  }

  /// Reset status banner (misal di halaman pengaturan)
  static Future<void> resetBannerDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyDismissedBanner);
  }

  /// Tampilkan Dialog Panduan Optimasi Baterai
  static Future<void> showOptimizationDialog(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.battery_charging_full_rounded,
                  color: Colors.amber, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                trPair('Proteksi Langkah Aktif', 'Active Step Protection'),
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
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
                  'Agar SEHATI-AI dapat menghitung langkah kaki dan memperbarui status bar 24/7 di latar belakang:',
                  'So SEHATI-AI can count your steps and update the status bar 24/7 in the background:',
                ),
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark ? Colors.white70 : const Color(0xFF334155),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              _buildGuidanceItem(
                icon: Icons.check_circle_outline_rounded,
                color: Colors.green,
                title: trPair(
                  '1. Izinkan Tanpa Pembatasan',
                  '1. Allow Unrestricted Battery',
                ),
                description: trPair(
                  'Pilih "Tidak ada pembatasan" pada penggunaan baterai.',
                  'Select "Unrestricted" in battery usage settings.',
                ),
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildGuidanceItem(
                icon: Icons.lock_outline_rounded,
                color: Colors.blue,
                title: trPair(
                  '2. Kunci di Menu Recent Apps',
                  '2. Lock in Recent Apps',
                ),
                description: trPair(
                  'Buka daftar aplikasi terbaru, lalu kunci aplikasi SEHATI-AI agar tidak terhapus saat pembersihan RAM.',
                  'Open your recent apps switcher and lock SEHATI-AI so it is not cleared during RAM cleanup.',
                ),
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildGuidanceItem(
                icon: Icons.autorenew_rounded,
                color: Colors.orange,
                title: trPair(
                  '3. Aktifkan Mulai Otomatis (Autostart)',
                  '3. Enable Autostart',
                ),
                description: trPair(
                  'Khusus Xiaomi, Oppo, Vivo: Izinkan aplikasi menyala otomatis setelah ponsel restart.',
                  'Especially for Xiaomi, Oppo, Vivo: Allow the app to auto-start after device reboot.',
                ),
                isDark: isDark,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              trPair('Nanti Saja', 'Later'),
              style: TextStyle(
                color: isDark ? Colors.white54 : Colors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final navigator = Navigator.of(ctx);
              final granted = await requestIgnoreBatteryOptimizations();
              if (granted) {
                await dismissBanner();
                if (navigator.canPop()) navigator.pop();
              } else {
                if (navigator.canPop()) navigator.pop();
                await openAppSettings();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              trPair('Izinkan Sekarang', 'Allow Now'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildGuidanceItem({
    required IconData icon,
    required Color color,
    required String title,
    required String description,
    required bool isDark,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
