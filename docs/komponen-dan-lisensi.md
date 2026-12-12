# Komponen, Lisensi, dan Audit Dependensi GEOSIGA

Dokumen ini memenuhi butir DOC-01 (Peraturan 10.5–10.6). Daftar dibuat 11 Des 2026 dari `server/composer.lock`, `server/package.json`, `mobile/pubspec.lock`, dan `mobile/packages/geosiga_map/pubspec.lock`. Daftar ini memuat dependensi langsung. Dependensi turunan server (`composer licenses --no-dev`) seluruhnya berlisensi MIT, BSD-3-Clause, atau Apache-2.0.

## Server (`server/`)

| Komponen | Versi | Lisensi | Peran |
|---|---|---|---|
| PHP | 8.5 | PHP License 3.01 | Runtime |
| Laravel Framework | 13.46 | MIT | Kerangka server, API, dan halaman pemda (Blade) |
| MySQL / MariaDB | 10.11 (lokal) | GPL-2.0 | Basis data |
| Guzzle | 8.7 | MIT | Klien HTTP ke MAGMA, BMKG, FCM, dan z.ai |
| MapLibre GL JS | 6.22 | BSD-3-Clause | Peta di halaman pemda |
| Tailwind CSS | 4 | MIT | Gaya halaman pemda (alat build) |
| Vite | 8 | MIT | Build aset (alat build) |
| Fraunces, Atkinson Hyperlegible, JetBrains Mono (@fontsource) | 5.3 | SIL OFL 1.1 | Fon, di-host sendiri |

## Aplikasi Android (`mobile/`)

| Komponen | Versi | Lisensi | Peran |
|---|---|---|---|
| Flutter | 3.35.7 | BSD-3-Clause | Kerangka aplikasi |
| flutter_map | 8.3.2 | BSD-3-Clause | Menggambar peta dasar luring dan peta nasional |
| latlong2 | 0.10.1 | Apache-2.0 | Koordinat dan jarak |
| llama_flutter_android | 0.2.6 | MIT | Pengikat llama.cpp untuk Android |
| llama.cpp | b8201 (dibundel plugin) | MIT | Runtime model luring |
| Qwen3.5-2B Q4_0 (GGUF dari unsloth) | revisi `f6d5376` | Apache-2.0 | Model AI luring; diunduh opsional, tidak diubah |
| flutter_tts | 4.2.5 | MIT | Pembacaan suara (memakai mesin TTS Android) |
| flutter_local_notifications | 20.1.0 | BSD-3-Clause | Notifikasi bertingkat, layar penuh, dan pengulangan |
| firebase_core, firebase_messaging | 5.1.0, 17.0.1 | BSD-3-Clause (pustaka klien) | Menerima push FCM |
| geolocator | 14.0.2 | MIT | Lokasi GPS (setelah persetujuan) |
| shared_preferences | 2.5.5 | BSD-3-Clause | Penyimpanan lokal (cache, paket evakuasi) |
| http, crypto, path_provider, url_launcher, timezone | 1.7, 3.0.8, 2.1.5, 6.3.2, 0.10.1 | BSD-3/BSD-2-Clause | Utilitas |
| Atkinson Hyperlegible (TTF) | — | SIL OFL 1.1 | Fon, berkas lisensi di `mobile/assets/fonts/OFL.txt` |

## Data

| Data | Lisensi | Catatan |
|---|---|---|
| OpenStreetMap (jalan, sungai, nama tempat, batas Kabupaten Magelang) | ODbL 1.0 | Diambil sekali lewat Overpass dan Nominatim oleh `tools/map-assets/build_magelang.py`. Atribusi "© OpenStreetMap contributors" tampil di peta |
| Jalan OpenStreetMap di sekitar warga terdampak di luar Magelang | ODbL 1.0 | Diambil server lewat Overpass per petak saat dibutuhkan, disimpan 30 hari; perlu `python3` di server |
| Koordinat 69 gunung api (`server/database/data/volcanoes.json`) | CC0 (Wikidata); Kelud dari Global Volcanism Program | Hanya letak puncak; status tetap dari MAGMA |
| MAGMA Indonesia (PVMBG) | Sesuai ketentuan MAGMA API Hack 2026 | Hanya lewat API resmi dari server; tidak dibagikan ke pihak ketiga tanpa izin tertulis |
| Data Terbuka BMKG | Sesuai ketentuan BMKG | Pelengkap; sumber dicantumkan |

## Layanan proprietary dan penggantinya

| Layanan | Dipakai untuk | Pengganti open source / cadangan |
|---|---|---|
| Firebase Cloud Messaging | Push peringatan | Kanal push di server adalah antarmuka `PushChannel` yang bisa ditukar (misalnya ntfy atau UnifiedPush). Aplikasi juga memeriksa peringatan sendiri saat dibuka dan menampilkan notifikasi dalam aplikasi |
| z.ai API | Arahan AI daring | Mati secara bawaan (`GEOSIGA_AI_ENABLED=false`) sampai ada izin panitia. Penggantinya templat arahan berbasis aturan di server dan model Qwen luring di HP |
| Relai cloud SMS Gateway for Android (`api.sms-gate.app`) | Mengirim SMS OTP verifikasi nomor HP lewat HP Android tim (aplikasi `capcom6/android-sms-gateway` v1.79.6, Apache-2.0) | Perangkat lunak relainya open source (`android-sms-gateway/server`, Apache-2.0) dan bisa di-host sendiri; cukup ganti `SMS_GATEWAY_URL` |
| Ubin peta OpenFreeMap (halaman pemda) | Peta dasar web | Perangkat lunaknya open source dan bisa di-host sendiri; datanya OSM |
| Ubin standar OpenStreetMap (`tile.openstreetmap.org`, tab Peta di aplikasi) | Peta dasar nasional daring | Perangkat lunaknya open source dan bisa di-host sendiri; datanya OSM. Layanan sukarela tanpa jaminan: untuk pemakaian luas, ganti ke server ubin sendiri |

## Pengungkapan AI

- **AI daring (z.ai):** bila diaktifkan, hanya menyesuaikan templat arahan dengan rekomendasi resmi dan lokasi. Keluarannya divalidasi: tidak menambah langkah, tidak mengubah status, dan tidak memprediksi. Jawabannya diberi label AI. Bila validasi gagal, yang tampil adalah templat.
- **AI luring (Qwen3.5-2B):** hanya mengklasifikasi jenis pertanyaan warga. Isi jawaban selalu kutipan data tersimpan (langkah, titik kumpul, status beserta waktunya). Pertanyaan tidak meninggalkan HP.
- **Rute** dihitung dengan algoritme A* di atas graf jalan OSM, tidak oleh AI.

## Audit dependensi (11 Des 2026)

| Perintah | Hasil |
|---|---|
| `composer audit` (server) | Tidak ada advisori keamanan |
| `npm audit` (server) | 0 kerentanan |
| Flutter (`pub`) | Belum ada alat audit advisori resmi. Versi dikunci di `pubspec.lock` |
