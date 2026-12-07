import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../model/referensi.dart';
import '../l10n/app_l10n.dart';

class ReferenceService {
  ReferenceService._();
  static final ReferenceService instance = ReferenceService._();

  bool _loaded = false;
  final List<ReferenceItem> _items = [];

  Future<void> _load() async {
    if (_loaded) return;
    try {
      String raw;
      try {
        raw = await rootBundle.loadString('assets/dataset/references_health.json');
      } catch (_) {
        try {
          raw = await rootBundle.loadString('ai_workspace/dataset/references_health.json');
        } catch (_) {
          raw = '{"items":[]}';
        }
      }
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = (decoded['items'] as List?) ?? const [];
      _items
        ..clear()
        ..addAll(list
            .whereType<Map<String, dynamic>>()
            .map((e) => ReferenceItem.fromJson(e)));
      _loaded = true;
    } catch (_) {
      // Fallback aman jika aset tidak ditemukan, agar pemindaian AI tidak gagal
      _items
        ..clear()
        ..add(ReferenceItem(
          code: 'KEMENKES-TKPI-2020',
          title: trPair(
            'Tabel Komposisi Pangan Indonesia (TKPI)',
            'Indonesian Food Composition Table (TKPI)',
          ),
          publisher: trPair(
            'Kementerian Kesehatan RI',
            'Ministry of Health of Indonesia',
          ),
          published: '2020',
          url: 'https://panganku.org',
          quote: trPair(
            'Pedoman standar gizi dan komposisi bahan pangan Indonesia.',
            'Standard nutritional guidelines and Indonesian food composition reference.',
          ),
          tags: const ['diet', 'sugar', 'beverages', 'activity', 'diabetes', 'fasting'],
        ));
      _loaded = true;
    }
  }

  Future<List<ReferenceItem>> getAll() async {
    await _load();
    return List<ReferenceItem>.unmodifiable(_items);
  }

  Future<List<ReferenceItem>> getByTags(List<String> tags) async {
    await _load();
    final wanted = tags.map((t) => t.toLowerCase()).toSet();
    if (wanted.isEmpty) return List<ReferenceItem>.unmodifiable(_items);
    final filtered = _items.where((it) {
      final t = it.tags.map((e) => e.toLowerCase()).toSet();
      return t.intersection(wanted).isNotEmpty;
    }).toList();
    return List<ReferenceItem>.unmodifiable(filtered);
  }

  Future<List<ReferenceItem>> getByCodes(List<String> codes) async {
    await _load();
    final wanted =
        codes.map((c) => c.trim()).where((c) => c.isNotEmpty).toSet();
    if (wanted.isEmpty) return const [];
    final filtered = _items.where((it) => wanted.contains(it.code)).toList();
    return List<ReferenceItem>.unmodifiable(filtered);
  }
}
