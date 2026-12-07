# 🏔️ Panduan Pengguna: Tracking Elevasi untuk Trail Running & Cycling

## 📱 Cara Menggunakan Fitur Elevasi

### 1. Memulai Tracking Trail

1. **Buka Menu Aktivitas**
   - Tap icon "Aktivitas" di bottom navigation
   - Atau swipe ke tab "Aktivitas"

2. **Pilih Jenis Trail**
   - Scroll horizontal di bagian "Pilih Aktivitas"
   - Pilih salah satu:
     - 🏔️ **Trail Running** - Lari di medan berbukit/gunung
     - ⛰️ **Trail Cycling** - Bersepeda di medan berbukit/gunung

3. **Tunggu GPS Lock**
   - Badge "GPS Aktif" akan muncul saat GPS siap (warna hijau)
   - Jika GPS belum siap, badge akan berwarna orange "Mencari GPS..."
   - **Tips:** Tunggu di area terbuka untuk GPS lock lebih cepat

4. **Mulai Aktivitas**
   - Tap tombol besar "Mulai Aktivitas"
   - Timer akan mulai berjalan
   - Peta akan menampilkan posisi Anda real-time

### 2. Membaca Data Elevasi Saat Tracking

#### A. Compact Indicator (Di Atas Peta)

Badge kecil di pojok kanan atas peta menampilkan:

- **📈 Grade:** Kemiringan saat ini (%)
  - ⬆️ Hijau: Menanjak ringan (0-5%)
  - ⬆️ Orange: Menanjak sedang (5-10%)
  - ⬆️ Merah: Menanjak curam (>10%)
  - ⬇️ Biru: Menurun ringan (0-5%)
  - ⬇️ Ungu: Menurun curam (>5%)
  
- **📏 Ketinggian:** Altitude saat ini (meter)

**Contoh:**
```
📈 8.5%  📏 1250m
```
Artinya: Anda sedang menanjak dengan kemiringan 8.5% di ketinggian 1250 meter.

#### B. Panel Stats Elevasi (Di Bawah Peta)

Scroll ke bawah untuk melihat panel lengkap:

**Data Elevasi:**
- ⬆️ **Naik:** Total elevasi yang sudah Anda naiki (meter)
- ⬇️ **Turun:** Total elevasi yang sudah Anda turuni (meter)
- 📊 **Grade:** Kemiringan saat ini (%)
- 📏 **Ketinggian:** Altitude saat ini (meter)

**Min/Max:**
- 🔝 **Max:** Titik tertinggi yang sudah dicapai
- 🔽 **Min:** Titik terendah yang sudah dilalui

**Mode Elevasi:**
- "Barometer + DEM" - Paling akurat (jika HP punya barometer)
- "DEM + GPS" - Akurat (menggunakan data topografi)
- "GPS" - Standar (hanya GPS)

#### C. Grafik Profil Elevasi

Grafik line chart menampilkan:
- **Sumbu X:** Jarak (km)
- **Sumbu Y:** Ketinggian (meter)
- **Line:** Profil elevasi sepanjang rute

**Cara Membaca:**
- Naik = Tanjakan
- Turun = Turunan
- Datar = Jalan rata
- Tap pada grafik untuk melihat ketinggian di titik tertentu

### 3. Kontrol Tracking

**Tombol Jeda (⏸):**
- Pause tracking sementara
- Timer berhenti, GPS tetap aktif
- Berguna saat istirahat

**Tombol Lanjut (▶):**
- Resume tracking setelah pause
- Timer lanjut dari posisi terakhir

**Tombol Selesai (⏹):**
- Stop tracking dan simpan sesi
- Menampilkan ringkasan aktivitas

### 4. Ringkasan Sesi

Setelah tap "Selesai", Anda akan melihat:

**Data Umum:**
- 📍 Jarak total
- ⏱️ Waktu total
- 🔥 Kalori terbakar
- 👟 Estimasi langkah
- 📊 Pace rata-rata

