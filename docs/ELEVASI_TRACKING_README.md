# 🏔️ Sistem Tracking Elevasi Akurat untuk Trail Running & Cycling

## 📋 Overview

Implementasi sistem tracking elevasi yang akurat menggunakan **Sensor Fusion** (Kalman Filter) untuk menggabungkan data dari:
- 📡 **GPS** - Posisi & altitude
- 🌡️ **Barometer** - Tekanan atmosfer untuk elevasi presisi
- 📱 **Accelerometer** - Deteksi pola gerakan
- 🗺️ **DEM (Digital Elevation Model)** - Koreksi drift dengan data topografi

## 🎯 Fitur Utama

### 1. **Sensor Fusion dengan Kalman Filter**
- Smoothing GPS position untuk mengurangi noise
- Filter GPS jumps dan drift
- Kombinasi barometer + DEM untuk elevasi akurat
- Activity detection otomatis (walking/running/cycling)

### 2. **Tracking Elevasi Real-time**
- ⬆️ **Elevation Gain** - Total naik (meter)
- ⬇️ **Elevation Loss** - Total turun (meter)
- 📊 **Current Grade** - Kemiringan saat ini (%)
- 📏 **Current Altitude** - Ketinggian saat ini (meter)
- 🔝 **Max/Min Altitude** - Ketinggian tertinggi/terendah

### 3. **Visualisasi Data**
- **Compact Indicator** - Badge di atas peta menampilkan grade & altitude real-time
- **Elevation Stats Widget** - Panel lengkap dengan semua metrik elevasi
- **Elevation Profile Chart** - Grafik profil elevasi sepanjang rute

### 4. **Filtering GPS yang Akurat**
- ✅ Accuracy filter (reject GPS > 25m accuracy)
- ✅ Minimum distance threshold (3m untuk reduce drift)
- ✅ Maximum speed check (prevent GPS jumps)
- ✅ Kalman filter untuk smoothing
- ✅ Activity-based speed limits

## 🏗️ Arsitektur

```
┌─────────────────────────────────────────────────────────────┐
│                        SENSOR LAYER                          │
├─────────────────────────────────────────────────────────────┤
│  GPS          Barometer      Accelerometer      DEM API     │
│  (Position)   (Pressure)     (Movement)         (Elevation) │
└────────┬──────────┬──────────────┬──────────────┬───────────┘
         │          │              │              │
         ▼          ▼              ▼              ▼
┌─────────────────────────────────────────────────────────────┐
│                    SENSOR FUSION LAYER                       │
│                    (Kalman Filter)                           │
├─────────────────────────────────────────────────────────────┤
│  • GPS Smoothing (Lat/Lon/Alt/Speed)                        │
│  • Barometer + DEM Fusion (Hybrid Elevation)                │
│  • Activity Detection (Accelerometer variance)               │
│  • GPS Jump Detection & Rejection                           │
└────────────────────────┬────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────┐
│                    PROCESSING LAYER                          │
├─────────────────────────────────────────────────────────────┤
│  • Distance Calculation                                      │
│  • Elevation Gain/Loss Accumulation                         │
│  • Grade Calculation                                         │
│  • Min/Max Altitude Tracking                                │
│  • Elevation Profile Building                               │
└────────────────────────┬────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────┐
│                      UI LAYER                                │
├─────────────────────────────────────────────────────────────┤
│  • Compact Elevation Indicator (Map Overlay)                │
│  • Elevation Stats Widget (Stats Panel)                     │
│  • Elevation Profile Chart (Graph)                          │
│  • Session Summary (with elevation data)                    │
└─────────────────────────────────────────────────────────────┘
```

## 📁 File Structure

```
lib/
├── inti/
│   ├── layanan/
│   │   ├── layanan_sensor_fusion.dart          # ⭐ NEW - Kalman Filter & Sensor Fusion
│   │   ├── layanan_elevasi_hibrid.dart         # ✅ Existing - Barometer + DEM fusion
│   │   ├── layanan_dem_opentopodata.dart       # ✅ Existing - DEM API client
│   │   └── layanan_gps_olahraga.dart           # ✅ Existing - GPS processing
│   └── model/
│       └── catatan_aktivitas.dart              # ✅ Updated - Added elevation fields
├── layar/
│   ├── layar_aktivitas.dart                    # ✅ Updated - Integrated elevation UI
│   └── widget_elevasi_tracking.dart            # ⭐ NEW - Elevation UI components
└── penyedia/
    └── penyedia_aktivitas.dart                 # ✅ Updated - Sensor fusion integration
```

