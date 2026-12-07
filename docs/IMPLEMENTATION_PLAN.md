# Rencana Implementasi SEHATI-AI - Perbaikan & Fitur Baru

## Ringkasan Perubahan

### Problem Statement
1. **Step counter meningkat saat HP digoyangkan** - validator tidak cukup ketat
2. **Steps tidak aktif otomatis tanpa buka app** - boot receiver perlu diaktifkan
3. **Notifikasi tidak persistent seperti Huawei Health**
4. **Fitur olahraga terbatas** - perlu tambahan jenis aktivitas Strava-style
5. **Food scan tidak simpan foto** - perlu continual learning dengan dataset foto

---

## FASE 1: Perbaikan Step Counter Anti-Hallusinasi

### 1.1 Perbaikan Accelerometer-based Shake Detection
**File:** `lib/inti/ml/detektor_aktivitas_ml.dart`

Tambahkan accelerometer listener untuk deteksi goyangan HP vs langkah sungguhan:

```dart
// Pattern goyangan HP:
class ShakeDetector {
  // Frekuensi tinggi (>5Hz), magnitudo tidak beraturan
  // Pattern langkah: 1-3 Hz ritmis, magnitudo konsisten

  bool isShakePattern(List<double> magnitudes) {
    // Analisis FFT - goyangan punya frekuensi > 5Hz
    // Langkah punya dominant frequency 1-3 Hz
  }
}
```

### 1.2 Integrasi Validasi Multi-Layer
**File:** `lib/inti/layanan/layanan_pedometer_latar.dart`

Tingkatkan validator dengan:
1. Accelerometer pattern analysis
2. GPS speed correlation (langkah harus korelasi dengan speed > 0.5 km/h)
3. Stillness detection (diam > 10 detik = lock)

```dart
class EnhancedStepValidator {
  static const double _maxStepsPerSecond = 3.0; // diperketat
  static const int _minIntervalMs = 350; // ~171 spm max
  static const Duration _gpsCorrelationWindow = Duration(seconds: 5);

  // Correlate steps with GPS movement
  bool hasGpsMovementCorrelation(int steps, double distanceMeters) {
    // steps * 0.7m ≈ distance
    // Jika steps >> distance, kemungkinan goyangan
  }
}
```

### 1.3 Update Validasi Konteks
**File:** `lib/inti/ml/validasi_konteks.dart`

Tambahkan:
- GPS correlation check
- Accelerometer shake detection
- Activity state machine (walking/running/stationary/cycling)

---

## FASE 2: Background Service Auto-Start

### 2.1 Boot Receiver untuk Pedometer
**File:** `lib/inti/layanan/layanan_pedometer_latar.dart`

Tambahkan entry point baru untuk boot receiver:

```dart
@pragma('vm:entry-point')
void onStartPedometerBoot(ServiceInstance service) async {
  // Cek apakah pedometer enabled di SharedPreferences
  final prefs = await SharedPreferences.getInstance();
  final isEnabled = prefs.getBool('bg_pedo_enabled') ?? false;

  if (isEnabled) {
    // Mulai pedometer stream
    Pedometer.stepCountStream.listen(...);
  }

  // Tetap jalan untuk menerima command dari app
  service.on('startPedometer').listen(...);
  service.on('stopPedometer').listen(...);
}
```

### 2.2 Update Konfigurasi Foreground Service
**File:** `lib/inti/layanan/konfigurasi_layanan_latar.dart`

Tambahkan `AndroidForegroundType.health` ke foregroundServiceTypes:

```dart
foregroundServiceTypes: [
  AndroidForegroundType.location,
  AndroidForegroundType.health,
],
```

### 2.3 Initialize Background Service di main.dart
**File:** `lib/main.dart`

Tambahkan inisialisasi:

```dart
import 'package:flutter_background_service/flutter_background_service.dart';
import 'inti/layanan/layanan_pedometer_latar.dart';

Future<void> _initBackgroundServices() async {
  // Register pedometer service entry point
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStartPedometer,
      autoStart: false, // Manual start based on user preference
      isForegroundMode: true,
      // ...
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onStartPedometer,
      onBackground: onIosBackground,
    ),
  );

  // Start if user previously enabled
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('bg_pedo_enabled') == true) {
    service.startService();
  }
}
```

