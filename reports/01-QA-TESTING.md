# Bahan laporan pengujian WOrganice

Gunakan susunan informasi pengujian [ISO/IEC/IEEE 29119-3:2021](https://www.iso.org/standard/79429.html) dan format visual dari chat penyusun dokumen. Versi yang dicakup ialah WOrganice Rebuild 1.0.0 build 3 dengan build 1 sebagai pembanding. Dasar kebutuhan adalah SRS v1.1 dan SDD revisi 28 November 2026. Kode beta lama `cd295d9` dan dua dokumen Word terlampir memberi konteks alur versi lama. Basis data target pada rebuild mengikuti SRS/SDD, yaitu Firebase Realtime Database. PDF `Untitled (1).pdf` menjadi acuan desain mobile dan `Untitled.pdf` acuan desain desktop.

## Objek, strategi dan batas uji

Aplikasi Flutter memakai logika domain Dart, antarmuka Android, mode data rekaan lokal dan adapter Firebase Auth/RTDB. Uji unit memeriksa aturan bisnis dengan batas nilai, partisi valid/tidak valid, perubahan state dan relasi lintas acara. Uji widget memeriksa navigasi dan tampilan kedua peran dengan penyimpanan terisolasi. Uji Android mencatat paket, ABI, versi OS, instalasi, peluncuran dan skenario yang benar-benar dijalankan. Pengujian Firebase menggunakan proyek Spark terpisah dan akun rekaan.

## Matriks uji dan bukti

| Kelompok | Dasar | Skenario | Bukti sumber |
|---|---|---|---|
| Q01 | FR-2.2–2.6 | Email tidak valid/duplikat, klien nonaktif, jam sama/terbalik, edit hanya satu acara | `test/domain_test.dart` |
| Q02 | FR-3.2–3.8 | Harga 0/negatif/pecahan, snapshot harga, tambahan disetujui, biaya ganda | `test/domain_test.dart` |
| Q03 | FR-4.5–4.6 | Vendor aktif dan biaya vendor informatif | `test/domain_test.dart` |
| Q04 | FR-5.6–5.10 | Batas 0–100, tugas batal, progres 75%, jadwal tumpang tindih/bersebelahan | `test/domain_test.dart` |
| Q05 | FR-6.5–6.9, FR-1.7 | Proyeksi dua klien, pembatasan informasi vendor, informasi tersembunyi, navigasi dan keluar | `test/domain_test.dart`, `test/widget_test.dart` |
| Q06 | NFR kompatibilitas | Verifikasi APK, instalasi dan buka di Android | `evidence/` |
| Q07 | FR-1.1–1.8, NFR-SEC-03 | Login Firebase, pemetaan profil, akun tidak aktif, hak baca dan tulis | `evidence/` |
| Q08 | NFR-2.6 dan NFR-PERF-01/02 | Penanganan gagal simpan, konsistensi setelah retry, daftar/detail 50 acara di 4G dan hitung estimasi | Lakukan pada build dan data uji yang ditetapkan |
| Q09 | Referensi mobile Rose, SRS 5.1 | Header, Inter, ilustrasi, kartu, navigasi dan keadaan aplikasi di layar 390 × 844 serta perangkat fisik | `evidence/design-review.md`, `evidence/rose-flutter.log` dan tangkapan layar |

## Hasil aktual

Source revisi Rose yang diuji adalah `9debf8762d27bbe11a6eb48d47fd1d357e7bc3cf`. Analisis Flutter tidak menemukan masalah. Sebanyak **16 uji otomatis lulus** (14 unit dan 2 widget) pada build 3 setelah perbaikan header. Uji widget memakai ukuran 390 × 844 dan memeriksa ringkasan acara Admin, akses dua klien, tab Persiapan, dan keluar. Log berada di `evidence/rose-flutter.log`.

Sembilan pemeriksaan smoke Android pada APK final lulus di Infinix X678B Android 14 ARM64. Pemeriksaan meliputi instalasi, peluncuran, estimasi Admin Rp12.500.000, tab Paket/Persiapan/Vendor Klien, pemisahan dua acara demo, login Firebase Admin, login Firebase Klien A, login Firebase Klien B, dan kembali ke dashboard Admin. Bukti berada di `evidence/android-rose-final.log` dan `evidence/android-rose-final/`.

Build 1 pada `d631f7a188e69fb0a260d1dee32951604c3f4913` menjadi cadangan. Pada Infinix X678B dengan Android 14 ARM64, APK offline terpasang, halaman awal terbuka, Admin melihat estimasi Rp12.500.000, dan kedua profil Klien melihat acara yang berbeda. Bukti build pembanding berada di `evidence/android-offline.log` dan `evidence/android-offline/`.

Tujuh pemeriksaan Firebase Auth/RTDB lulus pada proyek Spark `worganice-rebuild-2026`. Admin berhasil masuk, membaca workspace dan melakukan simpan uji yang dilindungi ETag. Setiap Klien mendapat acara miliknya dengan akses baca saja. Permintaan anonim ditolak. Bukti API ada pada `evidence/firebase-api.log`. Cloud Billing dilaporkan `false` oleh Google Cloud Billing API.

Pengukuran formal 50 acara pada 4G, skenario jaringan gagal pada perangkat, pemulihan backup, dan kompatibilitas Android API 24 belum diuji. Satu perangkat fisik digunakan. UAT stakeholder tetap pending.

## Temuan yang ditutup saat pengerjaan

Pada build 2, dua uji widget melaporkan header meluap ketika ruang judul sempit. Header disesuaikan dan 16 uji otomatis lulus pada pengujian ulang build 3. Percobaan simulasi masuk Firebase juga pernah gagal karena posisi field berubah ketika keyboard dibuka. Otomasi disesuaikan untuk membaca ulang posisi setiap field. Tiga login Firebase pada APK final lulus di perangkat fisik.

## Keterbatasan dan keputusan

Role Firebase dibuat dan ditautkan oleh operator pada profil server. Alur pembuatan akun Klien dari layar Admin dan audit pelaku dengan retensi 90 hari masih perlu implementasi/evaluasi. Skala RTDB satu workspace membuat pengambilan data Admin cocok untuk dataset demo. Perlu pengujian kapasitas sebelum pemakaian operasional. Pemilik QA menilai kesiapan demo berdasarkan smoke test dan melampirkan log dari perangkat yang dipakai.