**Data Elevasi (Trail):**
- ⬆️ Elevasi Naik: Total meter yang dinaiki
- ⬇️ Elevasi Turun: Total meter yang diturun
- 🔝 Max Altitude: Titik tertinggi

**Contoh:**
```
Elevasi Naik: 450 m
Elevasi Turun: 380 m
Max Altitude: 1580 m
```

## 💡 Tips untuk Hasil Akurat

### 1. Persiapan Sebelum Tracking

✅ **DO:**
- Tunggu GPS lock (badge hijau) sebelum mulai
- Pastikan HP di posisi terbuka (tidak di dalam tas)
- Aktifkan "High Accuracy" di pengaturan lokasi
- Charge baterai minimal 50%
- Gunakan di area dengan sinyal GPS baik

❌ **DON'T:**
- Jangan mulai tracking di dalam ruangan
- Jangan simpan HP di dalam tas/kantong dalam
- Jangan gunakan di area dengan banyak gedung tinggi (urban canyon)

### 2. Selama Tracking

✅ **DO:**
- Biarkan layar tetap hidup (atau gunakan always-on display)
- Jaga HP tetap di posisi stabil (armband/holder)
- Gunakan mode hemat baterai jika perlu

❌ **DON'T:**
- Jangan force close aplikasi
- Jangan switch ke aplikasi lain terlalu sering
- Jangan matikan GPS di tengah tracking

### 3. Kondisi Optimal

**GPS Lock Cepat:**
- Area terbuka (lapangan, puncak gunung)
- Cuaca cerah
- Jauh dari gedung tinggi

**GPS Lock Lambat:**
- Di bawah pohon lebat
- Di lembah sempit
- Cuaca mendung/hujan
- Di antara gedung tinggi

## 🔧 Troubleshooting

### GPS Tidak Lock

**Gejala:** Badge tetap orange "Mencari GPS..."

**Solusi:**
1. Pindah ke area lebih terbuka
2. Restart aplikasi
3. Cek pengaturan lokasi HP:
   - Android: Settings → Location → Mode → High Accuracy
   - iOS: Settings → Privacy → Location Services → ON
4. Restart HP jika masih bermasalah

### Data Elevasi Tidak Muncul

**Gejala:** Panel elevasi kosong atau tidak update

**Solusi:**
1. Pastikan Anda memilih "Trail Running" atau "Trail Cycling"
2. Tunggu beberapa saat (data elevasi butuh beberapa GPS fix)
3. Cek koneksi internet (untuk DEM data)
4. Restart tracking

### Elevasi Tidak Akurat

**Gejala:** Angka elevasi loncat-loncat atau tidak masuk akal

**Kemungkinan Penyebab:**
1. **GPS Drift:** Sinyal GPS lemah
   - Solusi: Pindah ke area dengan sinyal lebih baik
   
2. **Barometer Tidak Tersedia:** HP tidak punya sensor barometer
   - Solusi: Normal, sistem akan gunakan DEM + GPS (tetap akurat)
   
3. **DEM Data Tidak Tersedia:** Tidak ada koneksi internet
   - Solusi: Aktifkan data seluler atau WiFi

### Grafik Elevasi Tidak Muncul

**Gejala:** "Profil elevasi akan muncul setelah Anda mulai bergerak"

**Solusi:**
1. Mulai bergerak minimal 50 meter
2. Tunggu beberapa GPS fix
3. Grafik akan muncul otomatis setelah data cukup

### Battery Drain Cepat

**Gejala:** Baterai cepat habis saat tracking

**Solusi:**
1. Normal untuk GPS tracking (5-10% per jam)
2. Tips hemat baterai:
   - Kurangi brightness layar
   - Matikan fitur yang tidak perlu (Bluetooth, WiFi)
   - Gunakan mode hemat baterai
   - Bawa power bank untuk tracking lama

## 📊 Memahami Metrik Elevasi

