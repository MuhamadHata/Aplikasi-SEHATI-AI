// ==========================================
// BAGIAN: MODEL DATA
// Berisi definisi struktur data dan objek yang digunakan dalam aplikasi.
// ==========================================

import 'dart:math';
import '../l10n/app_l10n.dart';
import 'model.dart';

class MockData {
  static List<FoodItem> get foods => [
        FoodItem(
          id: 1,
          name: trPair('Nasi Goreng', 'Fried Rice'),
          emoji: '🍳',
          calories: 356,
          protein: 8.5,
          carbs: 52,
          fat: 13,
          fiber: 2,
          category: trPair('Makanan Berat', 'Main Course'),
          serving: trPair('1 porsi (200g)', '1 serving (200g)'),
          recommendation: trPair(
            'Kurangi minyak, tambahkan sayuran lebih banyak.',
            'Use less oil and add more vegetables.',
          ),
        ),
        FoodItem(
          id: 2,
          name: trPair('Ayam Bakar', 'Grilled Chicken'),
          emoji: '🍗',
          calories: 215,
          protein: 28,
          carbs: 3,
          fat: 10,
          fiber: 0,
          category: trPair('Protein', 'Protein'),
          serving: trPair('1 potong (120g)', '1 piece (120g)'),
          recommendation: trPair(
            'Sumber protein yang baik. Hindari kulit ayam.',
            'Good source of protein. Avoid eating the skin.',
          ),
        ),
        FoodItem(
          id: 3,
          name: 'Gado-Gado',
          emoji: '🥗',
          calories: 290,
          protein: 12,
          carbs: 28,
          fat: 14,
          fiber: 8,
          category: trPair('Sayuran', 'Vegetables'),
          serving: trPair('1 porsi (250g)', '1 serving (250g)'),
          recommendation: trPair(
            'Pilihan sehat! Kaya serat dan vitamin.',
            'Healthy choice! Rich in fiber and vitamins.',
          ),
        ),
        FoodItem(
          id: 4,
          name: trPair('Mie Goreng', 'Fried Noodles'),
          emoji: '🍜',
          calories: 375,
          protein: 9,
          carbs: 58,
          fat: 12,
          fiber: 3,
          category: trPair('Makanan Berat', 'Main Course'),
          serving: trPair('1 porsi (200g)', '1 serving (200g)'),
          recommendation: trPair(
            'Tinggi karbohidrat. Tambahkan telur untuk protein.',
            'High in carbs. Add an egg for extra protein.',
          ),
        ),
        FoodItem(
          id: 5,
          name: trPair('Pisang', 'Banana'),
          emoji: '🍌',
          calories: 89,
          protein: 1.1,
          carbs: 23,
          fat: 0.3,
          fiber: 2.6,
          category: trPair('Buah', 'Fruit'),
          serving: trPair('1 buah sedang (118g)', '1 medium fruit (118g)'),
          recommendation: trPair(
            'Sumber energi cepat. Baik dikonsumsi sebelum olahraga.',
            'Quick energy source. Great to eat before a workout.',
          ),
        ),
        FoodItem(
          id: 6,
          name: trPair('Soto Ayam', 'Chicken Soto Soup'),
          emoji: '🍲',
          calories: 187,
          protein: 18,
          carbs: 12,
          fat: 7,
          fiber: 2,
          category: trPair('Sup', 'Soup'),
          serving: trPair('1 mangkuk (300ml)', '1 bowl (300ml)'),
          recommendation: trPair(
            'Pilihan rendah kalori. Kurangi nasi pendamping.',
            'Low-calorie option. Reduce the accompanying rice.',
          ),
        ),
        FoodItem(
          id: 7,
          name: trPair('Tempe Goreng', 'Fried Tempeh'),
          emoji: '🫘',
          calories: 193,
          protein: 17,
          carbs: 7,
          fat: 11,
          fiber: 4,
          category: trPair('Protein Nabati', 'Plant Protein'),
          serving: trPair('2 potong (100g)', '2 pieces (100g)'),
          recommendation: trPair(
            'Superfood lokal! Sumber protein nabati & probiotik.',
            'Local superfood! Rich in plant protein & probiotics.',
          ),
        ),
        FoodItem(
          id: 8,
          name: trPair('Smoothie Alpukat', 'Avocado Smoothie'),
          emoji: '🥑',
          calories: 220,
          protein: 4,
          carbs: 18,
          fat: 15,
          fiber: 7,
          category: trPair('Minuman', 'Beverage'),
          serving: trPair('1 gelas (250ml)', '1 glass (250ml)'),
          recommendation: trPair(
            'Lemak sehat dari alpukat. Kurangi gula tambahan.',
            'Healthy fats from avocado. Reduce added sugar.',
          ),
        ),
      ];

