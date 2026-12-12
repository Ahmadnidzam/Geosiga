# Pemanfaatan API MAGMA

[← Kembali ke README](../README.md)

API MAGMA adalah sumber utama GEOSIGA. Data Terbuka BMKG melengkapi informasi gempa dan cuaca.

## Data yang dipakai

| Data resmi | Jadwal ambil | Dipakai untuk |
|---|---|---|
| Status tingkat aktivitas gunung api | 1 menit | Beranda, halaman Gunung Api, peta, peringatan, halaman depan web |
| Pemberitahuan letusan (VEN) | 1 menit | Berita |
| Tanggapan gerakan tanah | 3 menit | Peringatan dan berita |
| Laporan khusus | 5 menit | Berita |
| Kajian gempa dan tsunami | 5 menit | Berita |
| Laporan aktivitas Gunung Merapi beserta rekomendasi | 5 menit | Langkah tindakan, ringkasan, dan asisten |
| Peta KRB, zona rekomendasi, kerentanan dan prakiraan gerakan tanah, KRB gempa | Harian untuk wilayah demo; saat dibuka untuk peta nasional | Lapisan peta dan rute evakuasi |

## Pemakaian yang tertib

Pengamanan berikut diterapkan di kode:

| Ketentuan | Penerapan |
|---|---|
| Hanya dari sisi server | Seluruh panggilan lewat `MagmaClient` dan `HazardMap`; aplikasi dan browser hanya memanggil server GEOSIGA |
| Kredensial aman | Dibaca dari variabel lingkungan; token disimpan terenkripsi dan dipakai ulang |
| Batas login | Satu slot login per jam, dipesan sebelum mencoba sehingga percobaan gagal ikut terhitung |
| Batas permintaan | Penghitung lokal per menit dan per hari; jadwal dijaga di bawah 85% kuota harian oleh uji otomatis |
| Penolakan karena batas | Semua permintaan berhenti selama waktu `Retry-After` |
| Cache | Data disimpan di basis data; ubin zona disimpan di server selama 24 jam |

Kode: [`MagmaClient.php`](../server/app/Services/Magma/MagmaClient.php). Uji: [`MagmaClientTest.php`](../server/tests/Feature/MagmaClientTest.php) dan [`PollingBudgetTest.php`](../server/tests/Feature/PollingBudgetTest.php). Uji otomatis memakai respons tiruan sehingga tidak memanggil API asli.

## Akurasi dan atribusi

- Status dan tingkat aktivitas disalin sebagai teks dari MAGMA, tanpa perubahan dan tanpa prakiraan.
- Tampilan informasi mencantumkan sumber, waktu, dan keterangan bahwa GEOSIGA bukan kanal peringatan resmi PVMBG.
- Setiap respons API GEOSIGA membawa waktu pengambilan dan penanda `stale`. Data yang melewati batas waktu ditandai "TIDAK TERKINI"; di halaman depan web, data itu tidak ditampilkan.
- Bila akses API MAGMA tidak aktif, aplikasi memberi tahu bahwa data terkini tidak tersedia.
- Nama sumber ditulis tanpa memakai logo PVMBG, Badan Geologi, atau Kementerian ESDM.