### 2.4 Notifikasi Persistent Huawei-Style
**File:** `lib/inti/layanan/layanan_notifikasi.dart`

Update notifikasi pedometer:

```dart
Future<void> showPedometerNotification(int steps, int calories, int distanceM) async {
  // Notification dengan style Huawei Health
  // - Icon steps dengan animasi
  // - Progress bar daily target
  // - Update real-time setiap 30 detik
  // - Tap untuk buka app
}
```

---

## FASE 3: Fitur Olahraga Strava-Style

### 3.1 Extend Jenis Aktivitas
**File:** `lib/layar/layar_aktivitas.dart`

Tambah enum jenis olahraga:

```dart
enum JenisAktivitas {
  // Existing
  lari, trailRun, sepeda, sepedaTrail,
  // New Strava-style activities
  berenang, hiking, gym, yoga, rowing,
  badminton, tennis, basket, futsal,
}
```

### 3.2 Update Extension
**File:** `lib/layar/layar_aktivitas.dart`

Tambah metadata untuk setiap aktivitas:

```dart
extension JenisAktivitasExt on JenisAktivitas {
  String get label { ... }
  IconData get icon { ... }
  Color get color { ... }
  String get subtitle { ... }

  // New properties
  bool get requiresGPS; // Lari, Sepeda, Hiking, dll
  bool get requiresTimer; // Semua aktivitas
  int get defaultMET; // Metabolic Equivalent

  // Activity-specific metrics
  String get primaryMetric; // Pace, Kecepatan, Durasi
  String get secondaryMetric; // Langkah, Elevasi, Lap
}
```

### 3.3 Update Metrik per Aktivitas

| Aktivitas | MET | Primary Metric | Secondary Metric |
|----------|-----|---------------|-----------------|
| Berenang | 8.0 | Jarak (m/lap) | Durasi |
| Hiking | 6.0 | Elevasi Gain | Pace |
| Gym | 5.0 | Set/Reps | Kalori |
| Yoga | 2.5 | Durasi | Poses |
| Rowing | 7.0 | Jarak | Stroke Rate |
| Badminton | 5.5 | Durasi | Rally Count |

### 3.4 Update Model
**File:** `lib/inti/model/catatan_aktivitas.dart`

Tambah field ke ActivityRecord:

```dart
class ActivityRecord {
  // existing fields...
  final double? elevationGainM;
  final int? laps;
  final double? averageHeartRate;
  final double? maxHeartRate;
  final int? avgStrokeRate;
  final int? setCount;
  final int? repCount;
}
```

### 3.5 Update Calorie Calculation
**File:** `lib/penyedia/penyedia_aktivitas.dart`

Tambah MET values untuk aktivitas baru:

```dart
int _calcCaloriesForSession(String type, int seconds, double distanceKm) {
  final lower = type.toLowerCase();

  if (lower.contains('berenang') || lower.contains('swim')) met = 8.0;
  else if (lower.contains('hiking')) met = 6.0;
  else if (lower.contains('gym') || lower.contains('workout')) met = 5.0;
  else if (lower.contains('yoga')) met = 2.5;
  else if (lower.contains('rowing')) met = 7.0;
  else if (lower.contains('badminton')) met = 5.5;
  // ... existing activities
}
```

---

## FASE 4: Food Scan dengan Fine-tuning & Continual Learning

### 4.1 Update FoodLog Model
**File:** `lib/inti/model/catatan_aktivitas.dart`

Tambah field photo:

```dart
class FoodLog {
  // existing fields...
  final String? photoUrl;
  final String? foodImageHash;
  final int? quantity; // Number of items detected (e.g., 2 eggs)
  final List<String>? detectedIngredients;

  FoodLog({
    // ... existing required fields ...
    this.photoUrl,
    this.foodImageHash,
    this.quantity,
    this.detectedIngredients,
  });
}
```

### 4.2 Update Database Schema
**File:** `supabase/schema.sql` (update)

