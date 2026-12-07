# Tips & Best Practices - GPS Tracking UI

## Optimasi Performa

### 1. Map Rendering

**Gunakan Placeholder saat GPS belum siap:**
```dart
// Good: Menampilkan placeholder hingga GPS aktif
_currentPos != null
  ? fm.FlutterMap(...)
  : MapPlaceholder(...)

// Bad: Menampilkan loading spinner
_currentPos != null
  ? fm.FlutterMap(...)
  : CircularProgressIndicator()
```

**Alasan:** Placeholder dengan CustomPaint lebih ringan dan memberikan visual feedback yang lebih baik.

### 2. Gradient Overlay

**Gunakan opacity yang tepat:**
```dart
// Good: Opacity 95% untuk readability
Colors.transparent,
const Color(0xFF0F172A).withValues(alpha: 0.95),

// Bad: Opacity 100% (terlalu gelap)
Colors.transparent,
const Color(0xFF0F172A),
```

**Alasan:** Opacity 95% memberikan keseimbangan antara readability UI dan visibility peta.

### 3. Stats Update Frequency

**Batasi update frequency:**
```dart
// Good: Update setiap 1 detik
Timer.periodic(Duration(seconds: 1), (timer) {
  // Update stats
});

// Bad: Update setiap frame
// Akan menyebabkan lag dan battery drain
```

## UI/UX Best Practices

### 1. Button Size & Spacing

**Minimum touch target: 48x48 dp**
```dart
// Good: 62px dan 72px (lebih dari minimum)
Container(
  width: 62,
  height: 62,
  // ...
)

// Bad: Terlalu kecil
Container(
  width: 32,
  height: 32,
  // ...
)
```

### 2. Visual Hierarchy

**Prioritas tombol:**
1. **Start/Stop (Tengah):** Paling besar (72px) dengan shadow kuat
2. **Activity & Route (Samping):** Lebih kecil (62px) dengan shadow subtle

**Warna:**
- **Primary action (Start):** Hijau terang dengan gradient
- **Destructive action (Stop):** Merah dengan gradient
- **Secondary actions:** Abu-abu dengan border

### 3. Feedback Visual

**Selalu berikan feedback:**
```dart
// Good: Animasi saat tap
GestureDetector(
  onTap: () {
    // Haptic feedback
    HapticFeedback.mediumImpact();
    // Action
  },
  child: AnimatedContainer(
    duration: Duration(milliseconds: 150),
    // ...
  ),
)
```

### 4. Loading States

**Gunakan dialog untuk operasi async:**
```dart
// Good: Dialog dengan message
showDialog(
  context: context,
  barrierDismissible: false,
  builder: (_) => PopScope(
    canPop: false,
    child: Center(
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Menyimpan aktivitas...'),
            ],
          ),
        ),
      ),
    ),
  ),
);
```

## Accessibility

### 1. Semantic Labels

```dart
// Good: Tambahkan semantic labels
Semantics(
  label: 'Mulai tracking aktivitas',
  button: true,
  child: _StartStopButton(...),
)
```

### 2. Contrast Ratio

**Minimum contrast ratio: 4.5:1 untuk text**

