# Rancangan: Pustaka Peta, Rute Evakuasi, dan Peta Dasar Luring

> **Pembaruan 11 Des 2026:** rute dihitung di HP dengan A* atas graf jalan OSM yang dibundel (GraphHopper di server opsional), peta dasar vektor sederhana dengan flutter_map, mode jalan kaki saja (13 Des 2026). Lihat `plan/PM/KEPUTUSAN.md`.
>
> Status: arah rancangan disetujui 10 Desember 2026. Belum ada yang dibangun atau diuji. Bagian bertanda **(usulan)** masih perlu disetujui.
> Rujukan: `plan/PRD-geosiga.md` (bagian Rencana pengujian, U-2).

## 1. Tujuan

Aplikasi tetap dapat menampilkan peta Kabupaten Magelang dan rute ke titik kumpul tanpa jaringan. Peta dasar disimpan di aplikasi, sedangkan rute dan penanda digambar di atasnya dan diganti saat informasi baru datang.

## 2. Sumber data dan ketentuan

| Kebutuhan | Sumber | Ketentuan |
|---|---|---|
| Peta dasar di aplikasi | Data jalan OpenStreetMap untuk Jawa dari Geofabrik (sekitar 900 MB), dipotong khusus Kabupaten Magelang | Atribusi "© OpenStreetMap contributors" wajib di aplikasi dan dokumentasi |
| Peta di dasbor pemda | OpenFreeMap | Gratis, tanpa kunci API |
| Perhitungan rute | GraphHopper (lisensi Apache-2.0) dengan data jalan Magelang | Komponen open source |
| Gambar zona bahaya | Peta MAGMA sebagai latar | Tidak dipakai untuk menghitung rute |
| Zona yang harus dihindari | Ditentukan pemda atau BPBD di dasbor (usulan) | Menunggu persetujuan |

- Peta dari server resmi OpenStreetMap tidak boleh dipakai, karena ketentuannya melarang pengunduhan massal dan penyimpanan untuk pemakaian luring.

## 3. Struktur pustaka `geosiga_map` (usulan)

Satu pustaka Flutter di dalam repositori proyek. Bagian lain aplikasi hanya mengirim data; pustaka yang mengurus cara menampilkannya.

| Lapis | Isi | Kapan diperbarui |
|---|---|---|
| 1. Peta dasar | Gambar jalan dan tempat di Kabupaten Magelang | Tidak pernah ditimpa; ikut di dalam aplikasi |
| 2. Zona | Zona yang harus dihindari, jalan yang ditutup, dan gambar zona bahaya | Diganti saat ada data baru |
| 3. Titik | Posisi pengguna, titik kumpul, dan kontak darurat | Diganti saat data berubah atau pengguna berpindah |
| 4. Rute | Garis rute dan urutan petunjuk jalan | Dihitung ulang saat posisi, titik kumpul, atau zona berubah |

Masukan yang diterima pustaka dari bagian lain aplikasi:

- daftar zona (bentuk, jenis, dan waktu data),
- daftar titik (posisi, jenis, dan nama),
- posisi pengguna,
- rute hasil perhitungan (bentuk garis, jarak, waktu tempuh, mode perjalanan, dan waktu perhitungan).

Keluaran pustaka: tampilan peta, serta peristiwa saat pengguna mengetuk zona, titik, atau rute.

## 4. Perhitungan rute

- **Masukan:** posisi pengguna, titik kumpul tujuan, zona yang harus dihindari, dan mode perjalanan.
- **Proses:** GraphHopper berjalan di perangkat dengan data jalan Magelang yang sudah tersimpan.
- **Keluaran:** garis rute, jarak, perkiraan waktu, dan urutan petunjuk jalan. AI hanya menerangkan hasil ini dalam bahasa sehari-hari.
- **Mode perjalanan (usulan):** jalan kaki sebagai bawaan, dengan motor dan mobil sebagai pilihan. Daftar mode yang didukung GraphHopper belum diverifikasi.
- **Jalan yang ditutup:** pemda menandainya di dasbor, lalu rute dihitung ulang. Peta dasar tidak diubah.
- **Bila rute gagal dihitung (usulan):** aplikasi menampilkan arah dan jarak garis lurus ke titik kumpul, dengan keterangan bahwa itu petunjuk arah dan bukan rute.

## 5. Medan

- Rute selalu mengikuti jalan yang ada di data OpenStreetMap, sehingga tidak memotong lereng atau kawasan tanpa jalan.
- Perhitungan ketinggian sepanjang rute (untuk menandai rute yang menanjak) bersifat opsional. Sumber data ketinggiannya belum diteliti.
- Di wilayah pedesaan, data jalan kecil di OpenStreetMap bisa belum lengkap.

## 6. Pembangunan aset peta (usulan)

Dilakukan sekali di komputer pengembang, bukan di perangkat pengguna:

1. Mengunduh data OpenStreetMap Jawa dari Geofabrik.
2. Memotongnya untuk wilayah Kabupaten Magelang dan sekitarnya.
3. Membangun berkas peta dasar untuk aplikasi.
4. Membangun data rute untuk GraphHopper.
5. Memasukkan keduanya ke dalam aplikasi, dengan atribusi OpenStreetMap.

## 7. Pengujian U-2 (diperluas)

Dilaksanakan pada sesi berikutnya di Redmi Note 10 5G.

| Bagian | Yang diuji | Syarat lulus |
|---|---|---|
| U-2a | Pembangunan aset peta | Berkas peta dasar dan data rute Kabupaten Magelang berhasil dibuat; ukurannya dicatat |
| U-2b | Peta dasar saat luring | Peta Magelang tampil di aplikasi dalam mode pesawat |
| U-2c | Penimpaan lapisan | Rute, titik kumpul, dan zona tergambar di atas peta dasar, lalu berganti saat data baru dikirim |
| U-2d | Rute saat luring | Rute ke titik kumpul terhitung dalam mode pesawat dan digambar di peta |
| U-2e | Zona terlarang | Rute tidak melewati zona terlarang yang ditentukan |

## 8. Belum terverifikasi

- Ukuran berkas peta Magelang setelah dipotong.
- Alat untuk membangun berkas peta di Windows.
- Cara memuat berkas peta ke plugin Flutter dari MapLibre. Teks lisensi plugin itu juga perlu diperiksa manual.
- Apakah GraphHopper dapat menerima zona terlarang secara langsung atau harus memilih dari beberapa rute alternatif.
- Integrasi GraphHopper dengan Flutter.

## 9. Pekerjaan sesi berikutnya

1. Menetapkan mode perjalanan (mesin routing: GraphHopper, diputuskan 11 Des 2026).
2. Membangun aset peta Kabupaten Magelang (U-2a).
3. Membuat kerangka aplikasi Flutter dan menjalankan U-1, U-2b sampai U-2e, U-3, dan U-4 sesuai urutan di `plan/PRD-geosiga.md`.
4. Mencatat hasil dan keputusan baru di `plan/PM/`.