```sql
ALTER TABLE food_logs ADD COLUMN photo_url TEXT;
ALTER TABLE food_logs ADD COLUMN food_image_hash TEXT;
ALTER TABLE food_logs ADD COLUMN quantity INTEGER DEFAULT 1;

-- Dataset table for continual learning
CREATE TABLE food_images_dataset (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id),
  image_url TEXT NOT NULL,
  image_hash TEXT NOT NULL,
  detected_food_name TEXT NOT NULL,
  confirmed_food_name TEXT,
  calories INTEGER,
  protein FLOAT,
  carbs FLOAT,
  fat FLOAT,
  sugar_grams FLOAT,
  is_verified BOOLEAN DEFAULT false,
  confidence_score FLOAT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Table for food detection logs (continual learning)
CREATE TABLE food_detection_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id),
  image_url TEXT NOT NULL,
  ai_prediction JSONB NOT NULL,
  user_correction JSONB,
  is_confirmed BOOLEAN DEFAULT false,
  quantity INTEGER,
  detected_items JSONB, -- Array of detected food items with quantities
  created_at TIMESTAMPTZ DEFAULT NOW()
);
```

### 4.3 Update Food Scan Screen
**File:** `lib/layar/layar_pindai_makanan.dart`

Tambah functionality:
1. Simpan foto ke Supabase storage
2. Generate image hash untuk deduplication
3. Tampilkan hasil deteksi kuantitas
4. Support continual learning feedback

```dart
class FoodScanScreen extends StatefulWidget {
  // Add photo upload method
  Future<String?> _uploadFoodImage(XFile image) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return null;

    final hash = await _generateImageHash(image);
    final path = 'foods/${user.id}/${hash}.jpg';

    await Supabase.instance.client.storage
      .from('food-images')
      .upload(path, File(image.path));

    return Supabase.instance.client.storage
      .from('food-images')
      .getPublicUrl(path);
  }

  // Add quantity detection
  Future<int> _detectQuantity(String foodName, List<String> detectedItems) async {
    // Parse detected items for quantities
    // "2 telur", "3 potong ayam", dll
  }
}
```

### 4.4 Continual Learning Service
**File:** `lib/inti/layanan/layanan_continual_learning.dart` (new)

Implementasi continual learning system:

```dart
class ContinualLearningService {
  // Simpan hasil scan ke dataset
  Future<void> saveToDataset({
    required String imageUrl,
    required String foodName,
    required int calories,
    required Map<String, dynamic> nutrition,
    required bool isConfirmed,
    required double confidence,
  }) async {
    // 1. Upload ke food_images_dataset
    // 2. Tag untuk training batch
    // 3. Update confidence score berdasarkan konfirmasi user
  }

  // Batch training trigger
  Future<void> triggerTrainingBatch() async {
    // Kirim ke backend ML untuk retraining
    // Update model YOLO dengan dataset baru
  }

  // Analyze detection accuracy
  Future<Map<String, double>> getAccuracyMetrics() async {
    // Hitung precision/recall per kategori makanan
  }
}
```

### 4.5 Update FoodItem Model
**File:** `lib/inti/model/model.dart`

Tambah field untuk display quantity:

```dart
class FoodItem {
  // ... existing fields ...
  final int quantity; // Detected quantity
  final List<DetectedFoodComponent> components; // For composite foods

  String get displayName {
    if (quantity > 1) {
      return '$quantity x $name';
    }
    return name;
  }
}

class DetectedFoodComponent {
  final String name;
  final int quantity;
  final int calories;
}
```

### 4.6 Database Migration
**File:** `supabase/migrations/001_add_food_photo_support.sql`

```sql
-- Add photo support to food_logs
ALTER TABLE food_logs ADD COLUMN IF NOT EXISTS photo_url TEXT;
ALTER TABLE food_logs ADD COLUMN IF NOT EXISTS food_image_hash TEXT;
ALTER TABLE food_logs ADD COLUMN IF NOT EXISTS quantity INTEGER DEFAULT 1;

-- Create food images dataset table
CREATE TABLE IF NOT EXISTS food_images_dataset (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  image_url TEXT NOT NULL,
  image_hash TEXT NOT NULL UNIQUE,
  food_name TEXT NOT NULL,
  calories INTEGER,
  protein FLOAT,
  carbs FLOAT,
  fat FLOAT,
  sugar_grams FLOAT,
  fiber FLOAT,
  quantity INTEGER DEFAULT 1,
  is_verified BOOLEAN DEFAULT false,
  confirm_count INTEGER DEFAULT 0,
  scan_count INTEGER DEFAULT 1,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create index for faster searches
CREATE INDEX IF NOT EXISTS idx_food_images_food_name ON food_images_dataset(food_name);
CREATE INDEX IF NOT EXISTS idx_food_images_hash ON food_images_dataset(image_hash);

-- Enable RLS
ALTER TABLE food_images_dataset ENABLE ROW LEVEL SECURITY;

-- RLS policies
CREATE POLICY "Users can view all verified dataset entries" ON food_images_dataset
  FOR SELECT USING (is_verified = true OR auth.uid() = user_id);

CREATE POLICY "Users can insert their own entries" ON food_images_dataset
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own entries" ON food_images_dataset
  FOR UPDATE USING (auth.uid() = user_id);
```

