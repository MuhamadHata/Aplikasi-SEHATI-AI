# Final GPS Tracking Flow - Direct to Map

## Overview

Aplikasi sekarang langsung masuk ke GPS tracking screen dengan peta fullscreen, tanpa menu grid 2x2 terlebih dahulu.

## Flow Baru

### 1. Initial State (Sebelum Play)

**Tampilan:**
- ✅ Peta fullscreen sebagai background
- ✅ GPS status badge (kiri atas)
- ✅ Center location button (kanan atas)
- ✅ 3 tombol di bawah:
  - **Kiri:** Activity selector (Lari Trail dengan badge check)
  - **Tengah:** Play button (hijau, 72px)
  - **Kanan:** Route recommendations (Tambah Rute)
- ❌ **TIDAK ADA** stats bar (belum tracking)

### 2. After Play (Saat Tracking)

**Tampilan:**
- ✅ Peta fullscreen dengan rute tracking
- ✅ Overlay gradient di bawah (untuk readability)
- ✅ Stats bar muncul di atas bottom control bar
  - Waktu (HH:MM:SS)
  - Jarak (km)
  - Kenaikan (steps)
  - Kalori (kkal)
  - Pace (min/km)
  - Kecepatan (km/h)
- ✅ 3 tombol di bawah:
  - **Kiri:** Activity selector (tetap bisa ganti)
  - **Tengah:** Stop button (merah, 72px)
  - **Kanan:** Route recommendations

## Interaksi

### Tombol Activity (Kiri)

**Fungsi:** Membuka bottom sheet untuk memilih jenis aktivitas

**Pilihan:**
- Berlari
- Lari Trail ✓ (selected)
- Berjalan
- Mendaki
- **Olahraga Sepeda:**
  - Bersepeda

**UI:**
- Modal bottom sheet dengan handle bar
- Title: "Filter berdasarkan Olahraga"
- List item dengan icon dan label
- Check mark untuk aktivitas terpilih
- Warna accent (rose) untuk selected item

### Tombol Play/Stop (Tengah)

**Sebelum Tracking:**
- Icon: play_arrow_rounded
- Warna: Gradient hijau (primary)
- Shadow: Hijau dengan opacity 50%
- Fungsi: Mulai tracking

**Saat Tracking:**
- Icon: stop_rounded
- Warna: Gradient merah (accent)
- Shadow: Merah dengan opacity 50%
- Fungsi: Stop tracking dan tampilkan summary

### Tombol Route (Kanan)

**Fungsi:** Membuka bottom sheet dengan rekomendasi rute di sekitar

**UI:**
- Modal bottom sheet (70% tinggi layar)
- Title: "Rute Rekomendasi" dengan icon route
- Button "Lihat Semua" di kanan
- List rute dengan card:
  - Nama rute (Santai, Standar, Intensif)
  - Badge difficulty (Mudah/Sedang/Sulit)
  - Icon + jarak (km)
  - Icon + estimasi waktu (menit)

**Rute Default:**
1. **Santai** - 3.0 km, 21 min, Mudah (hijau)
2. **Standar** - 5.0 km, 35 min, Sedang (kuning)
3. **Intensif** - 8.0 km, 56 min, Sulit (merah)

## Stats Bar (Hanya Saat Tracking)

**Posisi:** Bottom 140px (di atas control bar)

**Layout:**
```
┌─────────────────────────────────────┐
│ Lari Trail                    ▼     │
│                                     │
│ Waktu      Jarak (km)    Kenaikan  │
│ 00:06      0.00          0          │
│                                     │
│ Kalori     Pace         Kecepatan   │
│ 0 kkal     -:--         0.0 km/h    │
└─────────────────────────────────────┘
```

**Styling:**
- Background: `Color(0xFF0F172A)` opacity 90%
- Border: `Color(0xFF334155)` 1px
- Border radius: 20px
- Padding: 20px horizontal, 16px vertical

## Bottom Control Bar

**Posisi:** Bottom 0 (fixed)

**Layout:**
```
┌─────────────────────────────────────┐
│                                     │
│   [Activity]   [Play/Stop]  [Route] │
│      Lari         (72px)    Tambah  │
│     Trail                     Rute  │
│                                     │
└─────────────────────────────────────┘
```

**Styling:**
- Background: `Color(0xFF0F172A)`
- Border top: `Color(0xFF334155)` 1px
- Padding: 40px horizontal, 16px vertical + safe area

## Warna & Styling

### Activity Button (Kiri)
```dart
// Container
width: 62px
height: 62px
gradient: [Color(0xFF2D1A0E), Color(0xFF3D2010)]
border: Color(0xFFF43F5E) opacity 40%, width 1.5px

// Badge (saat active)
width: 18px
height: 18px
background: Color(0xFF10B981)
icon: check (white, size 10)

// Label
fontSize: 11
fontWeight: w600
color: Color(0xFF475569)
```

