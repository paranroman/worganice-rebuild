# Bahan laporan UAT WOrganice

Struktur hasil penerimaan memakai [ISO/IEC/IEEE 29119-3:2021](https://www.iso.org/standard/79429.html). Stakeholder yang menjalankan skenario dan memberi keputusan diisi setelah sesi. Gunakan WOrganice 1.0.0 build 3 dengan desain Rose atau catat versi lain yang digunakan. Fasilitator mencatat mode offline atau Firebase, perangkat, waktu, pemilik skenario, bukti, dan hasil aktual.

| ID | Pengguna | Instruksi | Kriteria yang diamati | Hasil stakeholder |
|---|---|---|---|---|
| U01 | Admin | Buka demo sebagai Admin atau masuk menggunakan akun Firebase yang disiapkan | Beranda Admin dan menu pengelolaan terbuka | Pending |
| U02 | Admin | Buat klien rekaan, cari, ubah kontak dan muat ulang | Profil ditemukan, kontak baru tetap tersimpan | Pending |
| U03 | Admin | Buat acara klien aktif dengan tanggal, jam, lokasi dan status. Ubah lokasi lalu konfirmasi | Detail benar, acara klien lain tetap | Pending |
| U04 | Admin | Buka Alya & Raka. Lihat paket Anggrek dan tambahan panggung | Rp12.000.000 + Rp500.000 = Rp12.500.000. Biaya vendor tidak menambah total | Pending |
| U05 | Admin | Coba tambahkan Dekorasi. Ubah harga katalog Anggrek dan buka kembali acara | Dekorasi ditolak sebagai duplikat. Harga kesepakatan acara tetap Rp12.000.000 | Pending |
| U06 | Admin | Tetapkan vendor pada acara. Ganti vendor dan periksa riwayat | Nama vendor baru terlihat dan penetapan lama berstatus Diganti | Pending |
| U07 | Admin | Tambah jadwal Akad 09.00–10.00, lalu buat kegiatan dengan waktu bersinggungan | Muncul pilihan konfirmasi. Jadwal pertama tetap | Pending |
| U08 | Admin | Buka empat tugas pada acara Alya & Raka. Tandai tugas keempat selesai | Progres berubah dari 75% ke 100% setelah simpan | Pending |
| U09 | Klien | Buka sebagai Alya & Raka, keluar, lalu buka sebagai Nadia & Dimas | Masing-masing hanya melihat acara miliknya dan tidak memiliki tombol edit | Pending |
| U10 | Klien | Buka rincian acara. Cek informasi yang Admin bagikan | Harga, jadwal dan progres sesuai data tersimpan. Nomor kontak vendor tidak tampil | Pending |
| U11 | Admin | Isi email yang keliru atau jam selesai sama dengan jam mulai | Pesan koreksi tampil dan data lama tetap | Pending |
| U12 | Admin dan Klien | Jalankan U03, pilih paket/vendor, buat jadwal/tugas dan cek ringkasan sebagai akun Klien tertaut | Relasi benar, rincian dan angka konsisten antarperan | Pending |

## Pencatatan hasil

Per skenario isi hasil aktual, status diterima/ditolak/terblokir, komentar peserta, tautan bukti dan ID isu. Untuk isu isi dampak, langkah, harapan, aktual, prioritas, pemilik dan hasil uji ulang. Jalankan U12 dengan akun tertaut yang telah disiapkan untuk klien sasaran. Untuk demo lokal, Alya dan Nadia sudah tertaut ke data contoh masing-masing.

## Keputusan dan tanda tangan

Keputusan awal **PENDING**. Setelah sesi, stakeholder memilih Diterima, Diterima dengan isu tersisa, Ditolak, atau Pending. Catat nama, peran, tanda tangan, waktu, build, hasil tiap kriteria, isu terbuka dan tenggat uji ulang. Bukti smoke atau unit/widget QA tidak menggantikan keputusan peserta UAT.