## 🔧 Implementasi Detail

### 1. Sensor Fusion Service

**File:** `lib/inti/layanan/layanan_sensor_fusion.dart`

```dart
// Kalman Filter untuk smoothing GPS
class KalmanFilter {
  double _x = 0;  // state estimate
  double _p = 1;  // estimate error covariance
  final double _q; // process noise
  final double _r; // measurement noise
  
  double update(double measurement) {
    // Prediction
    _p = _p + _q;
    
    // Update
    final k = _p / (_p + _r); // Kalman gain
    _x = _x + k * (measurement - _x);
    _p = (1 - k) * _p;
    
    return _x;
  }
}
```

**Features:**
- 4 Kalman filters: Latitude, Longitude, Altitude, Speed
- Accelerometer monitoring untuk activity detection
- GPS jump detection berdasarkan speed
- Integration dengan HybridElevationFusion

### 2. Activity Provider Integration

**File:** `lib/penyedia/penyedia_aktivitas.dart`

**New State Variables:**
```dart
// Elevation & Sensor Fusion
SensorFusionService? _sensorFusion;
double _activeElevationGain = 0.0;
double _activeElevationLoss = 0.0;
double _currentGrade = 0.0;
double _currentAltitude = 0.0;
double _maxAltitude = 0.0;
double _minAltitude = double.infinity;
List<double> _elevationProfile = [];
ActivityType _detectedActivity = ActivityType.unknown;
```

**Tracking Flow:**
```dart
void startTracking(String type) {
  // Initialize sensor fusion
  _sensorFusion = SensorFusionService(
    elevationFusion: HybridElevationFusion(),
  );
  _sensorFusion!.startAccelerometerMonitoring();
  
  // GPS stream dengan sensor fusion processing
  _posSubscription = Geolocator.getPositionStream(...).listen((pos) {
    final result = _sensorFusion!.processPosition(pos);
    if (result != null) {
      // Update elevation data
      _activeElevationGain = result.elevationGain;
      _currentGrade = result.currentGrade;
      // ... update UI
    }
  });
}
```

### 3. UI Components

**File:** `lib/layar/widget_elevasi_tracking.dart`

**Components:**

1. **ElevationStatsWidget** - Panel stats lengkap
   - Elevation gain/loss
   - Current grade & altitude
   - Min/max altitude
   - Elevation mode indicator

2. **ElevationProfileChart** - Grafik elevasi
   - Line chart dengan fl_chart
   - Gradient fill
   - Interactive tooltip
   - Distance markers

3. **CompactElevationIndicator** - Badge overlay
   - Grade dengan icon (up/down/flat)
   - Current altitude
   - Color-coded grade

## 📊 Data Flow

### GPS Position Processing

```
Raw GPS Position
    ↓
[Accuracy Check] → Reject if > 25m
    ↓
[Kalman Filter] → Smooth Lat/Lon/Alt/Speed
    ↓
[Distance Check] → Reject if < 3m (drift)
    ↓
[Speed Check] → Reject if unrealistic
    ↓
[Elevation Fusion] → Barometer + DEM + GPS
    ↓
[Accumulation] → Update gain/loss/grade
    ↓
[UI Update] → Notify listeners
```

### Elevation Calculation

```
GPS Altitude (noisy)
    ↓
Kalman Filter → Smoothed GPS Alt
    ↓
Barometer Reading → Relative elevation change
    ↓
DEM Lookup (every 45s or 380m) → Absolute reference
    ↓
Hybrid Fusion → Corrected elevation
    ↓
Threshold Filter (±1.5m) → Gain/Loss accumulation
```

## 🎨 UI Integration

### GPS Tracking Screen

**Compact Indicator (Map Overlay):**
```dart
if (widget.activityType.toLowerCase().contains('trail'))
  Positioned(
    top: 10, right: 10,
    child: CompactElevationIndicator(
      currentGrade: provider.currentGrade,
      currentAltitude: provider.currentAltitude,
      isDark: isDark,
    ),
  ),
```

**Stats Panel:**
```dart
if (widget.activityType.toLowerCase().contains('trail')) ...[
  ElevationStatsWidget(...),
  ElevationProfileChart(...),
],
```

**Session Summary:**
```dart
if (isTrail && elevGain > 0) ...[
  _ResultRow('Elevasi Naik', '${elevGain.toStringAsFixed(0)} m'),
  _ResultRow('Elevasi Turun', '${elevLoss.toStringAsFixed(0)} m'),
  _ResultRow('Max Altitude', '${maxAltitude.toStringAsFixed(0)} m'),
],
```

