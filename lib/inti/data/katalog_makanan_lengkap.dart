// ==========================================
// BAGIAN: KATALOG LENGKAP MAKANAN & MINUMAN NUSANTARA HINGGA MANCANEGARA
// Digunakan oleh Input Manual Visual (Isi Porsi: Piring, Minuman & Jajanan)
// serta diindeks oleh DatasetService agar pencarian selalu relevan & lengkap.
// ==========================================

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Slot kategori utama di input manual visual
enum FoodVisualSlot {
  pokok,   // Makanan Pokok (sumber karbohidrat: Nasi, Mie, Roti, Kentang, Umbi, Oat)
  lauk,    // Lauk-Pauk (sumber protein: Olahan Ayam, Daging, Ikan, Seafood, Telur, Tahu/Tempe)
  sayur,   // Sayur-sayuran (Sayuran, Lalapan, Salad, Kuah/Sup)
  buah,    // Buah-buahan (Buah segar Nusantara & Dunia)
  minuman, // Minuman Nusantara & Mancanegara
  jajan,   // Jajanan Pasar, Kue, Gorengan, Dessert, Camilan Dunia
}

extension FoodVisualSlotExt on FoodVisualSlot {
  String get key => name;

  String label(bool isEn) {
    switch (this) {
      case FoodVisualSlot.pokok:
        return isEn ? 'Staple Carbs' : 'Makanan Pokok';
      case FoodVisualSlot.lauk:
        return isEn ? 'Protein Dishes' : 'Lauk-Pauk';
      case FoodVisualSlot.sayur:
        return isEn ? 'Vegetables' : 'Sayur-sayuran';
      case FoodVisualSlot.buah:
        return isEn ? 'Fruits' : 'Buah-buahan';
      case FoodVisualSlot.minuman:
        return isEn ? 'Drinks' : 'Minuman';
      case FoodVisualSlot.jajan:
        return isEn ? 'Snacks & Dessert' : 'Jajan & Dessert';
    }
  }

  String searchHint(bool isEn) {
    switch (this) {
      case FoodVisualSlot.pokok:
        return isEn
            ? 'Search rice, noodles, bread, potato, oats...'
            : 'Cari nasi putih, merah, roti, kentang, mie, ubi...';
      case FoodVisualSlot.lauk:
        return isEn
            ? 'Search chicken, fish, beef, egg, tempeh, tofu...'
            : 'Cari olahan ayam, ikan, rendang, telur, tempe, tahu...';
      case FoodVisualSlot.sayur:
        return isEn
            ? 'Search veggies, spinach, capcay, salad, soup...'
            : 'Cari sayur asem, bayam, kangkung, brokoli, salad...';
      case FoodVisualSlot.buah:
        return isEn
            ? 'Search banana, apple, papaya, mango, avocado...'
            : 'Cari pisang, apel, pepaya, mangga, semangka, alpukat...';
      case FoodVisualSlot.minuman:
        return isEn
            ? 'Search water, tea, coffee, boba, juice, matcha...'
            : 'Cari air mineral, teh, kopi, matcha, jus, boba...';
      case FoodVisualSlot.jajan:
        return isEn
            ? 'Search snacks, cakes, dessert, ramen, pizza...'
            : 'Cari klepon, martabak, brownies, es krim, dimsum...';
    }
  }
}

class FoodCatalogItem {
  final String name;
  final String emoji;
  final FoodVisualSlot slot;
  final String region; // Nusantara | Jawa | Sumatra | Bali | Jepang | Korea | Cina | Western | Italia | Timur Tengah | India | Asia Tenggara | Umum
  final int calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double sugar;
  final int caffeineMg;
  final String serving;
  final int baseMl; // Khusus minuman (e.g. 250 ml)
  final int colorHex; // Warna representatif untuk visual piring / cairan gelas
  final int? secondaryColorHex; // Gradien sekunder minuman / topping
  final bool usuallyIced;
  final String? imageAsset;
  final String? imageUrl;
  final String? drinkProfile; // water | coffee | bobaTea | juiceSmoothie | herbalHot | packagedSoda | milkAlt
  final String? sourceTag;
  final List<String> ingredients;
  final List<String> aliases;

  const FoodCatalogItem({
    required this.name,
    required this.emoji,
    required this.slot,
    required this.region,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.fiber = 0.0,
    this.sugar = 0.0,
    this.caffeineMg = 0,
    required this.serving,
    this.baseMl = 0,
    required this.colorHex,
    this.secondaryColorHex,
    this.usuallyIced = false,
    this.imageAsset,
    this.imageUrl,
    this.drinkProfile,
    this.sourceTag,
    this.ingredients = const [],
    this.aliases = const [],
  });

  /// Mengidentifikasi profil kustomisasi & gaya gelas minuman yang sesuai.
  String resolveDrinkProfile() {
    if (drinkProfile != null && drinkProfile!.isNotEmpty) {
      return drinkProfile!;
    }
    final low = name.toLowerCase();
    if (low.contains('air putih') ||
        low.contains('air mineral') ||
        low.contains('infused water') ||
        low.contains('hydro coco') ||
        low.contains('kelapa')) {
      return 'water';
    }
    if (low.contains('cendol') ||
        low.contains('dawet') ||
        low.contains('teler') ||
        low.contains('campur') ||
        low.contains('pisang ijo') ||
        low.contains('doger') ||
        low.contains('kuwut') ||
        low.contains('blewah') ||
        low.contains('timun suri')) {
      return 'esTradisional';
    }
    if (low.contains('kopi') ||
        low.contains('espresso') ||
        low.contains('americano') ||
        low.contains('cappuccino') ||
        (low.contains('latte') &&
            !low.contains('matcha') &&
            !low.contains('taro') &&
            !low.contains('hojicha')) ||
        low.contains('macchiato') ||
        low.contains('flat white') ||
        low.contains('mocha') ||
        low.contains('dalgona') ||
        low.contains('cold brew')) {
      return 'coffee';
    }
    if (low.contains('boba') ||
        low.contains('thai tea') ||
        low.contains('matcha') ||
        low.contains('hojicha') ||
        low.contains('taro') ||
        low.contains('teh') ||
        low.contains('tea') ||
        low.contains('cincau') ||
        low.contains('cokelat') ||
        low.contains('chocolate')) {
      return 'bobaTea';
    }
    if (low.contains('jus') ||
        low.contains('juice') ||
        low.contains('jeruk') ||
        low.contains('smoothie') ||
        low.contains('lassi')) {
      return 'juiceSmoothie';
    }
    if (low.contains('wedang') ||
        low.contains('jamu') ||
        low.contains('bandrek') ||
        low.contains('bajigur') ||
        low.contains('stmj') ||
        low.contains('sekoteng') ||
        low.contains('bir pletok')) {
      return 'herbalHot';
    }
    if (low.contains('soda') ||
        low.contains('cola') ||
        low.contains('isotonik') ||
        low.contains('botol') ||
        low.contains('kemasan') ||
        low.contains('yakult') ||
        low.contains('yogurt')) {
      return 'packagedSoda';
    }
    if (low.contains('susu') || low.contains('milk') || low.contains('soy')) {
      return 'milkAlt';
    }
    return usuallyIced ? 'bobaTea' : 'herbalHot';
  }

  Map<String, dynamic> toDatasetMap() => {
        'name': name,
        'emoji': emoji,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'fiber': fiber,
        'sugar': sugar,
        'caffeineMg': caffeineMg,
        'serving': serving,
        'category': '${slot.name}|$region',
        'region': region,
        'slot': slot.name,
        if (baseMl > 0) 'baseMl': baseMl,
        'colorHex': colorHex,
        if (imageAsset != null && imageAsset!.isNotEmpty) 'imageAsset': imageAsset,
        if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
        if (ingredients.isNotEmpty) 'ingredients': ingredients,
        if (aliases.isNotEmpty) 'aliases': aliases,
      };
}

class KatalogMakananLengkap {
  KatalogMakananLengkap._();

