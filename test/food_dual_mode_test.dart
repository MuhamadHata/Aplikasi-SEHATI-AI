import 'package:flutter_test/flutter_test.dart';
import 'package:sehati_ai/inti/model/model.dart';

void main() {
  group('Dual-Mode Food Detection Tests', () {
    test('FoodComponent serialization and defaults', () {
      const comp = FoodComponent(
        name: 'Telur Orak-Arik',
        emoji: '🍳',
        portion: '1 Porsi (60g)',
        calories: 110,
        protein: 7.5,
        carbs: 1.2,
        fat: 8.1,
        confidence: 0.95,
        category: 'Lauk Telur',
      );

      final json = comp.toJson();
      expect(json['name'], 'Telur Orak-Arik');
      expect(json['calories'], 110);
      expect(json['confidence'], 0.95);

      final reconstructed = FoodComponent.fromJson(json);
      expect(reconstructed.name, 'Telur Orak-Arik');
      expect(reconstructed.calories, 110);
      expect(reconstructed.protein, 7.5);
    });

    test('FoodItem with components correctly indicates composite meal', () {
      const bentoComponents = [
        FoodComponent(
          name: 'Nasi Putih',
          emoji: '🍚',
          portion: '1 Porsi (150g)',
          calories: 195,
          protein: 3.8,
          carbs: 42.5,
          fat: 0.3,
          confidence: 0.96,
        ),
        FoodComponent(
          name: 'Ayam Crispy',
          emoji: '🍗',
          portion: '1 Potong (100g)',
          calories: 295,
          protein: 18.5,
          carbs: 8.9,
          fat: 19.1,
          confidence: 0.94,
        ),
        FoodComponent(
          name: 'Telur Orak-Arik',
          emoji: '🍳',
          portion: '1 Porsi (60g)',
          calories: 110,
          protein: 7.5,
          carbs: 1.2,
          fat: 8.1,
          confidence: 0.95,
        ),
      ];

      final totalCal = bentoComponents.fold<int>(0, (s, c) => s + c.calories);
      expect(totalCal, 600);

      const foodItem = FoodItem(
        id: 1,
        name: 'Nasi Bento Ayam Crispy & Telur Orak-Arik',
        emoji: '🍱',
        calories: 600,
        protein: 29.8,
        carbs: 52.6,
        fat: 27.5,
        fiber: 2.1,
        category: 'Makanan Utama',
        serving: '1 Paket Lengkap',
        recommendation: 'Menu bergizi seimbang tinggi protein.',
        components: bentoComponents,
        isComposite: true,
      );

      expect(foodItem.isComposite, true);
      expect(foodItem.components.length, 3);
      expect(foodItem.components.any((c) => c.name == 'Telur Orak-Arik'), true);
      expect(foodItem.components.any((c) => c.name == 'Ayam Crispy'), true);
      expect(foodItem.components.any((c) => c.name == 'Nasi Putih'), true);
    });

    test('FoodComponent parses box_2d coordinates properly', () {
      final json = {
        'name': 'Air Mineral (Aqua)',
        'emoji': '💧',
        'portion': '1 Botol (600ml)',
        'calories': 0,
        'protein': 0.0,
        'carbs': 0.0,
        'fat': 0.0,
        'fiber': 0.0,
        'confidence': 0.98,
        'category': 'Minuman Kemasan',
        'box_2d': [96, 342, 312, 658],
      };

      final comp = FoodComponent.fromJson(json);
      expect(comp.name, 'Air Mineral (Aqua)');
      expect(comp.calories, 0);
      expect(comp.box2d, isNotNull);
      expect(comp.box2d!.length, 4);
      expect(comp.box2d![0], 96.0);
      expect(comp.box2d![1], 342.0);
      expect(comp.box2d![2], 312.0);
      expect(comp.box2d![3], 658.0);
    });
  });
}