Kombinasi yang baik:
- White text (#FFFFFF) on dark background (#0F172A) ✓
- Primary (#10B981) on dark background (#0F172A) ✓
- Muted text (#64748B) on dark background (#0F172A) ✓

### 3. Touch Target Size

**Minimum: 48x48 dp (Android) / 44x44 pt (iOS)**

Implementasi:
- Activity button: 62x62 px ✓
- Start/Stop button: 72x72 px ✓
- Route button: 62x62 px ✓

## Battery Optimization

### 1. GPS Accuracy

**Gunakan accuracy yang sesuai:**
```dart
// Good: High accuracy untuk tracking
LocationSettings(
  accuracy: LocationAccuracy.high,
  distanceFilter: 10, // Update setiap 10 meter
)

// Bad: Best accuracy (battery drain)
LocationSettings(
  accuracy: LocationAccuracy.bestForNavigation,
  distanceFilter: 0, // Update setiap perubahan
)
```

### 2. Map Tile Caching

**Enable caching untuk tile yang sering diakses:**
```dart
fm.TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'com.sehati.ai.activity',
  // Tile akan di-cache otomatis oleh flutter_map
)
```

### 3. Background Service

**Hentikan service saat tidak diperlukan:**
```dart
// Good: Stop service saat tracking selesai
await BackgroundServiceConfig.stopService();

// Bad: Membiarkan service berjalan
// Akan drain battery
```

## Error Handling

### 1. GPS Permission

**Handle semua kasus permission:**
```dart
LocationPermission perm = await Geolocator.checkPermission();

if (perm == LocationPermission.denied) {
  perm = await Geolocator.requestPermission();
}

if (perm == LocationPermission.deniedForever) {
  // Show dialog untuk buka settings
  _showOpenSettingsDialog();
  return;
}

if (perm == LocationPermission.denied) {
  // Show error message
  _showPermissionDeniedError();
  return;
}
```

### 2. GPS Service Disabled

**Check service status:**
```dart
bool svcEnabled = await Geolocator.isLocationServiceEnabled();

if (!svcEnabled) {
  setState(() {
    _locationError = 'Layanan lokasi dinonaktifkan.\nAktifkan GPS di pengaturan.';
  });
  return;
}
```

### 3. Network Error (Map Tiles)

**Fallback ke placeholder:**
```dart
// flutter_map akan otomatis handle error loading tiles
// Tile yang gagal akan menampilkan placeholder abu-abu
```

## Testing Checklist

### Functional Testing

- [ ] GPS placeholder muncul saat GPS belum aktif
- [ ] Peta real muncul saat GPS aktif
- [ ] Start button berfungsi
- [ ] Stop button berfungsi
- [ ] Stats update real-time
- [ ] Center location button berfungsi
- [ ] Summary dialog muncul setelah stop
- [ ] Data tersimpan dengan benar

### UI Testing

- [ ] Semua tombol memiliki touch target minimal 48x48
- [ ] Gradient overlay tidak terlalu gelap
- [ ] Text readable di semua kondisi
- [ ] Stats bar tidak overlap dengan peta controls
- [ ] Bottom control bar tidak tertutup keyboard
- [ ] Safe area handled dengan benar (notch, home indicator)

### Performance Testing

- [ ] Smooth scrolling/panning peta
- [ ] Tidak ada lag saat update stats
- [ ] Battery drain wajar (<10% per jam)
- [ ] Memory usage stabil
- [ ] Tidak ada memory leak

### Edge Cases

- [ ] GPS hilang saat tracking
- [ ] App di-background saat tracking
- [ ] Phone call saat tracking
- [ ] Low battery saat tracking
- [ ] Airplane mode saat tracking
- [ ] Permission revoked saat tracking

## Common Issues & Solutions

### Issue 1: Peta tidak muncul

**Penyebab:**
- GPS permission tidak granted
- GPS service disabled
- Network error (tidak bisa load tiles)

**Solusi:**
```dart
// Check permission
final status = await Permission.location.status;
if (!status.isGranted) {
  await Permission.location.request();
}

// Check service
bool enabled = await Geolocator.isLocationServiceEnabled();
if (!enabled) {
  // Show error message
}
```

### Issue 2: Stats tidak update

**Penyebab:**
- Timer tidak berjalan
- Provider tidak notify listeners

**Solusi:**
```dart
// Pastikan timer berjalan
_trackingTimer = Timer.periodic(Duration(seconds: 1), (timer) {
  _activeSeconds++;
  notifyListeners(); // PENTING!
});
```

### Issue 3: Bottom bar tertutup keyboard

**Penyebab:**
- Tidak menggunakan safe area

**Solusi:**
```dart
Container(
  padding: EdgeInsets.only(
    left: 40,
    right: 40,
    top: 16,
    bottom: MediaQuery.of(context).padding.bottom + 16, // Safe area
  ),
  // ...
)
```

### Issue 4: Memory leak

**Penyebab:**
- Timer tidak di-cancel
- Subscription tidak di-dispose

**Solusi:**
```dart
@override
void dispose() {
  _trackingTimer?.cancel();
  _posSubscription?.cancel();
  super.dispose();
}
```

## Customization Tips

### 1. Mengubah Warna Tema

Edit `lib/inti/tema/tema_aplikasi.dart`:
```dart
// Primary color
static const Color primary = Color(0xFF10B981); // Emerald

// Ganti dengan warna lain, misalnya:
static const Color primary = Color(0xFF3B82F6); // Blue
```

### 2. Mengubah Map Style

Ganti tile provider di `layar_aktivitas.dart`:
```dart
// OpenStreetMap (default)
fm.TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
)

// Mapbox (perlu API key)
fm.TileLayer(
  urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/dark-v10/tiles/{z}/{x}/{y}?access_token={accessToken}',
  additionalOptions: {
    'accessToken': 'YOUR_MAPBOX_TOKEN',
  },
)
```

### 3. Mengubah Stats yang Ditampilkan

Edit `_CompactStat` di `layar_aktivitas.dart`:
```dart
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    _CompactStat(label: 'Waktu', value: _fmtTime(secs)),
    _CompactStat(label: 'Jarak (km)', value: distKm.toStringAsFixed(2)),
    _CompactStat(label: 'Kalori', value: cal.toString()), // Ganti dari Kenaikan
  ],
)
```

## Resources

- [Flutter Map Documentation](https://docs.fleaflet.dev/)
- [Geolocator Plugin](https://pub.dev/packages/geolocator)
- [Material Design - Touch Targets](https://material.io/design/usability/accessibility.html#layout-and-typography)
- [WCAG Contrast Guidelines](https://www.w3.org/WAI/WCAG21/Understanding/contrast-minimum.html)