### Play/Stop Button (Tengah)
```dart
// Container
width: 72px
height: 72px

// Saat Play (tidak recording)
gradient: [primary, primary opacity 80%]
shadow: primary opacity 50%, blur 20, spread 2
icon: play_arrow_rounded (white, size 36)

// Saat Stop (recording)
gradient: [Color(0xFFF43F5E), Color(0xFFFB7185)]
shadow: accent opacity 50%, blur 20, spread 2
icon: stop_rounded (white, size 32)
```

### Route Button (Kanan)
```dart
// Container
width: 62px
height: 62px
background: Color(0xFF1E293B)
border: Color(0xFF334155) 1px

// Icon
icon: alt_route_rounded
color: Color(0xFF94A3B8)
size: 26

// Label
text: "Tambah\nRute"
fontSize: 11
fontWeight: w600
color: Color(0xFF64748B)
textAlign: center
```

## Perubahan dari Desain Sebelumnya

| Aspek | Sebelumnya | Sekarang |
|-------|-----------|----------|
| Entry Point | Menu grid 2x2 | Langsung GPS tracking |
| Stats Visibility | Selalu tampil | Hanya saat tracking |
| Activity Selector | Grid 2x2 di atas | Bottom sheet dari tombol kiri |
| Route Selector | Horizontal scroll di bawah | Bottom sheet dari tombol kanan |
| Map Size | Berbagi dengan menu | 100% fullscreen |
| Control Bar | 2 tombol (Pause + Stop) | 3 tombol (Activity + Play/Stop + Route) |

## Keunggulan Flow Baru

1. **Immediate Action:** User langsung bisa mulai tracking tanpa memilih menu
2. **Clean Interface:** Peta fullscreen tanpa distraksi sebelum tracking
3. **Contextual Stats:** Stats hanya muncul saat diperlukan (saat tracking)
4. **Easy Access:** Activity dan route selector mudah diakses dari tombol
5. **Professional Look:** Mirip Strava dengan UX yang sudah proven

## Testing Checklist

### Initial State
- [ ] Peta fullscreen tampil
- [ ] GPS badge menampilkan status yang benar
- [ ] 3 tombol di bawah tampil dengan benar
- [ ] Stats bar TIDAK tampil
- [ ] Overlay gradient TIDAK tampil

### Activity Selector
- [ ] Tap tombol kiri membuka bottom sheet
- [ ] List aktivitas tampil lengkap
- [ ] Selected item ditandai dengan check
- [ ] Tap item menutup sheet dan ganti aktivitas

### Route Selector
- [ ] Tap tombol kanan membuka bottom sheet
- [ ] 3 rute rekomendasi tampil
- [ ] Badge difficulty dengan warna yang benar
- [ ] Jarak dan waktu tampil

### Start Tracking
- [ ] Tap tombol play mulai tracking
- [ ] Tombol berubah menjadi stop (merah)
- [ ] Stats bar muncul dengan animasi
- [ ] Overlay gradient muncul
- [ ] Stats update real-time

### Stop Tracking
- [ ] Tap tombol stop menampilkan loading
- [ ] Summary dialog muncul
- [ ] Data tersimpan dengan benar
- [ ] Kembali ke initial state

## Known Issues

- [ ] Activity selector belum mengubah jenis aktivitas (TODO)
- [ ] Route selector belum menerapkan rute (TODO)
- [ ] Stats bar expand button belum berfungsi (TODO)

## Next Steps

1. Implementasi fungsi ganti aktivitas dari selector
2. Implementasi fungsi pilih rute dari recommendations
3. Implementasi expand stats bar untuk detail lengkap
4. Tambah animasi transisi saat stats bar muncul/hilang
5. Tambah haptic feedback untuk semua tombol
6. Implementasi pause/resume functionality

## Code Structure

```
lib/layar/layar_aktivitas.dart
├── _AktivitasTab (entry point)
│   └── _GpsTrackingScreen (fullscreen GPS)
│       ├── Map (fullscreen background)
│       ├── Overlay Gradient (conditional)
│       ├── Top Controls (GPS badge + center button)
│       ├── Stats Bar (conditional, saat tracking)
│       └── Bottom Control Bar
│           ├── _ActivityButton (kiri)
│           ├── _StartStopButton (tengah)
│           └── _RouteButton (kanan)
├── _showActivitySelector (bottom sheet)
│   └── _ActivityTypeItem (list item)
└── _showRouteRecommendations (bottom sheet)
    └── _RouteRecommendationCard (card item)
```

## Resources

- Design inspiration: Strava
- Map provider: OpenStreetMap
- GPS: Geolocator plugin
- State management: Provider
