# WOrganice Rebuild

Aplikasi Android untuk mengelola klien, acara pernikahan, paket, vendor, jadwal, checklist, dan estimasi. Acuan proyek adalah SRS v1.1 dan SDD revisi 28 November 2026. Pengguna Admin dan Klien mendapatkan tampilan dan kewenangan berbeda.

## Demo

Buka APK, lalu pilih peran di bagian **Coba dengan data contoh**. Admin dapat mengubah data demo yang tersimpan di perangkat. Pilih **Keluar** sebelum beralih ke Klien Alya & Raka atau Klien Nadia & Dimas. Pada data awal Alya & Raka, estimasi Rp12.500.000 dan progres 75%. Setelah tugas keempat selesai, progres menjadi 100%.

## Build dan QA

Gunakan Flutter 3.38.9/Dart 3.10.8, JDK 21, Android SDK 34, dan build tools 34.0.0. Minimum aplikasi adalah Android API 24. Contoh build untuk ponsel ARM64:

```powershell
flutter pub get
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
flutter build apk --release --target-platform android-arm64
```

Output `build/app/outputs/flutter-apk/app-release.apk`. Build presentasi menggunakan konfigurasi tanda tangan debug Android. Untuk pembaruan produksi, kelola signing key dan persetujuan distribusi secara terpisah.

## Firebase Spark

Gunakan proyek Spark `worganice-rebuild-2026`. Aktifkan Email/Password dan satu Realtime Database default. Admin operator membuat akun melalui Firebase Authentication dan menyiapkan profil dengan `role` berisi `ADMIN_WO` atau `CLIENT` serta `active: true`. Untuk Klien isi `client_id` dengan ID profil klien aplikasi di `workspace/data/clients`. Simpan profil pada `profiles/{UID}` melalui Firebase Console sebagai operator. Pastikan aplikasi uji terbatas pada data rekaan.

```powershell
firebase deploy --only database --project worganice-rebuild-2026
flutter build apk --release --target-platform android-arm64 `
  --dart-define=FIREBASE_API_KEY=WEB_API_KEY `
  --dart-define=FIREBASE_DATABASE_URL=DEFAULT_DATABASE_URL
```

Build dengan dua parameter menampilkan form masuk Firebase bersama pilihan demo lokal. `.local/` dipakai untuk konfigurasi dan data uji lokal. Perangkat tidak menyimpan kata sandi Firebase atau token sesi ke file. Realtime Database Rules membatasi proyeksi Klien berdasarkan profil server. Admin membaca data workspace dan menyimpan proyeksi secara atomik dengan pemeriksaan ETag. Login saat sesi habis dilakukan kembali dari halaman masuk.

## Laporan

Folder `reports/` berisi lima bahan pengisian dokumen. Folder `evidence/` memuat hasil yang dicatat pada build presentasi.
