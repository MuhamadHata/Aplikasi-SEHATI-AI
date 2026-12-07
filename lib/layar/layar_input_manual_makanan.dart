// ==========================================
// BAGIAN: LAYAR INPUT MANUAL MAKANAN, MINUMAN & JAJAN VISUAL INTERAKTIF
// - Judul: Isi Porsi (Piring, Minuman & Jajanan berbasis database & foto scraping)
// - Tab 1: Piring (Makanan Pokok, Sayur-Sayuran, Lauk-Pauk, Buah-Buahan)
// - Tab 2: Minuman (Tap visual untuk cari minuman; ukuran, gula, suhu & topping adaptif)
// - Tab 3: Jajanan (Piring Jajanan Interaktif + Grid Tambah Cepat)
// ==========================================

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../inti/data/katalog_makanan_lengkap.dart';
import '../inti/l10n/app_l10n.dart';
import '../inti/layanan/layanan_dataset.dart';
import '../penyedia/penyedia_aktivitas.dart';

enum _ManualVisualTab { food, drink, dessert }

class _PlateSlotSelection {
  final FoodCatalogItem item;
  final FoodVisualSlot slot;
  int qty;

  _PlateSlotSelection({
    required this.item,
    required this.slot,
    this.qty = 1,
  });

  int get totalCalories => item.calories * qty;
  double get totalProtein => item.protein * qty;
  double get totalCarbs => item.carbs * qty;
  double get totalFat => item.fat * qty;
  double get totalFiber => item.fiber * qty;
  double get totalSugar => item.sugar * qty;
}

class _CupSizeOption {
  final String id;
  final String labelId;
  final String labelEn;
  final int ml;
  final double mult;
  final double fillPct;

  const _CupSizeOption({
    required this.id,
    required this.labelId,
    required this.labelEn,
    required this.ml,
    required this.mult,
    required this.fillPct,
  });
}

class _SugarLevelOption {
  final double id;
  final String label;
  final int addedSugar;
  final Color color;

  const _SugarLevelOption({
    required this.id,
    required this.label,
    required this.addedSugar,
    required this.color,
  });
}

class _DrinkToppingOption {
  final String id;
  final String name;
  final int cal;
  final double sugar;
  final int dotColorHex;

  const _DrinkToppingOption({
    required this.id,
    required this.name,
    required this.cal,
    required this.sugar,
    required this.dotColorHex,
  });
}

class _DrinkCustomizeConfig {
  final String profile;
  final String defaultSizeId;
  final List<_CupSizeOption> sizes;
  final bool sugarLocked;
  final String lockedSugarTextId;
  final String lockedSugarTextEn;
  final List<_SugarLevelOption> sugarLevels;
  final String coldLabelId;
  final String coldLabelEn;
  final String warmLabelId;
  final String warmLabelEn;
  final List<_DrinkToppingOption> toppings;

  const _DrinkCustomizeConfig({
    required this.profile,
    required this.defaultSizeId,
    required this.sizes,
    required this.sugarLocked,
    this.lockedSugarTextId = '',
    this.lockedSugarTextEn = '',
    required this.sugarLevels,
    required this.coldLabelId,
    required this.coldLabelEn,
    required this.warmLabelId,
    required this.warmLabelEn,
    required this.toppings,
  });
}

class _SavedDrinkEntry {
  final String uid;
  final FoodCatalogItem drink;
  final String sizeId;
  final double sugarLevel;
  final bool withIce;
  final List<String> toppingIds;

  const _SavedDrinkEntry({
    required this.uid,
    required this.drink,
    required this.sizeId,
    required this.sugarLevel,
    required this.withIce,
    required this.toppingIds,
  });
}

class ManualFoodSearchScreen extends StatefulWidget {
  const ManualFoodSearchScreen({super.key});

  @override
  State<ManualFoodSearchScreen> createState() => _ManualFoodSearchScreenState();
}

class _ManualFoodSearchScreenState extends State<ManualFoodSearchScreen> {
  _ManualVisualTab _activeTab = _ManualVisualTab.food;
  String _selectedMealTime = 'siang';

  // Piring Utama (4 kuadran: pokok, sayur, lauk, buah) & Jajanan
  final List<_PlateSlotSelection> _plateItems = [];
  final List<_PlateSlotSelection> _dessertItems = [];

  // Minuman Aktif (kosong saat awal hingga user memilih minuman) + Daftar Gelas
  FoodCatalogItem? _activeDrink;
  String _activeCupSizeId = 'M';
  double _activeSugarLevel = 0.0;
  bool _withIce = true;
  final List<String> _activeToppingIds = [];
  final List<_SavedDrinkEntry> _savedDrinks = [];

  static const _tLemon = _DrinkToppingOption(
    id: 'lemon',
    name: 'Irisan Lemon',
    cal: 4,
    sugar: 0.4,
    dotColorHex: 0xFFFACC15,
  );
  static const _tMint = _DrinkToppingOption(
    id: 'mint',
    name: 'Daun Mint',
    cal: 1,
    sugar: 0.0,
    dotColorHex: 0xFF22C55E,
  );
  static const _tChia = _DrinkToppingOption(
    id: 'chia',
    name: 'Chia Seeds',
    cal: 28,
    sugar: 0.0,
    dotColorHex: 0xFF475569,
  );
  static const _tShot = _DrinkToppingOption(
    id: 'shot',
    name: 'Extra Shot Espresso',
    cal: 5,
    sugar: 0.0,
    dotColorHex: 0xFF3E2723,
  );
  static const _tOat = _DrinkToppingOption(
    id: 'oat',
    name: 'Susu Oat / Almond',
    cal: 35,
    sugar: 2.0,
    dotColorHex: 0xFFFDE68A,
  );
  static const _tCaramel = _DrinkToppingOption(
    id: 'caramel',
    name: 'Saus Karamel / Aren',
    cal: 42,
    sugar: 9.0,
    dotColorHex: 0xFFB45309,
  );
  static const _tCream = _DrinkToppingOption(
    id: 'cream',
    name: 'Whipped Cream',
    cal: 65,
    sugar: 4.0,
    dotColorHex: 0xFFFFFBEB,
  );
  static const _tBoba = _DrinkToppingOption(
    id: 'boba',
    name: 'Boba Mutiara',
    cal: 75,
    sugar: 11.0,
    dotColorHex: 0xFF1E1B18,
  );
  static const _tCincau = _DrinkToppingOption(
    id: 'cincau',
    name: 'Cincau Hitam',
    cal: 25,
    sugar: 3.0,
    dotColorHex: 0xFF0F172A,
  );
  static const _tNata = _DrinkToppingOption(
    id: 'nata',
    name: 'Nata de Coco',
    cal: 35,
    sugar: 7.0,
    dotColorHex: 0xFFF8FAFC,
  );
  static const _tCheese = _DrinkToppingOption(
    id: 'cheese',
    name: 'Cheese Foam',
    cal: 95,
    sugar: 5.0,
    dotColorHex: 0xFFFEF3C7,
  );
  static const _tPudding = _DrinkToppingOption(
    id: 'pudding',
    name: 'Egg Pudding',
    cal: 65,
    sugar: 7.0,
    dotColorHex: 0xFFFBBF24,
  );
  static const _tHoney = _DrinkToppingOption(
    id: 'honey',
    name: 'Madu Murni',
    cal: 32,
    sugar: 8.0,
    dotColorHex: 0xFFD97706,
  );
  static const _tYogurt = _DrinkToppingOption(
    id: 'yogurt',
    name: 'Yogurt Plain',
    cal: 40,
    sugar: 3.5,
    dotColorHex: 0xFFF1F5F9,
  );
  static const _tChoco = _DrinkToppingOption(
    id: 'choco',
    name: 'Susu Cokelat',
    cal: 55,
    sugar: 10.0,
    dotColorHex: 0xFF5D4037,
  );
  static const _tKolang = _DrinkToppingOption(
    id: 'kolang',
    name: 'Kolang-Kaling',
    cal: 25,
    sugar: 4.0,
    dotColorHex: 0xFFE2E8F0,
  );
  static const _tRonde = _DrinkToppingOption(
    id: 'ronde',
    name: 'Kacang & Ronde',
    cal: 48,
    sugar: 4.5,
    dotColorHex: 0xFFFDA4AF,
  );

  static const _tSelasih = _DrinkToppingOption(
    id: 'selasih',
    name: 'Biji Selasih',
    cal: 15,
    sugar: 0.0,
    dotColorHex: 0xFF1E293B,
  );
  static const _tDagingKelapa = _DrinkToppingOption(
    id: 'kelapa_daging',
    name: 'Daging Kelapa',
    cal: 45,
    sugar: 2.0,
    dotColorHex: 0xFFF8FAFC,
  );
  static const _tNipis = _DrinkToppingOption(
    id: 'nipis',
    name: 'Jeruk Nipis',
    cal: 5,
    sugar: 0.5,
    dotColorHex: 0xFF84CC16,
  );
  static const _tLeci = _DrinkToppingOption(
    id: 'leci',
    name: 'Buah Leci',
    cal: 28,
    sugar: 6.5,
    dotColorHex: 0xFFFDF2F8,
  );
  static const _tNangka = _DrinkToppingOption(
    id: 'nangka',
    name: 'Nangka Potong',
    cal: 35,
    sugar: 7.0,
    dotColorHex: 0xFFFACC15,
  );
  static const _tTapai = _DrinkToppingOption(
    id: 'tapai',
    name: 'Tapai / Ketan',
    cal: 48,
    sugar: 8.0,
    dotColorHex: 0xFF334155,
  );
  static const _tSantan = _DrinkToppingOption(
    id: 'santan',
    name: 'Santan Kental',
    cal: 55,
    sugar: 1.0,
    dotColorHex: 0xFFFFFBEB,
  );
  static const _tRoti = _DrinkToppingOption(
    id: 'roti',
    name: 'Roti Tawar Potong',
    cal: 45,
    sugar: 2.0,
    dotColorHex: 0xFFFDE68A,
  );
  static const _tSkm = _DrinkToppingOption(
    id: 'skm',
    name: 'Susu Kental Manis',
    cal: 58,
    sugar: 10.5,
    dotColorHex: 0xFFFEF9C3,
  );
  static const _tOreo = _DrinkToppingOption(
    id: 'oreo',
    name: 'Oreo Crumb',
    cal: 65,
    sugar: 6.0,
    dotColorHex: 0xFF1E1B18,
  );

  static const List<_DrinkToppingOption> _allToppings = [
    _tLemon,
    _tMint,
    _tChia,
    _tSelasih,
    _tDagingKelapa,
    _tNipis,
    _tLeci,
    _tNangka,
    _tTapai,
    _tSantan,
    _tRoti,
    _tSkm,
    _tOreo,
    _tShot,
    _tOat,
    _tCaramel,
    _tCream,
    _tBoba,
    _tCincau,
    _tNata,
    _tCheese,
    _tPudding,
    _tHoney,
    _tYogurt,
    _tChoco,
    _tKolang,
    _tRonde,
  ];

  static const List<_SugarLevelOption> _defaultSugarLevels = [
    _SugarLevelOption(
      id: 0.0,
      label: '0% Tawar',
      addedSugar: 0,
      color: Color(0xFF10B981),
    ),
    _SugarLevelOption(
      id: 50.0,
      label: '50% Sedikit',
      addedSugar: 9,
      color: Color(0xFF0D9488),
    ),
    _SugarLevelOption(
      id: 100.0,
      label: '100% Normal',
      addedSugar: 18,
      color: Color(0xFFF59E0B),
    ),
    _SugarLevelOption(
      id: 120.0,
      label: '120% Manis',
      addedSugar: 24,
      color: Color(0xFFDC2626),
    ),
  ];

