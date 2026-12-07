# Redesign GPS Tracking Screen - Strava Style

## Ringkasan Perubahan

Telah dilakukan redesign lengkap pada GPS tracking screen dengan tampilan fullscreen map dan bottom control bar yang terinspirasi dari Strava.

## Fitur Utama

### 1. Fullscreen Map Background

**Implementasi:**
- Peta mengisi seluruh layar sebagai background
- Menggunakan `Positioned.fill` untuk layout fullscreen
- Fallback ke `MapPlaceholder` saat GPS belum aktif

**MapPlaceholder (CustomPaint):**
- Background gradient: `Color(0xFF0D1B2A)` → `Color(0xFF1A2744)`
- Grid lines halus dengan opacity 6%
- Polyline "jalan" simulasi dengan warna `borderDark`
- Dot lokasi user di tengah:
  - Lingkaran 20px dengan warna `primaryBright`
  - Border putih 3px
  - BoxShadow dengan blur 12px

### 2. Overlay Gradient (Readability)

**Spesifikasi:**
- Posisi: 55% dari bawah layar
- Gradient: Transparan → `backgroundDark` (opacity 95%)
- Fungsi: Meningkatkan readability UI di atas peta

### 3. Stats Bar

**Posisi:** Di atas bottom control bar (bottom: 140px)

**Konten:**
- Activity name dengan expand button
- 3 stat utama dalam row:
  - Waktu (format HH:MM:SS)
  - Jarak (km dengan 2 desimal)
  - Kenaikan (estimasi langkah)

**Styling:**
- Background: `Color(0xFF0F172A)` dengan opacity 90%
- Border: `Color(0xFF334155)` 1px
- Border radius: 20px
- Padding: horizontal 20, vertical 16

### 4. Bottom Control Bar

**Layout:** Row dengan 3 elemen (MainAxisAlignment.spaceBetween)

**Padding:**
- Horizontal: 40px
- Vertical: 16px + bottom safe area
- Border top: 1px `borderDark`

#### A. Activity Button (Kiri)

**Komponen:**
- Lingkaran 62px
- Background gradient coklat gelap: `Color(0xFF2D1A0E)` → `Color(0xFF3D2010)`
- Border accent dengan opacity 40%, width 1.5px
- Icon aktivitas (size 28, color accent)
- Badge check pojok kanan atas (18px, background primaryBright)
- Label di bawah (size 11, w600, color textDark)

**Fungsi:** Toggle jenis aktivitas

#### B. Start/Stop Button (Tengah)

**Saat TIDAK Recording:**
- Lingkaran 72px
- Gradient primary
- BoxShadow primary opacity 50%, blur 20, spreadRadius 2
- Icon play_arrow_rounded (size 36, putih)

**Saat RECORDING:**
- Lingkaran 72px
- Gradient accent (merah)
- BoxShadow accent opacity 50%, blur 20
- Icon stop_rounded (size 32, putih)

**Fungsi:** Start/Stop tracking

#### C. Route Button (Kanan)

**Komponen:**
- Lingkaran 62px
- Background: `surfaceDark`
- Border: `borderDark` 1px
- Icon alt_route_rounded (size 26, color textSub)
- Label "Tambah Rute" (size 11, w600, color textMuted)

**Fungsi:** Menampilkan route selector

### 5. Top Controls

**GPS Status Badge (Kiri Atas):**
- Background: black54
- Border radius: 20px
- Icon GPS dengan status warna (hijau/orange)
- Text status

**Center Location Button (Kanan Atas):**
- FloatingActionButton.small
- Background: `Color(0xFF1E293B)`
- Icon my_location dengan warna primary

## File yang Dibuat/Diubah

### 1. `lib/layar/widget_map_placeholder.dart` (BARU)

**Class:**
- `MapPlaceholderPainter` - CustomPainter untuk menggambar peta placeholder
- `MapPlaceholder` - Widget wrapper

**Fitur:**
- Background gradient dark blue
- Grid lines dengan opacity rendah
- Polyline jalan simulasi (5 rute berbeda)
- User location dot dengan shadow dan border

### 2. `lib/layar/layar_aktivitas.dart` (DIUBAH)

**Perubahan Utama:**
- Redesign `_GpsTrackingScreen` dari Column menjadi Stack
- Peta fullscreen sebagai background
- Overlay gradient untuk readability
- Stats bar floating di atas peta
- Bottom control bar dengan 3 tombol

**Widget Baru:**
- `_CompactStat` - Widget untuk menampilkan stat kompak
- `_ActivityButton` - Tombol aktivitas dengan badge
- `_StartStopButton` - Tombol start/stop dengan gradient
- `_RouteButton` - Tombol route selector

## Warna yang Digunakan

