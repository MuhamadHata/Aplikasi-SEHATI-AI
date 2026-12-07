// ==========================================
// BAGIAN: MODEL DATA
// Berisi definisi struktur data dan objek yang digunakan dalam aplikasi.
// ==========================================

import 'package:sehati_ai/inti/l10n/app_l10n.dart';

class ExerciseModel {
  final String id;
  final String name;
  final String bodyPart;
  final String equipment;
  final String target;
  final String gifUrl;
  final List<String> secondaryMuscles;
  final List<String> instructions;

  ExerciseModel({
    required this.id,
    required this.name,
    required this.bodyPart,
    required this.equipment,
    required this.target,
    required this.gifUrl,
    required this.secondaryMuscles,
    required this.instructions,
  });

  String get displayBodyPart => localizeBodyPart(bodyPart);
  String get displayEquipment => localizeEquipment(equipment);
  String get displayTarget => localizeTarget(target);

  static String localizeBodyPart(String value) {
    final lower = value.toLowerCase().trim();
    if (AppL10n.isEnglish) {
      if (lower == 'all') return 'All';
      return _titleCase(value);
    }
    switch (lower) {
      case 'all':
        return 'Semua';
      case 'back':
        return 'Punggung';
      case 'cardio':
        return 'Kardio';
      case 'chest':
        return 'Dada';
      case 'lower arms':
        return 'Lengan Bawah';
      case 'lower legs':
        return 'Kaki Bawah';
      case 'neck':
        return 'Leher';
      case 'shoulders':
        return 'Bahu';
      case 'upper arms':
        return 'Lengan Atas';
      case 'upper legs':
        return 'Paha & Kaki Atas';
      case 'waist':
        return 'Pinggang & Perut';
      default:
        return _titleCase(value);
    }
  }

  static String localizeEquipment(String value) {
    final lower = value.toLowerCase().trim();
    if (AppL10n.isEnglish) return _titleCase(value);
    switch (lower) {
      case 'body weight':
      case 'bodyweight':
        return 'Berat Badan';
      case 'dumbbell':
        return 'Dumbbell';
      case 'barbell':
        return 'Barbel';
      case 'cable':
        return 'Kabel';
      case 'machine':
      case 'leverage machine':
        return 'Mesin Gym';
      case 'kettlebell':
        return 'Kettlebell';
      case 'band':
      case 'resistance band':
        return 'Resistance Band';
      case 'assisted':
        return 'Bantuan Alat';
      case 'medicine ball':
        return 'Medicine Ball';
      case 'stability ball':
        return 'Stability Ball';
      case 'weighted':
        return 'Dengan Beban';
      default:
        return _titleCase(value);
    }
  }

  static String localizeTarget(String value) {
    final lower = value.toLowerCase().trim();
    if (AppL10n.isEnglish) return _titleCase(value);
    switch (lower) {
      case 'pectorals':
        return 'Otot Dada';
      case 'lats':
      case 'latissimus dorsi':
        return 'Punggung Lebar (Lats)';
      case 'biceps':
        return 'Bisep';
      case 'triceps':
        return 'Trisep';
      case 'forearms':
        return 'Lengan Bawah';
      case 'delts':
      case 'deltoids':
        return 'Otot Bahu';
      case 'abs':
        return 'Otot Perut';
      case 'quads':
      case 'quadriceps':
        return 'Paha Depan';
      case 'hamstrings':
        return 'Paha Belakang';
      case 'glutes':
        return 'Otot Bokong';
      case 'calves':
        return 'Betis';
      case 'cardiovascular system':
        return 'Kardiovaskular';
      case 'spine':
        return 'Tulang Belakang';
      case 'upper back':
        return 'Punggung Atas';
      case 'traps':
        return 'Trapezius';
      default:
        return _titleCase(value);
    }
  }

  static String _titleCase(String text) {
    if (text.trim().isEmpty) return text;
    return text
        .trim()
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    return ExerciseModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Unknown',
      bodyPart: json['bodyPart'] as String? ?? 'Unknown',
      equipment: json['equipment'] as String? ?? 'Unknown',
      target: json['target'] as String? ?? 'Unknown',
      gifUrl: json['gifUrl'] as String? ?? '',
      secondaryMuscles: (json['secondaryMuscles'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      instructions: (json['instructions'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'bodyPart': bodyPart,
      'equipment': equipment,
      'target': target,
      'gifUrl': gifUrl,
      'secondaryMuscles': secondaryMuscles,
      'instructions': instructions,
    };
  }
}
