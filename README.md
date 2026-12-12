<p align="center">
  <img src="server/public/logo-geosiga.png" alt="Logo GEOSIGA" width="120">
</p>

<h1 align="center">GEOSIGA</h1>

<p align="center">
  <strong>Siap · Pahami · Selamat</strong><br>
  Pendamping warga sebelum, saat, dan sesudah bencana geologi.<br>
  Karya untuk MAGMA API Hackathon 2026.
</p>

GEOSIGA mengubah informasi resmi MAGMA Indonesia menjadi peringatan sesuai lokasi, langkah yang jelas, dan rute evakuasi yang tetap bisa dibuka tanpa sinyal.

Halaman ini adalah **peta dokumen**: setiap bahan pengumpulan ada di folder kode sumber ini, dan tabel di bawah menunjukkan letaknya.

## Letak bahan pengumpulan

| No. | Bahan yang diminta | Letak |
|---|---|---|
| 1 | Kode sumber: server dan panel web BPBD | [`server/`](server/) |
| | Kode sumber: aplikasi Android | [`mobile/`](mobile/) |
| | Kode sumber: alat pembuat aset peta dan nada | [`tools/`](tools/) |
| 2 | Aplikasi Android siap pasang (APK) | [`pengumpulan/geosiga.apk`](pengumpulan/geosiga.apk) |
| | Aplikasi web yang berjalan | <https://geosigaa.my.id> |
| 3 | Nama, deskripsi, masalah, dan fitur utama | [`docs/deskripsi-aplikasi.md`](docs/deskripsi-aplikasi.md) |
| | Cara kerja, arsitektur, dan teknologi | [`docs/cara-kerja.md`](docs/cara-kerja.md) |
| | Pemanfaatan API MAGMA | [`docs/pemanfaatan-api-magma.md`](docs/pemanfaatan-api-magma.md) |
| | Petunjuk instalasi dan penggunaan | [`docs/instalasi-dan-penggunaan.md`](docs/instalasi-dan-penggunaan.md) |
| | Repositori kode sumber | <https://github.com/Ahmadnidzam/Geosiga> |
| 4 | Video demonstrasi | Menyusul di folder [`pengumpulan/`](pengumpulan/) |
| 5 | Daftar komponen, versi, sumber, dan lisensi | [`docs/komponen-dan-lisensi.md`](docs/komponen-dan-lisensi.md) |
| 6 | Keamanan dan hasil pemindaian dependensi | [`docs/keamanan.md`](docs/keamanan.md) |
| 7 | Asisten AI yang digunakan dan kegunaannya | [`docs/pengungkapan-ai.md`](docs/pengungkapan-ai.md) |
| 8 | Contoh konfigurasi tanpa kredensial | [`server/.env.example`](server/.env.example) |
| 9 | Kebijakan privasi aplikasi | [`mobile/assets/kebijakan-privasi.md`](mobile/assets/kebijakan-privasi.md) |

## Mulai dari mana

| Saya ingin | Buka |
|---|---|
| Mengenal GEOSIGA dalam beberapa menit | [Deskripsi aplikasi](docs/deskripsi-aplikasi.md) |
| Langsung mencoba | [Memasang APK](docs/instalasi-dan-penggunaan.md#1-mencoba-aplikasi-android) |
| Menjalankan dari kode sumber | [Menjalankan server](docs/instalasi-dan-penggunaan.md#3-menjalankan-server-dari-kode-sumber) |
| Melihat bagaimana data MAGMA dipakai | [Pemanfaatan API MAGMA](docs/pemanfaatan-api-magma.md) |
| Memeriksa kode | [Peta kode sumber](docs/cara-kerja.md#peta-kode-sumber) |

## Sumber data

Sumber: MAGMA Indonesia, PVMBG. Dilengkapi Data Terbuka BMKG, panduan BNPB, dan peta © OpenStreetMap contributors.

GEOSIGA adalah aplikasi pendamping dan **bukan kanal peringatan resmi PVMBG**. Status gunung api ditampilkan persis seperti yang diterbitkan MAGMA Indonesia.
