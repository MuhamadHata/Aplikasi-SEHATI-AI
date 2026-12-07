# 🗺️ Overpass API Integration - Route Recommendations

## ✅ Status: COMPLETED & READY TO TEST

Integrasi Overpass API (OpenStreetMap) untuk mendeteksi tempat olahraga di sekitar user telah selesai dan siap digunakan!

---

## 🎯 Fitur yang Diimplementasikan

### 1. **Deteksi Tempat Olahraga Real-time**
- ✅ Menggunakan **Overpass API** (OpenStreetMap) - **100% GRATIS**
- ✅ Tidak perlu API key atau billing
- ✅ Mendeteksi tempat olahraga dalam radius 5km dari lokasi user
- ✅ Mendukung berbagai jenis aktivitas:
  - 🏃 **Lari**: Stadium, track, sports centre, park, lapangan
  - 🏔️ **Trail Running**: Hiking paths, nature reserves, trails
  - 🚴 **Bersepeda**: Cycleway, parks, cycling tracks
  - ⛰️ **Trail Cycling**: Mountain bike paths, off-road trails

### 2. **Informasi Tempat yang Ditampilkan**
- ✅ Nama tempat (dari OSM tags)
- ✅ Jenis tempat (Stadium, Taman, Jalur Sepeda, dll)
- ✅ Jarak dari lokasi user (meter/km)
- ✅ Estimasi waktu tempuh (jalan kaki/bersepeda)
- ✅ Rating sintetis (berdasarkan fasilitas OSM)
- ✅ Info tambahan: permukaan, lampu, akses publik, biaya

### 3. **UI/UX Implementation**
- ✅ Bottom sheet dengan loading indicator
- ✅ List tempat terdekat (sorted by distance)
- ✅ Card design dengan info lengkap
- ✅ Tap card untuk navigate ke lokasi di map
- ✅ Empty state jika tidak ada tempat ditemukan

---

## 📁 File yang Dibuat/Dimodifikasi

### 1. **`lib/inti/layanan/layanan_places_api.dart`** (NEW)
Service untuk integrasi Overpass API:

```dart
class PlacesApiService {
  // Mencari tempat olahraga di sekitar user
  Future<List<SportPlace>> findNearbyPlaces({
    required LatLng location,
    required String activityType,
    int radius = 5000,
  })
  
  // Build Overpass QL query berdasarkan jenis aktivitas
  String _buildOverpassQuery(...)
  
  // Parse OSM element menjadi SportPlace
  SportPlace? _parseElement(...)
  
  // Calculate distance menggunakan Haversine formula
  double _calculateDistance(...)
  
  // Generate synthetic rating dari OSM tags
  double _calculateSyntheticRating(...)
}

class SportPlace {
  final String placeId;
  final String name;
  final String address;
  final LatLng location;
  final double rating;
  final double distance;
  final Map<String, dynamic>? osmTags;
  
  // Helper methods
  String get formattedDistance;
  int get estimatedWalkingMinutes;
  int get estimatedCyclingMinutes;
  bool isSuitableFor(String activityType);
  String? get additionalInfo;
}
```

### 2. **`lib/layar/layar_aktivitas.dart`** (MODIFIED)
Menambahkan fungsi `_showRouteRecommendations()`:

```dart
void _showRouteRecommendations(BuildContext context) async {
  // 1. Show loading dialog
  // 2. Fetch nearby places from Overpass API
  // 3. Show results in bottom sheet
  // 4. Handle empty state
}

void _navigateToPlace(SportPlace place) {
  // Center map to place location
  // Show snackbar with place info
}
```

Widget baru:
```dart
class _PlaceRecommendationCard extends StatelessWidget {
  // Card untuk menampilkan info tempat olahraga
  // - Nama, rating, jarak, estimasi waktu
  // - Tap untuk navigate ke lokasi
}
```

---

## 🔧 Dependencies yang Digunakan

Semua dependencies sudah ada di `pubspec.yaml`:

```yaml
dependencies:
  http: ^1.2.1        # ✅ Untuk HTTP request ke Overpass API
  latlong2: ^0.9.1    # ✅ Untuk GPS coordinates
  geolocator: ^13.0.1 # ✅ Untuk mendapatkan lokasi user
  flutter_map: ^8.2.0 # ✅ Untuk menampilkan map
```

**Tidak perlu install package tambahan!**

---

## 🚀 Cara Menggunakan

### 1. **User Flow**
1. User membuka tab **Aktivitas**
2. GPS tracking screen langsung muncul (fullscreen map)
3. User menekan tombol **"Tambah Rute"** (kanan bawah)
4. Loading dialog muncul: "Mencari tempat olahraga di sekitar Anda..."
5. Bottom sheet muncul dengan list tempat terdekat
6. User tap salah satu tempat → map center ke lokasi tersebut