  static FoodItem get randomFood => foods[Random().nextInt(foods.length)];

  static List<BeautyResult> get beautyResults => [
        BeautyResult(
          hydration: 72,
          fatigue: 35,
          skinTone: trPair('Seimbang', 'Balanced'),
          acneRisk: trPair('Rendah', 'Low'),
          activeAcneLevel: trPair('Ringan', 'Mild'),
          acneScarLevel: trPair('Tidak Tampak', 'None Visible'),
          lesionEstimate: '1-5',
          scarType: trPair('Tidak tampak', 'None visible'),
          detectedZones: [trPair('dahi', 'forehead')],
          agingScore: 85,
          estimatedAge: 25,
          recommendations: [
            trPair(
              'Tingkatkan konsumsi air putih 8 gelas/hari',
              'Increase water intake to 8 glasses/day',
            ),
            trPair(
              'Gunakan pelembab dengan SPF 30 setiap pagi',
              'Use a moisturizer with SPF 30 every morning',
            ),
            trPair(
              'Tidur 7-8 jam untuk regenerasi kulit',
              'Sleep 7-8 hours for skin regeneration',
            ),
            trPair(
              'Kurangi konsumsi makanan berminyak',
              'Reduce oily food consumption',
            ),
          ],
        ),
        BeautyResult(
          hydration: 45,
          fatigue: 70,
          skinTone: trPair('Kurang Cerah', 'Dull'),
          acneRisk: trPair('Sedang', 'Moderate'),
          activeAcneLevel: trPair('Sedang', 'Moderate'),
          acneScarLevel: trPair('Ringan', 'Mild'),
          lesionEstimate: '6-15',
          scarType: trPair('Noda kemerahan ringan', 'Mild reddish marks'),
          detectedZones: [
            trPair('pipi kanan', 'right cheek'),
            trPair('pipi kiri', 'left cheek'),
          ],
          agingScore: 68,
          estimatedAge: 32,
          recommendations: [
            trPair(
              'Perbanyak minum air putih (minimal 2L/hari)',
              'Drink more water (at least 2L/day)',
            ),
            trPair(
              'Istirahat cukup, hindari begadang',
              'Get enough rest and avoid staying up late',
            ),
            trPair(
              'Konsumsi buah-buahan kaya antioksidan',
              'Eat fruits rich in antioxidants',
            ),
            trPair(
              'Rutin bersihkan wajah 2x sehari',
              'Cleanse your face regularly twice a day',
            ),
          ],
        ),
        BeautyResult(
          hydration: 88,
          fatigue: 15,
          skinTone: trPair('Cerah dan Sehat', 'Bright & Healthy'),
          acneRisk: trPair('Sangat Rendah', 'Very Low'),
          activeAcneLevel: trPair('Tidak Tampak', 'None Visible'),
          acneScarLevel: trPair('Ringan', 'Mild'),
          lesionEstimate: '0',
          scarType: trPair('Bekas samar', 'Faint marks'),
          detectedZones: [trPair('pipi kiri', 'left cheek')],
          agingScore: 95,
          estimatedAge: 20,
          recommendations: [
            trPair(
              'Pertahankan rutinitas perawatan kulit',
              'Maintain your skincare routine',
            ),
            trPair(
              'Tetap aktif berolahraga minimal 30 menit/hari',
              'Stay active exercising at least 30 minutes/day',
            ),
            trPair(
              'Konsumsi makanan kaya omega-3',
              'Consume foods rich in omega-3',
            ),
            trPair(
              'Lindungi kulit dari paparan sinar UV',
              'Protect your skin from UV exposure',
            ),
          ],
        ),
      ];

  static BeautyResult get randomBeautyResult =>
      beautyResults[Random().nextInt(beautyResults.length)];

