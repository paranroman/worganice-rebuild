# Bahan laporan deployment WOrganice

Acuan proses transisi, operasi dan pemeliharaan adalah [ISO/IEC/IEEE 12207:2026](https://www.iso.org/standard/90219.html). Dokumen deployment lama menjadi referensi struktur dan daftar periksa. Rebuild memakai Cloud Auth/Realtime Database sesuai SRS/SDD, sedangkan dokumen lama mendeskripsikan Cloud Firestore dari build terdahulu.

## Item dan lingkungan

| Item | Isian |
|---|---|
| Distribusi | APK Android Flutter 1.0.0 build 3 Rose untuk demo dan build 1 offline sebagai cadangan |
| Package | `id.worganice.worganice_rebuild` |
| Minimum OS | Android API 24, target API 34 pada konfigurasi build |
| Sumber | Repo privat [paranroman/worganice-rebuild](https://github.com/paranroman/worganice-rebuild) |
| Firebase | Proyek terpisah `worganice-rebuild-2026`, Spark tanpa penautan billing |
| Mode fallback | Demo offline yang memakai data rekaan pada penyimpanan aplikasi |
| Bukti | APK, hash, status tanda tangan, commit, perangkat dan hasil smoke test |

## Bukti penerapan demo

APK utama `WOrganice-1.0.0-Rose-Firebase-arm64.apk` berukuran 17.956.084 byte, versi 1.0.0 build 3. APK dibangun dari source `9debf8762d27bbe11a6eb48d47fd1d357e7bc3cf` di folder Temp Windows. SHA-256 `B3E7CDBD96E87995B93682A0B78B4BD64BD9E9A0CC3D8A7D87AA2DFCCED15280`. Verifikasi APK Signature Scheme v2 berhasil dan APK final terpasang di Infinix X678B Android 14. Login Firebase Admin dan dua Klien termasuk dalam smoke test perangkat. Hasil distribusi disimpan di `C:\Users\farha\WOrganice-Delivery`.

APK offline `WOrganice-1.0.0-Demo-Offline-arm64.apk` berukuran 17.366.695 byte, ditandatangani APK Signature Scheme v2, dan terpasang di Infinix X678B Android 14. SHA-256 `721D5FA925DEBD4E0C1B70CC0D51B2BF1753226F5455B33E542A83B6316A078F`. Build memakai source `d631f7a188e69fb0a260d1dee32951604c3f4913`. Bukti pengujian fisik terdapat di `evidence/android-offline.log`.

Proyek Firebase baru memakai instance default RTDB `worganice-rebuild-2026-default-rtdb` di `asia-southeast1`. Email/Password aktif, Rules berhasil diterapkan, dan data awal berisi tiga akun uji serta dua acara rekaan. Google Cloud Billing API mengembalikan `billingEnabled: false`.

## Persiapan dan penerapan

1. Catat commit, mode, perangkat tujuan dan pemilik persetujuan. Gunakan SDK sesuai README. Siapkan data contoh yang tidak berisi pengguna nyata.
2. Jika memakai cloud, aktifkan login Email/Password, buat satu RTDB default, terapkan `database.rules.json`, dan tautkan profil Admin dan Klien. Validasi akun serta akses dua Klien sebelum membagikan APK.
3. Jalankan `flutter pub get`, `flutter analyze` dan `flutter test` dari direktori lokal di luar OneDrive. Bangun APK ARM64 dalam mode release untuk perangkat demo. Tambahkan dua parameter Dart Firebase sebagaimana README jika backend sudah siap.
4. Periksa package, `minSdk`, ABI, tanda tangan dan SHA-256 dengan alat Android. Rekam lokasi artefak. Instal di perangkat uji dan periksa alur mulai, Admin, Klien dan keluar.
5. Bagikan APK demo yang sama dengan yang diuji. Arsipkan commit dan bukti. Untuk produksi, buat signing key terkelola dan rancangan rollout resmi setelah persetujuan.

## Rollback dan serah terima

Simpan salinan APK sebelumnya dan checksum. Jika perangkat gagal membuka APK, cek kompatibilitas ABI/API dan tanda tangan. Instal APK sebelumnya hanya setelah memastikan bagaimana data sebelumnya dipertahankan. Sebelum perubahan Rules atau data, ekspor konfigurasi dan backup. Untuk pemulihan cloud, pulihkan versi yang sudah diuji melalui pemilik proyek dan cocokkan data sebelum melanjutkan operasi. Target 30 menit dalam dokumen deployment lama adalah target rencana, belum diukur pada rebuild.

Catat siapa yang membangun, memasang, memeriksa, menyetujui dan menerima artefak. Status distribusi produksi tetap belum dijadwalkan.
