# WOrganice Rebuild

Aplikasi Android untuk mengelola klien, acara pernikahan, paket, vendor, jadwal, checklist, dan estimasi. Acuan proyek adalah SRS v1.1 dan SDD revisi 28 November 2026. Pengguna Admin dan Klien mendapatkan tampilan dan kewenangan berbeda.

## Demo

Buka APK, lalu pilih **Masuk sebagai Admin • demo** atau **Masuk sebagai Klien • demo**. Untuk Klien pilih Alya & Raka atau Nadia & Dimas. Admin dapat mengubah data demo yang tersimpan di perangkat. Pilih **Keluar** sebelum beralih peran. Pada data awal Alya & Raka, estimasi Rp12.500.000 dan progres 75%. Setelah tugas keempat selesai, progres menjadi 100%.

## Desain Rose

Build 3 menggunakan desain mobile 390 × 844 dari PDF `Untitled (1).pdf`, dengan `Untitled.pdf` sebagai acuan desktop untuk terminologi dan alur. Palet, tipografi Inter, ilustrasi mawar, radius, kartu, dan navigasi bawah diimplementasikan sebagai widget Flutter. Data demo dan kontrol keluar/muat ulang disesuaikan dengan perilaku aplikasi. Layout mengikuti ukuran perangkat dan area aman Android. Font Inter disertakan sesuai `assets/fonts/OFL-Inter.txt`.

## Build dan QA

Gunakan Flutter 3.38.9/Dart 3.10.8, JDK 21, Android SDK 34, dan build tools 34.0.0. Android Gradle Plugin dapat meminta NDK 27.0.12077973 pada build release. Minimum aplikasi adalah Android API 24. Contoh build untuk ponsel ARM64:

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

APK offline dan Firebase memiliki package dan tanda tangan demo yang sama. Instal salah satu. Instalasi pembaruan dengan tanda tangan sama mempertahankan data demo lokal.

## Laporan

Folder `reports/` berisi lima bahan pengisian dokumen. Folder `evidence/` memuat hasil yang dicatat pada build presentasi.