### 2. **Trigger Route Recommendations**
Tombol "Tambah Rute" ada di bottom control bar:

```dart
_RouteButton(
  onTap: () {
    _showRouteRecommendations(context);
  },
)
```

### 3. **Testing**
```bash
# Run app di device/emulator dengan GPS enabled
flutter run

# Pastikan:
# 1. Location permission granted
# 2. GPS/Location service enabled
# 3. Internet connection active (untuk Overpass API)
```

---

## 🌐 Overpass API Details

### Endpoint
```
https://overpass-api.de/api/interpreter
```

### Query Format (Overpass QL)
```overpass
[out:json][timeout:15];
(
  node["leisure"="stadium"](around:5000,lat,lng);
  way["leisure"="stadium"](around:5000,lat,lng);
  node["leisure"="park"](around:5000,lat,lng);
  way["leisure"="park"](around:5000,lat,lng);
  ...
);
out center tags;
```

### OSM Tags yang Digunakan

#### Untuk Lari/Running:
- `leisure=stadium` - Stadium
- `leisure=track` - Lintasan atletik
- `leisure=sports_centre` - Pusat olahraga
- `leisure=park` - Taman
- `leisure=pitch` - Lapangan

#### Untuk Bersepeda/Cycling:
- `highway=cycleway` - Jalur sepeda
- `leisure=park` - Taman
- `leisure=track` + `sport=cycling` - Track sepeda

#### Untuk Trail:
- `highway=path` - Jalur jalan kaki
- `route=hiking` - Rute hiking
- `leisure=nature_reserve` - Cagar alam

### Synthetic Rating Calculation
Rating dihitung dari OSM tags (0-5 stars):

```dart
double rating = 3.5; // Base rating

if (tags['name'] != null) rating += 0.3;        // Ada nama
if (tags['surface'] != null) rating += 0.2;     // Info permukaan
if (tags['lit'] == 'yes') rating += 0.3;        // Ada lampu
if (tags['access'] == 'public') rating += 0.2;  // Akses publik
if (tags['wheelchair'] == 'yes') rating += 0.2; // Wheelchair accessible
if (tags['toilets'] == 'yes') rating += 0.2;    // Ada toilet

return min(rating, 5.0);
```

---

## 📊 Response Example

### Overpass API Response:
```json
{
  "elements": [
    {
      "type": "way",
      "id": 123456789,
      "center": {
        "lat": -6.2088,
        "lon": 106.8456
      },
      "tags": {
        "name": "Gelora Bung Karno",
        "leisure": "stadium",
        "sport": "athletics",
        "surface": "grass",
        "lit": "yes",
        "access": "public",
        "capacity": "88000"
      }
    }
  ]
}
```

### Parsed SportPlace:
```dart
SportPlace(
  placeId: "123456789",
  name: "Gelora Bung Karno",
  address: "Stadium",
  location: LatLng(-6.2088, 106.8456),
  rating: 4.5,
  distance: 1234.5, // meters
  types: ["Stadium"],
  osmTags: {...},
)
```

---

## ⚠️ Error Handling

### 1. **No Internet Connection**
```dart
try {
  final places = await placesService.findNearbyPlaces(...);
} catch (e) {
  debugPrint('❌ Error: $e');
  return []; // Return empty list
}
```

### 2. **Timeout (15 seconds)**
```dart
final response = await http.post(...)
  .timeout(const Duration(seconds: 15));
```

### 3. **No Results Found**
```dart
if (places.isEmpty) {
  // Show empty state UI
  Icon(Icons.search_off_rounded)
  Text('Tidak ada tempat ditemukan')
  Text('Coba perluas radius pencarian')
}
```

### 4. **Location Permission Denied**
```dart
LocationPermission perm = await Geolocator.checkPermission();
if (perm == LocationPermission.denied) {
  perm = await Geolocator.requestPermission();
}
```

---

## 🎨 UI Components

### 1. **Loading Dialog**
```dart
showDialog(
  context: context,
  barrierDismissible: false,
  builder: (_) => Center(
    child: Card(
      child: Column(
        children: [
          CircularProgressIndicator(),
          Text('Mencari tempat olahraga di sekitar Anda...'),
        ],
      ),
    ),
  ),
);
```