---

## FASE 5: UI Updates

### 5.1 Update Step Counter Tab
**File:** `lib/layar/layar_aktivitas.dart` - `_StepCounterTab`

Tambah toggle untuk auto-tracking:

```dart
Widget _buildAutoTrackingToggle() {
  return SwitchListTile(
    title: Text('Tracking Otomatis'),
    subtitle: Text('Aktifkan penghitungan langkah tanpa buka app'),
    value: _autoTrackingEnabled,
    onChanged: (value) {
      setState(() => _autoTrackingEnabled = value);
      if (value) {
        PedometerBackgroundService.startContinuousTracking();
      } else {
        PedometerBackgroundService.stopContinuousTracking();
      }
    },
  );
}
```

### 5.2 Activity Type Selector Enhancement
Tambah grid selector untuk semua aktivitas:

```dart
Widget _buildActivityGrid() {
  return GridView.count(
    crossAxisCount: 3,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    children: JenisAktivitas.values.map((jenis) {
      return _ActivityCard(
        jenis: jenis,
        isSelected: _selectedJenis == jenis,
        onTap: () => setState(() => _selectedJenis = jenis),
      );
    }).toList(),
  );
}
```

### 5.3 Food Scan Result Enhancement
Tambah display foto dan quantity:

```dart
Widget _buildFoodResultCard() {
  return Card(
    child: Column(
      children: [
        // Food photo
        if (_imageFile != null)
          Image.file(File(_imageFile!.path)),

        // Food info with quantity
        Row(
          children: [
            Text(_result!.emoji, style: TextStyle(fontSize: 32)),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _result!.quantity > 1
                    ? '${_result!.quantity}x ${_result!.name}'
                    : _result!.name,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(_result!.serving),
              ],
            ),
          ],
        ),

        // Nutrition info
        // ...
      ],
    ),
  );
}
```

---

## Timeline Implementasi

### Minggu 1: Step Counter Fixes
- [x] Accelerometer shake detection
- [x] GPS correlation validation
- [x] Multi-layer step validation
- [ ] Boot receiver integration
- [ ] Persistent notification

### Minggu 2: Background Service
- [ ] Auto-start on boot
- [ ] Service persistence
- [ ] Notification updates
- [ ] Huawei-style UI

### Minggu 3: Activity Types
- [ ] New enum values
- [ ] MET calculations
- [ ] Activity-specific metrics
- [ ] UI grid selector

### Minggu 4: Food Scan Enhancement
- [ ] Photo upload
- [ ] Image hashing
- [ ] Quantity detection
- [ ] Continual learning service
- [ ] Database migrations

---

## Files to Modify

1. `lib/inti/layanan/layanan_pedometer_latar.dart` - Enhanced validation
2. `lib/inti/ml/validasi_konteks.dart` - GPS correlation
3. `lib/inti/ml/detektor_aktivitas_ml.dart` - Accelerometer analysis
4. `lib/inti/layanan/konfigurasi_layanan_latar.dart` - Foreground types
5. `lib/main.dart` - Service initialization
6. `lib/layar/layar_aktivitas.dart` - New activity types + UI
7. `lib/layar/layar_pindai_makanan.dart` - Photo support
8. `lib/inti/model/catatan_aktivitas.dart` - FoodLog with photo
9. `lib/inti/model/model.dart` - FoodItem with quantity
10. `supabase/migrations/001_add_food_photo_support.sql` - New tables

---

## Dependencies Needed

Pastikan packages berikut sudah ada di pubspec.yaml:
- `pedometer: ^4.0.1`
- `flutter_background_service: ^5.0.5`
- `permission_handler: ^11.3.0`
- `sensors_plus: ^4.0.2` (untuk accelerometer)
- `crypto: ^3.0.3` (untuk image hashing)