  static List<Article> get articles => [
        Article(
          id: 1,
          title: trPair(
            'Nutrisi Penting: Superfood Pembentuk Otot dan Energi',
            'Essential Nutrition: Superfoods for Muscle and Energy',
          ),
          subtitle: trPair('Nutrisi & Gizi', 'Nutrition & Diet'),
          emoji: '🥑',
          readTime: trPair('5 menit', '5 min'),
          colorHex: 0xFF43E97B,
          imageUrl:
              'https://images.unsplash.com/photo-1490645935967-10de6ba17061?q=80&w=800&auto=format&fit=crop',
          content: trPair(
            'Membentuk otot perut (abs) bukan hanya tentang berapa ribu kali Anda melakukan sit-up, tapi justru bergantung besar pada apa yang masuk ke dalam perut Anda! "Abs are made in the kitchen," begitulah pepatah kebugaran populer. Berikut adalah bahan makanan super yang harus Anda prioritaskan:\n\n'
                '1. Telur Utuh (Whole Eggs)\n'
                'Sangat kaya akan leusin, asam amino yang krusial untuk perbaikan jaringan otot. Telur juga tinggi akan kolin dan vitamin B.\n\n'
                '2. Dada Ayam & Dada Kalkun\n'
                'Sumber protein hewani paling efisien tanpa tambahan lemak jahat. Setiap 100 gram daging putih ayam menyumbang rata-rata 31 gram protein berkualitas tinggi.\n\n'
                '3. Yoghurt Yunani (Greek Yogurt)\n'
                'Kombinasi luar biasa dari kasein (protein cerna lambat) dan whey (protein cerna cepat). Sangat baik dikonsumsi sebelum tidur agar tubuh terus memperbaiki otot saat istirahat.\n\n'
                '4. Alpukat & Kacang Almond\n'
                'Jangan takut lemak! Lemak tak jenuh tunggal sangat penting untuk menjaga keseimbangan hormon testosteron, hormon utama pembentuk massa otot pada tubuh.\n\n'
                'Dengan menggabungkan pola makan kaya akan zat di atas, dibarengi istirahat cukup, energi Anda untuk berolahraga akan selalu maksimal!',
            'Building abdominal muscles is not just about how many crunches you do, it largely depends on what goes into your stomach! "Abs are made in the kitchen," as the popular fitness saying goes. Here are superfoods you should prioritize:\n\n'
                '1. Whole Eggs\n'
                'Rich in leucine, an amino acid crucial for muscle tissue repair. Eggs are also high in choline and B vitamins.\n\n'
                '2. Chicken & Turkey Breast\n'
                'One of the most efficient animal protein sources without excess unhealthy fats. Every 100 grams of chicken breast provides around 31 grams of high-quality protein.\n\n'
                '3. Greek Yogurt\n'
                'A great combination of casein (slow-digesting protein) and whey (fast-digesting protein). Ideal before bed so your body continues repairing muscle while you rest.\n\n'
                '4. Avocado & Almonds\n'
                'Do not fear healthy fats! Monounsaturated fats are vital for supporting hormone balance and sustained training energy.\n\n'
                'By combining a nutrient-rich diet with adequate rest, your workout performance and recovery will stay at their peak!',
          ),
        ),
        Article(
          id: 2,
          title: trPair(
            'HIIT vs Lari Jarak Jauh: Mana yang Lebih Baik Bakar Lemak?',
            'HIIT vs Long-Distance Running: Which Burns Fat Better?',
          ),
          subtitle: trPair('Kebugaran', 'Fitness'),
          emoji: '🏃',
          readTime: trPair('4 menit', '4 min'),
          colorHex: 0xFF6C63FF,
          imageUrl:
              'https://images.unsplash.com/photo-1538805060514-97d9cc17730c?q=80&w=800&auto=format&fit=crop',
          content: trPair(
            'Perdebatan abadi di dunia fitness: Apakah lebih baik melakukan kardio intensitas tinggi (HIIT) selama 15 menit, atau jogging lambat (LISS) selama 1 jam?\n\n'
                'HIIT (High-Intensity Interval Training)\n'
                'Metode ini melibatkan gerakan meledak-ledak dengan durasi pendek, diikuti istirahat singkat. Kelebihan utama HIIT adalah "Afterburn Effect" atau EPOC. Artinya, tubuh Anda akan terus membakar kalori secara tinggi hingga 24 jam SETELAH Anda selesai berolahraga, karena tingginya utang oksigen tubuh.\n\n'
                'Lari Lambat (LISS Cardio)\n'
                'Kardio jenis ini menjaga detak jantung Anda di zona pembakaran lemak (Fat-burn zone) (sekitar 60-70% detak jantung maksimal). Ini sangat aman untuk persendian dan bisa dilakukan lebih lama, membakar kalori masif secara perlahan saat itu juga.\n\n'
                'Kesimpulan:\n'
                'Jika waktu Anda sempit tapi Anda masih bertenaga tinggi, lakukan HIIT. Jika Anda ingin mengistirahatkan sendi dari benturan ekstrem tapi memiliki waktu luang, lari jarak jauh sangat disarankan. Kombinasikan keduanya dalam satu minggu (misal: 2 kali HIIT, 1 kali Jogging) untuk hasil komposisi tubuh paling ideal!',
            'The timeless fitness debate: is it better to do 15 minutes of High-Intensity Interval Training (HIIT) or 1 hour of slow jogging (LISS)?\n\n'
                'HIIT (High-Intensity Interval Training)\n'
                'This method involves short bursts of explosive effort followed by brief rest. HIIT\'s biggest advantage is the "Afterburn Effect" (EPOC), meaning your body keeps burning calories at an elevated rate for up to 24 hours after your workout.\n\n'
                'Slow Running (LISS Cardio)\n'
                'Low-Intensity Steady State cardio keeps your heart rate in the fat-burn zone (around 60–70% of max heart rate). It is gentler on your joints and can be sustained longer to burn steady calories.\n\n'
                'Conclusion:\n'
                'If you are short on time and energized, choose HIIT. If you want lower joint impact and have more time, steady-state running is great. Combine both each week (e.g., 2 HIIT sessions + 1 jog) for optimal body composition!',
          ),
        ),
        Article(
          id: 3,
          title: trPair(
            'Pentingnya Tidur Malam Untuk Pemulihan Tubuh',
            'The Importance of Night Sleep for Body Recovery',
          ),
          subtitle: trPair('Pemulihan Otot', 'Muscle Recovery'),
          emoji: '😴',
          readTime: trPair('3 menit', '3 min'),
          colorHex: 0xFFFF6584,
          imageUrl:
              'https://images.unsplash.com/photo-1541781774459-bb2af2f05b55?q=80&w=800&auto=format&fit=crop',
          content: trPair(
            'Pernahkah Anda sudah makan ekstra sehat, berlatih mati-matian, tapi berat badan tak kunjung turun dan performa olahraga malah memburuk? Bisa jadi, Anda kurang tidur.\n\n'
                'Saat Anda tidur nyenyak, kelenjar pituitari melepaskan Human Growth Hormone (HGH). Hormon perbaikan nomor satu inilah yang merestorasi kembali serat saraf dan merajut kembali otot yang robek (MicroTears) saat Anda latihan angkat beban. Kurang tidur secara drastis menurunkan hormon ini.\n\n'
                'Lebih buruknya, kurang tidur kronis meningkatkan hormon Kortisol! Kortisol bersifat katabolik; yang artinya ia memerintahkan tubuh untuk memecah bongkahan protein (yaitu otot Anda) untuk dijadikan energi cadangan darurat, sekaligus menyimpan lemak di bagian perut tengah.\n\n'
                'Targetkan 7-8 jam per malam. Matikan layar gadget 30 menit sebelum mata terpejam, dan pastikan kondisi ruangan segelap mungkin agar otak Anda memproduksi Melatonin maksimal.',
            'Have you ever eaten super clean and trained hard, yet your weight refuses to drop and performance declines? You might simply be sleep-deprived.\n\n'
                'During deep sleep, your pituitary gland releases Human Growth Hormone (HGH), the primary recovery hormone that repairs nerve fibers and rebuilds muscle micro-tears from training. Lack of sleep sharply reduces this hormone.\n\n'
                'Worse, chronic sleep deprivation spikes Cortisol! Cortisol is catabolic—it prompts your body to break down muscle protein while encouraging visceral fat storage.\n\n'
                'Aim for 7–8 hours per night. Put screens away 30 minutes before bed and keep your room dark so your brain maximizes Melatonin production.',
          ),
        ),
        Article(
          id: 4,
          title: trPair(
            'Rahasia Air Putih Sebagai Pembakar Lemak Alami',
            'The Secret of Plain Water as a Natural Metabolism Booster',
          ),
          subtitle: trPair('Hidrasi', 'Hydration'),
          emoji: '💧',
          readTime: trPair('2 menit', '2 min'),
          colorHex: 0xFF4FC3F7,
          imageUrl:
              'https://images.unsplash.com/photo-1523362628745-0c100150b504?q=80&w=800&auto=format&fit=crop',
          content: trPair(
            'Sering diabaikan, cairan tubuh kita (yang 60%-nya terdiri dari air) memegang peranan vital dalam laju metabolisme.\n\n'
                'Penelitian di The Journal of Clinical Endocrinology & Metabolism menemukan bahwa meminum ekstra 500 mL air putih akan memompa "Mesin Pembakar Lemak" basal tingkat sel dalam badan manusia hingga 30% selama kurang lebih 60-90 menit ke depan.\n\n'
                'Apalagi bila Anda mengonsumsi air es (Suhu dingin). Kenapa?\n'
                'Karena tubuh secara konstan dipaksa membakar ekstra kalori dari stok lemak untuk memanaskan air tersebut hingga menyesuaikan dengan hangat suhu batang tubuh Anda (sekitar 37 derajat Celsius).\n\n'
                'Target Hidrasi\n'
                'Minumlah setidaknya 1 gelas setiap kali Anda bangun tidur, dan selalu minum setiap 15 menit selama Anda berolahraga aktif. Haus adalah tanda Anda sudah TERLAMBAT hidrasi!',
            'Often overlooked, body fluids (which make up ~60% of your body) play a vital role in metabolic rate.\n\n'
                'Research published in The Journal of Clinical Endocrinology & Metabolism found that drinking an extra 500 mL of plain water can temporarily boost resting metabolic rate by up to 30% for 60–90 minutes.\n\n'
                'Cool water adds a slight extra thermogenic demand as your body warms it to ~37°C.\n\n'
                'Hydration Target:\n'
                'Drink at least 1 glass when you wake up, and sip regularly every 15 minutes during active workouts. Thirst means you are already behind on hydration!',
          ),
        ),
      ];

