# Setup Google Places API - Deteksi Tempat Olahraga

## Overview

Fitur "Tambah Rute" sekarang menggunakan Google Places API untuk mendeteksi tempat-tempat olahraga di sekitar user secara otomatis, seperti:
- 🏃 Lapangan olahraga untuk berlari
- 🚴 Jalur sepeda / taman kota
- 🏔️ Jalur hiking / trail
- 🏟️ Stadium / gelanggang olahraga
- 🌳 Taman kota yang cocok untuk aktivitas

## Step 1: Dapatkan Google Places API Key

### 1.1 Buka Google Cloud Console

1. Kunjungi: https://console.cloud.google.com/
2. Login dengan akun Google Anda
3. Buat project baru atau pilih project yang sudah ada

### 1.2 Enable Places API

1. Di sidebar, pilih **APIs & Services** → **Library**
2. Cari "**Places API**"
3. Klik **Enable**
4. Tunggu hingga API aktif

### 1.3 Create API Key

1. Di sidebar, pilih **APIs & Services** → **Credentials**
2. Klik **+ CREATE CREDENTIALS** → **API key**
3. Copy API key yang muncul
4. Klik **RESTRICT KEY** untuk keamanan

### 1.4 Restrict API Key (Penting!)

**Application restrictions:**
- Pilih **Android apps**
- Tambahkan package name: `com.sehati.ai` (atau sesuai package Anda)
- Tambahkan SHA-1 certificate fingerprint:
  ```bash
  # Debug certificate
  keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
  
  # Release certificate (jika sudah ada)
  keytool -list -v -keystore /path/to/your/keystore.jks -alias your-alias
  ```

**API restrictions:**
- Pilih **Restrict key**
- Centang:
  - ✅ Places API
  - ✅ Maps SDK for Android (optional, untuk map tiles)
  - ✅ Geocoding API (optional, untuk reverse geocoding)

### 1.5 Set Quota & Billing

**Important:** Places API memerlukan billing account aktif

1. Di sidebar, pilih **Billing**
2. Link billing account (credit card required)
3. Set budget alerts untuk menghindari biaya tak terduga

**Free Tier:**
- $200 kredit gratis per bulan
- Nearby Search: $32 per 1000 requests
- Place Details: $17 per 1000 requests
- Photos: $7 per 1000 requests

**Estimasi biaya untuk 1000 users/day:**
- Nearby Search: ~3000 requests/day = $3/day = $90/month
- Masih dalam free tier jika < 6250 requests/day

## Step 2: Konfigurasi API Key di Aplikasi

### 2.1 Edit File Service

Buka file: `lib/inti/layanan/layanan_places_api.dart`

Ganti baris ini:
```dart
static const String _apiKey = 'YOUR_GOOGLE_PLACES_API_KEY';
```

Dengan API key Anda:
```dart
static const String _apiKey = 'AIzaSyC...your-actual-key...xyz';
```

### 2.2 Secure API Key (Production)

**Jangan hardcode API key di production!**

Gunakan environment variables atau secure storage:

```dart
// Option 1: Environment variable (recommended)
static const String _apiKey = String.fromEnvironment(
  'GOOGLE_PLACES_API_KEY',
  defaultValue: '',
);

// Build dengan:
// flutter build apk --dart-define=GOOGLE_PLACES_API_KEY=your-key
```

```dart
// Option 2: Secure storage
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

static Future<String> _getApiKey() async {
  const storage = FlutterSecureStorage();
  return await storage.read(key: 'google_places_api_key') ?? '';
}
```

## Step 3: Testing

### 3.1 Test di Development

```bash
# Run aplikasi
flutter run

# Navigasi ke tab Aktivitas
# Tap tombol "Tambah Rute" (kanan bawah)
# Tunggu loading...
# Verifikasi tempat-tempat muncul
```

### 3.2 Test Scenarios

**Scenario 1: Lari**
- Pilih aktivitas: Lari
- Tap "Tambah Rute"
- Expected: Lapangan olahraga, stadium, taman

**Scenario 2: Bersepeda**
- Pilih aktivitas: Bersepeda
- Tap "Tambah Rute"
- Expected: Jalur sepeda, taman kota, area rekreasi

**Scenario 3: Trail Running**
- Pilih aktivitas: Lari Trail
- Tap "Tambah Rute"
- Expected: Jalur hiking, taman hutan, gunung

### 3.3 Debug Logs

Check console untuk debug info:
```
I/flutter: Searching for places near: -6.2088, 106.8456
I/flutter: Found 8 places for keyword: running track
I/flutter: Place: Gelora Bung Karno Stadium (1.2 km)
I/flutter: Place: Taman Suropati (2.5 km)
```

### 3.4 Error Handling

**Error: "REQUEST_DENIED"**
- API key tidak valid
- API belum di-enable
- Billing belum aktif

**Error: "ZERO_RESULTS"**
- Tidak ada tempat ditemukan di radius 5km
- Coba perluas radius atau ubah keyword

**Error: "OVER_QUERY_LIMIT"**
- Quota API habis
- Check billing & quota di console

## Step 4: Customization

### 4.1 Ubah Radius Pencarian

Edit di `layar_aktivitas.dart`:
```dart
final places = await placesService.findNearbyPlaces(
  location: _currentPos ?? _defaultCenter,
  activityType: widget.activityType,
  radius: 10000, // Ubah dari 5000 ke 10000 (10km)
);
```

### 4.2 Tambah Keyword Pencarian