  _DrinkCustomizeConfig _drinkConfigFor(FoodCatalogItem drink) {
    final profile = drink.resolveDrinkProfile();
    final low = drink.name.toLowerCase();
    switch (profile) {
      case 'water':
        final isCoconut = low.contains('kelapa') || low.contains('hydro');
        final isMojito = low.contains('mojito') || low.contains('infused');
        return _DrinkCustomizeConfig(
          profile: 'water',
          defaultSizeId: isCoconut ? 'M' : 'Gelas',
          sizes: isCoconut
              ? const [
                  _CupSizeOption(
                      id: 'S', labelId: 'Gelas (250ml)', labelEn: 'Glass (250ml)', ml: 250, mult: 0.85, fillPct: 0.50),
                  _CupSizeOption(
                      id: 'M', labelId: 'Sedang (350ml)', labelEn: 'Med (350ml)', ml: 350, mult: 1.0, fillPct: 0.68),
                  _CupSizeOption(
                      id: 'L', labelId: '1 Butir (500ml)', labelEn: '1 Fruit (500ml)', ml: 500, mult: 1.4, fillPct: 0.84),
                  _CupSizeOption(
                      id: 'XL', labelId: 'Jumbo (750ml)', labelEn: 'Jumbo (750ml)', ml: 750, mult: 2.0, fillPct: 0.95),
                ]
              : const [
                  _CupSizeOption(
                      id: 'XS', labelId: 'Gelas Kecil (180ml)', labelEn: 'Small Glass (180ml)', ml: 180, mult: 0.72, fillPct: 0.48),
                  _CupSizeOption(
                      id: 'Gelas', labelId: 'Gelas (250ml)', labelEn: 'Glass (250ml)', ml: 250, mult: 1.0, fillPct: 0.64),
                  _CupSizeOption(
                      id: 'Botol', labelId: 'Botol (600ml)', labelEn: 'Bottle (600ml)', ml: 600, mult: 2.4, fillPct: 0.82),
                  _CupSizeOption(
                      id: 'Liter', labelId: 'Botol Besar (1500ml)', labelEn: 'Large Bottle (1.5L)', ml: 1500, mult: 6.0, fillPct: 0.96),
                ],
          sugarLocked: !isMojito,
          lockedSugarTextId: '0% Murni Tanpa Gula Tambahan',
          lockedSugarTextEn: '0% Pure No Added Sugar',
          sugarLevels: isMojito
              ? const [
                  _SugarLevelOption(id: 0.0, label: '0% Tanpa Gula', addedSugar: 0, color: Color(0xFF10B981)),
                  _SugarLevelOption(id: 50.0, label: '50% Sedikit', addedSugar: 7, color: Color(0xFF0D9488)),
                  _SugarLevelOption(id: 100.0, label: '100% Normal', addedSugar: 14, color: Color(0xFFF59E0B)),
                ]
              : const [
                  _SugarLevelOption(id: 0.0, label: '0% Murni', addedSugar: 0, color: Color(0xFF10B981)),
                ],
          coldLabelId: '🧊 Dingin / Es',
          coldLabelEn: '🧊 Chilled / Iced',
          warmLabelId: '💧 Suhu Ruang',
          warmLabelEn: '💧 Room Temp',
          toppings: isCoconut
              ? const [_tDagingKelapa, _tNipis, _tSelasih, _tNata]
              : (isMojito
                  ? const [_tNipis, _tMint, _tSelasih]
                  : const [_tLemon, _tMint, _tChia]),
        );

      case 'esTradisional':
        final isCincauOrDawet = low.contains('cendol') ||
            low.contains('dawet') ||
            low.contains('cincau');
        final isTelerOrCampur = low.contains('teler') ||
            low.contains('campur') ||
            low.contains('pisang ijo') ||
            low.contains('doger');
        return _DrinkCustomizeConfig(
          profile: 'bobaTea',
          defaultSizeId: 'M',
          sizes: const [
            _CupSizeOption(
                id: 'S', labelId: 'Kecil (250ml)', labelEn: 'Small (250ml)', ml: 250, mult: 0.78, fillPct: 0.50),
            _CupSizeOption(
                id: 'M', labelId: 'Gelas (350ml)', labelEn: 'Regular (350ml)', ml: 350, mult: 1.0, fillPct: 0.68),
            _CupSizeOption(
                id: 'L', labelId: 'Mangkuk (450ml)', labelEn: 'Bowl (450ml)', ml: 450, mult: 1.28, fillPct: 0.84),
            _CupSizeOption(
                id: 'XL', labelId: 'Jumbo (600ml)', labelEn: 'Jumbo (600ml)', ml: 600, mult: 1.65, fillPct: 0.96),
          ],
          sugarLocked: false,
          sugarLevels: const [
            _SugarLevelOption(id: 0.0, label: '0% Tawar', addedSugar: 0, color: Color(0xFF10B981)),
            _SugarLevelOption(id: 50.0, label: '50% Sedikit', addedSugar: 8, color: Color(0xFF0D9488)),
            _SugarLevelOption(id: 100.0, label: '100% Normal', addedSugar: 16, color: Color(0xFFF59E0B)),
          ],
          coldLabelId: '🧊 Pakai Es',
          coldLabelEn: '🧊 Iced',
          warmLabelId: '🥤 Tanpa Es',
          warmLabelEn: '🥤 No Ice',
          toppings: isTelerOrCampur
              ? const [_tNangka, _tTapai, _tSantan, _tSkm, _tKolang, _tNata]
              : (isCincauOrDawet
                  ? const [_tNangka, _tTapai, _tSantan, _tCincau, _tSelasih]
                  : const [_tNipis, _tSelasih, _tNata]),
        );

      case 'coffee':
        final isBlackCoffee = low.contains('tubruk') ||
            low.contains('espresso') ||
            low.contains('americano') ||
            low.contains('cold brew') ||
            low.contains('gayo') ||
            low.contains('jos');
        return _DrinkCustomizeConfig(
          profile: 'coffee',
          defaultSizeId: 'M',
          sizes: isBlackCoffee
              ? const [
                  _CupSizeOption(
                      id: 'XS', labelId: 'Shot (60ml)', labelEn: 'Shot (60ml)', ml: 60, mult: 0.45, fillPct: 0.36),
                  _CupSizeOption(
                      id: 'S', labelId: 'Cangkir (150ml)', labelEn: 'Cup (150ml)', ml: 150, mult: 0.75, fillPct: 0.56),
                  _CupSizeOption(
                      id: 'M', labelId: 'Sedang (250ml)', labelEn: 'Med (250ml)', ml: 250, mult: 1.0, fillPct: 0.74),
                  _CupSizeOption(
                      id: 'L', labelId: 'Besar (350ml)', labelEn: 'Large (350ml)', ml: 350, mult: 1.38, fillPct: 0.92),
                ]
              : const [
                  _CupSizeOption(
                      id: 'S', labelId: 'Mini (200ml)', labelEn: 'Mini (200ml)', ml: 200, mult: 0.72, fillPct: 0.50),
                  _CupSizeOption(
                      id: 'M', labelId: 'Reguler (250ml)', labelEn: 'Reg (250ml)', ml: 250, mult: 1.0, fillPct: 0.68),
                  _CupSizeOption(
                      id: 'L', labelId: 'Sedang (350ml)', labelEn: 'Med (350ml)', ml: 350, mult: 1.35, fillPct: 0.84),
                  _CupSizeOption(
                      id: 'XL', labelId: 'Large (500ml)', labelEn: 'Large (500ml)', ml: 500, mult: 1.85, fillPct: 0.96),
                ],
          sugarLocked: false,
          sugarLevels: const [
            _SugarLevelOption(id: 0.0, label: '0% Pahit', addedSugar: 0, color: Color(0xFF10B981)),
            _SugarLevelOption(id: 50.0, label: '50% Less', addedSugar: 8, color: Color(0xFF0D9488)),
            _SugarLevelOption(id: 100.0, label: '100% Normal', addedSugar: 16, color: Color(0xFFF59E0B)),
            _SugarLevelOption(id: 120.0, label: 'Extra Aren', addedSugar: 22, color: Color(0xFFDC2626)),
          ],
          coldLabelId: '🧊 Pakai Es',
          coldLabelEn: '🧊 Iced',
          warmLabelId: '♨️ Hangat',
          warmLabelEn: '♨️ Hot',
          toppings: isBlackCoffee
              ? const [_tShot, _tOat, _tSkm]
              : const [_tShot, _tOat, _tCaramel, _tCream, _tCincau],
        );

      case 'bobaTea':
        final isBobaCafe = low.contains('boba') ||
            low.contains('taro') ||
            low.contains('thai') ||
            low.contains('matcha') ||
            low.contains('hojicha') ||
            low.contains('teh tarik') ||
            low.contains('cokelat') ||
            low.contains('chocolate');
        return _DrinkCustomizeConfig(
          profile: 'bobaTea',
          defaultSizeId: 'M',
          sizes: isBobaCafe
              ? const [
                  _CupSizeOption(
                      id: 'S', labelId: 'Mini (250ml)', labelEn: 'Mini (250ml)', ml: 250, mult: 0.72, fillPct: 0.50),
                  _CupSizeOption(
                      id: 'M', labelId: 'Sedang (350ml)', labelEn: 'Med (350ml)', ml: 350, mult: 1.0, fillPct: 0.68),
                  _CupSizeOption(
                      id: 'L', labelId: 'Besar (500ml)', labelEn: 'Large (500ml)', ml: 500, mult: 1.38, fillPct: 0.84),
                  _CupSizeOption(
                      id: 'XL', labelId: 'Jumbo (700ml)', labelEn: 'Jumbo (700ml)', ml: 700, mult: 1.85, fillPct: 0.96),
                ]
              : const [
                  _CupSizeOption(
                      id: 'S', labelId: 'Kecil (200ml)', labelEn: 'Small (200ml)', ml: 200, mult: 0.72, fillPct: 0.50),
                  _CupSizeOption(
                      id: 'M', labelId: 'Sedang (300ml)', labelEn: 'Med (300ml)', ml: 300, mult: 1.0, fillPct: 0.68),
                  _CupSizeOption(
                      id: 'L', labelId: 'Besar (400ml)', labelEn: 'Large (400ml)', ml: 400, mult: 1.32, fillPct: 0.84),
                  _CupSizeOption(
                      id: 'XL', labelId: 'Jumbo (500ml)', labelEn: 'Jumbo (500ml)', ml: 500, mult: 1.65, fillPct: 0.96),
                ],
          sugarLocked: false,
          sugarLevels: _defaultSugarLevels,
          coldLabelId: '🧊 Pakai Es',
          coldLabelEn: '🧊 Iced',
          warmLabelId: '♨️ Hangat',
          warmLabelEn: '♨️ Hot',
          toppings: isBobaCafe
              ? const [_tBoba, _tCincau, _tCheese, _tPudding, _tNata, _tOreo]
              : (low.contains('leci') || low.contains('lychee')
                  ? const [_tLeci, _tSelasih, _tNata, _tLemon]
                  : const [_tLemon, _tSelasih, _tNata, _tCincau]),
        );

      case 'juiceSmoothie':
        final isAvocado = low.contains('alpukat');
        return _DrinkCustomizeConfig(
          profile: 'juiceSmoothie',
          defaultSizeId: 'M',
          sizes: const [
            _CupSizeOption(
                id: 'S', labelId: 'Mini (200ml)', labelEn: 'Mini (200ml)', ml: 200, mult: 0.72, fillPct: 0.50),
            _CupSizeOption(
                id: 'M', labelId: 'Sedang (300ml)', labelEn: 'Med (300ml)', ml: 300, mult: 1.0, fillPct: 0.68),
            _CupSizeOption(
                id: 'L', labelId: 'Besar (400ml)', labelEn: 'Large (400ml)', ml: 400, mult: 1.32, fillPct: 0.84),
            _CupSizeOption(
                id: 'XL', labelId: 'Jumbo (500ml)', labelEn: 'Jumbo (500ml)', ml: 500, mult: 1.65, fillPct: 0.96),
          ],
          sugarLocked: false,
          sugarLevels: const [
            _SugarLevelOption(id: 0.0, label: '0% Murni', addedSugar: 0, color: Color(0xFF10B981)),
            _SugarLevelOption(id: 50.0, label: '50% Less', addedSugar: 7, color: Color(0xFF0D9488)),
            _SugarLevelOption(id: 100.0, label: '100% Manis', addedSugar: 14, color: Color(0xFFF59E0B)),
          ],
          coldLabelId: '🧊 Dingin / Es',
          coldLabelEn: '🧊 Iced',
          warmLabelId: '🥤 Tanpa Es',
          warmLabelEn: '🥤 No Ice',
          toppings: isAvocado
              ? const [_tChoco, _tShot, _tHoney, _tChia]
              : const [_tHoney, _tChia, _tSelasih, _tYogurt],
        );

      case 'herbalHot':
        final isJamu = low.contains('jamu');
        final isSekoteng = low.contains('sekoteng') ||
            low.contains('bandrek') ||
            low.contains('bajigur') ||
            low.contains('stmj');
        return _DrinkCustomizeConfig(
          profile: 'herbalHot',
          defaultSizeId: 'M',
          sizes: isJamu
              ? const [
                  _CupSizeOption(
                      id: 'XS', labelId: 'Sloki (100ml)', labelEn: 'Shot (100ml)', ml: 100, mult: 0.55, fillPct: 0.42),
                  _CupSizeOption(
                      id: 'S', labelId: 'Gelas Kecil (180ml)', labelEn: 'Small (180ml)', ml: 180, mult: 0.85, fillPct: 0.60),
                  _CupSizeOption(
                      id: 'M', labelId: 'Gelas (250ml)', labelEn: 'Glass (250ml)', ml: 250, mult: 1.0, fillPct: 0.78),
                  _CupSizeOption(
                      id: 'L', labelId: 'Botol (350ml)', labelEn: 'Bottle (350ml)', ml: 350, mult: 1.4, fillPct: 0.94),
                ]
              : const [
                  _CupSizeOption(
                      id: 'S', labelId: 'Cangkir Kecil (150ml)', labelEn: 'Cup (150ml)', ml: 150, mult: 0.70, fillPct: 0.48),
                  _CupSizeOption(
                      id: 'M', labelId: 'Cangkir (250ml)', labelEn: 'Mug (250ml)', ml: 250, mult: 1.0, fillPct: 0.68),
                  _CupSizeOption(
                      id: 'L', labelId: 'Mug Besar (350ml)', labelEn: 'Large Mug (350ml)', ml: 350, mult: 1.38, fillPct: 0.84),
                  _CupSizeOption(
                      id: 'XL', labelId: 'Mangkuk (450ml)', labelEn: 'Bowl (450ml)', ml: 450, mult: 1.75, fillPct: 0.95),
                ],
          sugarLocked: false,
          sugarLevels: const [
            _SugarLevelOption(id: 0.0, label: '0% Tawar', addedSugar: 0, color: Color(0xFF10B981)),
            _SugarLevelOption(id: 50.0, label: '50% Aren', addedSugar: 7, color: Color(0xFF0D9488)),
            _SugarLevelOption(id: 100.0, label: '100% Normal', addedSugar: 14, color: Color(0xFFF59E0B)),
          ],
          coldLabelId: '🧊 Pakai Es',
          coldLabelEn: '🧊 Iced',
          warmLabelId: '♨️ Hangat',
          warmLabelEn: '♨️ Warm',
          toppings: isJamu
              ? const [_tHoney, _tNipis]
              : (isSekoteng
                  ? const [_tKolang, _tRonde, _tRoti, _tSkm, _tHoney]
                  : const [_tHoney, _tLemon, _tKolang]),
        );

      case 'packagedSoda':
      case 'milkAlt':
      default:
        final base = drink.baseMl > 0 ? drink.baseMl : 250;
        final isMiniBottle = low.contains('yakult') || base <= 120;
        final isSoda = low.contains('soda') || low.contains('cola');
        return _DrinkCustomizeConfig(
          profile: profile == 'milkAlt' ? 'milkAlt' : 'packagedSoda',
          defaultSizeId: 'M',
          sizes: isMiniBottle
              ? [
                  _CupSizeOption(
                      id: 'S', labelId: '1 Botol (${base}ml)', labelEn: '1 Bottle (${base}ml)', ml: base, mult: 1.0, fillPct: 0.48),
                  _CupSizeOption(
                      id: 'M', labelId: '2 Botol (${base * 2}ml)', labelEn: '2 Bottles (${base * 2}ml)', ml: base * 2, mult: 2.0, fillPct: 0.68),
                  _CupSizeOption(
                      id: 'L', labelId: '3 Botol (${base * 3}ml)', labelEn: '3 Bottles (${base * 3}ml)', ml: base * 3, mult: 3.0, fillPct: 0.84),
                  _CupSizeOption(
                      id: 'XL', labelId: '5 Botol (${base * 5}ml)', labelEn: '5 Bottles (${base * 5}ml)', ml: base * 5, mult: 5.0, fillPct: 0.96),
                ]
              : (profile == 'milkAlt'
                  ? const [
                      _CupSizeOption(
                          id: 'S', labelId: 'Kotak Mini (200ml)', labelEn: 'Mini (200ml)', ml: 200, mult: 0.8, fillPct: 0.50),
                      _CupSizeOption(
                          id: 'M', labelId: 'Gelas (250ml)', labelEn: 'Glass (250ml)', ml: 250, mult: 1.0, fillPct: 0.68),
                      _CupSizeOption(
                          id: 'L', labelId: 'Besar (350ml)', labelEn: 'Large (350ml)', ml: 350, mult: 1.4, fillPct: 0.84),
                      _CupSizeOption(
                          id: 'XL', labelId: 'Jumbo (500ml)', labelEn: 'Jumbo (500ml)', ml: 500, mult: 2.0, fillPct: 0.96),
                    ]
                  : [
                      const _CupSizeOption(
                          id: 'S', labelId: 'Mini (200ml)', labelEn: 'Mini (200ml)', ml: 200, mult: 0.8, fillPct: 0.48),
                      _CupSizeOption(
                          id: 'M', labelId: 'Kaleng / Kemasan (${base}ml)', labelEn: 'Pack (${base}ml)', ml: base, mult: 1.0, fillPct: 0.68),
                      const _CupSizeOption(
                          id: 'L', labelId: 'Botol (350ml)', labelEn: 'Bottle (350ml)', ml: 350, mult: 1.4, fillPct: 0.84),
                      const _CupSizeOption(
                          id: 'XL', labelId: 'Botol Besar (500ml)', labelEn: 'Large Bottle (500ml)', ml: 500, mult: 2.0, fillPct: 0.96),
                    ]),
          sugarLocked: profile != 'milkAlt',
          lockedSugarTextId: 'Takaran Gula Sesuai Kemasan',
          lockedSugarTextEn: 'Fixed Packaged Sugar',
          sugarLevels: profile == 'milkAlt'
              ? _defaultSugarLevels.take(3).toList()
              : const [
                  _SugarLevelOption(id: 100.0, label: 'Sesuai Kemasan', addedSugar: 0, color: Color(0xFF0284C7)),
                ],
          coldLabelId: '🧊 Dingin / Es',
          coldLabelEn: '🧊 Chilled / Iced',
          warmLabelId: '🥤 Suhu Ruang',
          warmLabelEn: '🥤 Room Temp',
          toppings: profile == 'milkAlt'
              ? const [_tHoney, _tChia, _tChoco, _tCream, _tOreo]
              : (isSoda ? const [_tLemon, _tMint] : const []),
        );
    }
  }