  static List<WorkoutPlan> get workouts => [
        WorkoutPlan(
          id: 1,
          name: 'Full Body Burn',
          emoji: '💪',
          duration: '30 min',
          level: trPair('Pemula', 'Beginner'),
          calories: 280,
          category: trPair('Kekuatan', 'Strength'),
          exercises: ['Squat 3x15', 'Push-up 3x10', 'Plank 3x30s', 'Lunges 3x12'],
        ),
        WorkoutPlan(
          id: 2,
          name: 'Cardio Blast',
          emoji: '🏃',
          duration: '20 min',
          level: trPair('Menengah', 'Intermediate'),
          calories: 320,
          category: trPair('Kardio', 'Cardio'),
          exercises: [
            'High Knees 4x45s',
            'Jumping Jacks 4x30',
            'Burpees 3x10',
            'Jump Rope 3x60s',
          ],
        ),
        WorkoutPlan(
          id: 3,
          name: 'Yoga & Stretch',
          emoji: '🧘',
          duration: '25 min',
          level: trPair('Semua Level', 'All Levels'),
          calories: 130,
          category: trPair('Fleksibilitas', 'Flexibility'),
          exercises: [
            'Mountain Pose 2x60s',
            'Warrior I & II',
            "Child's Pose 3x30s",
            'Seated Forward Fold',
          ],
        ),
        WorkoutPlan(
          id: 4,
          name: 'HIIT Extreme',
          emoji: '⚡',
          duration: '25 min',
          level: trPair('Lanjut', 'Advanced'),
          calories: 450,
          category: 'HIIT',
          exercises: [
            'Sprint Interval 8x20s',
            'Box Jumps 4x12',
            'Kettlebell Swing 3x15',
            'Battle Rope 3x30s',
          ],
        ),
      ];

