<p align="center">
  <img src="server/public/logo-geosiga.png" alt="Logo GEOSIGA" width="120">
</p>

<h1 align="center">GEOSIGA</h1>

<p align="center">
  <strong>Siap · Pahami · Selamat</strong><br>
  Pendamping warga sebelum, saat, dan sesudah bencana geologi.<br>
  Karya untuk MAGMA API Hackathon 2026.
</p>

<p align="center">
  <a href="https://youtu.be/LLcqiXUMr2k"><img alt="Tonton video demo" src="https://img.shields.io/badge/Video_demo-YouTube-FF0000?logo=youtube&logoColor=white"></a>
  <a href="https://geosigaa.my.id"><img alt="Buka situs" src="https://img.shields.io/badge/Situs-geosigaa.my.id-C75000"></a>
  <a href="https://geosigaa.my.id/unduh"><img alt="Unduh APK" src="https://img.shields.io/badge/APK-Android_13%2B-3DDC84?logo=android&logoColor=white"></a>
</p>

<p align="center">
  <img alt="Flutter 3.35" src="https://img.shields.io/badge/Flutter-3.35-02569B?logo=flutter&logoColor=white">
  <img alt="Dart 3.9" src="https://img.shields.io/badge/Dart-3.9-0175C2?logo=dart&logoColor=white">
  <img alt="Laravel 13" src="https://img.shields.io/badge/Laravel-13-FF2D20?logo=laravel&logoColor=white">
  <img alt="PHP 8.4+" src="https://img.shields.io/badge/PHP-8.4%2B-777BB4?logo=php&logoColor=white">
  <img alt="MariaDB 10.11" src="https://img.shields.io/badge/MariaDB-10.11-003545?logo=mariadb&logoColor=white">
  <img alt="Tailwind CSS 4" src="https://img.shields.io/badge/Tailwind_CSS-4-06B6D4?logo=tailwindcss&logoColor=white">
  <img alt="MapLibre GL JS 6" src="https://img.shields.io/badge/MapLibre-6-396CB2?logo=maplibre&logoColor=white">
  <img alt="Firebase Cloud Messaging" src="https://img.shields.io/badge/Firebase-Cloud_Messaging-DD2C00?logo=firebase&logoColor=white">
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
| 4 | Video demonstrasi | <https://youtu.be/LLcqiXUMr2k> |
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
