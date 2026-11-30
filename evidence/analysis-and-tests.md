# Bukti analisis dan pengujian Flutter

Tanggal 30 November 2026. Source aplikasi `d631f7a188e69fb0a260d1dee32951604c3f4913`. Windows, Flutter 3.38.9, Dart 3.10.8, JDK 21, SDK Android 34.

| Perintah | Hasil aktual |
|---|---|
| `flutter analyze --no-pub` | `No issues found!` |
| `flutter test --no-pub --reporter expanded` | `00:06 +16: All tests passed!` |

Empat belas uji unit mencakup validasi klien dan acara, pemisahan relasi, batas harga, snapshot harga, biaya sah, vendor aktif, benturan jadwal, batas progres, keadaan kosong, pembatasan proyeksi klien, serta checklist yang dibagikan. Dua uji widget mencakup pembukaan acara dan estimasi sebagai Admin, keluar, serta pemisahan tampilan dua peran Klien. Uji widget memakai penyimpanan sementara lokal dan pemanggilan platform tiruan.

Percobaan awal analisis/test menemukan nama tipe lokal `Row` dan fungsi `find` bertabrakan dengan impor Flutter. Nama diubah dan kedua perintah diulang pada hasil akhir di atas. Ini masalah kompilasi selama pengerjaan yang sudah ditutup.