Edit di `layanan_places_api.dart`:
```dart
List<String> _getKeywordsForActivity(String activityType) {
  final type = activityType.toLowerCase();
  
  if (type.contains('lari') || type.contains('run')) {
    return [
      'running track',
      'jogging track',
      'athletic field',
      'stadium',
      'sports complex',
      'park',
      'lapangan olahraga',
      'gelanggang olahraga',
      'taman kota',        // Tambah keyword baru
      'alun-alun',         // Tambah keyword baru
    ];
  }
  // ...
}
```

### 4.3 Filter Hasil

Tambah filter di `findNearbyPlaces()`:
```dart
// Filter by minimum rating
final filteredPlaces = sortedPlaces.where((place) {
  return place.rating >= 4.0; // Hanya rating 4.0+
}).toList();

// Filter by maximum distance
final nearbyPlaces = filteredPlaces.where((place) {
  return place.distance <= 3000; // Maksimal 3km
}).toList();
```

## Step 5: Advanced Features (Optional)

### 5.1 Show Place Photos

```dart
// Di _PlaceRecommendationCard, tambah:
if (place.photoReference != null)
  CachedNetworkImage(
    imageUrl: placesService.getPhotoUrl(place.photoReference!),
    height: 120,
    width: double.infinity,
    fit: BoxFit.cover,
  ),
```

### 5.2 Show Place Details

```dart
// Saat tap place card:
final details = await placesService.getPlaceDetails(place.placeId);
if (details != null) {
  // Show dialog dengan info lengkap:
  // - Opening hours
  // - Phone number
  // - Website
  // - Reviews
}
```

### 5.3 Generate Route to Place

```dart
// Gunakan Directions API untuk generate rute
// https://developers.google.com/maps/documentation/directions/start

Future<List<LatLng>> getDirections(LatLng origin, LatLng destination) async {
  final url = 'https://maps.googleapis.com/maps/api/directions/json?'
      'origin=${origin.latitude},${origin.longitude}&'
      'destination=${destination.latitude},${destination.longitude}&'
      'mode=walking&' // atau 'bicycling'
      'key=$_apiKey';
  
  // Parse response dan extract polyline
  // Decode polyline menjadi List<LatLng>
}
```

## Troubleshooting

### Issue 1: "Tidak ada tempat ditemukan"

**Penyebab:**
- Lokasi user di area yang tidak ada tempat olahraga
- Keyword terlalu spesifik
- Radius terlalu kecil

**Solusi:**
- Perluas radius pencarian (5km → 10km)
- Tambah keyword yang lebih umum (e.g., "park", "taman")
- Fallback ke rute default jika tidak ada hasil

### Issue 2: Loading terlalu lama

**Penyebab:**
- Multiple API calls untuk setiap keyword
- Network lambat

**Solusi:**
- Reduce jumlah keyword (max 3-4)
- Implement caching untuk hasil pencarian
- Show loading indicator yang informatif

### Issue 3: Biaya API terlalu tinggi

**Penyebab:**
- Terlalu banyak requests
- Tidak ada caching

**Solusi:**
- Implement caching dengan TTL 1 jam
- Batasi pencarian hanya saat user tap "Tambah Rute"
- Gunakan Autocomplete API (lebih murah) untuk search

## Best Practices

### 1. Caching

```dart
// Cache hasil pencarian
final _cache = <String, List<SportPlace>>{};
final _cacheExpiry = <String, DateTime>{};

Future<List<SportPlace>> findNearbyPlaces(...) async {
  final cacheKey = '${location.latitude},${location.longitude}_$activityType';
  
  // Check cache
  if (_cache.containsKey(cacheKey)) {
    final expiry = _cacheExpiry[cacheKey]!;
    if (DateTime.now().isBefore(expiry)) {
      return _cache[cacheKey]!;
    }
  }
  
  // Fetch from API
  final places = await _searchPlaces(...);
  
  // Save to cache (1 hour TTL)
  _cache[cacheKey] = places;
  _cacheExpiry[cacheKey] = DateTime.now().add(Duration(hours: 1));
  
  return places;
}
```

### 2. Error Handling

```dart
try {
  final places = await placesService.findNearbyPlaces(...);
  if (places.isEmpty) {
    // Show fallback UI
    _showNoPlacesFound();
  }
} catch (e) {
  // Show error message
  _showErrorDialog('Gagal mencari tempat: $e');
}
```

### 3. User Feedback

```dart
// Show informative loading
showDialog(
  context: context,
  builder: (_) => AlertDialog(
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text('Mencari lapangan olahraga...'),
        Text('Radius: 5 km', style: TextStyle(fontSize: 12)),
      ],
    ),
  ),
);
```

## Resources

- [Google Places API Documentation](https://developers.google.com/maps/documentation/places/web-service/overview)
- [Places API Pricing](https://developers.google.com/maps/billing-and-pricing/pricing#places)
- [API Key Best Practices](https://developers.google.com/maps/api-security-best-practices)
- [Flutter Google Maps Plugin](https://pub.dev/packages/google_maps_flutter)

## Support

Jika ada pertanyaan atau issue:
1. Check console logs untuk error details
2. Verify API key di Google Cloud Console
3. Check billing & quota
4. Test dengan Postman/curl untuk isolate issue

## Next Steps

- [ ] Setup Google Places API key
- [ ] Test pencarian tempat
- [ ] Implement caching
- [ ] Add place photos
- [ ] Generate route to place
- [ ] Add favorites feature
- [ ] Implement offline mode dengan saved places
