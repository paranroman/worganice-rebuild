# Bahan laporan pemeliharaan WOrganice

Acuan pemeliharaan perangkat lunak adalah [ISO/IEC/IEEE 14764:2022](https://www.iso.org/standard/80710.html). Backup dan restore masuk prosedur operasi proyek. Ruang lingkup meliputi Flutter Android, logika domain, Firebase Auth/RTDB, relasi akun dan data, aturan akses, dan penyimpanan data contoh lokal.

## Tanggung jawab dan alur perubahan

| Peran | Tanggung jawab |
|---|---|
| PM | Tetapkan prioritas, penanggung jawab, target perbaikan dan persetujuan build |
| Developer | Analisis akar masalah, perbaikan, review code, build dan changelog |
| QA | Reproduksi dengan data contoh, verifikasi perbaikan dan regresi |
| Operator Firebase | Mengelola profil akun, Rules, kuota Spark dan akses backup |
| Perwakilan WO | Memeriksa dampak terhadap operasional dan mengonfirmasi pemulihan |

Catat versi APK dan commit, waktu, aktor, gejala, perangkat, data aman, dampak, dugaan penyebab dan bukti. Untuk perubahan perhitungan, pertahankan snapshot harga dan sertakan contoh manual. Untuk perubahan skema, siapkan migrasi dan uji kemampuan membaca versi data sebelumnya. Ulangi login, akses dua klien, perubahan acara dan rekonsiliasi estimasi sebelum distribusi.

Komponen visual Rose dikelola di `lib/rose.dart`. Palet dan font Inter bersumber dari lembar desain mobile. Saat memperbarui UI, periksa grid 390 × 844, skala teks lebih besar, serta layar yang menggunakan keyboard. Simpan tangkapan layar Admin dan Klien untuk dibandingkan. Jalankan build di direktori lokal di luar OneDrive agar Gradle dapat mengganti file antara tanpa gangguan sinkronisasi.

## Pemeriksaan rutin dan operasi

- Pantau kebutuhan penyimpanan dan unduhan di Firebase Console. Pertahankan Spark dan cek batas kuota sewaktu menyiapkan demo atau dataset. [Panduan Spark](https://firebase.google.com/docs/database/usage/billing).
- Tinjau daftar akun aktif setelah perubahan personel. Gunakan `profiles/<uid>.active = false` untuk mencabut akses aplikasi. Akses operasional juga dapat dihentikan melalui Firebase Authentication oleh operator.
- SDD menetapkan ekspor JSON mingguan dan sebelum rilis dengan retensi 30 hari. Simpan terenkripsi dan batasi akses. Catat waktu, hash, pemilik, jumlah klien/acara dan hubungan data. Kredensial Auth, kata sandi, dan token tidak dimasukkan dalam backup aplikasi.
- Uji restore pada lingkungan terpisah sebelum rilis. Pulihkan Rules yang direview, hubungan profil yang sah dan data ruang kerja. Cocokkan jumlah klien/acara, relasi dan dua proyeksi Klien. Target pemulihan satu hari berasal dari SDD, belum diukur.
- Sebelum penghapusan data, periksa referensi historis. Gunakan status Nonaktif/Batal dan simpan histori vendor. Aturan retensi audit 90 hari berasal dari SDD dan memerlukan mekanisme audit operasional yang belum tersedia.

## Insiden dan penutupan

Jika aplikasi gagal simpan, catat waktu tanpa menyalin token. Cek layanan dan data tersimpan sebelum retry. Jika ada dugaan data salah akun, hentikan akses akun terkait, verifikasi kondisi di lingkungan terpisah, dokumentasikan dampak dan jalankan ulang uji dua klien sebelum membuka akses. Penutupan membutuhkan bukti regresi dan catatan penerimaan perubahan.
