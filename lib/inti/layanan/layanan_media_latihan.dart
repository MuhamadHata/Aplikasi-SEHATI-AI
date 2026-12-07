// ==========================================
// BAGIAN: LAYANAN (SERVICES)
// Berisi logika bisnis, pemanggilan API, dan fungsi inti aplikasi.
// ==========================================

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../model/basis_data_latihan_lokal.dart';

import '../../layar/pemutar_video_lokal.dart';

class ExerciseMediaService {
  static const String _baseUrl =
      'https://exercisedbv2.ascendapi.com/api/v1/exercises/search';

  /// Returns the media URL (asset path or network GIF) for an exercise name.
  ///
  /// Priority:
  /// 1. Check local database -> return assetPath if GIF file exists locally
  /// 2. Check local database -> return gifUrl (network) as cached fallback
  /// 3. Call AscendAPI dynamically if no match in local DB
  Future<String?> fetchMediaUrl(String exerciseName) async {
    try {
      String query = exerciseName.replaceAll(RegExp(r'\(.*\)'), '').trim();

      // 1. Prioritaskan aset lokal terverifikasi (GIF/WebP atau Video MP4 terbundel)
      final bundledGif = getLocalGifPath(query);
      if (bundledGif != null && bundledGif.isNotEmpty) {
        return bundledGif;
      }

      // 2. Cek database lokal
      final local = LocalExerciseDatabase.findByName(query);
      if (local != null) {
        if (local.assetPath.isNotEmpty) {
          try {
            await rootBundle.load(local.assetPath);
            return local.assetPath; // valid local asset
          } catch (_) {
            // Aset lama tidak tersedia, lanjut cek URL gambar valid
          }
        }
        if (local.gifUrl.isNotEmpty && !local.gifUrl.contains('/search')) {
          return local.gifUrl;
        }
      }

      // 3. Cek network GIF mapping terkurasi
      final curatedNet = getNetworkGifUrl(query);
      if (curatedNet != null && curatedNet.isNotEmpty) {
        return curatedNet;
      }

      // 4. Dynamic AscendAPI call if no local entry found
      final url = Uri.parse('$_baseUrl?name=${Uri.encodeComponent(query)}');
      final response = await http.get(url, headers: {
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        final List<dynamic> data = decoded is List
            ? decoded
            : (decoded is Map && decoded['data'] is List
                ? decoded['data'] as List<dynamic>
                : const []);
        if (data.isNotEmpty && data[0] is Map) {
          final gif = (data[0]['gifUrl'] ?? data[0]['imageUrl'])?.toString();
          if (gif != null && gif.isNotEmpty && !gif.contains('/search')) {
            return gif;
          }
        }
      }
    } catch (e) {
      debugPrint('[ExerciseMediaService] Error for $exerciseName: $e');
    }
    return null;
  }

  /// Returns the local asset path for an exercise (or null if not in DB).
  static String? localAssetPath(String exerciseName) {
    final local = LocalExerciseDatabase.findByName(exerciseName);
    return local?.assetPath;
  }

  /// Returns the network GIF URL from the local DB or network map (for direct use).
  static String? localGifUrl(String exerciseName) {
    final net = getNetworkGifUrl(exerciseName);
    if (net != null && net.isNotEmpty) return net;
    final local = LocalExerciseDatabase.findByName(exerciseName);
    if (local != null && local.gifUrl.isNotEmpty && !local.gifUrl.contains('/search')) {
      return local.gifUrl;
    }
    return null;
  }
}
