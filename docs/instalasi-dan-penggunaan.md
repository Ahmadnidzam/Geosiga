# Petunjuk Instalasi dan Penggunaan

[← Kembali ke README](../README.md)

## 1. Mencoba aplikasi Android

**Kebutuhan:** Android 13 ke atas. AI offline memerlukan RAM minimal 6 GB dan ruang tambahan sekitar 1,2 GB; pada HP lain, asisten berbasis aturan tetap tersedia.

1. Salin [`pengumpulan/geosiga.apk`](../pengumpulan/geosiga.apk) ke HP, atau unduh dari <https://geosigaa.my.id/unduh>.
2. Buka berkasnya dan izinkan pemasangan dari sumber tersebut.
3. Buka GEOSIGA, baca persetujuan privasi, lalu beri izin lokasi dan notifikasi.

| Menu | Kegunaan |
|---|---|
| Beranda | Keadaan di sekitar lokasi dan pintasan fitur |
| Peta | Peta nasional gunung api, peringatan, dan zona |
| Evakuasi | Langkah dan rute, aktif ketika lokasi terdampak |
| Berita | Siaran resmi MAGMA |
| Waspada | Semua peringatan aktif |
| ☰ | Pengaturan, bacakan halaman, dan minta bantuan |

**Cara tercepat melihat alur evakuasi:** Beranda → Simulasi → pilih skenario. Semua layarnya berlabel SIMULASI dan memerlukan internet saat dimulai.

## 2. Mencoba web

- Halaman publik: <https://geosigaa.my.id>
- Panel BPBD: <https://geosigaa.my.id/masuk>

Panel tidak memiliki pendaftaran publik. Akun dibuat oleh admin server (lihat bagian 3) dan terikat pada satu wilayah.

## 3. Menjalankan server dari kode sumber

**Kebutuhan:** PHP 8.4 ke atas, Composer, Node.js, MySQL atau MariaDB, serta Python 3 (hanya untuk menyiapkan peta di luar Magelang).

```bash
cd server
composer install
cp .env.example .env
php artisan key:generate
```

Buat basis data `geosiga`, isi variabel di `.env`, lalu:

```bash
php artisan migrate --seed
php artisan geosiga:region kabupaten-magelang database/data/kabupaten-magelang.geojson \
  --name="Kabupaten Magelang" --province="Jawa Tengah" --volcano=Merapi
php artisan geosiga:user admin@contoh.test --name="Petugas Demo" --role=pemda --region=kabupaten-magelang
npm install
npm run build
```

Perintah `geosiga:user` menampilkan kata sandi acak satu kali.

| Variabel | Keterangan |
|---|---|
| `DB_*` | Koneksi basis data |
| `MAGMA_APP_ID`, `MAGMA_SECRET_KEY` | Kredensial API MAGMA dari panitia |
| `GEOSIGA_AI_ENABLED`, `ZAI_API_KEY` | Opsional, untuk AI online |
| `FCM_PROJECT_ID`, `FCM_CREDENTIALS` | Opsional, untuk push; berisi path berkas service account di luar repositori |
| `SMS_GATEWAY_*` | Opsional, untuk verifikasi nomor HP |

Isi kredensial MAGMA **sebelum** menjalankan penjadwal, karena setiap percobaan login memakai slot satu jam.

```bash
php artisan serve          # terminal 1
php artisan schedule:work  # terminal 2
```

Buka <http://localhost:8000>. Jangan menjalankan penjadwal di dua mesin dengan kredensial yang sama.

## 4. Membangun aplikasi Android

**Kebutuhan:** Flutter 3.35 atau yang lebih baru, Android SDK, dan NDK.

```bash
cd mobile
flutter pub get

# Server lokal; HTTP hanya diizinkan pada build debug
flutter run --dart-define=GEOSIGA_API=http://ALAMAT-IP-KOMPUTER:8000

# APK rilis; server wajib HTTPS
flutter build apk --release --dart-define=GEOSIGA_API=https://geosigaa.my.id
```

Untuk mengakses server lokal dari HP, jalankan `php artisan serve --host=0.0.0.0`.

`mobile/android/app/google-services.json` adalah konfigurasi klien Firebase yang memang ikut dalam aplikasi, bukan kunci server.

## 5. Menjalankan uji otomatis

```bash
cd server && php artisan test
cd mobile && flutter analyze && flutter test
cd mobile/packages/geosiga_map && flutter test
```

Hasil 13 Desember 2026: 96 uji server, 47 uji aplikasi, dan 11 uji pustaka peta lulus.
