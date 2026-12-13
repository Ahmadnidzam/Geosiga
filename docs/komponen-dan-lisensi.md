# Komponen dan Lisensi

[← Kembali ke README](../README.md)

Daftar dependensi langsung per 13 Desember 2026, disusun dari `server/composer.lock`, `server/package-lock.json`, dan `mobile/pubspec.lock`. Berkas kunci tersebut memuat dependensi turunan secara lengkap.

Dependensi PHP untuk produksi berlisensi MIT, BSD-3-Clause, atau Apache-2.0. Paket `nette/*` menawarkan pilihan BSD-3-Clause atau GPL; GEOSIGA memakai pilihan BSD-3-Clause.

## Server dan panel web

| Komponen | Versi | Lisensi | Sumber | Peran |
|---|---|---|---|---|
| PHP | 8.5 | PHP License 3.01 | [php.net](https://www.php.net) | Runtime |
| Laravel Framework | 13.46.0 | MIT | [laravel/framework](https://github.com/laravel/framework) | Kerangka server, API, dan panel |
| Laravel Tinker | 3.2.0 | MIT | [laravel/tinker](https://github.com/laravel/tinker) | Konsol pengelolaan |
| Guzzle | 8.7 | MIT | [guzzle/guzzle](https://github.com/guzzle/guzzle) | Klien HTTP |
| MariaDB (kompatibel MySQL) | 10.11 | GPL-2.0 | [mariadb.org](https://mariadb.org) | Basis data |
| MapLibre GL JS | 6.22.0 | BSD-3-Clause | [maplibre-gl-js](https://github.com/maplibre/maplibre-gl-js) | Peta panel |
| Kumbh Sans (Fontsource) | 5.3.1 | SIL OFL 1.1 | [fontsource.org](https://fontsource.org/fonts/kumbh-sans) | Fon web |
| Tailwind CSS | 4.3.5 | MIT | [tailwindcss](https://github.com/tailwindlabs/tailwindcss) | Alat build gaya |
| Vite | 8.4.2 | MIT | [vite](https://github.com/vitejs/vite) | Alat build aset |
| laravel-vite-plugin | 3.2.1 | MIT | [laravel/vite-plugin](https://github.com/laravel/vite-plugin) | Alat build aset |
| concurrently | 10.1.0 | MIT | [concurrently](https://github.com/open-cli-tools/concurrently) | Alat pengembangan |

Alat uji dan pengembangan PHP: PHPUnit 12.5.48 (BSD-3-Clause), Mockery 1.6.15 (BSD-3-Clause), serta Faker 1.24.1, Pint 1.32.3, Pail 1.3.0, Pao 1.1.6, dan Collision 8.9.6 (MIT).

## Aplikasi Android

Paket Dart tersedia di `https://pub.dev/packages/<nama paket>`.

| Komponen | Versi | Lisensi | Sumber | Peran |
|---|---|---|---|---|
| Flutter | 3.35.7 | BSD-3-Clause | [flutter.dev](https://flutter.dev) | Kerangka aplikasi |
| flutter_map | 8.3.2 | BSD-3-Clause | pub.dev | Peta |
| latlong2 | 0.10.1 | Apache-2.0 | pub.dev | Koordinat dan jarak |
| llama_flutter_android | 0.2.6 | MIT | pub.dev | Penghubung llama.cpp |
| llama.cpp | b8201 | MIT | [llama.cpp](https://github.com/ggml-org/llama.cpp) | Menjalankan AI offline |
| Qwen3.5-2B Q4_0 (GGUF) | revisi `f6d5376` | Apache-2.0 | [Hugging Face](https://huggingface.co/unsloth/Qwen3.5-2B-GGUF) | Model AI offline, unduhan terpisah |
| speech_to_text | 7.4.0 | BSD-3-Clause | pub.dev | Mikrofon asisten |
| flutter_tts | 4.2.5 | MIT | pub.dev | Pembacaan suara |
| flutter_local_notifications | 20.1.0 | BSD-3-Clause | pub.dev | Pemberitahuan bertingkat |
| firebase_core, firebase_messaging | 5.1.0, 17.0.1 | BSD-3-Clause | pub.dev | Penerima push |
| geolocator | 14.0.2 | MIT | pub.dev | Lokasi setelah persetujuan |
| shared_preferences | 2.5.5 | BSD-3-Clause | pub.dev | Penyimpanan lokal |
| http, path_provider, url_launcher, crypto | 1.7.0, 2.1.5, 6.3.2, 3.0.8 | BSD-3-Clause | pub.dev | Utilitas |
| timezone | 0.10.1 | BSD-2-Clause | pub.dev | Zona waktu |
| cupertino_icons | 1.0.9 | MIT | pub.dev | Ikon |
| Atkinson Hyperlegible | TTF | SIL OFL 1.1 | [Braille Institute](https://www.brailleinstitute.org/freefont) | Fon; teks lisensi di `mobile/assets/fonts/OFL.txt` |

## Data dan aset

| Data atau aset | Ketentuan | Keterangan |
|---|---|---|
| MAGMA Indonesia, PVMBG | Ketentuan MAGMA API Hackathon 2026 | Diakses lewat server GEOSIGA |
| [Data Terbuka BMKG](https://data.bmkg.go.id) | Ketentuan BMKG, wajib atribusi | Gempa dan peringatan dini cuaca |
| [OpenStreetMap](https://www.openstreetmap.org/copyright) | ODbL 1.0 | Jalan, sungai, nama tempat, dan batas wilayah; © OpenStreetMap contributors |
| Koordinat gunung api | CC0 (Wikidata); Kelud dari Global Volcanism Program | Letak puncak saja |
| [Buku Saku BNPB, Edisi 2012](https://www.bnpb.go.id/storage/app/media/uploads/migration/pubs/478.pdf) | Publikasi BNPB | Rujukan templat langkah, ditulis ulang dengan menyebut halaman |
| Nada peringatan | Karya tim | Dihasilkan oleh `tools/sounds/make_alert_tones.py` |
| Ilustrasi Merapi dan fase bencana | Dibuat tim dengan generator gambar AI | Dipakai di aplikasi dan web |

Tata letak halaman web terinspirasi rancangan publik "Adventure Travel Booking Website" karya Ronas IT. Kode GEOSIGA ditulis sendiri untuk isi dan mereknya.

## Komponen proprietary, alasan, dan penggantinya

Disusun sesuai ketentuan 10.5 sampai 10.7. Pengganti di bawah dapat diintegrasikan, tetapi belum dipasang kecuali disebutkan lain.

| Komponen | Kegunaan | Alasan dipilih | Alternatif open source | Perbedaan bila diganti |
|---|---|---|---|---|
| Firebase Cloud Messaging (Google) | Push peringatan | Peringatan dapat diterima saat aplikasi tertutup lewat layanan yang umumnya sudah ada di HP Android, tanpa aplikasi tambahan | ntfy atau UnifiedPush melalui antarmuka `PushChannel` | Perlu server push sendiri dan penerima push di HP. Sebagai cadangan yang sudah ada, aplikasi memeriksa peringatan saat dibuka |
| z.ai API (`glm-5.3-flash`) | AI online, opsional | Server demo (2 vCPU) tidak memadai untuk menjalankan model bahasa dengan cepat bagi banyak warga | Sudah terpasang: templat di server, asisten berbasis aturan, dan Qwen3.5-2B melalui llama.cpp di HP | Susunan kalimat lebih kaku dan berita tidak diringkas AI. Status, tingkat peringatan, dan rute tidak terpengaruh |
| Google Play Services (`play-services-location`, `play-services-cloud-messaging`, dan pustaka pendukungnya) | Lokasi dan penerimaan push | Dibawa oleh `geolocator` dan `firebase_messaging`; lokasi gabungan GPS, Wi-Fi, dan seluler lebih cepat didapat | `LocationManager` bawaan Android (AOSP), didukung `geolocator`; untuk push, lihat baris pertama | Lokasi pertama bisa lebih lama, terutama di dalam ruangan |

Hosting server demo memakai Cloudflare Tunnel untuk HTTPS karena VPS tidak memiliki port 443 publik. Ini bukan bagian dari kode aplikasi dan dapat diganti Let's Encrypt dengan port 443 langsung, atau frp. Klien `cloudflared` berlisensi Apache-2.0.

## Layanan luar berbasis open source

| Layanan | Kegunaan | Keterangan |
|---|---|---|
| Relai SMS Gateway for Android (`sms-gate.app`) | SMS kode verifikasi | Apache-2.0; dapat di-host sendiri dengan mengganti `SMS_GATEWAY_URL` |
| OpenFreeMap | Peta dasar panel | Dapat di-host sendiri |
| Ubin `tile.openstreetmap.org` | Peta dasar nasional | Dapat di-host sendiri |
| Overpass API | Jalan di luar Magelang | Dapat di-host sendiri |

Token dan cache MAGMA disimpan di MariaDB dan penyimpanan server sendiri, tanpa layanan cache pihak ketiga.

Hasil pemindaian kerentanan: [keamanan.md](keamanan.md). Penggunaan AI: [pengungkapan-ai.md](pengungkapan-ai.md).