  static List<FoodLogEntry> get foodLog => [
        FoodLogEntry(
          time: '07:30',
          name: trPair('Nasi Goreng', 'Fried Rice'),
          emoji: '🍳',
          cal: 356,
          meal: trPair('Sarapan', 'Breakfast'),
        ),
        FoodLogEntry(
          time: '10:00',
          name: trPair('Smoothie Alpukat', 'Avocado Smoothie'),
          emoji: '🥑',
          cal: 220,
          meal: trPair('Snack', 'Snack'),
        ),
        FoodLogEntry(
          time: '12:30',
          name: 'Gado-Gado',
          emoji: '🥗',
          cal: 290,
          meal: trPair('Makan Siang', 'Lunch'),
        ),
        FoodLogEntry(
          time: '15:30',
          name: trPair('Pisang', 'Banana'),
          emoji: '🍌',
          cal: 89,
          meal: trPair('Snack', 'Snack'),
        ),
        FoodLogEntry(
          time: '19:00',
          name: trPair('Soto Ayam', 'Chicken Soto Soup'),
          emoji: '🍲',
          cal: 187,
          meal: trPair('Makan Malam', 'Dinner'),
        ),
        FoodLogEntry(
          time: '20:00',
          name: trPair('Tempe Goreng', 'Fried Tempeh'),
          emoji: '🫘',
          cal: 193,
          meal: trPair('Makan Malam', 'Dinner'),
        ),
      ];
}
