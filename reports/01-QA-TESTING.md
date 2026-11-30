# Bahan laporan pengujian WOrganice

Gunakan susunan informasi pengujian [ISO/IEC/IEEE 29119-3:2021](https://www.iso.org/standard/79429.html) dan format visual dari chat penyusun dokumen. Versi yang dicakup ialah WOrganice Rebuild 1.0.0 build 1. Dasar kebutuhan adalah SRS v1.1 dan SDD revisi 28 November 2026. Kode beta lama `cd295d9` dan dua dokumen Word terlampir memberi konteks alur versi lama. Basis data target pada rebuild mengikuti SRS/SDD: Firebase Realtime Database.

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

## Hasil aktual

Lihat `evidence/` untuk hasil build, analisis, unit/widget, Android dan Firebase bila tersedia. Pisahkan kesalahan build atau pengujian yang telah diperbaiki dari defect yang masih terbuka. Kasus yang belum dijalankan tetap belum diuji, termasuk pengukuran formal 50 acara pada 4G, pemulihan backup, dan kompatibilitas Android API 24 apabila perangkat uji hanya satu.

## Keterbatasan dan keputusan

Role Firebase dibuat dan ditautkan oleh operator pada profil server. Alur pembuatan akun Klien dari layar Admin dan audit pelaku dengan retensi 90 hari masih perlu implementasi/evaluasi. Skala RTDB satu workspace membuat pengambilan data Admin cocok untuk dataset demo. Perlu pengujian kapasitas sebelum pemakaian operasional. Pemilik QA menilai kesiapan demo berdasarkan smoke test dan melampirkan log dari perangkat yang dipakai.
