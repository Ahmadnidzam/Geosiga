# Rancangan Struktur Folder Repositori

> Status: **disetujui 11 Des 2026**; diperbarui 11 Des 2026 setelah stack server diganti ke Laravel fullstack (Blade). Folder `dashboard/` dihapus; halaman pemda menjadi bagian dari `server/`.
> Rujukan: `plan/PRD-geosiga.md` (bagian Files touched), `plan/rancangan-peta-dan-rute.md`.

## 1. Tingkat atas

```
GEOSIGA/
├── AGENTS.md, CLAUDE.md        aturan proyek untuk sesi AI
├── README.md                   ringkasan + cara menjalankan (DOC-01)
├── .gitignore
├── .opencode/                  agent PM, perintah, plugin pengingat (SETUP-03)
├── plan/                       perencanaan; plan/PM/ = status kerja
├── server/                     Laravel fullstack: API untuk mobile + halaman pemda (Blade)
├── mobile/                     aplikasi Flutter (Android 13+)
├── tools/                      skrip sekali jalan di komputer pengembang
└── docs/                       dokumentasi wajib lomba
```

Satu repositori untuk semua bagian, karena panitia meminta kode sumber dan riwayat Git sebagai satu kesatuan.

## 2. `server/` (Laravel fullstack, Blade)

Satu aplikasi Laravel melayani dua hal: API JSON untuk `mobile/` dan halaman web pemda (Blade) dengan login.

```
server/
├── composer.json
├── .env.example                daftar variabel lingkungan tanpa nilai rahasia
├── config/magma.php            alamat API, App ID, Secret Key dari env (BE-01)
├── app/
│   ├── Services/
│   │   ├── Magma/              klien MAGMA: login ≤ 1×/jam, token disimpan di cache server (BE-02)
│   │   ├── Bmkg/               klien BMKG (BE-03)
│   │   ├── Alerts/             deteksi perubahan + aturan tetap tingkat peringatan 1–3 (BE-05)
│   │   ├── Ai/                 penghubung z.ai + teks templat cadangan (BE-07)
│   │   └── Push/               kanal push yang bisa ditukar: FCM + cadangan (MB-04)
│   ├── Console/ atau routes/console.php   jadwal ambil data lewat scheduler Laravel (BE-04)
│   ├── Http/Controllers/
│   │   ├── Api/                endpoint JSON untuk mobile (BE-06)
│   │   └── Pemda/              halaman pemda: panduan, titik kumpul, peta ringkasan (BE-08, AD-01)
│   └── Models/
├── database/migrations/        skema basis data (menunggu keputusan; usulan SQLite)
├── resources/views/pemda/      tampilan Blade role pemerintah (AD-01)
├── routes/
│   ├── api.php                 rute API mobile
│   └── web.php                 rute halaman pemda (wajib login)
└── tests/                      Feature dan Unit; API MAGMA asli diganti tiruan (Http::fake)
```

- Pendaftaran akun publik dimatikan; akun pemda dibuat oleh admin, sesuai larangan fungsi unggah dan administrasi tanpa autentikasi (Ketentuan Teknis 7.1).
- Peta ringkasan di halaman pemda memakai MapLibre GL JS dengan OpenFreeMap (open source, tanpa kunci API).

## 3. `mobile/` (Flutter)

```
mobile/
├── pubspec.yaml
├── android/                    termasuk pustaka native llama.cpp (arm64-v8a)
├── packages/
│   └── geosiga_map/            pustaka peta: 4 lapis (dasar, zona, titik, rute)
├── assets/
│   └── map/                    peta dasar Magelang (besar, lihat bagian 6)
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── api/                klien ke server GEOSIGA (bukan ke MAGMA langsung)
│   │   ├── storage/            paket kejadian tersimpan + waktu pembaruan (MB-05)
│   │   ├── notifications/      notifikasi bertingkat, getar, layar penuh (MB-04)
│   │   ├── accessibility/      suara, teks besar, layar berkedip (MB-07)
│   │   └── attribution/        komponen "Sumber, waktu, bukan kanal resmi" dipakai semua panel
│   └── features/
│       ├── home/               beranda status (MB-02)
│       ├── action_popup/       popup tindakan (MB-03)
│       ├── assistant/          asisten daring/luring (MB-06)
│       ├── education/          materi pemda
│       └── simulation/         mode berlabel "SIMULASI" (MB-08)
└── test/
```

## 4. `tools/` dan `docs/`

```
tools/
└── map-assets/                 potong OSM Magelang, bangun peta dasar + data rute (U-2a)

docs/
├── instalasi.md                petunjuk instalasi dan penggunaan
├── komponen-dan-lisensi.md     nama, versi, sumber, lisensi; alternatif open source layanan proprietary
├── audit-dependensi/           hasil composer audit, npm audit, dan pemeriksaan Flutter
└── pengungkapan-ai.md          asisten AI yang dipakai saat pengembangan dan dalam aplikasi
```

## 5. Yang tidak masuk Git

| Berkas | Alasan | Cara mendapatkannya |
|---|---|---|
| `server/.env`, `plan/MAGMA.env` | Kredensial | Salin dari `.env.example`, isi lokal |
| Model GGUF (sekitar 1,16 GB) | Melebihi batas berkas GitHub 100 MB | Diunduh saat pemasangan; sumber dan versi dicatat di `docs/` |
| Data OSM mentah (sekitar 900 MB) dan data rute hasil bangun | Terlalu besar | Dibangun ulang dengan `tools/map-assets/` |
| `vendor/`, `node_modules/`, `public/build/`, `build/`, `.dart_tool/` | Dependensi dan hasil build | Dibangun ulang |

Pola `.gitignore` ditambahkan bersamaan dengan pembuatan masing-masing kerangka.

## 6. Alur data antarfolder

```
MAGMA API ─┐
           ├─> server Services ─> scheduler (cache) ─> Alerts ─┬─> routes/api.php ─> mobile/core/api ─> features
BMKG ──────┘                                                   ├─> halaman pemda (Blade, routes/web.php)
                                                               ├─> Ai (penjelasan; templat bila gagal)
                                                               └─> Push ─> mobile/core/notifications
```

- Kredensial MAGMA hanya ada di `server/` (env). `mobile/` dan browser pemda hanya berbicara dengan server GEOSIGA; token MAGMA tidak pernah dikirim ke Blade atau JavaScript.
- Peta dan rute luring hidup sepenuhnya di `mobile/` (`packages/geosiga_map` + `assets/map`), dengan aset dari `tools/map-assets/`.

## 7. Catatan

- Lingkungan pengembangan (11 Des 2026): PHP 8.5.13, Composer 2.8.9, Flutter 3.35.7, Node 24, Java 23.
- Nama subfolder di `server/app` dan `mobile/lib` boleh berubah saat implementasi; yang dijaga adalah pemisahan sumber data, aturan, dan tampilan.
