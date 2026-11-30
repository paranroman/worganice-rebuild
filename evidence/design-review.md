# Bukti peninjauan desain Rose

Referensi mobile `Untitled (1).pdf` memakai grid 390 × 844. Halaman 2 menetapkan Inter, tata letak, palet, dan radius. Halaman 14, 15, 16, 19, 28, 32, 42, 46–48, dan 71 menjadi referensi layar masuk, beranda WO, daftar utama, dan empat tab Klien. PDF `Untitled.pdf` memberi acuan layar desktop dan terminologi tugas.

| Layar | Elemen yang dibandingkan |
|---|---|
| Masuk | Header putih, judul/inter, ilustrasi mawar, dua field berurutan, tombol utama WO dan tombol lembut Klien |
| Beranda WO | Judul dua baris, kartu ringkasan tiga metrik, pencarian/filter, kartu acara putih dan lima tab bawah |
| Acara Klien | Judul dan salam, mawar, kartu acara baca saja, kartu progres rose, dan empat tab bawah |
| Paket, Persiapan, Vendor Klien | Judul dan konteks, kartu putih beraturan, penekanan status sage, tindakan bantuan ketika relevan |

Warna inti diimplementasikan dari token PDF `#FFF9F6`, `#542E3C`, `#924D65`, `#756068`, `#EADADD`, `#F8E9EC` dan `#47634C`. Font Inter 400/600/700 dibundel. Ilustrasi mawar berasal dari PDF pengguna. Penempatan komponen utama mengikuti referensi. Data hidup, ukuran area aman Android, serta fungsi masuk Firebase, keluar dan muat ulang memberi perbedaan dari mockup. Verifikasi dilakukan per layar utama dan belum berupa perbandingan piksel untuk seluruh 49 kondisi desain.

Pada uji awal build 2, header dapat meluap ketika teks dan aksi mempersempit ruang. Header dibuat menyesuaikan ruang yang tersedia pada build 3. Gradle dan penyusunan aset uji dipindah ke direktori Temp Windows karena penyimpanan perantara OneDrive menolak akses.
