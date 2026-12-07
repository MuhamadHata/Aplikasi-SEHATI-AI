# Setup Push Notification (FCM + Supabase)

## Langkah 1 — Install dependency

```powershell
flutter pub get
```

---

## Langkah 2 — Dapatkan Firebase Service Account Key

1. Buka [Firebase Console](https://console.firebase.google.com) → project `nubi-app-9862f`
2. **Project Settings** → tab **Service accounts**
3. Klik **Generate new private key** → download file JSON
4. Simpan isinya (akan dipakai di Langkah 4)

---

## Langkah 3 — Jalankan SQL di Supabase

1. Buka [Supabase Dashboard](https://supabase.com/dashboard) → project kamu
2. Masuk ke **SQL Editor**
3. Jalankan file: `supabase/push_notification_setup.sql`
4. Setelah berhasil, jalankan juga 2 baris ini (ganti value-nya):

```sql
ALTER DATABASE postgres SET app.supabase_url = 'https://hckuwrzfkvhiddhejfth.supabase.co';
ALTER DATABASE postgres SET app.service_role_key = 'YOUR_SERVICE_ROLE_KEY';
```

> Service role key ada di: Supabase Dashboard → Settings → API → `service_role` (secret)

---

## Langkah 4 — Set Environment Variable di Supabase Edge Function

Di Supabase Dashboard → **Edge Functions** → **Secrets**, tambahkan:

| Key | Value |
|-----|-------|
| `FIREBASE_PROJECT_ID` | `nubi-app-9862f` |
| `FIREBASE_SERVICE_ACCOUNT` | Isi seluruh konten JSON dari Langkah 2 (satu baris, tanpa newline) |

---

## Langkah 5 — Deploy Edge Function

Install Supabase CLI jika belum:
```powershell
npm install -g supabase
```

Login dan deploy:
```powershell
supabase login
supabase link --project-ref hckuwrzfkvhiddhejfth
supabase functions deploy send-push-notification
```

---

## Langkah 6 — Test kirim notifikasi

### Dari Flutter (saat app berjalan):
```dart
await PushNotificationSender.instance.send(
  title: 'Halo dari SEHATI-AI! 👋',
  body: 'Jangan lupa minum air hari ini.',
);
```

### Dari Supabase SQL Editor (kirim ke user tertentu):
```sql
INSERT INTO notifications (user_id, title, body)
VALUES (
  'USER_UUID_DISINI',
  '💧 Pengingat Minum Air',
  'Kamu baru minum 2 gelas. Target hari ini 8 gelas!'
);
```

### Dari curl / Postman:
```bash
curl -X POST https://hckuwrzfkvhiddhejfth.supabase.co/functions/v1/send-push-notification \
  -H "Authorization: Bearer YOUR_SERVICE_ROLE_KEY" \
  -H "Content-Type: application/json" \
  -d '{"user_id":"USER_UUID","title":"Test","body":"Notif dari server!"}'
```

---

## Cara Kerja

```
User buka app
  └─> FcmService.initialize()
        └─> Ambil FCM token dari Firebase
        └─> Simpan token ke tabel push_tokens di Supabase

Server / SQL trigger
  └─> Panggil Edge Function send-push-notification
        └─> Ambil token dari push_tokens
        └─> Kirim via FCM v1 API
              └─> Notif muncul di HP user (seperti WhatsApp)
```

---

## Catatan

- Token otomatis dihapus saat user logout (`FcmService.instance.deleteToken()`)
- Token otomatis diperbarui jika FCM refresh token
- Satu user bisa punya banyak token (multi-device)
- Notif muncul meski app ditutup / HP terkunci