  @override
  void initState() {
    super.initState();
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 10) {
      _selectedMealTime = 'sarapan';
    } else if (hour >= 10 && hour < 16) {
      _selectedMealTime = 'siang';
    } else {
      _selectedMealTime = 'malam';
    }

    KatalogMakananLengkap.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
    DatasetService.instance.loadNutritionDataset();
  }

  bool _isPlainWater(FoodCatalogItem item) {
    final lower = item.name.toLowerCase();
    return (lower.contains('air putih') ||
            lower.contains('air mineral') ||
            lower.contains('infused water')) &&
        item.calories <= 10;
  }

  void _switchTab(_ManualVisualTab tab) {
    setState(() {
      _activeTab = tab;
      if (tab == _ManualVisualTab.food && _selectedMealTime == 'camilan') {
        _selectedMealTime = 'siang';
      }
    });
  }

  List<FoodCatalogItem> _itemsForSlot(FoodVisualSlot slot) =>
      KatalogMakananLengkap.bySlot(slot);

  ({
    FoodCatalogItem drink,
    _CupSizeOption size,
    _SugarLevelOption sugarOpt,
    List<_DrinkToppingOption> toppings,
    int calories,
    double sugar,
    double carbs,
    double protein,
    double fat,
    int caffeineMg,
    bool zeroSugarOnly,
    _DrinkCustomizeConfig config,
  }) _computeDrinkNutrition({
    required FoodCatalogItem drink,
    required String sizeId,
    required double sugarLevel,
    required List<String> toppingIds,
  }) {
    final cfg = _drinkConfigFor(drink);
    final sObj = cfg.sizes.firstWhere(
      (s) => s.id == sizeId,
      orElse: () => cfg.sizes.first,
    );
    final gObj = cfg.sugarLevels.firstWhere(
      (g) => g.id == sugarLevel,
      orElse: () => cfg.sugarLevels.first,
    );
    final validToppingIds = cfg.toppings.map((t) => t.id).toSet();
    final tObjs = _allToppings
        .where((t) => validToppingIds.contains(t.id) && toppingIds.contains(t.id))
        .toList();

    final zeroOnly = _isPlainWater(drink);
    final addedSugar = (zeroOnly || cfg.sugarLocked)
        ? 0.0
        : (gObj.addedSugar * sObj.mult).roundToDouble();
    final baseMl = drink.baseMl > 0 ? drink.baseMl : 250;
    final volumeRatio = sObj.ml / baseMl;
    final baseSugar = zeroOnly
        ? 0.0
        : (cfg.sugarLocked
            ? drink.sugar * volumeRatio
            : drink.sugar * volumeRatio * 0.45);
    final topSugar = tObjs.fold<double>(0, (s, t) => s + t.sugar);
    final topCal = tObjs.fold<int>(0, (s, t) => s + t.cal);

    final totalSugar =
        double.parse((baseSugar + addedSugar + topSugar).toStringAsFixed(1));
    final nonSugarCal = math.max(0, drink.calories - (drink.sugar * 4).round());
    final totalCal = zeroOnly
        ? topCal
        : ((nonSugarCal * volumeRatio) +
                ((baseSugar + addedSugar) * 4) +
                topCal)
            .round();

    return (
      drink: drink,
      size: sObj,
      sugarOpt: gObj,
      toppings: tObjs,
      calories: totalCal,
      sugar: totalSugar,
      carbs: double.parse(
          ((drink.carbs * volumeRatio * 0.4) + totalSugar).toStringAsFixed(1)),
      protein: double.parse((drink.protein * volumeRatio).toStringAsFixed(1)),
      fat: double.parse((drink.fat * volumeRatio).toStringAsFixed(1)),
      caffeineMg: (drink.caffeineMg * volumeRatio).round(),
      zeroSugarOnly: zeroOnly,
      config: cfg,
    );
  }

  void _adjustPlateOrDessertQty(
    FoodVisualSlot slot,
    FoodCatalogItem item,
    int delta,
  ) {
    final list = slot == FoodVisualSlot.jajan ? _dessertItems : _plateItems;
    setState(() {
      final idx = list.indexWhere(
        (e) => e.item.name == item.name && e.slot == slot,
      );
      if (idx >= 0) {
        final nextQty = list[idx].qty + delta;
        if (nextQty <= 0) {
          list.removeAt(idx);
        } else {
          list[idx].qty = nextQty.clamp(1, 15);
        }
      } else if (delta > 0) {
        list.add(_PlateSlotSelection(item: item, slot: slot, qty: 1));
      }
    });
  }

  int _qtyForItem(FoodVisualSlot slot, FoodCatalogItem item) {
    final list = slot == FoodVisualSlot.jajan ? _dessertItems : _plateItems;
    final idx =
        list.indexWhere((e) => e.item.name == item.name && e.slot == slot);
    return idx >= 0 ? list[idx].qty : 0;
  }

  void _selectDrink(FoodCatalogItem drink) {
    final cfg = _drinkConfigFor(drink);
    final validTopIds = cfg.toppings.map((t) => t.id).toSet();
    final defaultSugar = cfg.sugarLocked
        ? cfg.sugarLevels.first.id
        : (drink.sugar <= 1
            ? cfg.sugarLevels.first.id
            : cfg.sugarLevels
                .firstWhere(
                  (g) => g.id == 100.0,
                  orElse: () => cfg.sugarLevels.last,
                )
                .id);
    setState(() {
      _activeDrink = drink;
      _activeCupSizeId = cfg.defaultSizeId;
      _withIce = drink.usuallyIced;
      _activeSugarLevel = defaultSugar;
      _activeToppingIds.removeWhere((id) => !validTopIds.contains(id));
    });
  }

  void _addCurrentDrinkToList() {
    final active = _activeDrink;
    if (active == null) return;
    setState(() {
      _savedDrinks.add(
        _SavedDrinkEntry(
          uid: 'drk_${DateTime.now().microsecondsSinceEpoch}',
          drink: active,
          sizeId: _activeCupSizeId,
          sugarLevel: _activeSugarLevel,
          withIce: _withIce,
          toppingIds: List<String>.from(_activeToppingIds),
        ),
      );
      _activeDrink = null;
      _activeCupSizeId = 'M';
      _activeSugarLevel = 0.0;
      _withIce = true;
      _activeToppingIds.clear();
    });
    _showToast(context.trPair(
      'Minuman ditambahkan ke daftar sesi ini',
      'Drink added to current session',
    ));
  }

  void _resetSession({bool notify = true}) {
    setState(() {
      _plateItems.clear();
      _dessertItems.clear();
      _savedDrinks.clear();
      _activeDrink = null;
      _activeCupSizeId = 'M';
      _activeSugarLevel = 0.0;
      _withIce = true;
      _activeToppingIds.clear();
    });
    if (notify) {
      _showToast(context.trPair(
        'Meja makan dikosongkan',
        'Meal table cleared',
      ));
    }
  }

  Future<void> _saveCurrentMeal() async {
    final provider = context.read<ActivityProvider>();
    if (!provider.canLogFoodNow) {
      _showToast(
        context.trPair(
          'Sedang jendela ${provider.fastingInfo.nameId} — catat saat sahur/berbuka.',
          '${provider.fastingInfo.nameEn} fasting window active — log during iftar/suhoor.',
        ),
        isError: true,
      );
      return;
    }

    int savedCount = 0;
    int totalLoggedCalories = 0;
    int waterAdded = 0;

    // 1. Simpan Piring Makanan Utama jika ada isinya
    if (_plateItems.isNotEmpty) {
      int pCal = 0;
      double pPro = 0, pCarb = 0, pFat = 0, pFiber = 0, pSugar = 0;
      final ingredients = <String>[];
      final names = <String>[];
      for (final sel in _plateItems) {
        pCal += sel.totalCalories;
        pPro += sel.totalProtein;
        pCarb += sel.totalCarbs;
        pFat += sel.totalFat;
        pFiber += sel.totalFiber;
        pSugar += sel.totalSugar;
        final suffix = sel.qty > 1 ? ' (${sel.qty}x)' : '';
        names.add('${sel.item.name}$suffix');
        ingredients.add(
            '${sel.item.emoji} ${sel.item.name}$suffix — ${sel.totalCalories} kkal');
      }
      final title = names.length == 1
          ? names.first
          : '${names.take(2).join(' + ')}${names.length > 2 ? ' +${names.length - 2}' : ''}';
      final ok = provider.addFoodLog(
        title,
        pCal,
        emoji: '🍽️',
        protein: double.parse(pPro.toStringAsFixed(1)),
        carbs: double.parse(pCarb.toStringAsFixed(1)),
        fat: double.parse(pFat.toStringAsFixed(1)),
        fiber: double.parse(pFiber.toStringAsFixed(1)),
        sugarGrams: double.parse(pSugar.toStringAsFixed(1)),
        serving: '1 Piring (${_plateItems.length} item)',
        ingredients: ingredients,
        category: 'Isi Porsi',
        mealType: _selectedMealTime,
      );
      if (ok) {
        savedCount++;
        totalLoggedCalories += pCal;
      }
    }

    // 2. Simpan Semua Minuman (Gelas Aktif jika dipilih + Gelas Tersimpan)
    final allDrinkEntries = [
      if (_activeDrink != null)
        _SavedDrinkEntry(
          uid: 'active',
          drink: _activeDrink!,
          sizeId: _activeCupSizeId,
          sugarLevel: _activeSugarLevel,
          withIce: _withIce,
          toppingIds: _activeToppingIds,
        ),
      ..._savedDrinks,
    ];

    for (final entry in allDrinkEntries) {
      final calc = _computeDrinkNutrition(
        drink: entry.drink,
        sizeId: entry.sizeId,
        sugarLevel: entry.sugarLevel,
        toppingIds: entry.toppingIds,
      );
      if (_isPlainWater(entry.drink) && calc.calories == 0) {
        // Hanya catat air mineral ke target hidrasi jika user memang di tab Minuman atau belum memilih makanan lain,
        // atau jika merupakan gelas tambahan yang disengaja.
        if (_activeTab == _ManualVisualTab.drink ||
            _plateItems.isEmpty && _dessertItems.isEmpty ||
            entry.uid != 'active') {
          final glasses = math.max(1, (calc.size.ml / 250).round());
          for (int i = 0; i < glasses; i++) {
            if (provider.addWater()) waterAdded++;
          }
        }
        continue;
      }
      final titleParts = [
        '${entry.drink.name} (${calc.size.id})',
        if (!calc.zeroSugarOnly && calc.sugarOpt.id != 100.0)
          calc.sugarOpt.label,
        if (calc.toppings.isNotEmpty)
          calc.toppings.map((t) => t.name).join('+'),
      ];
      final calToLog = calc.calories > 0 ? calc.calories : 2;
      final ok = provider.addFoodLog(
        titleParts.join(' • '),
        calToLog,
        emoji: entry.drink.emoji,
        protein: calc.protein,
        carbs: calc.carbs,
        fat: calc.fat,
        sugarGrams: calc.sugar,
        caffeineMg: calc.caffeineMg,
        serving: '${calc.size.id} (${calc.size.ml} ml)',
        ingredients: [
          ...entry.drink.ingredients,
          'Ukuran: ${calc.size.ml} ml',
          if (calc.toppings.isNotEmpty)
            'Topping: ${calc.toppings.map((t) => t.name).join(', ')}',
        ],
        category: 'Minuman',
        mealType: _selectedMealTime,
      );
      if (ok) {
        savedCount++;
        totalLoggedCalories += calToLog;
      }
    }

    // 3. Simpan Jajanan & Dessert jika ada isinya
    if (_dessertItems.isNotEmpty) {
      int dCal = 0;
      double dPro = 0, dCarb = 0, dFat = 0, dFiber = 0, dSugar = 0;
      final ingredients = <String>[];
      final names = <String>[];
      for (final sel in _dessertItems) {
        dCal += sel.totalCalories;
        dPro += sel.totalProtein;
        dCarb += sel.totalCarbs;
        dFat += sel.totalFat;
        dFiber += sel.totalFiber;
        dSugar += sel.totalSugar;
        final suffix = sel.qty > 1 ? ' (${sel.qty}x)' : '';
        names.add('${sel.item.name}$suffix');
        ingredients.add(
            '${sel.item.emoji} ${sel.item.name}$suffix — ${sel.totalCalories} kkal');
      }
      final title = names.length == 1
          ? names.first
          : '${names.take(2).join(' + ')}${names.length > 2 ? ' +${names.length - 2}' : ''}';
      final ok = provider.addFoodLog(
        title,
        dCal,
        emoji: _dessertItems.first.item.emoji,
        protein: double.parse(dPro.toStringAsFixed(1)),
        carbs: double.parse(dCarb.toStringAsFixed(1)),
        fat: double.parse(dFat.toStringAsFixed(1)),
        fiber: double.parse(dFiber.toStringAsFixed(1)),
        sugarGrams: double.parse(dSugar.toStringAsFixed(1)),
        serving: '${_dessertItems.length} item jajanan',
        ingredients: ingredients,
        category: 'Jajanan & Dessert',
        mealType: _selectedMealTime == 'camilan' ? 'camilan' : _selectedMealTime,
      );
      if (ok) {
        savedCount++;
        totalLoggedCalories += dCal;
      }
    }

    if (!mounted) return;
    if (savedCount > 0 || waterAdded > 0) {
      _resetSession(notify: false);
      final msg = totalLoggedCalories > 0
          ? context.trPair(
              '✅ Tersimpan ke jurnal ($totalLoggedCalories kkal${waterAdded > 0 ? ' + $waterAdded gelas air' : ''})!',
              '✅ Saved to journal ($totalLoggedCalories kcal${waterAdded > 0 ? ' + $waterAdded water glass(es)' : ''})!',
            )
          : context.trPair(
              '💧 +$waterAdded gelas air putih dicatat!',
              '💧 +$waterAdded glass(es) of water logged!',
            );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF059669),
          content: Text(msg),
        ),
      );
      Navigator.pop(context);
    } else {
      _showToast(
        context.trPair(
          'Sentuh piring atau pilih menu terlebih dahulu.',
          'Tap the plate or pick a drink/snack first.',
        ),
      );
    }
  }

  void _showToast(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        backgroundColor: isError ? Colors.orange.shade800 : const Color(0xFF0F172A),
        content: Text(message),
      ),
    );
  }

  ({
    String badge,
    String title,
    Color color,
    Color bgLight,
    IconData emptyVectorIcon,
    String shortLabel,
  }) _categoryMeta(FoodVisualSlot slot, bool isEn) {
    switch (slot) {
      case FoodVisualSlot.pokok:
        return (
          badge: isEn ? '1/3 Plate • Carbs' : '1/3 Piring • Karbohidrat',
          title: isEn ? 'Staple Food' : 'Makanan Pokok',
          color: const Color(0xFFD97706),
          bgLight: const Color(0xFFFFFBEB),
          emptyVectorIcon: Icons.rice_bowl_rounded,
          shortLabel: isEn ? 'Pokok' : 'Pokok',
        );
      case FoodVisualSlot.sayur:
        return (
          badge: isEn ? '1/3 Plate • Fiber & Minerals' : '1/3 Piring • Serat & Mineral',
          title: isEn ? 'Vegetables' : 'Sayur-Sayuran',
          color: const Color(0xFF059669),
          bgLight: const Color(0xFFECFDF5),
          emptyVectorIcon: Icons.eco_rounded,
          shortLabel: isEn ? 'Veggies' : 'Sayur',
        );
      case FoodVisualSlot.lauk:
        return (
          badge: isEn ? '1/6 Plate • Protein' : '1/6 Piring • Protein',
          title: isEn ? 'Protein Dishes' : 'Lauk-Pauk',
          color: const Color(0xFFEA580C),
          bgLight: const Color(0xFFFFF7ED),
          emptyVectorIcon: Icons.set_meal_rounded,
          shortLabel: isEn ? 'Protein' : 'Lauk',
        );
      case FoodVisualSlot.buah:
        return (
          badge: isEn ? '1/6 Plate • Vitamins' : '1/6 Piring • Vitamin',
          title: isEn ? 'Fruits' : 'Buah-Buahan',
          color: const Color(0xFFE11D48),
          bgLight: const Color(0xFFFFF1F2),
          emptyVectorIcon: Icons.bakery_dining_rounded,
          shortLabel: isEn ? 'Fruits' : 'Buah',
        );
      case FoodVisualSlot.minuman:
        return (
          badge: isEn ? 'Hydration & Drinks' : 'Hidrasi & Minuman',
          title: isEn ? 'Drinks' : 'Minuman',
          color: const Color(0xFF0284C7),
          bgLight: const Color(0xFFF0F9FF),
          emptyVectorIcon: Icons.local_drink_rounded,
          shortLabel: isEn ? 'Drinks' : 'Minuman',
        );
      case FoodVisualSlot.jajan:
        return (
          badge: isEn ? 'Mindful Treats • Snacks' : 'Porsi Bijak • Kudapan',
          title: isEn ? 'Snacks & Desserts' : 'Jajanan & Dessert',
          color: const Color(0xFF9333EA),
          bgLight: const Color(0xFFFAF5FF),
          emptyVectorIcon: Icons.cake_rounded,
          shortLabel: isEn ? 'Snacks' : 'Jajanan',
        );
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BUILD UTAMA
  // ═══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEn = AppL10n.isEnglish;

    // Hitung ringkasan sesi saat ini
    final hasPokok = _plateItems.any((e) => e.slot == FoodVisualSlot.pokok);
    final hasSayur = _plateItems.any((e) => e.slot == FoodVisualSlot.sayur);
    final hasLauk = _plateItems.any((e) => e.slot == FoodVisualSlot.lauk);
    final hasBuah = _plateItems.any((e) => e.slot == FoodVisualSlot.buah);
    final pillars = [hasPokok, hasSayur, hasLauk, hasBuah].where((e) => e).length;

    final mainFoodQty = _plateItems.fold<int>(0, (s, e) => s + e.qty);
    final dessertQty = _dessertItems.fold<int>(0, (s, e) => s + e.qty);
    final allDrinkCalcs = [
      if (_activeDrink != null)
        _computeDrinkNutrition(
          drink: _activeDrink!,
          sizeId: _activeCupSizeId,
          sugarLevel: _activeSugarLevel,
          toppingIds: _activeToppingIds,
        ),
      ..._savedDrinks.map((d) => _computeDrinkNutrition(
            drink: d.drink,
            sizeId: d.sizeId,
            sugarLevel: d.sugarLevel,
            toppingIds: d.toppingIds,
          )),
    ];

    int totalCal = 0;
    double totalKarbo = 0, totalPro = 0, totalFiber = 0, totalSugar = 0;
    for (final e in [..._plateItems, ..._dessertItems]) {
      totalCal += e.totalCalories;
      totalKarbo += e.totalCarbs;
      totalPro += e.totalProtein;
      totalFiber += e.totalFiber;
      totalSugar += e.totalSugar;
    }
    for (final d in allDrinkCalcs) {
      totalCal += d.calories;
      totalKarbo += d.carbs;
      totalPro += d.protein;
      totalSugar += d.sugar;
    }

    final surfaceBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFFAFBF9);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderCol =
        isDark ? Colors.white12 : const Color(0xFFE2E8F0).withValues(alpha: 0.85);

    // Pilihan waktu makan (tanpa Camilan saat tab Piring aktif!)
    final mealOptions = [
      ('sarapan', '🌅', context.trPair('Sarapan', 'Breakfast')),
      ('siang', '☀️', context.trPair('Makan Siang', 'Lunch')),
      ('malam', '🌙', context.trPair('Makan Malam', 'Dinner')),
      if (_activeTab != _ManualVisualTab.food)
        ('camilan', '🍪', context.trPair('Camilan', 'Snack')),
    ];

    return Scaffold(
      backgroundColor: surfaceBg,
      body: Column(
        children: [
          // 1. TOP APP BAR + PILIHAN WAKTU MAKAN
          Container(
            color: cardBg.withValues(alpha: isDark ? 0.96 : 0.98),
            padding: EdgeInsets.fromLTRB(
              14,
              MediaQuery.paddingOf(context).top + 6,
              14,
              8,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white10
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(Icons.arrow_back_rounded, size: 19),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF10B981), Color(0xFF047857)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Icon(Icons.restaurant_menu_rounded,
                            color: Colors.white, size: 19),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.trPair('Isi Porsi', 'Balanced Portions'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                          Text(
                            context.trPair(
                              'Pilih visual makanan, minuman & jajanan',
                              'Visual meal, drink & snack picker',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _resetSession,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: borderCol),
                        ),
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Bar Waktu Makan
                SizedBox(
                  height: 32,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: mealOptions.asMap().entries.map((entry) {
                        final i = entry.key;
                        final m = entry.value;
                        final selected = _selectedMealTime == m.$1;
                        return Padding(
                          padding: EdgeInsets.only(
                              right: i < mealOptions.length - 1 ? 6 : 0),
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _selectedMealTime = m.$1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0xFF059669)
                                    : cardBg,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFF059669)
                                      : borderCol,
                                ),
                              ),
                              child: Center(
                                widthFactor: 1.0,
                                child: Text(
                                  '${m.$2} ${m.$3}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? Colors.white
                                        : (isDark
                                            ? Colors.white70
                                            : const Color(0xFF475569)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: borderCol),

          // 2. WORKSPACE SCROLLABLE + SWIPE HORIZONTAL
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: (details) {
                final v = details.primaryVelocity ?? 0;
                if (v < -350) {
                  if (_activeTab == _ManualVisualTab.food) {
                    _switchTab(_ManualVisualTab.drink);
                  } else if (_activeTab == _ManualVisualTab.drink) {
                    _switchTab(_ManualVisualTab.dessert);
                  }
                } else if (v > 350) {
                  if (_activeTab == _ManualVisualTab.dessert) {
                    _switchTab(_ManualVisualTab.drink);
                  } else if (_activeTab == _ManualVisualTab.drink) {
                    _switchTab(_ManualVisualTab.food);
                  }
                }
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  // Strip Ringkasan Gizi + 4 Bar Pilar
                  _buildCompactNutritionStrip(
                    pillars: pillars,
                    hasPokok: hasPokok,
                    hasSayur: hasSayur,
                    hasLauk: hasLauk,
                    hasBuah: hasBuah,
                    karbo: totalKarbo,
                    protein: totalPro,
                    fiber: totalFiber,
                    sugar: totalSugar,
                    cardBg: cardBg,
                    borderCol: borderCol,
                    isDark: isDark,
                    isEn: isEn,
                  ),
                  const SizedBox(height: 8),

                  // Segmented Control 3 Tab (Piring | Minuman | Jajanan)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFE2E8F0).withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderCol),
                    ),
                    child: Row(
                      children: [
                        _buildSegmentedTab(
                          tab: _ManualVisualTab.food,
                          icon: Icons.restaurant_rounded,
                          label: context.trPair('Piring', 'Plate'),
                          count: mainFoodQty,
                          badgeColor: const Color(0xFF059669),
                          isDark: isDark,
                        ),
                        _buildSegmentedTab(
                          tab: _ManualVisualTab.drink,
                          icon: Icons.local_cafe_rounded,
                          label: context.trPair('Minuman', 'Drinks'),
                          count: allDrinkCalcs.length,
                          badgeColor: const Color(0xFF0284C7),
                          isDark: isDark,
                        ),
                        _buildSegmentedTab(
                          tab: _ManualVisualTab.dessert,
                          icon: Icons.bakery_dining_rounded,
                          label: context.trPair('Jajanan', 'Snacks'),
                          count: dessertQty,
                          badgeColor: const Color(0xFF9333EA),
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // VIEW AKTIF
                  if (_activeTab == _ManualVisualTab.food)
                    _buildPlateView(cardBg, borderCol, isDark, isEn)
                  else if (_activeTab == _ManualVisualTab.drink)
                    _buildDrinkView(cardBg, borderCol, isDark, isEn)
                  else
                    _buildDessertView(cardBg, borderCol, isDark, isEn),

                  const SizedBox(height: 14),

                  // DAFTAR MENU TERPILIH SESI INI
                  _buildSessionSummaryList(
                    allDrinkCalcs: allDrinkCalcs,
                    totalItems: mainFoodQty + allDrinkCalcs.length + dessertQty,
                    cardBg: cardBg,
                    borderCol: borderCol,
                    isDark: isDark,
                    isEn: isEn,
                  ),
                ],
              ),
            ),
          ),

          // 3. FIXED MOBILE BOTTOM ACTION BAR
          Container(
            decoration: BoxDecoration(
              color: cardBg.withValues(alpha: 0.96),
              border: Border(top: BorderSide(color: borderCol)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '$totalCal',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.w800,
                                    fontSize: 19,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  context.trPair('kkal', 'kcal'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? Colors.white60
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            context.trPair(
                              '$mainFoodQty makanan • ${allDrinkCalcs.length} minuman • $dessertQty jajanan',
                              '$mainFoodQty foods • ${allDrinkCalcs.length} drinks • $dessertQty snacks',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: _saveCurrentMeal,
                          icon: const Icon(Icons.check_rounded, size: 16),
                          iconAlignment: IconAlignment.end,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              context.trPair('Simpan', 'Save'),
                              maxLines: 1,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF059669),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactNutritionStrip({
    required int pillars,
    required bool hasPokok,
    required bool hasSayur,
    required bool hasLauk,
    required bool hasBuah,
    required double karbo,
    required double protein,
    required double fiber,
    required double sugar,
    required Color cardBg,
    required Color borderCol,
    required bool isDark,
    required bool isEn,
  }) {
    final dotColor = pillars == 0
        ? (isDark ? Colors.white24 : const Color(0xFFCBD5E1))
        : (pillars < 4 ? const Color(0xFFF59E0B) : const Color(0xFF10B981));
    final headline = pillars == 0
        ? context.trPair('Sentuh Piring untuk Mulai', 'Tap Plate to Start')
        : (pillars < 4
            ? context.trPair(
                'Lengkapi ${4 - pillars} Pilar Lagi',
                'Complete ${4 - pillars} More Pillar(s)',
              )
            : context.trPair(
                'Piring Bergizi Seimbang!',
                'Balanced Nutritious Plate!',
              ));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  context.trPair(
                      '$pillars/4 Pilar Gizi', '$pillars/4 Pillars'),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF047857),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _pillarBar(hasPokok, const Color(0xFFF59E0B), isDark),
              const SizedBox(width: 6),
              _pillarBar(hasSayur, const Color(0xFF10B981), isDark),
              const SizedBox(width: 6),
              _pillarBar(hasLauk, const Color(0xFFF97316), isDark),
              const SizedBox(width: 6),
              _pillarBar(hasBuah, const Color(0xFFF43F5E), isDark),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _macroStatCell(
                isEn ? 'Carbs' : 'Karbo',
                '${karbo.round()}g',
                isDark ? Colors.white : const Color(0xFF0F172A),
                isDark,
              ),
              _macroStatCell(
                'Protein',
                '${protein.round()}g',
                isDark ? Colors.white : const Color(0xFF0F172A),
                isDark,
              ),
              _macroStatCell(
                isEn ? 'Fiber' : 'Serat',
                '${fiber.round()}g',
                isDark ? Colors.white : const Color(0xFF0F172A),
                isDark,
              ),
              _macroStatCell(
                isEn ? 'Sugar' : 'Gula',
                '${sugar.round()}g',
                const Color(0xFFE11D48),
                isDark,
                last: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pillarBar(bool active, Color color, bool isDark) {
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 6,
        decoration: BoxDecoration(
          color: active
              ? color
              : (isDark ? Colors.white12 : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  Widget _macroStatCell(
    String label,
    String value,
    Color valueColor,
    bool isDark, {
    bool last = false,
  }) {
    return Expanded(
      child: Container(
        decoration: last
            ? null
            : BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
                  ),
                ),
              ),
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white54 : const Color(0xFF94A3B8),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedTab({
    required _ManualVisualTab tab,
    required IconData icon,
    required String label,
    required int count,
    required Color badgeColor,
    required bool isDark,
  }) {
    final active = _activeTab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => _switchTab(tab),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: active
                ? (isDark ? const Color(0xFF0F172A) : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: active
                      ? badgeColor
                      : (isDark ? Colors.white60 : const Color(0xFF64748B)),
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? (isDark ? Colors.white : const Color(0xFF047857))
                        : (isDark ? Colors.white60 : const Color(0xFF475569)),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: active
                        ? badgeColor.withValues(alpha: 0.16)
                        : (isDark
                            ? Colors.white10
                            : const Color(0xFFCBD5E1).withValues(alpha: 0.7)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: active
                          ? badgeColor
                          : (isDark
                              ? Colors.white70
                              : const Color(0xFF334155)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // VIEW 1: PIRING MAKANAN UTAMA (SIMETRIS & PROPORSIONAL)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildPlateView(
    Color cardBg,
    Color borderCol,
    bool isDark,
    bool isEn,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFF10B981),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  context.trPair(
                    'Sentuh kuadran piring untuk memilih menu',
                    'Tap a plate section to pick foods',
                  ),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Piring Lingkaran Simetris (responsif agar 4 kuadran terlihat jelas di semua layar)
          LayoutBuilder(
            builder: (context, constraints) {
              final diameter =
                  math.min(constraints.maxWidth * 0.76, 250.0);
              return Container(
                width: diameter,
                height: diameter,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF334155), const Color(0xFF1E293B)]
                        : [Colors.white, const Color(0xFFF1F5F9)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  border: Border.all(color: borderCol, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.1),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFE2E8F0).withValues(alpha: 0.65),
                      ),
                      child: ClipOval(
                        child: Column(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  _buildQuadrantTile(
                                    slot: FoodVisualSlot.pokok,
                                    isDark: isDark,
                                    isEn: isEn,
                                    alignment: const Alignment(0.15, 0.15),
                                  ),
                                  const SizedBox(width: 6),
                                  _buildQuadrantTile(
                                    slot: FoodVisualSlot.sayur,
                                    isDark: isDark,
                                    isEn: isEn,
                                    alignment: const Alignment(-0.15, 0.15),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: Row(
                                children: [
                                  _buildQuadrantTile(
                                    slot: FoodVisualSlot.lauk,
                                    isDark: isDark,
                                    isEn: isEn,
                                    alignment: const Alignment(0.15, -0.15),
                                  ),
                                  const SizedBox(width: 6),
                                  _buildQuadrantTile(
                                    slot: FoodVisualSlot.buah,
                                    isDark: isDark,
                                    isEn: isEn,
                                    alignment: const Alignment(-0.15, -0.15),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Pin 100% di tengah piring
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: cardBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: borderCol),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          '100%',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 16),
          Divider(
            height: 1,
            color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
          ),
          const SizedBox(height: 12),

          // Legenda Proporsi Gizi Seimbang
          Row(
            children: [
              _buildProportionLegendBtn(
                slot: FoodVisualSlot.pokok,
                fraction: context.trPair('1/3 Pokok', '1/3 Carbs'),
                sub: context.trPair('Karbo', 'Staple'),
                color: const Color(0xFFD97706),
                bg: const Color(0xFFFFFBEB),
                isDark: isDark,
              ),
              const SizedBox(width: 6),
              _buildProportionLegendBtn(
                slot: FoodVisualSlot.sayur,
                fraction: context.trPair('1/3 Sayur', '1/3 Veg'),
                sub: context.trPair('Serat', 'Fiber'),
                color: const Color(0xFF059669),
                bg: const Color(0xFFECFDF5),
                isDark: isDark,
              ),
              const SizedBox(width: 6),
              _buildProportionLegendBtn(
                slot: FoodVisualSlot.lauk,
                fraction: context.trPair('1/6 Lauk', '1/6 Protein'),
                sub: 'Protein',
                color: const Color(0xFFEA580C),
                bg: const Color(0xFFFFF7ED),
                isDark: isDark,
              ),
              const SizedBox(width: 6),
              _buildProportionLegendBtn(
                slot: FoodVisualSlot.buah,
                fraction: context.trPair('1/6 Buah', '1/6 Fruit'),
                sub: 'Vitamin',
                color: const Color(0xFFE11D48),
                bg: const Color(0xFFFFF1F2),
                isDark: isDark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuadrantTile({
    required FoodVisualSlot slot,
    required bool isDark,
    required bool isEn,
    required Alignment alignment,
  }) {
    final meta = _categoryMeta(slot, isEn);
    final items = _plateItems.where((e) => e.slot == slot).toList();
    final totalCal = items.fold<int>(0, (s, e) => s + e.totalCalories);
    final totalQty = items.fold<int>(0, (s, e) => s + e.qty);
    final tileColor = isDark
        ? meta.color.withValues(alpha: items.isEmpty ? 0.14 : 0.24)
        : (items.isEmpty
            ? meta.bgLight
            : Color.lerp(meta.bgLight, meta.color, 0.08)!);

    return Expanded(
      child: Material(
        color: tileColor,
        child: InkWell(
          onTap: () => _openCategoryPickerSheet(slot),
          child: Align(
            alignment: alignment,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (items.isEmpty) ...[
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: meta.color.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          meta.emptyVectorIcon,
                          size: 19,
                          color: meta.color,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        meta.shortLabel,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF334155),
                        ),
                      ),
                      Text(
                        context.trPair('+ Pilih', '+ Pick'),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: meta.color.withValues(alpha: 0.85),
                        ),
                      ),
                    ] else ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: items.take(2).map((sel) {
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            width: items.length > 1 ? 30 : 38,
                            height: items.length > 1 ? 30 : 38,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: meta.color.withValues(alpha: 0.4),
                                width: 1.3,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                sel.item.emoji,
                                style: TextStyle(
                                  fontSize: items.length > 1 ? 16 : 21,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ).animate().scale(
                          duration: 220.ms, curve: Curves.easeOutBack),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF0F172A)
                              : Colors.white.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          items.length == 1
                              ? items.first.item.name
                              : context.trPair(
                                  '$totalQty Porsi', '$totalQty Servings'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF1E293B),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$totalCal kkal',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: meta.color,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProportionLegendBtn({
    required FoodVisualSlot slot,
    required String fraction,
    required String sub,
    required Color color,
    required Color bg,
    required bool isDark,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openCategoryPickerSheet(slot),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            color: isDark ? color.withValues(alpha: 0.14) : bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(
                  fraction,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                Text(
                  sub,
                  style: TextStyle(
                    fontSize: 9.5,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // VIEW 2: MINUMAN (TAP VISUAL UNTUK PILIH • UKURAN WADAH & TOPPING ADAPTIF)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildDrinkView(
    Color cardBg,
    Color borderCol,
    bool isDark,
    bool isEn,
  ) {
    const skyColor = Color(0xFF0284C7);
    final activeDrink = _activeDrink;
    final calc = activeDrink != null
        ? _computeDrinkNutrition(
            drink: activeDrink,
            sizeId: _activeCupSizeId,
            sugarLevel: _activeSugarLevel,
            toppingIds: _activeToppingIds,
          )
        : null;
    final cfg = calc?.config;
    final drinkTint = activeDrink != null
        ? Color(activeDrink.colorHex)
        : const Color(0xFFBAE6FD);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kartu Visual Utama (langsung sentuh gelas/kartu untuk memilih minuman)
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _openCategoryPickerSheet(FoodVisualSlot.minuman),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    drinkTint.withValues(alpha: isDark ? 0.24 : 0.12),
                    skyColor.withValues(alpha: isDark ? 0.14 : 0.06),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: skyColor.withValues(alpha: 0.30),
                  width: 1.2,
                ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    height: 98,
                    child: CustomPaint(
                      painter: _InteractiveCupPainter(
                        liquidColor: drinkTint,
                        secondaryColor: activeDrink?.secondaryColorHex != null
                            ? Color(activeDrink!.secondaryColorHex!)
                            : null,
                        profile: cfg?.profile ?? 'water',
                        fillPct: calc?.size.fillPct ?? 0.42,
                        withIce: activeDrink != null && _withIce,
                        toppings: calc?.toppings ?? const [],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: activeDrink == null || calc == null || cfg == null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: skyColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  context.trPair('Minuman', 'Beverage'),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: skyColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                context.trPair(
                                  'Pilih Minuman',
                                  'Pick a Drink',
                                ),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                context.trPair(
                                  'Air putih, kopi, teh, jus, boba & jamu',
                                  'Water, coffee, tea, juice & more',
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? Colors.white60
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: skyColor,
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      '${calc.size.ml}ml',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white10
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(7),
                                      border: Border.all(color: borderCol),
                                    ),
                                    child: Text(
                                      cfg.sugarLocked
                                          ? (calc.zeroSugarOnly
                                              ? '0% Murni'
                                              : 'Kemasan')
                                          : calc.sugarOpt.label,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF0F172A)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: borderCol),
                                    ),
                                    child: Center(
                                      child: Text(
                                        activeDrink.emoji,
                                        style: const TextStyle(fontSize: 19),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          activeDrink.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: 'Poppins',
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.5,
                                            height: 1.2,
                                          ),
                                        ),
                                        Text(
                                          calc.toppings.isNotEmpty
                                              ? '+ ${calc.toppings.map((t) => t.name).join(', ')}'
                                              : (_withIce
                                                  ? (isEn
                                                      ? cfg.coldLabelEn
                                                      : cfg.coldLabelId)
                                                  : (isEn
                                                      ? cfg.warmLabelEn
                                                      : cfg.warmLabelId)),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: isDark
                                                ? Colors.white60
                                                : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 2,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    '${calc.calories} kkal',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: skyColor,
                                    ),
                                  ),
                                  Text(
                                    '${calc.sugar}g ${context.trPair('gula', 'sugar')}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFE11D48),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),

          if (activeDrink != null && calc != null && cfg != null) ...[
            const SizedBox(height: 16),

            // 1. Ukuran Wadah / Gelas (berbagai variasi ukuran sesuai minuman)
            Text(
              context.trPair('1. UKURAN WADAH / GELAS', '1. DRINK SIZE'),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: isDark ? Colors.white60 : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, box) {
                final itemW = (box.maxWidth - 8) / 2;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: cfg.sizes.map((s) {
                    final active = calc.size.id == s.id;
                    return SizedBox(
                      width: itemW,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _activeCupSizeId = s.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 8),
                          decoration: BoxDecoration(
                            color: active
                                ? skyColor
                                : (isDark
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFFF8FAFC)),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active ? skyColor : borderCol,
                            ),
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                isEn ? s.labelEn : s.labelId,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: active
                                      ? Colors.white
                                      : (isDark
                                          ? Colors.white70
                                          : const Color(0xFF334155)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 14),

            // 2. Level Gula & Suhu (menyesuaikan minuman)
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.trPair('2. GULA & SUHU', '2. SUGAR & TEMP'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => setState(() => _withIce = !_withIce),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _withIce
                          ? const Color(0xFF0EA5E9).withValues(alpha: 0.14)
                          : const Color(0xFFEA580C).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _withIce
                          ? (isEn ? cfg.coldLabelEn : cfg.coldLabelId)
                          : (isEn ? cfg.warmLabelEn : cfg.warmLabelId),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: _withIce
                            ? const Color(0xFF0284C7)
                            : const Color(0xFFEA580C),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (cfg.sugarLocked)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderCol),
                ),
                child: Row(
                  children: [
                    Icon(
                      calc.zeroSugarOnly
                          ? Icons.verified_rounded
                          : Icons.inventory_2_outlined,
                      size: 15,
                      color: calc.zeroSugarOnly
                          ? const Color(0xFF10B981)
                          : skyColor,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        isEn ? cfg.lockedSugarTextEn : cfg.lockedSugarTextId,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white70
                              : const Color(0xFF334155),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Row(
                children: cfg.sugarLevels.asMap().entries.map((entry) {
                  final g = entry.value;
                  final active = calc.sugarOpt.id == g.id;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                          right: entry.key < cfg.sugarLevels.length - 1
                              ? 6
                              : 0),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _activeSugarLevel = g.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              vertical: 9, horizontal: 4),
                          decoration: BoxDecoration(
                            color: active
                                ? g.color
                                : (isDark
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFFF8FAFC)),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active ? g.color : borderCol,
                            ),
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                g.label,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: active
                                      ? Colors.white
                                      : (isDark
                                          ? Colors.white70
                                          : const Color(0xFF334155)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

            if (cfg.toppings.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                context.trPair(
                    '3. TOPPING SESUAI MINUMAN', '3. MATCHING TOPPINGS'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: cfg.toppings.map((t) {
                  final active = _activeToppingIds.contains(t.id);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (active) {
                          _activeToppingIds.remove(t.id);
                        } else {
                          _activeToppingIds.add(t.id);
                        }
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: active
                            ? skyColor
                            : (isDark
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFF8FAFC)),
                        borderRadius: BorderRadius.circular(20),
                        border:
                            Border.all(color: active ? skyColor : borderCol),
                      ),
                      child: Text(
                        '${active ? '✓' : '+'} ${t.name}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: active
                              ? Colors.white
                              : (isDark
                                  ? Colors.white70
                                  : const Color(0xFF334155)),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 16),

            // Tombol Tambah Gelas Ini ke Daftar
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _addCurrentDrinkToList,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  context.trPair(
                    'Tambahkan Gelas Ini ke Daftar',
                    'Add This Drink to List',
                  ),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: skyColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // VIEW 3: JAJANAN & DESSERT (PIRING KUDAPAN + GRID TAMBAH CEPAT)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildDessertView(
    Color cardBg,
    Color borderCol,
    bool isDark,
    bool isEn,
  ) {
    const plumColor = Color(0xFF9333EA);
    final dessertCal =
        _dessertItems.fold<int>(0, (s, e) => s + e.totalCalories);
    final dessertQty = _dessertItems.fold<int>(0, (s, e) => s + e.qty);
    final quickDesserts = _itemsForSlot(FoodVisualSlot.jajan).take(6).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        children: [
          Text(
            context.trPair(
              'Kudapan, Kue Tradisional & Dessert Penutup',
              'Snacks, Traditional Cakes & Desserts',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: plumColor,
            ),
          ),
          const SizedBox(height: 14),

          // Piring Jajanan Interaktif
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _openCategoryPickerSheet(FoodVisualSlot.jajan),
            child: Container(
              width: 214,
              height: 214,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: isDark
                      ? [
                          plumColor.withValues(alpha: 0.16),
                          const Color(0xFF0F172A),
                        ]
                      : [const Color(0xFFFAF5FF), Colors.white],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                border: Border.all(
                  color: plumColor.withValues(
                      alpha: _dessertItems.isEmpty ? 0.35 : 0.75),
                  width: _dessertItems.isEmpty ? 1.5 : 2.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: plumColor.withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Center(
                child: _dessertItems.isEmpty
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: plumColor.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.bakery_dining_rounded,
                              size: 26,
                              color: plumColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.trPair(
                              'Piring Jajanan Kosong',
                              'Snack Tray Empty',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            context.trPair(
                              'Sentuh untuk pilih kue, gorengan, atau dessert',
                              'Tap to choose cakes, snacks, or desserts',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: _dessertItems.take(3).map((d) {
                              return Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF1E293B)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                      color: plumColor.withValues(alpha: 0.35),
                                      width: 1.4),
                                ),
                                child: Center(
                                  child: Text(
                                    d.item.emoji,
                                    style: const TextStyle(fontSize: 22),
                                  ),
                                ),
                              );
                            }).toList(),
                          ).animate().scale(
                              duration: 220.ms, curve: Curves.easeOutBack),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: plumColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              context.trPair(
                                '$dessertQty Porsi Jajanan',
                                '$dessertQty Snack Item(s)',
                              ),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: plumColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$dessertCal kkal',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),

          const SizedBox(height: 16),
          Divider(
            height: 1,
            color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: Text(
                  context.trPair('TAMBAH CEPAT', 'QUICK ADD'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              TextButton(
                onPressed: () => _openCategoryPickerSheet(FoodVisualSlot.jajan),
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  context.trPair('Lihat Semua →', 'View All →'),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: plumColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Grid 2 Kolom Jajanan Populer
          LayoutBuilder(
            builder: (context, gridCons) {
              final narrowCard = gridCons.maxWidth < 290;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: quickDesserts.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: narrowCard ? 6 : 8,
                  mainAxisSpacing: 8,
                  mainAxisExtent: narrowCard ? 72 : 68,
                ),
                itemBuilder: (_, i) {
                  final item = quickDesserts[i];
                  final qty = _qtyForItem(FoodVisualSlot.jajan, item);
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () =>
                        _adjustPlateOrDessertQty(FoodVisualSlot.jajan, item, 1),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: narrowCard ? 6 : 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: qty > 0
                            ? plumColor.withValues(alpha: isDark ? 0.18 : 0.08)
                            : (isDark
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFF8FAFC)),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: qty > 0
                              ? plumColor.withValues(alpha: 0.6)
                              : borderCol,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: narrowCard ? 28 : 34,
                            height: narrowCard ? 28 : 34,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Center(
                              child: Text(
                                item.emoji,
                                style: TextStyle(
                                    fontSize: narrowCard ? 16 : 19),
                              ),
                            ),
                          ),
                          SizedBox(width: narrowCard ? 5 : 7),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  '${item.calories} kkal',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: plumColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: narrowCard ? 3 : 4),
                          Container(
                            width: narrowCard ? 22 : 24,
                            height: narrowCard ? 22 : 24,
                        decoration: BoxDecoration(
                          color: qty > 0
                              ? plumColor
                              : (isDark ? Colors.white10 : Colors.white),
                          borderRadius: BorderRadius.circular(8),
                          border: qty > 0 ? null : Border.all(color: borderCol),
                        ),
                        child: Center(
                          child: Text(
                            qty > 0 ? '$qty' : '+',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: qty > 0
                                  ? Colors.white
                                  : (isDark
                                      ? Colors.white70
                                      : const Color(0xFF475569)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // DAFTAR RINCIAN MENU TERPILIH SESI INI
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildSessionSummaryList({
    required List<
            ({
              FoodCatalogItem drink,
              _CupSizeOption size,
              _SugarLevelOption sugarOpt,
              List<_DrinkToppingOption> toppings,
              int calories,
              double sugar,
              double carbs,
              double protein,
              double fat,
              int caffeineMg,
              bool zeroSugarOnly,
              _DrinkCustomizeConfig config,
            })>
        allDrinkCalcs,
    required int totalItems,
    required Color cardBg,
    required Color borderCol,
    required bool isDark,
    required bool isEn,
  }) {
    const skyColor = Color(0xFF0284C7);
    const plumColor = Color(0xFF9333EA);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.trPair(
                      'Rincian Menu Terpilih', 'Selected Session Items'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$totalItems item',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (totalItems == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  context.trPair(
                    'Belum ada menu terpilih.\nPilih makanan, minuman, atau jajanan di atas.',
                    'No items selected yet.\nPick foods, drinks, or snacks above.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: isDark ? Colors.white54 : const Color(0xFF64748B),
                  ),
                ),
              ),
            ),

          // Kelompok 1: Makanan Utama
          if (_plateItems.isNotEmpty) ...[
            Text(
              context.trPair('🍽️ MAKANAN UTAMA', '🍽️ MAIN PLATE'),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: isDark ? Colors.white54 : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 6),
            ..._plateItems.map((sel) {
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderCol),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Center(
                        child: Text(sel.item.emoji,
                            style: const TextStyle(fontSize: 18)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sel.item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${sel.qty}x • ${sel.totalCalories} kkal',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _miniStepperBtn('-', isDark, () {
                      _adjustPlateOrDessertQty(sel.slot, sel.item, -1);
                    }),
                    const SizedBox(width: 5),
                    _miniStepperBtn(
                      '+',
                      isDark,
                      () => _adjustPlateOrDessertQty(sel.slot, sel.item, 1),
                      textColor: const Color(0xFF047857),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 6),
          ],

          // Kelompok 2: Minuman (hanya tampil jika user sudah memilih minuman)
          if (allDrinkCalcs.isNotEmpty) ...[
            Text(
              context.trPair(
                '🥤 MINUMAN (${allDrinkCalcs.length})',
                '🥤 DRINKS (${allDrinkCalcs.length})',
              ),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: isDark ? Colors.white54 : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 6),
            ...allDrinkCalcs.asMap().entries.map((entry) {
              final idx = entry.key;
              final calc = entry.value;
              final hasActiveDrink = _activeDrink != null;
              final isActive = hasActiveDrink && idx == 0;
              final savedIndex = hasActiveDrink ? idx - 1 : idx;
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: skyColor.withValues(alpha: isDark ? 0.14 : 0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: skyColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0F172A) : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(calc.drink.emoji,
                            style: const TextStyle(fontSize: 18)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${calc.drink.name} (${calc.size.ml}ml)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${calc.config.sugarLocked ? (calc.zeroSugarOnly ? '0% Murni' : 'Kemasan') : calc.sugarOpt.label} • ${calc.calories} kkal • ${calc.sugar}g gula',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isActive)
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => _switchTab(_ManualVisualTab.drink),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color:
                                isDark ? const Color(0xFF0F172A) : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: skyColor.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            context.trPair('Ubah', 'Edit'),
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: skyColor,
                            ),
                          ),
                        ),
                      )
                    else
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          setState(() => _savedDrinks.removeAt(savedIndex));
                        },
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color:
                                isDark ? const Color(0xFF0F172A) : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: borderCol),
                          ),
                          child: const Center(
                            child: Text(
                              '✕',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFE11D48),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ],

          // Kelompok 3: Jajanan & Dessert
          if (_dessertItems.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              context.trPair('🍰 JAJANAN & DESSERT', '🍰 SNACKS & DESSERTS'),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: isDark ? Colors.white54 : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 6),
            ..._dessertItems.map((sel) {
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: plumColor.withValues(alpha: isDark ? 0.14 : 0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: plumColor.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0F172A) : Colors.white,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Center(
                        child: Text(sel.item.emoji,
                            style: const TextStyle(fontSize: 18)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sel.item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${sel.qty}x • ${sel.totalCalories} kkal',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _miniStepperBtn('-', isDark, () {
                      _adjustPlateOrDessertQty(sel.slot, sel.item, -1);
                    }),
                    const SizedBox(width: 5),
                    _miniStepperBtn(
                      '+',
                      isDark,
                      () => _adjustPlateOrDessertQty(sel.slot, sel.item, 1),
                      textColor: plumColor,
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _miniStepperBtn(
    String label,
    bool isDark,
    VoidCallback onTap, {
    Color? textColor,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: textColor ??
                  (isDark ? Colors.white : const Color(0xFF334155)),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BOTTOM SHEET: PEMILIH MENU & PENCARIAN VISUAL (BERBASIS DATABASE SCRAPING)
  // ═══════════════════════════════════════════════════════════════════════════
  Future<void> _openCategoryPickerSheet(FoodVisualSlot category) async {
    final isEn = AppL10n.isEnglish;
    final meta = _categoryMeta(category, isEn);

    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CategoryPickerModalSheet(
        category: category,
        badge: meta.badge,
        title: meta.title,
        color: meta.color,
        emptyVectorIcon: meta.emptyVectorIcon,
        isEn: isEn,
        activeDrinkName: _activeDrink?.name ?? '',
        qtyLookup: (item) => _qtyForItem(category, item),
        onSelectDrink: _selectDrink,
        onAdjustQty: (item, delta) => _adjustPlateOrDessertQty(category, item, delta),
        mapDatasetToCatalog: (data) => _mapDatasetToCatalog(data, category),
      ),
    );
  }

  FoodCatalogItem _mapDatasetToCatalog(
    Map<String, dynamic> data,
    FoodVisualSlot slot,
  ) {
    final name = (data['name'] ?? 'Makanan').toString();
    final rawEmoji = (data['emoji'] ?? '').toString().trim();
    return FoodCatalogItem(
      name: name,
      emoji: rawEmoji.isNotEmpty
          ? rawEmoji
          : KatalogMakananLengkap.inferEmoji(name, slot),
      slot: slot,
      region: (data['region'] ?? data['category'] ?? 'Nusantara').toString(),
      calories: (data['calories'] as num?)?.round() ?? 120,
      protein: (data['protein'] as num?)?.toDouble() ?? 0.0,
      carbs: (data['carbs'] as num?)?.toDouble() ?? 0.0,
      fat: (data['fat'] as num?)?.toDouble() ?? 0.0,
      fiber: (data['fiber'] as num?)?.toDouble() ?? 0.0,
      sugar: (data['sugar'] as num?)?.toDouble() ?? 0.0,
      caffeineMg: (data['caffeineMg'] as num?)?.round() ?? 0,
      serving: (data['serving'] ?? '1 porsi').toString(),
      baseMl: slot == FoodVisualSlot.minuman ? 250 : 0,
      colorHex: (data['colorHex'] as int?) ?? 0xFF059669,
    );
  }
}

class _CategoryPickerModalSheet extends StatefulWidget {
  final FoodVisualSlot category;
  final String badge;
  final String title;
  final Color color;
  final IconData emptyVectorIcon;
  final bool isEn;
  final String activeDrinkName;
  final int Function(FoodCatalogItem) qtyLookup;
  final void Function(FoodCatalogItem) onSelectDrink;
  final void Function(FoodCatalogItem, int) onAdjustQty;
  final FoodCatalogItem Function(Map<String, dynamic>) mapDatasetToCatalog;

  const _CategoryPickerModalSheet({
    required this.category,
    required this.badge,
    required this.title,
    required this.color,
    required this.emptyVectorIcon,
    required this.isEn,
    required this.activeDrinkName,
    required this.qtyLookup,
    required this.onSelectDrink,
    required this.onAdjustQty,
    required this.mapDatasetToCatalog,
  });

  @override
  State<_CategoryPickerModalSheet> createState() =>
      _CategoryPickerModalSheetState();
}

class _CategoryPickerModalSheetState extends State<_CategoryPickerModalSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<FoodCatalogItem> _extraDatasetItems = [];
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _runSearch(String value) {
    _debounce?.cancel();
    setState(() {});
    if (value.trim().length < 2) {
      setState(() => _extraDatasetItems = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 160), () async {
      final q = value.trim();
      final names = await DatasetService.instance.search(q, maxResults: 36);
      final curated = KatalogMakananLengkap.search(
        query: q,
        slot: widget.category,
      );
      final seen = curated.map((e) => e.name.toLowerCase()).toSet();
      final exactSlot = <FoodCatalogItem>[];
      for (final n in names) {
        final key = n.toLowerCase();
        if (seen.contains(key)) continue;
        final data = await DatasetService.instance.findNutrition(n);
        if (data == null) continue;
        final inferred = KatalogMakananLengkap.inferSlot(
          (data['name'] ?? n).toString(),
          data['category']?.toString(),
        );
        // Ketat sesuai kategori agar mis. gorengan tidak masuk ke Buah
        if (inferred == widget.category) {
          exactSlot.add(widget.mapDatasetToCatalog(data));
        }
      }
      if (mounted) {
        setState(() => _extraDatasetItems = exactSlot);
      }
    });
  }

  void _closeSheet() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final borderCol = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final q = _searchCtrl.text.trim();
    final curated = KatalogMakananLengkap.search(
      query: q,
      slot: widget.category,
    );
    final combined = <FoodCatalogItem>[
      ...curated,
      ..._extraDatasetItems,
    ];
    final isDrinkSlot = widget.category == FoodVisualSlot.minuman;

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4.5,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: widget.color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            widget.badge,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: widget.color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white10
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${combined.length} menu',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? Colors.white70
                                      : const Color(0xFF475569),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: _closeSheet,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color:
                            isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: borderCol),

            // Kolom Cari Menu (Tanpa +Manual / Wilayah / Semua DB)
            Container(
              color:
                  isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _runSearch,
                style: const TextStyle(fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: widget.category.searchHint(widget.isEn),
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 17),
                          onPressed: () {
                            _searchCtrl.clear();
                            _runSearch('');
                          },
                        )
                      : null,
                  isDense: true,
                  filled: true,
                  fillColor: sheetBg,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: borderCol),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: borderCol),
                  ),
                ),
              ),
            ),

            // Grid 2 Kolom Pilihan Menu dengan Foto Hasil Scraping
            Expanded(
              child: GridView.builder(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(14),
                itemCount: combined.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: 182,
                ),
                itemBuilder: (_, i) {
                  final item = combined[i];
                  final isSelectedDrink =
                      isDrinkSlot && widget.activeDrinkName == item.name;
                  final qty =
                      isDrinkSlot ? (isSelectedDrink ? 1 : 0) : widget.qtyLookup(item);

                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: qty > 0
                          ? widget.color.withValues(alpha: isDark ? 0.16 : 0.07)
                          : sheetBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: qty > 0 ? widget.color : borderCol,
                        width: qty > 0 ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              if (isDrinkSlot) {
                                widget.onSelectDrink(item);
                                _closeSheet();
                              } else {
                                widget.onAdjustQty(item, 1);
                                setState(() {});
                              }
                            },
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF1E293B)
                                        : const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Center(
                                    child: Text(
                                      item.emoji,
                                      style: const TextStyle(fontSize: 28),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  item.serving,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color: isDark
                                        ? Colors.white54
                                        : const Color(0xFF94A3B8),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${item.calories} kkal',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: widget.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (isDrinkSlot)
                          SizedBox(
                            width: double.infinity,
                            height: 30,
                            child: FilledButton(
                              onPressed: () {
                                widget.onSelectDrink(item);
                                _closeSheet();
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: isSelectedDrink
                                    ? widget.color
                                    : (isDark
                                        ? const Color(0xFF1E293B)
                                        : const Color(0xFFF1F5F9)),
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                isSelectedDrink
                                    ? context.trPair('Dipilih', 'Active')
                                    : context.trPair('Pilih', 'Pick'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isSelectedDrink
                                      ? Colors.white
                                      : (isDark
                                          ? Colors.white70
                                          : const Color(0xFF334155)),
                                ),
                              ),
                            ),
                          )
                        else if (qty == 0)
                          SizedBox(
                            width: double.infinity,
                            height: 30,
                            child: FilledButton(
                              onPressed: () {
                                widget.onAdjustQty(item, 1);
                                setState(() {});
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: isDark
                                    ? const Color(0xFF1E293B)
                                    : const Color(0xFFF1F5F9),
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                context.trPair('+ Tambah', '+ Add'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF334155),
                                ),
                              ),
                            ),
                          )
                        else
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _sheetStepperBtn('-', isDark, () {
                                widget.onAdjustQty(item, -1);
                                setState(() {});
                              }),
                              Text(
                                '${qty}x',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: widget.color,
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () {
                                  widget.onAdjustQty(item, 1);
                                  setState(() {});
                                },
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: widget.color,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      '+',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Footer Selesai Memilih
            Container(
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                MediaQuery.paddingOf(context).bottom + 12,
              ),
              decoration: BoxDecoration(
                color: sheetBg,
                border: Border(top: BorderSide(color: borderCol)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _closeSheet,
                  style: FilledButton.styleFrom(
                    backgroundColor: isDark
                        ? const Color(0xFF059669)
                        : const Color(0xFF0F172A),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    context.trPair('Selesai Memilih', 'Done'),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetStepperBtn(String label, bool isDark, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF334155),
            ),
          ),
        ),
      ),
    );
  }
}

/// Visual Gelas & Wadah Minuman Dinamis dengan bentuk adaptif (botol, mug hangat, cup boba, tumbler kopi, kaleng).
class _InteractiveCupPainter extends CustomPainter {
  final Color liquidColor;
  final Color? secondaryColor;
  final String profile;
  final double fillPct;
  final bool withIce;
  final List<_DrinkToppingOption> toppings;

  const _InteractiveCupPainter({
    required this.liquidColor,
    this.secondaryColor,
    required this.profile,
    required this.fillPct,
    required this.withIce,
    required this.toppings,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final isHotMug = profile == 'herbalHot' && !withIce ||
        (profile == 'coffee' && !withIce);
    final isBottle = profile == 'water' || profile == 'packagedSoda';

    if (isHotMug) {
      _paintCeramicMug(canvas, w, h);
    } else if (isBottle && fillPct >= 0.78) {
      _paintSleekBottle(canvas, w, h);
    } else {
      _paintTaperedGlass(canvas, w, h);
    }
  }

  void _paintCeramicMug(Canvas canvas, double w, double h) {
    // Uap hangat melengkung
    final steamPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF94A3B8).withValues(alpha: 0.65);
    for (final dx in [w * 0.30, w * 0.48, w * 0.66]) {
      final path = Path()
        ..moveTo(dx, h * 0.24)
        ..quadraticBezierTo(dx - 4, h * 0.16, dx + 2, h * 0.10)
        ..quadraticBezierTo(dx + 6, h * 0.05, dx - 1, h * 0.02);
      canvas.drawPath(path, steamPaint);
    }

    // Gagang mug di sebelah kanan
    canvas.drawArc(
      Rect.fromLTWH(w * 0.68, h * 0.40, w * 0.24, h * 0.34),
      -math.pi / 2,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFCBD5E1),
    );

    final bodyRect = RRect.fromLTRBAndCorners(
      w * 0.12,
      h * 0.30,
      w * 0.74,
      h * 0.88,
      topLeft: const Radius.circular(6),
      topRight: const Radius.circular(6),
      bottomLeft: const Radius.circular(18),
      bottomRight: const Radius.circular(18),
    );

    canvas.save();
    canvas.clipRRect(bodyRect);
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.30, w, h * 0.58),
      Paint()..color = const Color(0xFFF8FAFC),
    );
    final liqH = (h * 0.54) * fillPct.clamp(0.35, 0.94);
    final liqTop = h * 0.88 - liqH;
    canvas.drawRect(
      Rect.fromLTWH(0, liqTop, w, liqH + 4),
      Paint()
        ..shader = LinearGradient(
          colors: [
            liquidColor.withValues(alpha: 0.85),
            secondaryColor ?? liquidColor,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, liqTop, w, liqH)),
    );
    // Crema / foam layer untuk kopi hangat
    canvas.drawRect(
      Rect.fromLTWH(0, liqTop, w, 5),
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
    canvas.restore();

    // Tatakan mug (saucer)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.06, h * 0.89, w * 0.80, h * 0.94),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFCBD5E1),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xFF94A3B8),
    );
  }

  void _paintSleekBottle(Canvas canvas, double w, double h) {
    // Tutup botol
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.35, 4, w * 0.65, h * 0.14),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF0284C7),
    );

    final bodyPath = Path()
      ..moveTo(w * 0.37, h * 0.14)
      ..lineTo(w * 0.63, h * 0.14)
      ..lineTo(w * 0.78, h * 0.30)
      ..lineTo(w * 0.78, h * 0.88)
      ..quadraticBezierTo(w * 0.78, h * 0.95, w * 0.66, h * 0.95)
      ..lineTo(w * 0.34, h * 0.95)
      ..quadraticBezierTo(w * 0.22, h * 0.95, w * 0.22, h * 0.88)
      ..lineTo(w * 0.22, h * 0.30)
      ..close();

    canvas.save();
    canvas.clipPath(bodyPath);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = Colors.white.withValues(alpha: 0.72),
    );
    final liqH = (h * 0.72) * fillPct.clamp(0.35, 0.96);
    final liqTop = h * 0.95 - liqH;
    canvas.drawRect(
      Rect.fromLTWH(0, liqTop, w, liqH),
      Paint()
        ..shader = LinearGradient(
          colors: [
            liquidColor.withValues(alpha: 0.78),
            secondaryColor ?? liquidColor,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, liqTop, w, liqH)),
    );
    // Highlight kaca vertikal
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.28, h * 0.34, w * 0.35, h * 0.88),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.38),
    );
    _paintToppingDetails(canvas, w, h, liqTop);
    canvas.restore();

    canvas.drawPath(
      bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xFF94A3B8).withValues(alpha: 0.85),
    );
  }

  void _paintTaperedGlass(Canvas canvas, double w, double h) {
    final isBoba = profile == 'bobaTea';

    // Sedotan
    canvas.drawLine(
      Offset(w * 0.60, h * 0.78),
      Offset(w * 0.76, 4),
      Paint()
        ..color = (isBoba ? const Color(0xFF0F172A) : const Color(0xFF0EA5E9))
            .withValues(alpha: 0.88)
        ..strokeWidth = isBoba ? 6.5 : 5.0
        ..strokeCap = StrokeCap.round,
    );

    // Tutup kubah untuk boba
    if (isBoba) {
      canvas.drawArc(
        Rect.fromLTRB(w * 0.14, h * 0.08, w * 0.86, h * 0.30),
        math.pi,
        math.pi,
        true,
        Paint()..color = Colors.white.withValues(alpha: 0.65),
      );
    }

    final glassTop = h * 0.20;
    final glassPath = Path()
      ..moveTo(w * 0.13, glassTop)
      ..lineTo(w * 0.87, glassTop)
      ..lineTo(w * 0.80, h - 14)
      ..quadraticBezierTo(w * 0.79, h - 4, w * 0.68, h - 4)
      ..lineTo(w * 0.32, h - 4)
      ..quadraticBezierTo(w * 0.21, h - 4, w * 0.20, h - 14)
      ..close();

    canvas.save();
    canvas.clipPath(glassPath);

    canvas.drawRect(
      Rect.fromLTWH(0, glassTop, w, h - glassTop),
      Paint()..color = Colors.white.withValues(alpha: 0.72),
    );

    final liquidHeight = (h - glassTop - 4) * fillPct.clamp(0.28, 0.96);
    final liquidTop = h - 4 - liquidHeight;

    // Gradasi cair + layer susu jika kopi susu / boba
    canvas.drawRect(
      Rect.fromLTRB(0, liquidTop, w, h),
      Paint()
        ..shader = LinearGradient(
          colors: [
            liquidColor.withValues(alpha: 0.86),
            secondaryColor ?? liquidColor,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTRB(0, liquidTop, w, h)),
    );

    if (profile == 'coffee' && withIce) {
      canvas.drawRect(
        Rect.fromLTRB(0, liquidTop + liquidHeight * 0.58, w, h),
        Paint()..color = const Color(0xFFFFFBEB).withValues(alpha: 0.28),
      );
    }

    // Es batu
    if (withIce) {
      final icePaint = Paint()..color = Colors.white.withValues(alpha: 0.55);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.24, liquidTop + 6, w * 0.21, 12),
          const Radius.circular(3.5),
        ),
        icePaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.50, liquidTop + 12, w * 0.19, 10),
          const Radius.circular(3.5),
        ),
        icePaint,
      );
    }

    _paintToppingDetails(canvas, w, h, liquidTop);

    // Highlight kilau kaca
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.20, glassTop + 6, w * 0.25, h - 12),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );

    canvas.restore();

    canvas.drawPath(
      glassPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xFF94A3B8).withValues(alpha: 0.85),
    );
  }

  void _paintToppingDetails(
      Canvas canvas, double w, double h, double liquidTop) {
    final hasFoam =
        toppings.any((t) => t.id == 'cheese' || t.id == 'cream');
    if (hasFoam) {
      canvas.drawRect(
        Rect.fromLTRB(0, liquidTop - 3, w, liquidTop + 10),
        Paint()..color = const Color(0xFFFEF3C7),
      );
    }

    final hasLemon = toppings.any((t) => t.id == 'lemon');
    if (hasLemon) {
      canvas.drawCircle(
        Offset(w * 0.50, liquidTop + 16),
        8,
        Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.85),
      );
    }

    final pearlToppings = toppings
        .where((t) => t.id != 'cheese' && t.id != 'cream' && t.id != 'lemon')
        .toList();
    var dotIdx = 0;
    for (final t in pearlToppings) {
      final p = Paint()..color = Color(t.dotColorHex);
      for (int c = 0; c < 3; c++) {
        final px = w * (0.28 + (dotIdx % 4) * 0.14);
        final py = h - 10.0 - (dotIdx ~/ 4) * 7.0;
        canvas.drawCircle(Offset(px, py), 3.6, p);
        dotIdx++;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _InteractiveCupPainter oldDelegate) =>
      oldDelegate.liquidColor != liquidColor ||
      oldDelegate.secondaryColor != secondaryColor ||
      oldDelegate.profile != profile ||
      oldDelegate.fillPct != fillPct ||
      oldDelegate.withIce != withIce ||
      oldDelegate.toppings.length != toppings.length;
}