```dart
// Background
Color(0xFF0F172A) // backgroundDark
Color(0xFF1E293B) // surfaceDark
Color(0xFF334155) // borderDark

// Text
Color(0xFFF8FAFC) // textDark (putih)
Color(0xFF94A3B8) // textSub
Color(0xFF64748B) // textMuted
Color(0xFF475569) // textDark secondary

// Primary
Color(0xFF10B981) // primary (emerald)
Color(0xFF34D399) // primaryBright

// Accent
Color(0xFFF43F5E) // accent (rose)
Color(0xFFFB7185) // accentLight

// Activity Button (coklat Strava-style)
Color(0xFF2D1A0E) // dark brown
Color(0xFF3D2010) // darker brown

// Map Placeholder
Color(0xFF0D1B2A) // dark blue
Color(0xFF1A2744) // lighter dark blue
```

## Cara Menggunakan

### Memulai Tracking

1. Buka layar Aktivitas
2. Pilih jenis aktivitas (Lari, Trail Running, Bersepeda, Trail Cycling)
3. Tekan tombol hijau besar di tengah (play icon)
4. GPS akan mulai tracking

### Saat Tracking Aktif

**Stats Bar:**
- Menampilkan waktu, jarak, dan kenaikan real-time
- Tap icon expand untuk melihat lebih banyak stats (TODO)

**Bottom Control Bar:**
- **Kiri:** Tap untuk ganti jenis aktivitas (TODO)
- **Tengah:** Tap untuk stop tracking
- **Kanan:** Tap untuk tambah rute (TODO)

**Top Controls:**
- **GPS Badge:** Menampilkan status GPS
- **Location Button:** Tap untuk center peta ke lokasi user

### Menghentikan Tracking

1. Tekan tombol merah besar di tengah (stop icon)
2. Dialog loading akan muncul
3. Summary aktivitas akan ditampilkan
4. Tap "Tutup" untuk kembali ke layar utama

## Perbedaan dengan Desain Sebelumnya

| Aspek | Sebelumnya | Sekarang |
|-------|-----------|----------|
| Layout | Column (Map + Stats Panel) | Stack (Fullscreen Map + Overlay) |
| Map Size | ~40% layar | 100% layar (fullscreen) |
| Stats | Panel besar di bawah | Compact bar floating |
| Controls | 2 tombol (Pause/Resume + Stop) | 3 tombol (Activity + Start/Stop + Route) |
| Style | Clean minimal | Strava-inspired dark |
| Background | White/Dark theme | Always dark dengan gradient |

## Keunggulan Desain Baru

1. **Immersive Experience:** Peta fullscreen memberikan pengalaman yang lebih immersive
2. **Better Visibility:** Rute tracking lebih jelas terlihat
3. **Efficient Space:** Stats bar kompak menghemat ruang
4. **Professional Look:** Desain mirip Strava yang sudah proven
5. **Dark Theme:** Lebih nyaman untuk outdoor tracking
6. **Quick Access:** 3 tombol utama mudah dijangkau dengan satu tangan

## Testing

```bash
# Run aplikasi
flutter run

# Atau build untuk release
flutter build apk --release
```

### Test Scenarios

1. **GPS Placeholder:**
   - Buka tracking screen sebelum GPS aktif
   - Verifikasi placeholder dengan grid dan jalan muncul

2. **GPS Active:**
   - Tunggu GPS aktif
   - Verifikasi peta real muncul menggantikan placeholder

3. **Start Tracking:**
   - Tap tombol hijau tengah
   - Verifikasi tombol berubah menjadi merah
   - Verifikasi stats mulai update

4. **Stop Tracking:**
   - Tap tombol merah tengah
   - Verifikasi loading dialog muncul
   - Verifikasi summary ditampilkan

5. **Center Location:**
   - Geser peta ke lokasi lain
   - Tap tombol location (kanan atas)
   - Verifikasi peta kembali ke lokasi user

## TODO / Future Improvements

- [ ] Implementasi toggle activity type (tombol kiri)
- [ ] Implementasi route selector (tombol kanan)
- [ ] Implementasi expand stats bar untuk detail lengkap
- [ ] Animasi pulse pada location dot
- [ ] Haptic feedback saat tap tombol
- [ ] Gesture swipe up untuk expand stats
- [ ] Live elevation chart untuk trail activities
- [ ] Audio cues untuk milestone (setiap 1km, dll)

## Catatan Teknis

- Menggunakan `Stack` dengan `Positioned` untuk layout fullscreen
- `MapPlaceholder` menggunakan `CustomPaint` untuk performa optimal
- Gradient overlay menggunakan `Container` dengan `LinearGradient`
- Bottom control bar menggunakan safe area untuk notch support
- Semua warna hardcoded untuk konsistensi dengan desain Strava

## Screenshot Referensi

Lihat gambar yang diberikan pengguna untuk referensi desain:
- Peta fullscreen dengan overlay dark
- Stats bar floating di atas peta
- Bottom control bar dengan 3 tombol circular
- GPS status badge di pojok kiri atas
