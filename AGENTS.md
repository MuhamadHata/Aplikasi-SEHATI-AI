---
description: Aturan otomatis backup & push ke GitHub setiap kali aplikasi SEHATI-AI diperbarui.
---

# Aturan Backup & Auto-Push GitHub (SEHATI-AI)

Setiap kali selesai melakukan pembaruan, perbaikan bug, atau penambahan fitur pada aplikasi SEHATI-AI di repositori ini:

1. **Verifikasi terlebih dahulu**: jalankan `dart analyze` (dan unit test relevan bila ada) agar tidak mem-push kode yang gagal kompilasi.
2. **Lindungi rahasia & file berat**:
   - JANGAN pernah meng-commit atau mem-push API key/kredensial (`assets/config/ai_config.json`, `run_dev.bat`, `build_release.bat`, `*.keystore`, `*.jks`, `android/key.properties`, `secrets/*.json`, `.env`).
   - JANGAN mem-push file biner raksasa (`*.onnx`, `*.pt`, `/build/`, video mentah).
3. **Selalu Commit & Push otomatis ke GitHub (`origin/main`)**:
   - Stage perubahan aplikasi (`git add -A`), periksa cepat `git status -s` untuk memastikan tidak ada file rahasia yang ter-stage.
   - Buat commit dengan pesan yang jelas dan deskriptif (agar mudah diidentifikasi bila pengguna ingin rollback/kembali ke versi sebelum update).
   - Push langsung ke `origin main` (`git push origin main`).
4. **Laporkan Commit Hash**: cantumkan hash commit (misalnya `abc1234`) pada akhir jawaban agar pengguna tahu titik backup/rollback yang tersimpan di GitHub.