## 🔬 Algoritma & Threshold

### GPS Filtering
- **Accuracy threshold:** 25m (reject worse)
- **Minimum distance:** 3m (reduce drift)
- **Maximum speed:** 
  - Running: 40 km/h
  - Cycling: 80 km/h
  - Walking: 15 km/h

### Kalman Filter Parameters
- **Process noise (Q):**
  - Position: 0.0001
  - Altitude: 0.01
  - Speed: 0.1
- **Measurement noise (R):**
  - Position: 0.05
  - Altitude: 0.5
  - Speed: 0.3

### Elevation Accumulation
- **Gain threshold:** +1.5m (filter noise)
- **Loss threshold:** -1.5m (filter noise)
- **Grade clamp:** ±30% (realistic limits)

### DEM Refresh
- **Time interval:** 45 seconds
- **Distance interval:** 380 meters
- **Datasets:** nasa-dem → srtm90m → aster30m (fallback)

## 🚀 Usage

### 1. Install Dependencies

```bash
flutter pub get
```

**Required packages:**
- `sensors_plus: ^6.0.1` - Accelerometer
- `fl_chart: ^0.69.0` - Charts
- `geolocator: ^13.0.1` - GPS
- `environment_sensors: ^0.3.0` - Barometer

### 2. Permissions

**Android** (`android/app/src/main/AndroidManifest.xml`):
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACTIVITY_RECOGNITION" />
<uses-permission android:name="android.permission.HIGH_SAMPLING_RATE_SENSORS" />
```

**iOS** (`ios/Runner/Info.plist`):
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Kami memerlukan akses lokasi untuk tracking aktivitas</string>
<key>NSMotionUsageDescription</key>
<string>Kami memerlukan akses sensor untuk deteksi aktivitas</string>
```

### 3. Start Tracking

```dart
// User memilih "Trail Running" atau "Trail Cycling"
context.read<ActivityProvider>().startTracking('Lari Trail');

// Sensor fusion otomatis aktif
// Elevation tracking dimulai
// UI menampilkan data real-time
```

## 📈 Performance

### Memory Usage
- Kalman filters: ~200 bytes
- Elevation profile: ~40 bytes per sample (50m interval)
- Total overhead: < 1 MB untuk sesi 10km

### CPU Usage
- Kalman filter: O(1) per GPS fix
- Activity detection: O(n) dengan n=20 samples
- DEM lookup: Async, tidak blocking UI

### Battery Impact
- GPS: High (unavoidable untuk tracking)
- Accelerometer: Low (20 Hz sampling)
- Barometer: Very Low (passive reading)
- **Estimated:** +5-10% battery drain vs GPS-only

## 🐛 Troubleshooting

### GPS Jumps Masih Terjadi
- Periksa `_maxSpeedKmh()` threshold
- Adjust Kalman filter measurement noise (R)
- Increase minimum distance threshold

### Elevasi Tidak Akurat
- Pastikan barometer tersedia (cek `environment_sensors`)
- Verify DEM API response (check logs)
- Adjust elevation gain/loss threshold

### Activity Detection Salah
- Tune accelerometer variance thresholds
- Increase window size untuk smoothing
- Manual override dengan activity type selection

## 🔮 Future Improvements

1. **Machine Learning Activity Detection**
   - Train model dengan TensorFlow Lite
   - Lebih akurat dari variance-based

2. **Offline DEM Cache**
   - Download DEM tiles untuk area populer
   - Reduce API calls & latency

3. **Heart Rate Integration**
   - Combine dengan wearable data
   - Adjust calorie calculation dengan HR

4. **Route Matching**
   - Snap GPS ke known trails
   - Improve accuracy di area dengan GPS drift

5. **Segment Detection**
   - Auto-detect climbs/descents
   - Provide segment-specific stats

## 📚 References

- [Kalman Filter Explained](https://www.kalmanfilter.net/)
- [GPS Accuracy in Sports](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC6359375/)
- [Barometric Altitude](https://en.wikipedia.org/wiki/Pressure_altitude)
- [OpenTopoData API](https://www.opentopodata.org/)
- [Strava Engineering Blog](https://medium.com/strava-engineering)

## 👥 Credits

Implementasi ini terinspirasi dari:
- Strava's GPS processing pipeline
- Garmin's elevation algorithms
- Academic research on GPS accuracy in sports

---

**Status:** ✅ Production Ready  
**Version:** 1.0.0  
**Last Updated:** 2026-05-20