  // ── 1. NASI & KARBOHIDRAT (INDONESIA + MANCANEGARA) ─────────────────────────
  static const List<FoodCatalogItem> karboItems = [
    FoodCatalogItem(
      name: 'Nasi Putih',
      emoji: '🍚',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 204,
      protein: 4.2,
      carbs: 44.5,
      fat: 0.4,
      fiber: 0.6,
      serving: '1 porsi / centong penuh (150g)',
      colorHex: 0xFFF8FAFC,
      ingredients: ['Beras putih pulen kukus (150g)'],
      aliases: ['nasi', 'white rice', 'sego putih'],
    ),
    FoodCatalogItem(
      name: 'Nasi Putih ½ Porsi',
      emoji: '🍚',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 105,
      protein: 2.1,
      carbs: 22.5,
      fat: 0.2,
      fiber: 0.3,
      serving: '½ porsi (75g)',
      colorHex: 0xFFF1F5F9,
      ingredients: ['Beras putih kukus (75g)'],
      aliases: ['nasi setengah', 'nasi sedikit'],
    ),
    FoodCatalogItem(
      name: 'Nasi Merah Organik',
      emoji: '🍚',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 165,
      protein: 3.8,
      carbs: 34.5,
      fat: 1.4,
      fiber: 2.8,
      serving: '1 porsi (150g)',
      colorHex: 0xFFD6A88C,
      ingredients: ['Beras merah utuh berserat tinggi (150g)'],
      aliases: ['brown rice', 'red rice', 'nasi diet'],
    ),
    FoodCatalogItem(
      name: 'Nasi Hitam',
      emoji: '🍙',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 170,
      protein: 4.5,
      carbs: 34.0,
      fat: 1.5,
      fiber: 3.2,
      serving: '1 porsi (150g)',
      colorHex: 0xFF475569,
      ingredients: ['Beras hitam antosianin (150g)'],
      aliases: ['black rice'],
    ),
    FoodCatalogItem(
      name: 'Nasi Uduk Betawi',
      emoji: '🍚',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 265,
      protein: 4.5,
      carbs: 42.0,
      fat: 8.5,
      fiber: 0.8,
      serving: '1 porsi (160g)',
      colorHex: 0xFFFEF3C7,
      ingredients: ['Beras putih', 'Santan kelapa', 'Serai & daun salam', 'Bawang goreng'],
      aliases: ['nasi uduk'],
    ),
    FoodCatalogItem(
      name: 'Nasi Kuning Nusantara',
      emoji: '🍛',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 275,
      protein: 4.8,
      carbs: 43.0,
      fat: 9.0,
      fiber: 1.0,
      serving: '1 porsi (160g)',
      colorHex: 0xFFFACC15,
      ingredients: ['Beras putih', 'Kunyit', 'Santan kelapa', 'Daun pandan & serai'],
      aliases: ['nasi kuning'],
    ),
    FoodCatalogItem(
      name: 'Nasi Liwet Solo/Sunda',
      emoji: '🍲',
      slot: FoodVisualSlot.pokok,
      region: 'Jawa & Sunda',
      calories: 255,
      protein: 5.5,
      carbs: 42.0,
      fat: 7.0,
      fiber: 0.9,
      serving: '1 porsi (160g)',
      colorHex: 0xFFFEF9C3,
      ingredients: ['Beras', 'Teri medan', 'Bawang merah & cabai', 'Daun salam'],
      aliases: ['nasi liwet'],
    ),
    FoodCatalogItem(
      name: 'Nasi Goreng Kampung',
      emoji: '🍳',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 410,
      protein: 11.5,
      carbs: 54.0,
      fat: 16.0,
      fiber: 2.0,
      serving: '1 piring (220g)',
      colorHex: 0xFFD97706,
      ingredients: ['Nasi putih', 'Bawang merah & putih', 'Kecap manis', 'Telur orak-arik', 'Minyak goreng'],
      aliases: ['nasgor', 'nasi goreng'],
    ),
    FoodCatalogItem(
      name: 'Nasi Goreng Seafood',
      emoji: '🍤',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 465,
      protein: 18.0,
      carbs: 55.0,
      fat: 18.5,
      fiber: 2.2,
      serving: '1 piring (250g)',
      colorHex: 0xFFEA580C,
      ingredients: ['Nasi putih', 'Udang & cumi', 'Telur', 'Sayur sawi', 'Bumbu tiram'],
    ),
    FoodCatalogItem(
      name: 'Lontong / Ketupat Sayur',
      emoji: '🟩',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 145,
      protein: 2.8,
      carbs: 32.0,
      fat: 0.3,
      fiber: 0.5,
      serving: '1 buah / potong (120g)',
      colorHex: 0xFFECFCCB,
      ingredients: ['Beras putih rebus padat daun pisang'],
      aliases: ['lontong', 'ketupat'],
    ),
    FoodCatalogItem(
      name: 'Jagung Manis Rebus / Nasi Jagung',
      emoji: '🌽',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 140,
      protein: 4.0,
      carbs: 29.0,
      fat: 1.5,
      fiber: 3.4,
      serving: '1 porsi / 1 tongkol (140g)',
      colorHex: 0xFFFDE047,
      ingredients: ['Jagung pipil/rebus'],
      aliases: ['nasi jagung', 'jagung rebus'],
    ),
    FoodCatalogItem(
      name: 'Singkong Rebus',
      emoji: '🍠',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 160,
      protein: 1.4,
      carbs: 38.0,
      fat: 0.3,
      fiber: 1.8,
      serving: '1 potong besar (110g)',
      colorHex: 0xFFFEF3C7,
      ingredients: ['Singkong segar rebus'],
    ),
    FoodCatalogItem(
      name: 'Ubi Cilembu / Ubi Panggang',
      emoji: '🍠',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 175,
      protein: 2.0,
      carbs: 41.0,
      fat: 0.3,
      fiber: 3.8,
      serving: '1 buah sedang (150g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Ubi jalar Cilembu panggang madu alami'],
      aliases: ['ubi panggang', 'sweet potato'],
    ),
    FoodCatalogItem(
      name: 'Kentang Rebus / Tumbuk',
      emoji: '🥔',
      slot: FoodVisualSlot.pokok,
      region: 'Western',
      calories: 130,
      protein: 2.8,
      carbs: 29.0,
      fat: 0.4,
      fiber: 2.4,
      serving: '1 porsi (150g)',
      colorHex: 0xFFFDE68A,
      ingredients: ['Kentang rebus kupas'],
      aliases: ['mashed potato', 'kentang kukus'],
    ),
    FoodCatalogItem(
      name: 'Kentang Goreng (French Fries)',
      emoji: '🍟',
      slot: FoodVisualSlot.pokok,
      region: 'Western',
      calories: 312,
      protein: 3.4,
      carbs: 41.0,
      fat: 15.0,
      fiber: 3.8,
      serving: '1 porsi medium (115g)',
      colorHex: 0xFFFBBF24,
      ingredients: ['Kentang goreng renyah', 'Garam'],
      aliases: ['fries', 'french fries'],
    ),
    FoodCatalogItem(
      name: 'Mie Goreng Jawa / Tek-Tek',
      emoji: '🍜',
      slot: FoodVisualSlot.pokok,
      region: 'Jawa',
      calories: 385,
      protein: 10.5,
      carbs: 52.0,
      fat: 14.5,
      fiber: 2.5,
      serving: '1 piring (220g)',
      colorHex: 0xFFCA8A04,
      ingredients: ['Mie telur', 'Kecap manis', 'Kol & sawi', 'Telur'],
      aliases: ['mie jawa', 'mie tek tek'],
    ),
    FoodCatalogItem(
      name: 'Bihun Goreng Nusantara',
      emoji: '🍜',
      slot: FoodVisualSlot.pokok,
      region: 'Nusantara',
      calories: 310,
      protein: 7.5,
      carbs: 48.0,
      fat: 9.5,
      fiber: 2.0,
      serving: '1 piring (200g)',
      colorHex: 0xFFFEF08A,
      ingredients: ['Bihun beras', 'Wortel', 'Sawi', 'Bawang putih & kecap'],
    ),
    FoodCatalogItem(
      name: 'Roti Tawar Gandum Utuh (2 Lembar)',
      emoji: '🍞',
      slot: FoodVisualSlot.pokok,
      region: 'Western',
      calories: 165,
      protein: 7.2,
      carbs: 28.0,
      fat: 2.4,
      fiber: 4.5,
      serving: '2 lembar (68g)',
      colorHex: 0xFFB45309,
      ingredients: ['Tepung gandum utuh', 'Ragi & biji-bijian'],
      aliases: ['whole wheat bread', 'roti gandum'],
    ),
    FoodCatalogItem(
      name: 'Nasi Briyani / Kebuli Timur Tengah',
      emoji: '🍛',
      slot: FoodVisualSlot.pokok,
      region: 'Timur Tengah',
      calories: 340,
      protein: 7.5,
      carbs: 52.0,
      fat: 11.0,
      fiber: 2.0,
      serving: '1 porsi (200g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Beras basmati', 'Minyak samin/ghee', 'Kapulaga, kayu manis, kunyit'],
      aliases: ['nasi kebuli', 'nasi mandhi', 'biryani rice'],
    ),
    FoodCatalogItem(
      name: 'Spaghetti Agli Olio / Pasta',
      emoji: '🍝',
      slot: FoodVisualSlot.pokok,
      region: 'Italia',
      calories: 360,
      protein: 9.5,
      carbs: 50.0,
      fat: 13.0,
      fiber: 2.6,
      serving: '1 porsi (200g)',
      colorHex: 0xFFFDE047,
      ingredients: ['Pasta durum wheat', 'Minyak zaitun', 'Bawang putih & cabai kering'],
      aliases: ['spaghetti', 'pasta'],
    ),
    FoodCatalogItem(
      name: 'Nasi Jepang / Sushi Rice',
      emoji: '🍙',
      slot: FoodVisualSlot.pokok,
      region: 'Jepang',
      calories: 220,
      protein: 4.0,
      carbs: 48.0,
      fat: 0.4,
      fiber: 0.5,
      serving: '1 mangkuk kecil (150g)',
      colorHex: 0xFFFFFFFF,
      ingredients: ['Beras Japonica bulir pendek'],
      aliases: ['japanese rice', 'gohan'],
    ),
    FoodCatalogItem(
      name: 'Oatmeal / Rolled Oats Hangat',
      emoji: '🥣',
      slot: FoodVisualSlot.pokok,
      region: 'Western',
      calories: 190,
      protein: 6.8,
      carbs: 32.0,
      fat: 3.5,
      fiber: 5.0,
      serving: '1 mangkuk (50g kering + air)',
      colorHex: 0xFFE7E5E4,
      ingredients: ['Oat gandum utuh'],
      aliases: ['oatmeal', 'bubur oat'],
    ),
  ];

  // ── 2. OLAHAN AYAM (INDONESIA + MANCANEGARA) ───────────────────────────────
  static const List<FoodCatalogItem> ayamItems = [
    FoodCatalogItem(
      name: 'Ayam Goreng Kuning (Paha/Dada)',
      emoji: '🍗',
      slot: FoodVisualSlot.lauk,
      region: 'Nusantara',
      calories: 260,
      protein: 24.0,
      carbs: 2.5,
      fat: 16.5,
      serving: '1 potong sedang (110g)',
      colorHex: 0xFFD97706,
      ingredients: ['Daging ayam', 'Bumbu kunyit lengkuas', 'Minyak goreng'],
      aliases: ['ayam goreng', 'ayam kalasan', 'ayam serundeng'],
    ),
    FoodCatalogItem(
      name: 'Ayam Bakar Kecap Madu',
      emoji: '🍗',
      slot: FoodVisualSlot.lauk,
      region: 'Nusantara',
      calories: 245,
      protein: 26.0,
      carbs: 9.0,
      fat: 11.5,
      serving: '1 potong (120g)',
      colorHex: 0xFF92400E,
      ingredients: ['Daging ayam ungkep', 'Kecap manis', 'Bawang & ketumbar'],
      aliases: ['ayam bakar', 'grilled chicken'],
    ),
    FoodCatalogItem(
      name: 'Ayam Geprek Sambal Bawang',
      emoji: '🌶️',
      slot: FoodVisualSlot.lauk,
      region: 'Nusantara',
      calories: 325,
      protein: 22.0,
      carbs: 15.0,
      fat: 19.5,
      serving: '1 potong (130g)',
      colorHex: 0xFFDC2626,
      ingredients: ['Ayam goreng tepung krispi', 'Cabai rawit & bawang putih', 'Minyak panas'],
      aliases: ['ayam geprek', 'geprek'],
    ),
    FoodCatalogItem(
      name: 'Ayam Pop Padang',
      emoji: '🍗',
      slot: FoodVisualSlot.lauk,
      region: 'Sumatra',
      calories: 215,
      protein: 25.0,
      carbs: 1.5,
      fat: 12.0,
      serving: '1 potong (110g)',
      colorHex: 0xFFF5E6CA,
      ingredients: ['Ayam kampung rebus air kelapa & bawang putih'],
    ),
    FoodCatalogItem(
      name: 'Ayam Rendang / Gulai Ayam Padang',
      emoji: '🍛',
      slot: FoodVisualSlot.lauk,
      region: 'Sumatra',
      calories: 285,
      protein: 23.0,
      carbs: 6.0,
      fat: 19.0,
      serving: '1 potong + kuah santan (135g)',
      colorHex: 0xFFB45309,
      ingredients: ['Ayam', 'Santan kental', 'Cabai & serai kunyit'],
      aliases: ['gulai ayam', 'ayam rendang'],
    ),
    FoodCatalogItem(
      name: 'Opor Ayam Putih Lebaran',
      emoji: '🍲',
      slot: FoodVisualSlot.lauk,
      region: 'Jawa',
      calories: 270,
      protein: 22.0,
      carbs: 5.5,
      fat: 18.0,
      serving: '1 potong + kuah (140g)',
      colorHex: 0xFFFEF3C7,
      ingredients: ['Ayam', 'Santan', 'Kemiri, ketumbar, serai'],
      aliases: ['opor ayam'],
    ),
    FoodCatalogItem(
      name: 'Dada Ayam Panggang Tanpa Kulit (Diet/Fit)',
      emoji: '🥩',
      slot: FoodVisualSlot.lauk,
      region: 'Umum',
      calories: 165,
      protein: 31.0,
      carbs: 0.0,
      fat: 3.6,
      serving: '1 potong (100g)',
      colorHex: 0xFFF5D0A9,
      ingredients: ['Dada ayam fillet tanpa kulit', 'Lada hitam & bawang putih'],
      aliases: ['dada ayam rebus', 'chicken breast', 'dada ayam panggang'],
    ),
    FoodCatalogItem(
      name: 'Ayam Taliwang Pedas (Lombok)',
      emoji: '🔥',
      slot: FoodVisualSlot.lauk,
      region: 'Bali & Nusa Tenggara',
      calories: 275,
      protein: 25.0,
      carbs: 6.5,
      fat: 16.5,
      serving: '1 potong (130g)',
      colorHex: 0xFFEF4444,
      ingredients: ['Ayam kampung muda bakar', 'Cabai merah keriting', 'Terasi & kencur'],
    ),
    FoodCatalogItem(
      name: 'Ayam Betutu Bali',
      emoji: '🍗',
      slot: FoodVisualSlot.lauk,
      region: 'Bali & Nusa Tenggara',
      calories: 290,
      protein: 24.5,
      carbs: 7.0,
      fat: 18.5,
      serving: '1 potong (140g)',
      colorHex: 0xFFD97706,
      ingredients: ['Ayam', 'Base genep lengkap (kunyit, kencur, serai, cabai)'],
    ),
    FoodCatalogItem(
      name: 'Ayam Kecap Mentega / Semur Ayam',
      emoji: '🍗',
      slot: FoodVisualSlot.lauk,
      region: 'Nusantara',
      calories: 255,
      protein: 21.0,
      carbs: 11.0,
      fat: 14.0,
      serving: '1 potong (125g)',
      colorHex: 0xFF78350F,
      ingredients: ['Ayam', 'Kecap manis', 'Bawang bombay', 'Margarin'],
    ),
    FoodCatalogItem(
      name: 'Ayam Woku Belanga Manado',
      emoji: '🍲',
      slot: FoodVisualSlot.lauk,
      region: 'Sulawesi',
      calories: 240,
      protein: 24.0,
      carbs: 5.0,
      fat: 13.5,
      serving: '1 potong (130g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Ayam', 'Daun kemangi', 'Daun jeruk', 'Tomat & cabai'],
    ),
    FoodCatalogItem(
      name: 'Chicken Katsu Jepang',
      emoji: '🍱',
      slot: FoodVisualSlot.lauk,
      region: 'Jepang',
      calories: 330,
      protein: 24.0,
      carbs: 22.0,
      fat: 16.0,
      serving: '1 fillet (130g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Dada ayam fillet', 'Tepung roti panko', 'Saus tonkatsu'],
      aliases: ['chicken katsu', 'katsu'],
    ),
    FoodCatalogItem(
      name: 'Chicken Teriyaki',
      emoji: '🍱',
      slot: FoodVisualSlot.lauk,
      region: 'Jepang',
      calories: 245,
      protein: 25.0,
      carbs: 14.0,
      fat: 9.5,
      serving: '1 porsi (130g)',
      colorHex: 0xFF92400E,
      ingredients: ['Paha ayam fillet', 'Kecap shoyu & mirin halal', 'Biji wijen'],
    ),
    FoodCatalogItem(
      name: 'Chicken Karaage Jepang',
      emoji: '🍗',
      slot: FoodVisualSlot.lauk,
      region: 'Jepang',
      calories: 295,
      protein: 21.0,
      carbs: 16.0,
      fat: 16.5,
      serving: '4-5 potong (120g)',
      colorHex: 0xFFD97706,
      ingredients: ['Paha ayam potong dadu', 'Jahe & kecap asin', 'Tepung maizena'],
    ),
    FoodCatalogItem(
      name: 'Korean Yangnyeom Fried Chicken',
      emoji: '🍗',
      slot: FoodVisualSlot.lauk,
      region: 'Korea',
      calories: 360,
      protein: 22.0,
      carbs: 24.0,
      fat: 19.5,
      serving: '3 potong sayap/paha (140g)',
      colorHex: 0xFFDC2626,
      ingredients: ['Ayam goreng renyah', 'Saus gochujang manis pedas', 'Wijen'],
      aliases: ['ayam korea', 'yangnyeom chicken'],
    ),
    FoodCatalogItem(
      name: 'Ayam Panggang Hainan (Hainanese Chicken)',
      emoji: '🍗',
      slot: FoodVisualSlot.lauk,
      region: 'Cina',
      calories: 230,
      protein: 26.0,
      carbs: 2.0,
      fat: 13.0,
      serving: '1 porsi (120g)',
      colorHex: 0xFFFEF3C7,
      ingredients: ['Ayam rebus jahe daun bawang', 'Minyak wijen'],
    ),
    FoodCatalogItem(
      name: 'Butter Chicken / Tikka Masala (India)',
      emoji: '🍛',
      slot: FoodVisualSlot.lauk,
      region: 'India',
      calories: 345,
      protein: 25.0,
      carbs: 10.0,
      fat: 23.0,
      serving: '1 mangkuk (180g)',
      colorHex: 0xFFEA580C,
      ingredients: ['Ayam panggang tandoori', 'Saus tomat krim mentega', 'Garam masala'],
    ),
    FoodCatalogItem(
      name: 'Ayam Panggang Rosemary Herbs (Western)',
      emoji: '🍗',
      slot: FoodVisualSlot.lauk,
      region: 'Western',
      calories: 220,
      protein: 28.0,
      carbs: 1.5,
      fat: 11.0,
      serving: '1 potong paha/dada (130g)',
      colorHex: 0xFFB45309,
      ingredients: ['Ayam oven', 'Minyak zaitun', 'Rosemary, thyme & garlic'],
    ),
  ];

  // ── 3. BERBAGAI LAUK PROTEIN & PENDAMPING (INDONESIA + MANCANEGARA) ──────────
  static const List<FoodCatalogItem> laukItems = [
    FoodCatalogItem(
      name: 'Rendang Daging Sapi Padang',
      emoji: '🥩',
      slot: FoodVisualSlot.lauk,
      region: 'Sumatra',
      calories: 280,
      protein: 22.5,
      carbs: 6.5,
      fat: 18.5,
      fiber: 1.5,
      serving: '1 potong sedang + bumbu (100g)',
      colorHex: 0xFF5C2D16,
      ingredients: ['Daging sapi has', 'Santan kelapa', 'Lengkuas, serai, cabai & rempah'],
      aliases: ['rendang', 'rendang sapi'],
    ),
    FoodCatalogItem(
      name: 'Tempe Goreng Renyah',
      emoji: '🟨',
      slot: FoodVisualSlot.lauk,
      region: 'Nusantara',
      calories: 118,
      protein: 8.5,
      carbs: 6.5,
      fat: 6.8,
      fiber: 1.8,
      serving: '1 potong (50g)',
      colorHex: 0xFFD97706,
      ingredients: ['Tempe kedelai', 'Bawang putih & ketumbar'],
      aliases: ['tempe goreng', 'tempe mendoan'],
    ),
    FoodCatalogItem(
      name: 'Orek / Kering Tempe Kacang',
      emoji: '🟫',
      slot: FoodVisualSlot.lauk,
      region: 'Jawa',
      calories: 145,
      protein: 8.0,
      carbs: 14.0,
      fat: 6.5,
      fiber: 2.0,
      serving: '2 sendok makan (55g)',
      colorHex: 0xFF92400E,
      ingredients: ['Tempe potong dadu', 'Kacang tanah', 'Kecap manis & gula merah'],
      aliases: ['tempe orek', 'kering tempe'],
    ),
    FoodCatalogItem(
      name: 'Tahu Goreng / Tahu Isi',
      emoji: '🟨',
      slot: FoodVisualSlot.lauk,
      region: 'Nusantara',
      calories: 115,
      protein: 6.2,
      carbs: 6.0,
      fat: 7.5,
      fiber: 1.0,
      serving: '1 buah sedang (65g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Tahu putih/kuning goreng'],
      aliases: ['tahu goreng', 'tahu bacem'],
    ),
    FoodCatalogItem(
      name: 'Telur Dadar Padang',
      emoji: '🍳',
      slot: FoodVisualSlot.lauk,
      region: 'Sumatra',
      calories: 195,
      protein: 11.5,
      carbs: 4.5,
      fat: 14.5,
      serving: '1 potong tebal (90g)',
      colorHex: 0xFFEA580C,
      ingredients: ['Telur ayam/bebek', 'Daun bawang & kelapa sangrai', 'Cabai merah'],
    ),
    FoodCatalogItem(
      name: 'Telur Balado',
      emoji: '🥚',
      slot: FoodVisualSlot.lauk,
      region: 'Sumatra',
      calories: 135,
      protein: 7.0,
      carbs: 4.0,
      fat: 10.0,
      serving: '1 butir (65g)',
      colorHex: 0xFFDC2626,
      ingredients: ['Telur rebus goreng', 'Sambal balado cabai merah'],
    ),
    FoodCatalogItem(
      name: 'Telur Rebus / ½ Matang',
      emoji: '🥚',
      slot: FoodVisualSlot.lauk,
      region: 'Umum',
      calories: 77,
      protein: 6.3,
      carbs: 0.6,
      fat: 5.3,
      serving: '1 butir (50g)',
      colorHex: 0xFFF8FAFC,
      ingredients: ['Telur ayam rebus'],
      aliases: ['telur rebus', 'boiled egg'],
    ),
    FoodCatalogItem(
      name: 'Telur Ceplok (Mata Sapi)',
      emoji: '🍳',
      slot: FoodVisualSlot.lauk,
      region: 'Umum',
      calories: 92,
      protein: 6.3,
      carbs: 0.6,
      fat: 7.0,
      serving: '1 butir (55g)',
      colorHex: 0xFFFACC15,
      ingredients: ['Telur ayam goreng minyak sedikit'],
      aliases: ['telur ceplok', 'fried egg'],
    ),
    FoodCatalogItem(
      name: 'Ikan Lele Goreng Sambal Terasi',
      emoji: '🐟',
      slot: FoodVisualSlot.lauk,
      region: 'Nusantara',
      calories: 215,
      protein: 18.5,
      carbs: 2.0,
      fat: 14.5,
      serving: '1 ekor sedang (100g)',
      colorHex: 0xFF78350F,
      ingredients: ['Ikan lele', 'Bumbu kunyit garam', 'Minyak goreng'],
      aliases: ['pecel lele', 'lele goreng'],
    ),
    FoodCatalogItem(
      name: 'Ikan Kembung Goreng / Bakar',
      emoji: '🐟',
      slot: FoodVisualSlot.lauk,
      region: 'Nusantara',
      calories: 185,
      protein: 21.0,
      carbs: 0.5,
      fat: 10.5,
      serving: '1 ekor (100g)',
      colorHex: 0xFF94A3B8,
      ingredients: ['Ikan kembung kaya omega-3 Nusantara'],
      aliases: ['ikan kembung', 'ikan bakar'],
    ),
    FoodCatalogItem(
      name: 'Ikan Gurame Bakar Kecap',
      emoji: '🐠',
      slot: FoodVisualSlot.lauk,
      region: 'Sunda & Jawa',
      calories: 210,
      protein: 24.0,
      carbs: 5.5,
      fat: 9.5,
      serving: '1 porsi fillet/ekor kecil (130g)',
      colorHex: 0xFF92400E,
      ingredients: ['Ikan gurame segar', 'Kecap manis & bawang merah'],
    ),
    FoodCatalogItem(
      name: 'Ikan Nila / Mujair Pesmol Kuning',
      emoji: '🐟',
      slot: FoodVisualSlot.lauk,
      region: 'Sunda',
      calories: 195,
      protein: 20.0,
      carbs: 4.5,
      fat: 10.5,
      serving: '1 ekor sedang (120g)',
      colorHex: 0xFFFBBF24,
      ingredients: ['Ikan nila', 'Bumbu kuning kemiri kunyit', 'Tomat & cabai rawit'],
    ),
    FoodCatalogItem(
      name: 'Sate Ayam Bumbu Kacang (5 Tusuk)',
      emoji: '🍢',
      slot: FoodVisualSlot.lauk,
      region: 'Madura & Jawa',
      calories: 235,
      protein: 20.0,
      carbs: 9.5,
      fat: 13.0,
      fiber: 1.5,
      serving: '5 tusuk + bumbu kacang',
      colorHex: 0xFF92400E,
      ingredients: ['Daging ayam tusuk', 'Saus kacang tanah', 'Kecap manis'],
      aliases: ['sate ayam', 'sate madura'],
    ),
    FoodCatalogItem(
      name: 'Sate Lilit Bali (3 Tusuk)',
      emoji: '🍢',
      slot: FoodVisualSlot.lauk,
      region: 'Bali',
      calories: 190,
      protein: 16.0,
      carbs: 4.0,
      fat: 12.0,
      serving: '3 tusuk',
      colorHex: 0xFFD97706,
      ingredients: ['Ikan/ayam giling kelapa parut', 'Batang serai'],
    ),
    FoodCatalogItem(
      name: 'Empal / Gepuk Daging Sapi',
      emoji: '🥩',
      slot: FoodVisualSlot.lauk,
      region: 'Sunda & Jawa',
      calories: 245,
      protein: 22.0,
      carbs: 8.5,
      fat: 13.5,
      serving: '1 potong (90g)',
      colorHex: 0xFF7C2D12,
      ingredients: ['Daging sapi empal', 'Gula merah & ketumbar'],
    ),
    FoodCatalogItem(
      name: 'Udang Balado / Goreng Mentega',
      emoji: '🍤',
      slot: FoodVisualSlot.lauk,
      region: 'Nusantara',
      calories: 175,
      protein: 19.0,
      carbs: 4.5,
      fat: 8.8,
      serving: '5-6 ekor (100g)',
      colorHex: 0xFFF97316,
      ingredients: ['Udang segar', 'Saus cabai/mentega'],
    ),
    FoodCatalogItem(
      name: 'Cumi Hitam / Tumis Cumi Pedas',
      emoji: '🦑',
      slot: FoodVisualSlot.lauk,
      region: 'Jawa & Nusantara',
      calories: 165,
      protein: 18.0,
      carbs: 4.0,
      fat: 8.0,
      serving: '1 porsi (100g)',
      colorHex: 0xFF334155,
      ingredients: ['Cumi segar', 'Bawang, cabai & tinta cumi'],
    ),
    FoodCatalogItem(
      name: 'Perkedel Kentang Daging',
      emoji: '🥔',
      slot: FoodVisualSlot.lauk,
      region: 'Nusantara',
      calories: 115,
      protein: 3.5,
      carbs: 14.0,
      fat: 5.2,
      fiber: 1.2,
      serving: '1 buah (50g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Kentang tumbuk goreng', 'Seledri & telur'],
    ),
    FoodCatalogItem(
      name: 'Kerupuk Putih / Udang (Pelengkap)',
      emoji: '🍘',
      slot: FoodVisualSlot.lauk,
      region: 'Nusantara',
      calories: 65,
      protein: 0.8,
      carbs: 9.0,
      fat: 3.0,
      serving: '1 buah besar (15g)',
      colorHex: 0xFFF8FAFC,
      ingredients: ['Tepung tapioka renyah'],
    ),
    FoodCatalogItem(
      name: 'Salmon Panggang Teriyaki / Lemon',
      emoji: '🐟',
      slot: FoodVisualSlot.lauk,
      region: 'Jepang & Western',
      calories: 245,
      protein: 24.0,
      carbs: 1.5,
      fat: 15.5,
      serving: '1 fillet (120g)',
      colorHex: 0xFFFB7185,
      ingredients: ['Fillet salmon Atlantik', 'Minyak zaitun/lemon'],
      aliases: ['grilled salmon', 'salmon'],
    ),
    FoodCatalogItem(
      name: 'Beef Bulgogi Korea',
      emoji: '🥩',
      slot: FoodVisualSlot.lauk,
      region: 'Korea',
      calories: 270,
      protein: 21.0,
      carbs: 11.0,
      fat: 15.5,
      serving: '1 porsi (130g)',
      colorHex: 0xFF78350F,
      ingredients: ['Irisan tipis daging sapi', 'Saus pir, kecap asin & wijen'],
    ),
    FoodCatalogItem(
      name: 'Sirloin Steak Panggang',
      emoji: '🥩',
      slot: FoodVisualSlot.lauk,
      region: 'Western',
      calories: 320,
      protein: 32.0,
      carbs: 0.5,
      fat: 20.5,
      serving: '1 potong (150g)',
      colorHex: 0xFF7F1D1D,
      ingredients: ['Daging sapi sirloin panggang', 'Lada hitam'],
    ),
  ];

  // ── 4. SAYURAN, LALAPAN, SALAD & SUP ────────────────────────────────────────
  static const List<FoodCatalogItem> sayurItems = [
    FoodCatalogItem(
      name: 'Sayur Asem Jakarta/Sunda',
      emoji: '🥣',
      slot: FoodVisualSlot.sayur,
      region: 'Nusantara',
      calories: 78,
      protein: 2.5,
      carbs: 14.0,
      fat: 1.5,
      fiber: 3.5,
      serving: '1 mangkuk sedang (200ml)',
      colorHex: 0xFF84CC16,
      ingredients: ['Melinjo', 'Jagung manis', 'Labu siam', 'Kacang panjang', 'Asam jawa'],
      aliases: ['sayur asem'],
    ),
    FoodCatalogItem(
      name: 'Sayur Lodeh Gurih',
      emoji: '🍲',
      slot: FoodVisualSlot.sayur,
      region: 'Jawa',
      calories: 145,
      protein: 4.0,
      carbs: 12.0,
      fat: 9.0,
      fiber: 3.8,
      serving: '1 mangkuk (200ml)',
      colorHex: 0xFFFEF08A,
      ingredients: ['Nangka muda/labu', 'Terong', 'Santan cair', 'Tempe'],
    ),
    FoodCatalogItem(
      name: 'Tumis / Cah Kangkung Bawang Putih',
      emoji: '🥬',
      slot: FoodVisualSlot.sayur,
      region: 'Nusantara',
      calories: 85,
      protein: 3.0,
      carbs: 6.5,
      fat: 5.5,
      fiber: 3.2,
      serving: '1 porsi piring kecil (110g)',
      colorHex: 0xFF16A34A,
      ingredients: ['Daun kangkung segar', 'Bawang putih', 'Saus tiram'],
      aliases: ['cah kangkung', 'tumis kangkung'],
    ),
    FoodCatalogItem(
      name: 'Sayur Bening Bayam & Jagung',
      emoji: '🥬',
      slot: FoodVisualSlot.sayur,
      region: 'Nusantara',
      calories: 55,
      protein: 3.2,
      carbs: 9.0,
      fat: 0.6,
      fiber: 3.0,
      serving: '1 mangkuk (180ml)',
      colorHex: 0xFF22C55E,
      ingredients: ['Bayam hijau', 'Jagung pipil', 'Temu kunci'],
      aliases: ['sayur bayam', 'bayam bening'],
    ),
    FoodCatalogItem(
      name: 'Capcay Kuah / Goreng Sayuran',
      emoji: '🥦',
      slot: FoodVisualSlot.sayur,
      region: 'Peranakan & Cina',
      calories: 135,
      protein: 6.5,
      carbs: 13.0,
      fat: 6.5,
      fiber: 4.0,
      serving: '1 porsi (160g)',
      colorHex: 0xFF4ADE80,
      ingredients: ['Brokoli & kembang kol', 'Wortel', 'Sawi putih', 'Jamur kuping'],
    ),
    FoodCatalogItem(
      name: 'Daun Singkong Rebus / Gulai Daun Singkong',
      emoji: '🌿',
      slot: FoodVisualSlot.sayur,
      region: 'Sumatra',
      calories: 72,
      protein: 4.2,
      carbs: 8.5,
      fat: 2.5,
      fiber: 4.5,
      serving: '1 porsi (100g)',
      colorHex: 0xFF15803D,
      ingredients: ['Daun singkong rebus'],
    ),
    FoodCatalogItem(
      name: 'Urap Sayuran Kelapa Parut',
      emoji: '🥗',
      slot: FoodVisualSlot.sayur,
      region: 'Jawa',
      calories: 130,
      protein: 3.8,
      carbs: 11.0,
      fat: 8.2,
      fiber: 4.6,
      serving: '1 porsi (120g)',
      colorHex: 0xFF65A30D,
      ingredients: ['Tauge, bayam & kacang panjang kukus', 'Kelapa parut berbumbu kencur'],
    ),
    FoodCatalogItem(
      name: 'Gado-Gado / Pecel Sayur Kacang',
      emoji: '🥗',
      slot: FoodVisualSlot.sayur,
      region: 'Jawa & Betawi',
      calories: 245,
      protein: 9.5,
      carbs: 22.0,
      fat: 14.0,
      fiber: 5.2,
      serving: '1 porsi sayur + bumbu kacang',
      colorHex: 0xFF84CC16,
      ingredients: ['Kangkung, tauge, kol, kacang panjang', 'Bumbu kacang'],
    ),
    FoodCatalogItem(
      name: 'Lalapan Segar (Timun, Kemangi, Kol)',
      emoji: '🥒',
      slot: FoodVisualSlot.sayur,
      region: 'Sunda & Nusantara',
      calories: 25,
      protein: 1.2,
      carbs: 5.0,
      fat: 0.2,
      fiber: 2.2,
      serving: '1 piring kecil (90g)',
      colorHex: 0xFF86EFAC,
      ingredients: ['Mentimun', 'Daun kemangi', 'Selada & kol segar'],
      aliases: ['lalapan'],
    ),
    FoodCatalogItem(
      name: 'Sop Sayur Wortel Kentang Buncis',
      emoji: '🍲',
      slot: FoodVisualSlot.sayur,
      region: 'Nusantara',
      calories: 92,
      protein: 3.5,
      carbs: 14.5,
      fat: 2.2,
      fiber: 3.1,
      serving: '1 mangkuk (220ml)',
      colorHex: 0xFFFBBF24,
      ingredients: ['Wortel, buncis, kol, kentang', 'Kuah kaldu bawang'],
    ),
    FoodCatalogItem(
      name: 'Brokoli & Wortel Kukus',
      emoji: '🥦',
      slot: FoodVisualSlot.sayur,
      region: 'Umum',
      calories: 52,
      protein: 3.4,
      carbs: 9.5,
      fat: 0.5,
      fiber: 4.1,
      serving: '1 mangkuk kecil (120g)',
      colorHex: 0xFF16A34A,
      ingredients: ['Brokoli kukus', 'Wortel iris'],
    ),
    FoodCatalogItem(
      name: 'Edamame Kukus Jepang',
      emoji: '🫛',
      slot: FoodVisualSlot.sayur,
      region: 'Jepang',
      calories: 120,
      protein: 11.0,
      carbs: 9.0,
      fat: 5.0,
      fiber: 5.0,
      serving: '1 mangkuk (100g isi)',
      colorHex: 0xFF4ADE80,
      ingredients: ['Kedelai muda Edamame kukus garam laut'],
    ),
    FoodCatalogItem(
      name: 'Kimchi Sawi Fermentasi (Korea)',
      emoji: '🥬',
      slot: FoodVisualSlot.sayur,
      region: 'Korea',
      calories: 28,
      protein: 1.8,
      carbs: 4.5,
      fat: 0.5,
      fiber: 2.4,
      serving: '1 mangkuk kecil (100g)',
      colorHex: 0xFFEF4444,
      ingredients: ['Sawi putih fermentasi', 'Bubuk cabai Korea & bawang'],
    ),
    FoodCatalogItem(
      name: 'Salad Sayur Hijau Olive Oil (Western)',
      emoji: '🥗',
      slot: FoodVisualSlot.sayur,
      region: 'Western',
      calories: 110,
      protein: 2.5,
      carbs: 8.5,
      fat: 7.5,
      fiber: 3.5,
      serving: '1 mangkuk (150g)',
      colorHex: 0xFF22C55E,
      ingredients: ['Selada romaine', 'Tomat ceri', 'Timun', 'Minyak zaitun & lemon'],
    ),
    FoodCatalogItem(
      name: 'Sambal Terasi / Sambal Ijo (1 Sdm)',
      emoji: '🌶️',
      slot: FoodVisualSlot.sayur,
      region: 'Nusantara',
      calories: 32,
      protein: 0.6,
      carbs: 2.5,
      fat: 2.2,
      fiber: 0.6,
      serving: '1 sendok makan (20g)',
      colorHex: 0xFFDC2626,
      ingredients: ['Cabai', 'Tomat & terasi/bawang'],
      aliases: ['sambal', 'sambal bawang', 'sambal ijo'],
    ),
  ];

  // ── 5. MINUMAN NUSANTARA & MANCANEGARA (UNTUK VISUAL GELAS + UKURAN) ───────
  static const List<FoodCatalogItem> minumanItems = [
    FoodCatalogItem(
      name: 'Air Putih / Air Mineral',
      emoji: '💧',
      slot: FoodVisualSlot.minuman,
      region: 'Umum',
      calories: 0,
      protein: 0,
      carbs: 0,
      fat: 0,
      sugar: 0,
      caffeineMg: 0,
      serving: '1 gelas (250ml)',
      baseMl: 250,
      colorHex: 0xFFBAE6FD,
      secondaryColorHex: 0xFF38BDF8,
      usuallyIced: false,
      ingredients: ['Air mineral murni bebas kalori'],
      aliases: ['air mineral', 'mineral water', 'air putih'],
    ),
    FoodCatalogItem(
      name: 'Es Teh Manis',
      emoji: '🧋',
      slot: FoodVisualSlot.minuman,
      region: 'Nusantara',
      calories: 90,
      protein: 0,
      carbs: 22.0,
      fat: 0,
      sugar: 22.0,
      caffeineMg: 28,
      serving: '1 gelas (250ml)',
      baseMl: 250,
      colorHex: 0xFFD97706,
      secondaryColorHex: 0xFF92400E,
      usuallyIced: true,
      ingredients: ['Seduhan teh melati', 'Gula pasir cair', 'Es batu'],
    ),
    FoodCatalogItem(
      name: 'Teh Tawar Hangat / Es',
      emoji: '🍵',
      slot: FoodVisualSlot.minuman,
      region: 'Nusantara',
      calories: 2,
      protein: 0,
      carbs: 0.4,
      fat: 0,
      sugar: 0,
      caffeineMg: 28,
      serving: '1 gelas (250ml)',
      baseMl: 250,
      colorHex: 0xFFB45309,
      secondaryColorHex: 0xFF78350F,
      usuallyIced: false,
      ingredients: ['Daun teh hijau/hitam seduh tanpa gula'],
      aliases: ['teh tawar', 'unsweetened tea'],
    ),
    FoodCatalogItem(
      name: 'Es Jeruk Peras Murni',
      emoji: '🍊',
      slot: FoodVisualSlot.minuman,
      region: 'Nusantara',
      calories: 115,
      protein: 1.2,
      carbs: 27.0,
      fat: 0.2,
      sugar: 23.0,
      serving: '1 gelas (250ml)',
      baseMl: 250,
      colorHex: 0xFFFB923C,
      secondaryColorHex: 0xFFEA580C,
      usuallyIced: true,
      ingredients: ['Perasan jeruk pontianak', 'Sedikit gula/air', 'Es batu'],
      aliases: ['es jeruk', 'orange juice'],
    ),
    FoodCatalogItem(
      name: 'Es Kelapa Muda Segar',
      emoji: '🥥',
      slot: FoodVisualSlot.minuman,
      region: 'Nusantara',
      calories: 95,
      protein: 1.5,
      carbs: 20.0,
      fat: 1.0,
      sugar: 16.0,
      serving: '1 gelas (300ml)',
      baseMl: 300,
      colorHex: 0xFFE2E8F0,
      secondaryColorHex: 0xFFCBD5E1,
      usuallyIced: true,
      ingredients: ['Air & daging kelapa muda elektrolit alami'],
      aliases: ['es degan', 'coconut water'],
    ),
    FoodCatalogItem(
      name: 'Es Cendol Dawet Gula Merah',
      emoji: '🍧',
      slot: FoodVisualSlot.minuman,
      region: 'Jawa & Nusantara',
      calories: 265,
      protein: 2.5,
      carbs: 48.0,
      fat: 7.5,
      sugar: 36.0,
      serving: '1 gelas (300ml)',
      baseMl: 300,
      colorHex: 0xFF86EFAC,
      secondaryColorHex: 0xFF92400E,
      usuallyIced: true,
      ingredients: ['Cendol tepung beras pandan', 'Santan encer', 'Sirup gula aren'],
      aliases: ['es dawet', 'cendol'],
    ),
    FoodCatalogItem(
      name: 'Es Cincau Hitam / Hijau Gula Aren',
      emoji: '🥤',
      slot: FoodVisualSlot.minuman,
      region: 'Nusantara',
      calories: 165,
      protein: 1.5,
      carbs: 34.0,
      fat: 3.0,
      fiber: 2.5,
      sugar: 26.0,
      serving: '1 gelas (300ml)',
      baseMl: 300,
      colorHex: 0xFF334155,
      secondaryColorHex: 0xFF1E293B,
      usuallyIced: true,
      ingredients: ['Potongan cincau berserat', 'Susu/santan', 'Gula merah'],
    ),
    FoodCatalogItem(
      name: 'Es Teler Alpukat Nangka',
      emoji: '🍨',
      slot: FoodVisualSlot.minuman,
      region: 'Nusantara',
      calories: 320,
      protein: 3.8,
      carbs: 48.0,
      fat: 13.0,
      fiber: 3.5,
      sugar: 36.0,
      serving: '1 gelas/mangkuk (350ml)',
      baseMl: 350,
      colorHex: 0xFFA3E635,
      secondaryColorHex: 0xFFFACC15,
      usuallyIced: true,
      ingredients: ['Alpukat, nangka & kelapa muda', 'Susu kental manis', 'Es serut'],
    ),
    FoodCatalogItem(
      name: 'Wedang Jahe / Bandrek / Bajigur Hangat',
      emoji: '☕',
      slot: FoodVisualSlot.minuman,
      region: 'Jawa & Sunda',
      calories: 110,
      protein: 1.2,
      carbs: 22.0,
      fat: 2.2,
      sugar: 19.0,
      serving: '1 cangkir (250ml)',
      baseMl: 250,
      colorHex: 0xFFB45309,
      secondaryColorHex: 0xFF78350F,
      usuallyIced: false,
      ingredients: ['Jahe bakar', 'Gula aren', 'Kayu manis & serai'],
      aliases: ['wedang jahe', 'bandrek', 'bajigur'],
    ),
    FoodCatalogItem(
      name: 'Jamu Kunyit Asam / Beras Kencur',
      emoji: '🍯',
      slot: FoodVisualSlot.minuman,
      region: 'Nusantara',
      calories: 78,
      protein: 0.6,
      carbs: 18.0,
      fat: 0.3,
      sugar: 14.0,
      serving: '1 gelas (200ml)',
      baseMl: 200,
      colorHex: 0xFFF59E0B,
      secondaryColorHex: 0xFFD97706,
      usuallyIced: true,
      ingredients: ['Ekstrak kunyit segar', 'Asam jawa', 'Gula jawa'],
      aliases: ['kunyit asam', 'beras kencur', 'jamu'],
    ),
    FoodCatalogItem(
      name: 'Kopi Tubruk Hitam (Tanpa Gula)',
      emoji: '☕',
      slot: FoodVisualSlot.minuman,
      region: 'Nusantara',
      calories: 4,
      protein: 0.3,
      carbs: 0.5,
      fat: 0.1,
      sugar: 0.0,
      caffeineMg: 110,
      serving: '1 cangkir (200ml)',
      baseMl: 200,
      colorHex: 0xFF291709,
      secondaryColorHex: 0xFF1C0F06,
      usuallyIced: false,
      ingredients: ['Bubuk kopi robusta/arabika Nusantara'],
      aliases: ['kopi hitam', 'americano', 'espresso'],
    ),
    FoodCatalogItem(
      name: 'Es Kopi Susu Gula Aren',
      emoji: '🧋',
      slot: FoodVisualSlot.minuman,
      region: 'Nusantara',
      calories: 195,
      protein: 4.5,
      carbs: 28.0,
      fat: 7.0,
      sugar: 22.0,
      caffeineMg: 105,
      serving: '1 cup (350ml)',
      baseMl: 350,
      colorHex: 0xFF9A6B4C,
      secondaryColorHex: 0xFF5C3A21,
      usuallyIced: true,
      ingredients: ['Espresso', 'Susu fresh milk', 'Gula aren cair'],
      aliases: ['kopi susu gula aren', 'kopi susu'],
    ),
    FoodCatalogItem(
      name: 'Cappuccino / Caffe Latte (Susu Segar)',
      emoji: '☕',
      slot: FoodVisualSlot.minuman,
      region: 'Italia',
      calories: 135,
      protein: 7.0,
      carbs: 11.5,
      fat: 6.5,
      sugar: 10.0,
      caffeineMg: 85,
      serving: '1 cup (250ml)',
      baseMl: 250,
      colorHex: 0xFFD6B28D,
      secondaryColorHex: 0xFF8C5A3C,
      usuallyIced: false,
      ingredients: ['Single espresso', 'Steamed fresh milk', 'Microfoam'],
      aliases: ['latte', 'cappuccino', 'flat white'],
    ),
    FoodCatalogItem(
      name: 'Teh Tarik Melayu / Singapura',
      emoji: '🥤',
      slot: FoodVisualSlot.minuman,
      region: 'Asia Tenggara',
      calories: 185,
      protein: 4.2,
      carbs: 28.0,
      fat: 6.0,
      sugar: 25.0,
      caffeineMg: 45,
      serving: '1 gelas (300ml)',
      baseMl: 300,
      colorHex: 0xFFD28C4D,
      secondaryColorHex: 0xFFA6632C,
      usuallyIced: true,
      ingredients: ['Teh hitam pekat', 'Susu evaporasi', 'Busa lembut'],
    ),
    FoodCatalogItem(
      name: 'Thai Tea (Cha Yen)',
      emoji: '🧋',
      slot: FoodVisualSlot.minuman,
      region: 'Asia Tenggara',
      calories: 245,
      protein: 4.0,
      carbs: 38.0,
      fat: 8.5,
      sugar: 34.0,
      caffeineMg: 50,
      serving: '1 cup (400ml)',
      baseMl: 400,
      colorHex: 0xFFEA580C,
      secondaryColorHex: 0xFFC2410C,
      usuallyIced: true,
      ingredients: ['Teh merah Thailand rempah', 'Susu evaporasi & kental manis'],
    ),
    FoodCatalogItem(
      name: 'Matcha Latte Jepang',
      emoji: '🍵',
      slot: FoodVisualSlot.minuman,
      region: 'Jepang',
      calories: 165,
      protein: 6.5,
      carbs: 21.0,
      fat: 6.0,
      sugar: 16.0,
      caffeineMg: 65,
      serving: '1 cup (300ml)',
      baseMl: 300,
      colorHex: 0xFF65A30D,
      secondaryColorHex: 0xFF4D7C0F,
      usuallyIced: true,
      ingredients: ['Bubuk matcha Uji Jepang', 'Susu segar'],
    ),
    FoodCatalogItem(
      name: 'Brown Sugar Boba Milk Tea (Taiwan)',
      emoji: '🧋',
      slot: FoodVisualSlot.minuman,
      region: 'Cina & Taiwan',
      calories: 380,
      protein: 5.5,
      carbs: 66.0,
      fat: 10.5,
      sugar: 48.0,
      caffeineMg: 55,
      serving: '1 cup jumbo (500ml)',
      baseMl: 500,
      colorHex: 0xFFD9B38C,
      secondaryColorHex: 0xFF451A03,
      usuallyIced: true,
      ingredients: ['Susu segar/teh', 'Mutiara boba tapioka', 'Sirup brown sugar'],
      aliases: ['boba', 'milk tea boba', 'bubble tea'],
    ),
    FoodCatalogItem(
      name: 'Jus Alpukat Cokelat',
      emoji: '🥑',
      slot: FoodVisualSlot.minuman,
      region: 'Nusantara',
      calories: 285,
      protein: 3.5,
      carbs: 32.0,
      fat: 16.5,
      fiber: 6.0,
      sugar: 22.0,
      serving: '1 gelas (300ml)',
      baseMl: 300,
      colorHex: 0xFF84CC16,
      secondaryColorHex: 0xFF4D7C0F,
      usuallyIced: true,
      ingredients: ['Alpukat mentega matang', 'Susu cokelat kental'],
    ),
    FoodCatalogItem(
      name: 'Mango Lassi India / Smoothie Mangga',
      emoji: '🥭',
      slot: FoodVisualSlot.minuman,
      region: 'India',
      calories: 195,
      protein: 5.2,
      carbs: 34.0,
      fat: 4.5,
      fiber: 1.8,
      sugar: 29.0,
      serving: '1 gelas (300ml)',
      baseMl: 300,
      colorHex: 0xFFFBBF24,
      secondaryColorHex: 0xFFF59E0B,
      usuallyIced: true,
      ingredients: ['Mangga harum manis', 'Yogurt creamy', 'Sedikit kapulaga/madu'],
    ),
    FoodCatalogItem(
      name: 'Susu Kedelai (Soy Milk) Tawar/Rendah Gula',
      emoji: '🥛',
      slot: FoodVisualSlot.minuman,
      region: 'Nusantara & Asia',
      calories: 95,
      protein: 7.5,
      carbs: 7.5,
      fat: 4.0,
      fiber: 1.2,
      sugar: 5.0,
      serving: '1 gelas (250ml)',
      baseMl: 250,
      colorHex: 0xFFFEF9C3,
      secondaryColorHex: 0xFFFEF3C7,
      usuallyIced: false,
      ingredients: ['Ekstrak kacang kedelai murni'],
    ),
    FoodCatalogItem(
      name: 'Susu UHT Full Cream / Cokelat',
      emoji: '🥛',
      slot: FoodVisualSlot.minuman,
      region: 'Umum',
      calories: 155,
      protein: 7.5,
      carbs: 14.0,
      fat: 7.8,
      sugar: 12.0,
      serving: '1 kotak/gelas (250ml)',
      baseMl: 250,
      colorHex: 0xFFF8FAFC,
      secondaryColorHex: 0xFFE2E8F0,
      usuallyIced: true,
      ingredients: ['Susu sapi segar UHT berkalsium'],
    ),
    FoodCatalogItem(
      name: 'Strawberry Banana Berry Smoothie',
      emoji: '🍓',
      slot: FoodVisualSlot.minuman,
      region: 'Western',
      calories: 180,
      protein: 4.5,
      carbs: 36.0,
      fat: 2.0,
      fiber: 3.8,
      sugar: 24.0,
      serving: '1 gelas besar (350ml)',
      baseMl: 350,
      colorHex: 0xFFF43F5E,
      secondaryColorHex: 0xFFE11D48,
      usuallyIced: true,
      ingredients: ['Stroberi beku', 'Pisang', 'Yogurt plain'],
    ),
    FoodCatalogItem(
      name: 'Soda Cola / Minuman Bersoda',
      emoji: '🥤',
      slot: FoodVisualSlot.minuman,
      region: 'Western',
      calories: 140,
      protein: 0,
      carbs: 35.0,
      fat: 0,
      sugar: 35.0,
      caffeineMg: 34,
      serving: '1 kaleng/gelas (330ml)',
      baseMl: 330,
      colorHex: 0xFF451A03,
      secondaryColorHex: 0xFF1C0A00,
      usuallyIced: true,
      ingredients: ['Air berkarbonasi', 'Sirup kola tinggi gula'],
    ),
    FoodCatalogItem(
      name: 'Minuman Isotonik Elektrolit',
      emoji: '⚡',
      slot: FoodVisualSlot.minuman,
      region: 'Jepang & Nusantara',
      calories: 125,
      protein: 0,
      carbs: 30.0,
      fat: 0,
      sugar: 29.0,
      serving: '1 botol (500ml)',
      baseMl: 500,
      colorHex: 0xFFE0F2FE,
      secondaryColorHex: 0xFF7DD3FC,
      usuallyIced: true,
      ingredients: ['Air elektrolit ion natrium kalium'],
    ),
  ];

  // ── 6. JAJAN PASAR, STREET FOOD, DESSERT & HIDANGAN LENGKAP DUNIA ─────────
  static const List<FoodCatalogItem> jajanItems = [
    // Jajanan Pasar & Gorengan Indonesia
    FoodCatalogItem(
      name: 'Martabak Manis Keju Cokelat (2 Potong)',
      emoji: '🧇',
      slot: FoodVisualSlot.jajan,
      region: 'Nusantara',
      calories: 440,
      protein: 9.0,
      carbs: 54.0,
      fat: 21.0,
      sugar: 26.0,
      serving: '2 potong (160g)',
      colorHex: 0xFFD97706,
      ingredients: ['Adonan terang bulan', 'Margarin', 'Cokelat meses, keju & susu kental'],
      aliases: ['terang bulan', 'martabak manis'],
    ),
    FoodCatalogItem(
      name: 'Martabak Telur Daging (2 Potong)',
      emoji: '🥟',
      slot: FoodVisualSlot.jajan,
      region: 'Nusantara',
      calories: 340,
      protein: 15.0,
      carbs: 24.0,
      fat: 20.0,
      serving: '2 potong (140g)',
      colorHex: 0xFFB45309,
      ingredients: ['Kulit lumpia', 'Telur bebek/ayam', 'Daging sapi cincang & daun bawang'],
    ),
    FoodCatalogItem(
      name: 'Bakwan Sayur / Bala-Bala',
      emoji: '🍘',
      slot: FoodVisualSlot.jajan,
      region: 'Nusantara',
      calories: 135,
      protein: 2.5,
      carbs: 15.0,
      fat: 7.5,
      fiber: 1.2,
      serving: '1 buah (55g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Tepung terigu goreng', 'Kol, wortel, tauge'],
      aliases: ['ote-ote', 'bala-bala', 'bakwan'],
    ),
    FoodCatalogItem(
      name: 'Risoles Ragout / Mayo',
      emoji: '🥟',
      slot: FoodVisualSlot.jajan,
      region: 'Nusantara',
      calories: 165,
      protein: 4.8,
      carbs: 18.0,
      fat: 8.5,
      serving: '1 buah (65g)',
      colorHex: 0xFFD97706,
      ingredients: ['Kulit dadar panir', 'Isi mayones telur/smoked beef atau ragout'],
    ),
    FoodCatalogItem(
      name: 'Pastel Sayur Telur',
      emoji: '🥟',
      slot: FoodVisualSlot.jajan,
      region: 'Nusantara',
      calories: 155,
      protein: 4.5,
      carbs: 18.5,
      fat: 7.2,
      serving: '1 buah (60g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Kulit pastel renyah', 'Wortel, bihun, telur rebus'],
    ),
    FoodCatalogItem(
      name: 'Pisang Goreng Tepung',
      emoji: '🍌',
      slot: FoodVisualSlot.jajan,
      region: 'Nusantara',
      calories: 145,
      protein: 1.8,
      carbs: 22.0,
      fat: 5.8,
      fiber: 1.5,
      sugar: 9.0,
      serving: '1 buah (65g)',
      colorHex: 0xFFFBBF24,
      ingredients: ['Pisang kepok/raja', 'Adonan tepung renyah'],
    ),
    FoodCatalogItem(
      name: 'Klepon Gula Merah Kelapa (3 Butir)',
      emoji: '🍡',
      slot: FoodVisualSlot.jajan,
      region: 'Jawa',
      calories: 140,
      protein: 1.8,
      carbs: 29.0,
      fat: 2.2,
      sugar: 14.0,
      serving: '3 butir (75g)',
      colorHex: 0xFF22C55E,
      ingredients: ['Tepung ketan pandan', 'Isi gula jawa cair', 'Kelapa parut'],
    ),
    FoodCatalogItem(
      name: 'Lemper Ayam Ketan',
      emoji: '🌯',
      slot: FoodVisualSlot.jajan,
      region: 'Jawa',
      calories: 165,
      protein: 5.5,
      carbs: 26.0,
      fat: 4.2,
      serving: '1 buah (75g)',
      colorHex: 0xFFF8FAFC,
      ingredients: ['Beras ketan santan', 'Suwiran ayam berbumbu'],
    ),
    FoodCatalogItem(
      name: 'Onde-Onde Wijen Kacang Hijau',
      emoji: '🟠',
      slot: FoodVisualSlot.jajan,
      region: 'Nusantara',
      calories: 170,
      protein: 3.5,
      carbs: 26.0,
      fat: 6.0,
      sugar: 10.0,
      serving: '1 buah (65g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Tepung ketan berlapis wijen', 'Isi pasta kacang hijau'],
    ),
    FoodCatalogItem(
      name: 'Serabi Kuah Kinca / Solo',
      emoji: '🥞',
      slot: FoodVisualSlot.jajan,
      region: 'Jawa & Sunda',
      calories: 155,
      protein: 2.8,
      carbs: 25.0,
      fat: 4.8,
      sugar: 11.0,
      serving: '1 buah (75g)',
      colorHex: 0xFFFEF3C7,
      ingredients: ['Tepung beras & santan panggang'],
    ),
    FoodCatalogItem(
      name: 'Siomay Bandung Bumbu Kacang (1 Porsi)',
      emoji: '🥟',
      slot: FoodVisualSlot.jajan,
      region: 'Sunda',
      calories: 360,
      protein: 17.0,
      carbs: 42.0,
      fat: 14.0,
      fiber: 3.5,
      serving: '5 pcs campur + bumbu kacang',
      colorHex: 0xFFA16207,
      ingredients: ['Siomay ikan tenggiri', 'Tahu, kentang, kol, telur', 'Bumbu kacang'],
    ),
    FoodCatalogItem(
      name: 'Batagor Bandung',
      emoji: '🥟',
      slot: FoodVisualSlot.jajan,
      region: 'Sunda',
      calories: 430,
      protein: 16.0,
      carbs: 45.0,
      fat: 21.0,
      serving: '1 porsi (220g)',
      colorHex: 0xFFD97706,
      ingredients: ['Bakso tahu goreng krispi', 'Saus kacang manis pedas'],
    ),
    FoodCatalogItem(
      name: 'Cilok / Cireng Bumbu Rujak (5 Pcs)',
      emoji: '🍡',
      slot: FoodVisualSlot.jajan,
      region: 'Sunda',
      calories: 215,
      protein: 2.5,
      carbs: 42.0,
      fat: 4.5,
      serving: '1 porsi (5 pcs)',
      colorHex: 0xFFE2E8F0,
      ingredients: ['Aci tepung tapioka', 'Saus kacang/rujak asam manis pedas'],
      aliases: ['cilok', 'cireng', 'cimol'],
    ),
    FoodCatalogItem(
      name: 'Pempek Kapal Selam Palembang (Cuko)',
      emoji: '🍤',
      slot: FoodVisualSlot.jajan,
      region: 'Sumatra',
      calories: 345,
      protein: 15.0,
      carbs: 45.0,
      fat: 11.5,
      serving: '1 buah besar + cuko',
      colorHex: 0xFFFDE68A,
      ingredients: ['Adonan ikan tenggiri sagu', 'Isi telur ayam', 'Kuah cuko asam pedas'],
      aliases: ['pempek', 'pempek kapal selam'],
    ),
    FoodCatalogItem(
      name: 'Bakso Sapi Kuah Komplit (1 Mangkuk)',
      emoji: '🍜',
      slot: FoodVisualSlot.jajan,
      region: 'Nusantara',
      calories: 390,
      protein: 22.0,
      carbs: 42.0,
      fat: 14.5,
      fiber: 2.0,
      serving: '1 mangkuk (350g)',
      colorHex: 0xFF94A3B8,
      ingredients: ['Bakso daging sapi', 'Mie kuning/bihun', 'Tahu bakso', 'Kuah kaldu'],
      aliases: ['bakso', 'bakso urat', 'mie ayam bakso'],
    ),
    FoodCatalogItem(
      name: 'Seblak Kerupuk Komplit',
      emoji: '🍲',
      slot: FoodVisualSlot.jajan,
      region: 'Sunda',
      calories: 420,
      protein: 12.0,
      carbs: 52.0,
      fat: 18.0,
      serving: '1 mangkuk (300g)',
      colorHex: 0xFFEF4444,
      ingredients: ['Kerupuk basah', 'Telur, bakso, makaroni', 'Bumbu kencur pedas'],
    ),
    FoodCatalogItem(
      name: 'Bubur Ayam Komplit',
      emoji: '🥣',
      slot: FoodVisualSlot.jajan,
      region: 'Nusantara',
      calories: 365,
      protein: 16.0,
      carbs: 52.0,
      fat: 10.0,
      serving: '1 mangkuk (350g)',
      colorHex: 0xFFFEF9C3,
      ingredients: ['Bubur beras kaldu', 'Ayam suwir', 'Cakwe, kedelai & kerupuk'],
    ),
    // Nusantara Regional Main/Specialty Meals
    FoodCatalogItem(
      name: 'Soto Lamongan / Soto Ayam Kuah Kuning',
      emoji: '🍲',
      slot: FoodVisualSlot.jajan,
      region: 'Jawa',
      calories: 320,
      protein: 20.0,
      carbs: 32.0,
      fat: 12.5,
      serving: '1 mangkuk (350ml)',
      colorHex: 0xFFFACC15,
      ingredients: ['Kaldu kunyit serai', 'Suwiran ayam', 'Soun, telur & koya gurih'],
      aliases: ['soto ayam', 'soto lamongan'],
    ),
    FoodCatalogItem(
      name: 'Soto Betawi Daging Santan/Susu',
      emoji: '🍲',
      slot: FoodVisualSlot.jajan,
      region: 'Betawi',
      calories: 445,
      protein: 23.0,
      carbs: 24.0,
      fat: 28.0,
      serving: '1 mangkuk (350ml)',
      colorHex: 0xFFFEF3C7,
      ingredients: ['Daging sapi', 'Kuah santan & susu', 'Kentang & emping'],
    ),
    FoodCatalogItem(
      name: 'Rawon Daging Surabaya',
      emoji: '🍲',
      slot: FoodVisualSlot.jajan,
      region: 'Jawa Timur',
      calories: 360,
      protein: 24.0,
      carbs: 18.0,
      fat: 21.0,
      serving: '1 mangkuk (320ml)',
      colorHex: 0xFF292524,
      ingredients: ['Sandung lamur sapi', 'Bumbu keluak hitam', 'Tauge pendek'],
    ),
    FoodCatalogItem(
      name: 'Coto Makassar / Sop Konro',
      emoji: '🍲',
      slot: FoodVisualSlot.jajan,
      region: 'Sulawesi',
      calories: 385,
      protein: 25.0,
      carbs: 15.0,
      fat: 24.5,
      serving: '1 mangkuk (320ml)',
      colorHex: 0xFF78350F,
      ingredients: ['Daging sapi rebus rempah', 'Kacang tanah sangrai halus'],
    ),
    FoodCatalogItem(
      name: 'Gudeg Komplit Jogja',
      emoji: '🍛',
      slot: FoodVisualSlot.jajan,
      region: 'Jawa',
      calories: 455,
      protein: 16.5,
      carbs: 54.0,
      fat: 19.0,
      sugar: 18.0,
      serving: '1 porsi (telur, krecek, gudeg)',
      colorHex: 0xFF92400E,
      ingredients: ['Nangka muda gula aren', 'Sambal goreng krecek', 'Telur pindang'],
    ),
    // Mancanegara: Jepang, Korea, Cina, Asia Tenggara, India, Timur Tengah, Western & Italia
    FoodCatalogItem(
      name: 'Ramen Kuah Miso / Shoyu Jepang',
      emoji: '🍜',
      slot: FoodVisualSlot.jajan,
      region: 'Jepang',
      calories: 490,
      protein: 22.0,
      carbs: 62.0,
      fat: 16.5,
      fiber: 3.0,
      serving: '1 mangkuk (450g)',
      colorHex: 0xFFD97706,
      ingredients: ['Mie ramen gandum', 'Kaldu kaldu gurih', 'Telur ajitama, nori & ayam chashu'],
      aliases: ['ramen'],
    ),
    FoodCatalogItem(
      name: 'Sushi Salmon Roll (6 Pcs)',
      emoji: '🍣',
      slot: FoodVisualSlot.jajan,
      region: 'Jepang',
      calories: 295,
      protein: 14.5,
      carbs: 42.0,
      fat: 7.5,
      serving: '6 potong (200g)',
      colorHex: 0xFFFB7185,
      ingredients: ['Nasi sushi cuka', 'Rumput laut nori', 'Ikan salmon segar & timun'],
      aliases: ['sushi', 'salmon sushi'],
    ),
    FoodCatalogItem(
      name: 'Takoyaki Gurita (6 Butir)',
      emoji: '🐙',
      slot: FoodVisualSlot.jajan,
      region: 'Jepang',
      calories: 310,
      protein: 10.5,
      carbs: 38.0,
      fat: 12.5,
      serving: '6 butir (180g)',
      colorHex: 0xFFD97706,
      ingredients: ['Adonan dashi panggang', 'Potongan gurita', 'Saus takoyaki & katsuobushi'],
    ),
    FoodCatalogItem(
      name: 'Tteokbokki Pedas Manis Korea',
      emoji: '🍢',
      slot: FoodVisualSlot.jajan,
      region: 'Korea',
      calories: 365,
      protein: 8.5,
      carbs: 72.0,
      fat: 4.5,
      sugar: 16.0,
      serving: '1 porsi (220g)',
      colorHex: 0xFFDC2626,
      ingredients: ['Kue beras kenyal', 'Fish cake odeng', 'Saus gochujang'],
    ),
    FoodCatalogItem(
      name: 'Bibimbap Mangkuk Sayur & Daging Korea',
      emoji: '🥗',
      slot: FoodVisualSlot.jajan,
      region: 'Korea',
      calories: 520,
      protein: 23.0,
      carbs: 74.0,
      fat: 14.5,
      fiber: 6.0,
      serving: '1 mangkuk komplit (400g)',
      colorHex: 0xFFEA580C,
      ingredients: ['Nasi hangat', 'Sayur namul bayam tauge wortel', 'Daging & telur', 'Gochujang'],
    ),
    FoodCatalogItem(
      name: 'Dim Sum Siomay & Hakau (4 Pcs)',
      emoji: '🥟',
      slot: FoodVisualSlot.jajan,
      region: 'Cina',
      calories: 240,
      protein: 13.5,
      carbs: 26.0,
      fat: 9.0,
      serving: '1 klakat (4 pcs)',
      colorHex: 0xFFFDE68A,
      ingredients: ['Kulit dimsum tipis', 'Udang & ayam cincang', 'Chili oil'],
    ),
    FoodCatalogItem(
      name: 'Tom Yum Goong / Pad Thai Thailand',
      emoji: '🍲',
      slot: FoodVisualSlot.jajan,
      region: 'Asia Tenggara',
      calories: 340,
      protein: 21.0,
      carbs: 38.0,
      fat: 11.5,
      serving: '1 porsi (300g)',
      colorHex: 0xFFEF4444,
      ingredients: ['Udang segar', 'Jamur tiram', 'Serai, lengkuas, jeruk nipis / kwetiau'],
    ),
    FoodCatalogItem(
      name: 'Kebab Turki / Shawarma Ayam-Sapi',
      emoji: '🌯',
      slot: FoodVisualSlot.jajan,
      region: 'Timur Tengah',
      calories: 410,
      protein: 20.0,
      carbs: 40.0,
      fat: 18.5,
      fiber: 3.0,
      serving: '1 gulung (220g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Roti tortilla panggang', 'Daging kebab iris', 'Selada, tomat & saus mayo'],
    ),
    FoodCatalogItem(
      name: 'Cheese Burger / Beef Burger Klasik',
      emoji: '🍔',
      slot: FoodVisualSlot.jajan,
      region: 'Western',
      calories: 485,
      protein: 25.0,
      carbs: 42.0,
      fat: 24.0,
      fiber: 2.5,
      serving: '1 buah (200g)',
      colorHex: 0xFFD97706,
      ingredients: ['Roti bun wijen', 'Patty daging sapi 100%', 'Keju cheddar, selada & tomat'],
    ),
    FoodCatalogItem(
      name: 'Pizza Pepperoni / Margherita (2 Slice)',
      emoji: '🍕',
      slot: FoodVisualSlot.jajan,
      region: 'Italia',
      calories: 520,
      protein: 22.0,
      carbs: 58.0,
      fat: 22.0,
      fiber: 3.0,
      serving: '2 potong sedang (210g)',
      colorHex: 0xFFEF4444,
      ingredients: ['Adonan pizza panggang', 'Saus tomat Italia', 'Keju mozzarella & topping'],
    ),
    FoodCatalogItem(
      name: 'Butter Croissant Panggang',
      emoji: '🥐',
      slot: FoodVisualSlot.jajan,
      region: 'Western',
      calories: 275,
      protein: 5.5,
      carbs: 31.0,
      fat: 14.5,
      sugar: 6.0,
      serving: '1 buah (67g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Tepung terigu berlapis mentega'],
    ),
    FoodCatalogItem(
      name: 'Donat Glaze / Cokelat',
      emoji: '🍩',
      slot: FoodVisualSlot.jajan,
      region: 'Western',
      calories: 250,
      protein: 3.5,
      carbs: 32.0,
      fat: 12.0,
      sugar: 15.0,
      serving: '1 buah (65g)',
      colorHex: 0xFF78350F,
      ingredients: ['Adonan donat goreng', 'Lapisan cokelat/gula glasir'],
    ),
    FoodCatalogItem(
      name: 'Pancake / Waffle Madu Berry (2 Buah)',
      emoji: '🥞',
      slot: FoodVisualSlot.jajan,
      region: 'Western',
      calories: 320,
      protein: 7.5,
      carbs: 50.0,
      fat: 9.5,
      sugar: 16.0,
      serving: '2 lembar/potong (150g)',
      colorHex: 0xFFFBBF24,
      ingredients: ['Tepung pancake telur susu', 'Sirup maple/madu & beri'],
    ),
    FoodCatalogItem(
      name: 'Buah Potong Segar (Pepaya, Semangka, Apel, Pisang)',
      emoji: '🍉',
      slot: FoodVisualSlot.jajan,
      region: 'Umum',
      calories: 85,
      protein: 1.0,
      carbs: 21.0,
      fat: 0.3,
      fiber: 3.2,
      sugar: 16.0,
      serving: '1 mangkuk (160g)',
      colorHex: 0xFFFB7185,
      ingredients: ['Potongan buah segar alami berserat & bervitamin'],
      aliases: ['buah potong', 'pisang', 'apel', 'semangka', 'pepaya'],
    ),
    FoodCatalogItem(
      name: 'Kacang Almond / Kacang Panggang (1 Genggam)',
      emoji: '🥜',
      slot: FoodVisualSlot.jajan,
      region: 'Umum',
      calories: 170,
      protein: 6.0,
      carbs: 6.0,
      fat: 14.5,
      fiber: 3.5,
      serving: '1 genggam (28g)',
      colorHex: 0xFFB45309,
      ingredients: ['Kacang almond/mede panggang sehat tanpa garam berlebih'],
    ),
  ];

  // ── 4b. BUAH-BUAHAN SEGAR (NUSANTARA & DUNIA) ───────────────────────────────
  static const List<FoodCatalogItem> buahItems = [
    FoodCatalogItem(
      name: 'Pisang Ambon / Cavendish (1 Buah)',
      emoji: '🍌',
      slot: FoodVisualSlot.buah,
      region: 'Nusantara',
      calories: 105,
      protein: 1.3,
      carbs: 27.0,
      fat: 0.4,
      fiber: 3.1,
      sugar: 14.0,
      serving: '1 buah sedang (118g)',
      colorHex: 0xFFFACC15,
      ingredients: ['Pisang segar kaya kalium & energi alami'],
      aliases: ['pisang', 'banana', 'pisang sunpride'],
    ),
    FoodCatalogItem(
      name: 'Apel Merah / Fuji Segar (1 Buah)',
      emoji: '🍎',
      slot: FoodVisualSlot.buah,
      region: 'Umum',
      calories: 95,
      protein: 0.5,
      carbs: 25.0,
      fat: 0.3,
      fiber: 4.4,
      sugar: 19.0,
      serving: '1 buah sedang (180g)',
      colorHex: 0xFFEF4444,
      ingredients: ['Buah apel segar tinggi pektin'],
      aliases: ['apel', 'apple'],
    ),
    FoodCatalogItem(
      name: 'Pepaya Potong Manis',
      emoji: '🧡',
      slot: FoodVisualSlot.buah,
      region: 'Nusantara',
      calories: 62,
      protein: 0.7,
      carbs: 15.7,
      fat: 0.4,
      fiber: 2.7,
      sugar: 11.0,
      serving: '1 mangkuk potong (145g)',
      colorHex: 0xFFF97316,
      ingredients: ['Pepaya matang sumber vitamin C & papain'],
      aliases: ['pepaya', 'papaya'],
    ),
    FoodCatalogItem(
      name: 'Mangga Harum Manis Potong',
      emoji: '🥭',
      slot: FoodVisualSlot.buah,
      region: 'Nusantara',
      calories: 99,
      protein: 1.4,
      carbs: 24.7,
      fat: 0.6,
      fiber: 2.6,
      sugar: 22.5,
      serving: '1 mangkuk potong (165g)',
      colorHex: 0xFFF59E0B,
      ingredients: ['Mangga harum manis segar'],
      aliases: ['mangga', 'mango'],
    ),
    FoodCatalogItem(
      name: 'Semangka Merah Potong (2 Iris)',
      emoji: '🍉',
      slot: FoodVisualSlot.buah,
      region: 'Nusantara',
      calories: 60,
      protein: 1.2,
      carbs: 15.0,
      fat: 0.3,
      fiber: 0.8,
      sugar: 12.0,
      serving: '2 potong besar (200g)',
      colorHex: 0xFFF43F5E,
      ingredients: ['Semangka segar kaya likopen & air'],
      aliases: ['semangka', 'watermelon'],
    ),
    FoodCatalogItem(
      name: 'Jeruk Manis / Mandarin (1 Buah)',
      emoji: '🍊',
      slot: FoodVisualSlot.buah,
      region: 'Umum',
      calories: 62,
      protein: 1.2,
      carbs: 15.4,
      fat: 0.2,
      fiber: 3.1,
      sugar: 12.0,
      serving: '1 buah sedang (130g)',
      colorHex: 0xFFFB923C,
      ingredients: ['Jeruk segar kaya vitamin C'],
      aliases: ['jeruk', 'orange', 'jeruk sunkist'],
    ),
    FoodCatalogItem(
      name: 'Alpukat Mentega Segar (1/2 Buah)',
      emoji: '🥑',
      slot: FoodVisualSlot.buah,
      region: 'Nusantara',
      calories: 160,
      protein: 2.0,
      carbs: 8.5,
      fat: 14.7,
      fiber: 6.7,
      sugar: 0.7,
      serving: '1/2 buah besar (100g)',
      colorHex: 0xFF84CC16,
      ingredients: ['Alpukat kaya lemak tak jenuh tunggal'],
      aliases: ['alpukat', 'avocado'],
    ),
    FoodCatalogItem(
      name: 'Buah Naga Merah Potong',
      emoji: '🩷',
      slot: FoodVisualSlot.buah,
      region: 'Nusantara',
      calories: 76,
      protein: 1.4,
      carbs: 17.5,
      fat: 0.4,
      fiber: 3.8,
      sugar: 11.0,
      serving: '1 mangkuk potong (150g)',
      colorHex: 0xFFEC4899,
      ingredients: ['Buah naga merah sumber antioksidan & prebiotik'],
      aliases: ['buah naga', 'dragon fruit'],
    ),
    FoodCatalogItem(
      name: 'Melon Hijau Segar Potong',
      emoji: '🍈',
      slot: FoodVisualSlot.buah,
      region: 'Umum',
      calories: 64,
      protein: 1.0,
      carbs: 16.0,
      fat: 0.2,
      fiber: 1.4,
      sugar: 14.0,
      serving: '1 mangkuk potong (170g)',
      colorHex: 0xFF86EFAC,
      ingredients: ['Melon segar tinggi cairan'],
      aliases: ['melon', 'honeydew'],
    ),
    FoodCatalogItem(
      name: 'Jambu Biji Merah (1 Buah)',
      emoji: '🍐',
      slot: FoodVisualSlot.buah,
      region: 'Nusantara',
      calories: 68,
      protein: 2.5,
      carbs: 14.3,
      fat: 0.9,
      fiber: 5.4,
      sugar: 8.9,
      serving: '1 buah (100g)',
      colorHex: 0xFFFB7185,
      ingredients: ['Jambu biji kaya vitamin C & serat'],
      aliases: ['jambu biji', 'guava'],
    ),
    FoodCatalogItem(
      name: 'Pir Madu / Hijau (1 Buah)',
      emoji: '🍐',
      slot: FoodVisualSlot.buah,
      region: 'Umum',
      calories: 96,
      protein: 0.6,
      carbs: 25.4,
      fat: 0.2,
      fiber: 5.5,
      sugar: 16.0,
      serving: '1 buah sedang (175g)',
      colorHex: 0xFFBEF264,
      ingredients: ['Buah pir renyah berserat tinggi'],
      aliases: ['pir', 'pear'],
    ),
    FoodCatalogItem(
      name: 'Anggur Merah / Hijau Segar',
      emoji: '🍇',
      slot: FoodVisualSlot.buah,
      region: 'Umum',
      calories: 85,
      protein: 0.9,
      carbs: 21.8,
      fat: 0.2,
      fiber: 1.1,
      sugar: 19.0,
      serving: '1 mangkuk kecil (125g)',
      colorHex: 0xFF9333EA,
      ingredients: ['Anggur segar kaya polifenol'],
      aliases: ['anggur', 'grapes'],
    ),
    FoodCatalogItem(
      name: 'Nanas Madu Potong Segar',
      emoji: '🍍',
      slot: FoodVisualSlot.buah,
      region: 'Nusantara',
      calories: 75,
      protein: 0.8,
      carbs: 19.6,
      fat: 0.2,
      fiber: 2.1,
      sugar: 14.8,
      serving: '1 mangkuk potong (150g)',
      colorHex: 0xFFEAB308,
      ingredients: ['Nanas segar kaya bromelain'],
      aliases: ['nanas', 'pineapple'],
    ),
    FoodCatalogItem(
      name: 'Stroberi / Beri Segar',
      emoji: '🍓',
      slot: FoodVisualSlot.buah,
      region: 'Umum',
      calories: 48,
      protein: 1.0,
      carbs: 11.5,
      fat: 0.4,
      fiber: 3.0,
      sugar: 7.3,
      serving: '1 mangkuk (150g)',
      colorHex: 0xFFE11D48,
      ingredients: ['Stroberi segar rendah kalori tinggi antioksidan'],
      aliases: ['stroberi', 'strawberry', 'berry'],
    ),
    FoodCatalogItem(
      name: 'Kurma Medjool / Arab (3 Butir)',
      emoji: '🌴',
      slot: FoodVisualSlot.buah,
      region: 'Timur Tengah',
      calories: 85,
      protein: 0.7,
      carbs: 22.5,
      fat: 0.1,
      fiber: 2.1,
      sugar: 19.5,
      serving: '3 butir (30g)',
      colorHex: 0xFF92400E,
      ingredients: ['Buah kurma kering alami'],
      aliases: ['kurma', 'dates'],
    ),
  ];

  static List<FoodCatalogItem> get pokokItems => [
        ...karboItems,
        ..._scrapedExtraItems.where((e) => e.slot == FoodVisualSlot.pokok),
      ];

  static bool _scrapedLoaded = false;
  static Future<void>? _loadingFuture;
  static final Map<String, String> _scrapedImageAssets = {};
  static final Map<String, String> _scrapedImageUrls = {};
  static final List<FoodCatalogItem> _scrapedExtraItems = [];

  static bool get isScrapedLoaded => _scrapedLoaded;

  static String? imageAssetOf(FoodCatalogItem item) {
    if (item.imageAsset != null && item.imageAsset!.isNotEmpty) {
      return item.imageAsset;
    }
    final low = item.name.toLowerCase();
    final direct = _scrapedImageAssets[low];
    if (direct != null) return direct;

    // Fallback keyword ke foto hasil scraping dari jenis hidangan yang mirip
    if (_scrapedImageAssets.isEmpty) return null;
    final words = low
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.length >= 4 && w != 'goreng' && w != 'rebus' && w != 'bakar')
        .toList();
    if (words.isEmpty) return null;
    for (final w in words) {
      for (final entry in _scrapedImageAssets.entries) {
        if (entry.key.contains(w)) return entry.value;
      }
    }
    return null;
  }

  static String? imageUrlOf(FoodCatalogItem item) {
    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      return item.imageUrl;
    }
    return _scrapedImageUrls[item.name.toLowerCase()];
  }

  /// Klasifikasi slot kategori dari nama & kategori dataset eksternal (TKPI/food_master).
  static FoodVisualSlot inferSlot(String name, String? rawCategory) {
    final low = name.toLowerCase();
    final cat = (rawCategory ?? '').toLowerCase();

    if (cat.contains('minuman') ||
        cat.contains('air mineral') ||
        cat.contains('teh') ||
        low.contains('jus ') ||
        low.contains('kopi') ||
        low.contains('teh ') ||
        low.contains('es ') ||
        low.contains('susu') ||
        low.contains('wedang') ||
        low.contains('jamu') ||
        low.contains('boba') ||
        low.contains('smoothie') ||
        low.contains('sirup')) {
      return FoodVisualSlot.minuman;
    }
    final isProcessedFruitOrSnack = low.contains('goreng') ||
        low.contains('kue') ||
        low.contains('keripik') ||
        low.contains('kripik') ||
        low.contains('selai') ||
        low.contains('jam') ||
        low.contains('biskuit') ||
        low.contains('roti') ||
        low.contains('pie') ||
        low.contains('cake') ||
        low.contains('tart') ||
        low.contains('cokelat') ||
        low.contains('salad');
    if (!isProcessedFruitOrSnack &&
        (cat.contains('buah') ||
            low.contains('apel') ||
            low.contains('pisang') ||
            low.contains('pepaya') ||
            low.contains('mangga') ||
            low.contains('semangka') ||
            low.contains('melon') ||
            low.contains('jeruk') ||
            low.contains('alpukat') ||
            low.contains('durian') ||
            low.contains('rambutan') ||
            low.contains('manggis') ||
            low.contains('salak') ||
            low.contains('jambu') ||
            low.contains('anggur') ||
            low.contains('stroberi') ||
            low.contains('nanas'))) {
      return FoodVisualSlot.buah;
    }
    if (cat.contains('sayur') ||
        low.contains('sayur') ||
        low.contains('bayam') ||
        low.contains('kangkung') ||
        low.contains('brokoli') ||
        low.contains('wortel') ||
        low.contains('capcay') ||
        low.contains('gado') ||
        low.contains('pecel') ||
        low.contains('karedok') ||
        low.contains('salad') ||
        low.contains('sop ') ||
        low.contains('soto ')) {
      return FoodVisualSlot.sayur;
    }
    if (cat.contains('lauk') ||
        low.contains('ayam') ||
        low.contains('ikan') ||
        low.contains('daging') ||
        low.contains('sapi') ||
        low.contains('kambing') ||
        low.contains('bebek') ||
        low.contains('telur') ||
        low.contains('tempe') ||
        low.contains('tahu ') ||
        low.contains('udang') ||
        low.contains('cumi') ||
        low.contains('lele') ||
        low.contains('rendang') ||
        low.contains('sate')) {
      return FoodVisualSlot.lauk;
    }
    if (cat.contains('pokok') ||
        low.contains('nasi') ||
        low.contains('beras') ||
        low.contains('lontong') ||
        low.contains('ketupat') ||
        low.contains('mie ') ||
        low.contains('mi ') ||
        low.contains('bihun') ||
        low.contains('kwetiau') ||
        low.contains('kentang') ||
        low.contains('singkong') ||
        low.contains('ubi ') ||
        low.contains('jagung') ||
        low.contains('roti ') ||
        low.contains('pasta') ||
        low.contains('oat')) {
      return FoodVisualSlot.pokok;
    }
    return FoodVisualSlot.jajan;
  }

  /// Memuat hasil scraping katalog & pemetaan foto WebP lokal secara idempoten.
  static Future<void> ensureLoaded() {
    if (_scrapedLoaded) return Future.value();
    return _loadingFuture ??= _loadScrapedInternal();
  }

  static Future<void> _loadScrapedInternal() async {
    try {
      final raw = await rootBundle.loadString('assets/dataset/scraped_catalog.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final imgMap = (decoded['imageMap'] as Map?) ?? {};
      imgMap.forEach((k, v) {
        final key = k.toString().toLowerCase().trim();
        final path = v.toString().trim();
        if (key.isNotEmpty && path.isNotEmpty) {
          _scrapedImageAssets[key] = path;
        }
      });

      final extras = (decoded['extraItems'] as List?) ?? [];
      final existingKeys = allBuiltInItems.map((e) => e.name.toLowerCase()).toSet();
      for (final rawItem in extras) {
        if (rawItem is! Map) continue;
        final name = (rawItem['name'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        final slotName = (rawItem['slot'] ?? 'jajan').toString();
        final slot = FoodVisualSlot.values.firstWhere(
          (s) => s.name == slotName,
          orElse: () => FoodVisualSlot.jajan,
        );
        final imgAsset = (rawItem['imageAsset'] ?? '').toString().trim();
        final imgUrl = (rawItem['imageUrl'] ?? '').toString().trim();
        if (imgAsset.isNotEmpty) {
          _scrapedImageAssets[name.toLowerCase()] = imgAsset;
        }
        if (imgUrl.isNotEmpty) {
          _scrapedImageUrls[name.toLowerCase()] = imgUrl;
        }
        if (existingKeys.contains(name.toLowerCase())) continue;
        existingKeys.add(name.toLowerCase());
        final rawEmoji = (rawItem['emoji'] ?? '').toString().trim();
        _scrapedExtraItems.add(
          FoodCatalogItem(
            name: name,
            emoji: rawEmoji.isNotEmpty ? rawEmoji : inferEmoji(name, slot),
            slot: slot,
            region: (rawItem['region'] ?? 'Nusantara').toString(),
            calories: (rawItem['calories'] as num?)?.round() ?? 0,
            protein: (rawItem['protein'] as num?)?.toDouble() ?? 0.0,
            carbs: (rawItem['carbs'] as num?)?.toDouble() ?? 0.0,
            fat: (rawItem['fat'] as num?)?.toDouble() ?? 0.0,
            fiber: (rawItem['fiber'] as num?)?.toDouble() ?? 0.0,
            sugar: (rawItem['sugar'] as num?)?.toDouble() ?? 0.0,
            caffeineMg: (rawItem['caffeineMg'] as num?)?.round() ?? 0,
            serving: (rawItem['serving'] ?? '1 porsi').toString(),
            baseMl: (rawItem['baseMl'] as num?)?.round() ?? 0,
            colorHex: (rawItem['colorHex'] as num?)?.toInt() ?? 0xFF059669,
            usuallyIced: rawItem['usuallyIced'] == true,
            imageAsset: imgAsset.isEmpty ? null : imgAsset,
            imageUrl: imgUrl.isEmpty ? null : imgUrl,
            drinkProfile: (rawItem['drinkProfile'] ?? '').toString().isEmpty
                ? null
                : rawItem['drinkProfile'].toString(),
            sourceTag: (rawItem['source'] ?? '').toString(),
          ),
        );
      }
      _scrapedLoaded = true;
    } catch (e) {
      debugPrint('[KatalogMakananLengkap] Gagal memuat scraped_catalog.json: $e');
      _scrapedLoaded = true;
    }
  }

  static String inferEmoji(String name, FoodVisualSlot slot) {
    final low = name.toLowerCase();
    switch (slot) {
      case FoodVisualSlot.buah:
        if (low.contains('apel hijau') || low.contains('malang')) return '🍏';
        if (low.contains('apel')) return '🍎';
        if (low.contains('pisang')) return '🍌';
        if (low.contains('mangga')) return '🥭';
        if (low.contains('semangka')) return '🍉';
        if (low.contains('melon') || low.contains('blewah') || low.contains('timun suri')) return '🍈';
        if (low.contains('jeruk')) return '🍊';
        if (low.contains('alpukat')) return '🥑';
        if (low.contains('nanas')) return '🍍';
        if (low.contains('anggur')) return '🍇';
        if (low.contains('stroberi')) return '🍓';
        if (low.contains('kiwi')) return '🥝';
        if (low.contains('pir') || low.contains('jambu') || low.contains('sirsak')) return '🍐';
        if (low.contains('kelapa') || low.contains('bengkoang')) return '🥥';
        return '🍑';
      case FoodVisualSlot.minuman:
        if (low.contains('air putih') || low.contains('air mineral') || low.contains('infused')) return '💧';
        if (low.contains('kelapa')) return '🥥';
        if (low.contains('kopi') || low.contains('espresso') || low.contains('americano') || low.contains('cappuccino')) return '☕';
        if (low.contains('boba') || low.contains('thai tea') || low.contains('taro')) return '🧋';
        if (low.contains('teh') || low.contains('matcha')) return '🍵';
        if (low.contains('susu') || low.contains('milk') || low.contains('yogurt')) return '🥛';
        if (low.contains('wedang') || low.contains('jamu') || low.contains('bandrek') || low.contains('bajigur')) return '🫖';
        return '🥤';
      case FoodVisualSlot.sayur:
        if (low.contains('brokoli') || low.contains('kailan')) return '🥦';
        if (low.contains('wortel')) return '🥕';
        if (low.contains('terong')) return '🍆';
        if (low.contains('sop') || low.contains('sup') || low.contains('lodeh') || low.contains('asem')) return '🍲';
        if (low.contains('gado') || low.contains('pecel') || low.contains('karedok') || low.contains('salad')) return '🥗';
        return '🥬';
      case FoodVisualSlot.pokok:
        if (low.contains('mie') || low.contains('mi ') || low.contains('bakmi') || low.contains('bihun') || low.contains('kwetiau')) return '🍜';
        if (low.contains('roti')) return '🍞';
        if (low.contains('kentang')) return '🥔';
        if (low.contains('ubi') || low.contains('singkong') || low.contains('talas')) return '🍠';
        if (low.contains('jagung')) return '🌽';
        if (low.contains('bubur') || low.contains('oat')) return '🥣';
        return '🍚';
      case FoodVisualSlot.lauk:
        if (low.contains('ayam') || low.contains('bebek')) return '🍗';
        if (low.contains('sate')) return '🍢';
        if (low.contains('ikan') || low.contains('lele') || low.contains('gurame') || low.contains('tongkol')) return '🐟';
        if (low.contains('udang')) return '🍤';
        if (low.contains('cumi')) return '🦑';
        if (low.contains('kepiting') || low.contains('kerang')) return '🦀';
        if (low.contains('telur')) return '🥚';
        if (low.contains('tahu') || low.contains('tempe')) return '🧈';
        return '🥩';
      case FoodVisualSlot.jajan:
        if (low.contains('martabak') || low.contains('serabi') || low.contains('pancake')) return '🥞';
        if (low.contains('pisang')) return '🍌';
        if (low.contains('bakso') || low.contains('soto') || low.contains('seblak') || low.contains('rawon')) return '🍲';
        if (low.contains('kue') || low.contains('bolu') || low.contains('brownies') || low.contains('bika')) return '🍰';
        if (low.contains('donat')) return '🍩';
        if (low.contains('siomay') || low.contains('batagor') || low.contains('pempek') || low.contains('dim sum')) return '🥟';
        return '🍡';
    }
  }

  static final List<FoodCatalogItem> allBuiltInItems = [
    ...karboItems,
    ...ayamItems,
    ...laukItems,
    ...sayurItems,
    ...buahItems,
    ...minumanItems,
    ...jajanItems,
  ];

  static List<FoodCatalogItem> get allItems => [
        ...allBuiltInItems,
        ..._scrapedExtraItems,
      ];

  static List<FoodCatalogItem> bySlot(FoodVisualSlot slot) {
    final extraForSlot = _scrapedExtraItems.where((e) => e.slot == slot);
    switch (slot) {
      case FoodVisualSlot.pokok:
        return [...karboItems, ...extraForSlot];
      case FoodVisualSlot.lauk:
        return [...ayamItems, ...laukItems, ...extraForSlot];
      case FoodVisualSlot.sayur:
        return [...sayurItems, ...extraForSlot];
      case FoodVisualSlot.buah:
        return [...buahItems, ...extraForSlot];
      case FoodVisualSlot.minuman:
        return [...minumanItems, ...extraForSlot];
      case FoodVisualSlot.jajan:
        return [...jajanItems, ...extraForSlot];
    }
  }

  /// Pencarian cerdas kontekstual sesuai kategori / slot yang sedang dipilih user.
  static List<FoodCatalogItem> search({
    String query = '',
    FoodVisualSlot? slot,
    String? regionFilter,
  }) {
    final q = query.trim().toLowerCase();
    final Iterable<FoodCatalogItem> pool =
        slot != null ? bySlot(slot) : allItems;

    return pool.where((item) {
      if (regionFilter != null &&
          regionFilter.isNotEmpty &&
          regionFilter != 'Semua') {
        if (!item.region.toLowerCase().contains(regionFilter.toLowerCase())) {
          return false;
        }
      }
      if (q.isEmpty) return true;
      if (item.name.toLowerCase().contains(q)) return true;
      if (item.region.toLowerCase().contains(q)) return true;
      if (item.aliases.any((a) => a.toLowerCase().contains(q))) return true;
      if (item.ingredients.any((ing) => ing.toLowerCase().contains(q))) {
        return true;
      }
      return false;
    }).toList();
  }
}