### Elevation Gain (Naik)

**Definisi:** Total meter yang Anda naiki selama aktivitas

**Contoh:**
- Start: 100m
- Naik ke: 200m (+100m)
- Turun ke: 150m (tidak dihitung)
- Naik lagi ke: 250m (+100m)
- **Total Gain: 200m**

**Interpretasi:**
- 0-100m: Ringan (jogging trail)
- 100-300m: Sedang (hiking trail)
- 300-500m: Berat (mountain trail)
- >500m: Sangat berat (alpine trail)

### Elevation Loss (Turun)

**Definisi:** Total meter yang Anda turuni selama aktivitas

**Catatan:** Biasanya hampir sama dengan Gain (kecuali point-to-point trail)

### Grade (Kemiringan)

**Definisi:** Persentase kemiringan saat ini

**Formula:** (Perubahan Elevasi / Jarak Horizontal) × 100

**Contoh:**
- Naik 5m dalam jarak horizontal 100m = 5% grade
- Naik 10m dalam jarak horizontal 100m = 10% grade

**Kategori:**
- 0-3%: Datar/landai
- 3-5%: Tanjakan ringan
- 5-8%: Tanjakan sedang
- 8-12%: Tanjakan curam
- >12%: Tanjakan sangat curam

**Tips:**
- Grade >10%: Kurangi pace, fokus pada teknik
- Grade negatif (turunan): Hati-hati, kontrol kecepatan

### Altitude (Ketinggian)

**Definisi:** Ketinggian Anda saat ini dari permukaan laut (meter)

**Efek Ketinggian:**
- 0-1000m: Normal, tidak ada efek signifikan
- 1000-2000m: Mulai terasa, napas sedikit berat
- 2000-3000m: Altitude sickness ringan mungkin terjadi
- >3000m: Perlu aklimatisasi, risiko altitude sickness tinggi

**Tips:**
- Ketinggian >2000m: Perlambat pace, minum lebih banyak
- Ketinggian >3000m: Istirahat lebih sering, perhatikan gejala altitude sickness

## 🎯 Strategi Trail Running/Cycling

### Berdasarkan Grade

**Tanjakan (Uphill):**
- Grade 0-5%: Pertahankan pace normal
- Grade 5-10%: Kurangi pace 20-30%
- Grade >10%: Kurangi pace 40-50%, fokus power hiking

**Turunan (Downhill):**
- Grade 0-5%: Bisa sedikit lebih cepat
- Grade 5-10%: Kontrol kecepatan, jaga keseimbangan
- Grade >10%: Hati-hati, gunakan teknik zigzag jika perlu

### Berdasarkan Total Elevation Gain

**Pacing Strategy:**
- <200m gain: Bisa maintain pace steady
- 200-500m gain: Konservatif di awal, push di akhir
- >500m gain: Sangat konservatif, fokus finish

**Nutrisi:**
- <300m gain: Air cukup
- 300-600m gain: Air + energy gel/bar
- >600m gain: Air + makanan + elektrolit

## 📈 Tracking Progress

### Bandingkan Sesi

Lihat riwayat aktivitas untuk membandingkan:
- Elevation gain per sesi
- Pace di berbagai grade
- Improvement dari waktu ke waktu

### Set Goals

**Beginner:**
- Target: 100m elevation gain per sesi
- Fokus: Teknik dan konsistensi

**Intermediate:**
- Target: 300m elevation gain per sesi
- Fokus: Speed dan endurance

**Advanced:**
- Target: 500m+ elevation gain per sesi
- Fokus: Power dan efficiency

## 🆘 Kontak Support

Jika mengalami masalah:
1. Screenshot error/issue
2. Catat kondisi saat terjadi (lokasi, cuaca, dll)
3. Hubungi support melalui menu "Bantuan" di aplikasi

---

**Selamat Tracking! 🏃‍♂️🏔️**

Nikmati petualangan trail Anda dengan data yang akurat dan real-time!