### 2. **Bottom Sheet**
```dart
showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  builder: (context) => Container(
    height: MediaQuery.of(context).size.height * 0.7,
    child: Column(
      children: [
        // Header
        Text('Tempat Olahraga Terdekat'),
        Text('${places.length} tempat ditemukan'),
        
        // List
        ListView.builder(
          itemCount: places.length,
          itemBuilder: (context, index) {
            return _PlaceRecommendationCard(
              place: places[index],
              onTap: () => _navigateToPlace(places[index]),
            );
          },
        ),
      ],
    ),
  ),
);
```

### 3. **Place Card**
```dart
Container(
  padding: EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: isDark ? Color(0xFF334155) : Color(0xFFF1F5F9),
    borderRadius: BorderRadius.circular(16),
  ),
  child: Column(
    children: [
      // Name + Rating
      Row(
        children: [
          Text(place.name),
          Container(
            child: Row(
              children: [
                Icon(Icons.star_rounded),
                Text(place.rating.toStringAsFixed(1)),
              ],
            ),
          ),
        ],
      ),
      
      // Address
      Text(place.address),
      
      // Distance + Time + Reviews
      Row(
        children: [
          Icon(Icons.straighten_rounded),
          Text(place.formattedDistance),
          Icon(Icons.access_time_rounded),
          Text('~${estimatedTime} min'),
        ],
      ),
    ],
  ),
)
```

---

## 🧪 Testing Checklist

### ✅ Pre-Testing
- [ ] Location permission granted
- [ ] GPS/Location service enabled
- [ ] Internet connection active
- [ ] Device/emulator has GPS capability

### ✅ Functional Testing
- [ ] Tap "Tambah Rute" button
- [ ] Loading dialog appears
- [ ] Bottom sheet shows with places list
- [ ] Places sorted by distance
- [ ] Tap place card → map centers to location
- [ ] Snackbar shows place info
- [ ] Empty state shows when no results

### ✅ Edge Cases
- [ ] No internet → empty list returned
- [ ] Timeout → empty list returned
- [ ] No GPS location → uses default Jakarta location
- [ ] No places found → empty state UI shown

---

## 🔮 Future Enhancements

### 1. **Caching**
```dart
// Cache results untuk mengurangi API calls
final _cache = <String, List<SportPlace>>{};

Future<List<SportPlace>> findNearbyPlaces(...) async {
  final cacheKey = '${location.latitude},${location.longitude},$activityType';
  
  if (_cache.containsKey(cacheKey)) {
    return _cache[cacheKey]!;
  }
  
  final places = await _fetchFromAPI(...);
  _cache[cacheKey] = places;
  
  return places;
}
```

### 2. **Route Generation**
```dart
// Generate route dari user location ke place
void _generateRouteTo(SportPlace place) {
  final route = await _routingService.getRoute(
    from: _currentPos,
    to: place.location,
  );
  
  _mapController.fitBounds(route.bounds);
  _drawRouteOnMap(route.polyline);
}
```

### 3. **Favorites**
```dart
// Save favorite places
class FavoritePlacesService {
  Future<void> saveFavorite(SportPlace place);
  Future<List<SportPlace>> getFavorites();
  Future<void> removeFavorite(String placeId);
}
```

### 4. **Filters**
```dart
// Filter by distance, rating, type
List<SportPlace> filterPlaces({
  double? maxDistance,
  double? minRating,
  List<String>? types,
}) {
  return places.where((place) {
    if (maxDistance != null && place.distance > maxDistance) return false;
    if (minRating != null && place.rating < minRating) return false;
    if (types != null && !types.any((t) => place.types.contains(t))) return false;
    return true;
  }).toList();
}
```

---

## 📚 References

- **Overpass API**: https://overpass-api.de/
- **Overpass QL**: https://wiki.openstreetmap.org/wiki/Overpass_API/Language_Guide
- **OSM Tags**: https://wiki.openstreetmap.org/wiki/Map_features
- **Haversine Formula**: https://en.wikipedia.org/wiki/Haversine_formula

---

## ✅ Summary

### ✨ Keunggulan Overpass API:
1. **100% GRATIS** - Tidak perlu API key atau billing
2. **Data Real** - Dari OpenStreetMap (community-driven)
3. **Lengkap** - Banyak jenis tempat olahraga
4. **Fleksibel** - Query bisa disesuaikan dengan kebutuhan
5. **No Limits** - Tidak ada quota atau rate limiting (fair use)

### 🎯 Next Steps:
1. ✅ Code sudah siap dan compile tanpa error
2. 🧪 **TEST** di device/emulator dengan GPS
3. 🐛 Fix bugs jika ada
4. 🎨 Polish UI/UX
5. 🚀 Deploy!

---

**Status**: ✅ READY TO TEST
**Last Updated**: 2026-05-20
**Author**: Kiro AI Assistant
