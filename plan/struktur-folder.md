# Rancangan Struktur Folder Repositori

> Status: **usulan**, 11 Des 2026. Perlu disetujui tim sebelum kerangka proyek (BE-01, MB-01, AD-01) dibuat.
> Rujukan: `plan/PRD-geosiga.md` (bagian Files touched), `plan/rancangan-peta-dan-rute.md`.

## 1. Tingkat atas

```
GEOSIGA/
├── AGENTS.md, CLAUDE.md        aturan proyek untuk sesi AI
├── README.md                   ringkasan + cara menjalankan (DOC-01)
├── .gitignore
├── .opencode/                  agent PM, perintah, plugin pengingat (SETUP-03)
├── plan/                       perencanaan; plan/PM/ = status kerja
├── server/                     backend Axum (Rust)
├── mobile/                     aplikasi Flutter (Android 13+)
├── dashboard/                  dasbor pemda React
├── tools/                      skrip sekali jalan di komputer pengembang
└── docs/                       dokumentasi wajib lomba
```

Satu repositori untuk semua bagian, karena panitia meminta kode sumber dan riwayat Git sebagai satu kesatuan.

## 2. `server/` (Axum, Rust)

```
server/
├── Cargo.toml
├── .env.example                daftar variabel lingkungan tanpa nilai rahasia
├── migrations/                 skema basis data (menunggu keputusan; usulan SQLite)
├── src/
│   ├── main.rs                 rakit konfigurasi, penjadwal, dan router
│   ├── config.rs               baca environment variable
│   ├── sources/
│   │   ├── magma.rs            klien MAGMA: login ≤ 1×/jam, token di memori/penyimpanan server (BE-02)
│   │   └── bmkg.rs             klien BMKG (BE-03)
│   ├── scheduler.rs            jadwal ambil data + cache, interval ≥ 3 detik (BE-04)
│   ├── alerts/
│   │   ├── detect.rs           deteksi perubahan (BE-05)
│   │   └── rules.rs            aturan tetap tingkat peringatan 1–3 (BE-05)
│   ├── ai.rs                   penghubung z.ai + teks templat cadangan (BE-07)
│   ├── push.rs                 kanal push yang bisa ditukar: FCM + cadangan (MB-04)
│   ├── api/                    endpoint untuk mobile dan dasbor (BE-06, BE-08)
│   └── db.rs
└── tests/
```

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

## 4. `dashboard/` (React)

```
dashboard/
├── package.json
├── src/
│   ├── api/                    klien ke server GEOSIGA
│   ├── pages/                  login, panduan, titik kumpul, peta ringkasan (AD-01)
│   └── components/
└── public/
```

## 5. `tools/` dan `docs/`

```
tools/
└── map-assets/                 potong OSM Magelang, bangun peta dasar + data rute (U-2a)

docs/
├── instalasi.md                petunjuk instalasi dan penggunaan
├── komponen-dan-lisensi.md     nama, versi, sumber, lisensi; alternatif open source layanan proprietary
├── audit-dependensi/           hasil cargo audit, npm audit, dan pemeriksaan Flutter
└── pengungkapan-ai.md          asisten AI yang dipakai saat pengembangan dan dalam aplikasi
```

## 6. Yang tidak masuk Git

| Berkas | Alasan | Cara mendapatkannya |
|---|---|---|
| `server/.env`, `plan/MAGMA.env` | Kredensial | Salin dari `.env.example`, isi lokal |
| Model GGUF (sekitar 1,16 GB) | Melebihi batas berkas GitHub 100 MB | Diunduh saat pemasangan; sumber dan versi dicatat di `docs/` |
| Data OSM mentah (sekitar 900 MB) dan data rute hasil bangun | Terlalu besar | Dibangun ulang dengan `tools/map-assets/` |
| `target/`, `build/`, `node_modules/`, `.dart_tool/` | Hasil build | Dibangun ulang |

Pola `.gitignore` ditambahkan bersamaan dengan pembuatan masing-masing kerangka.

## 7. Alur data antarfolder

```
MAGMA API ─┐
           ├─> server/sources ─> scheduler (cache) ─> alerts ─┬─> api ─┬─> mobile/core/api ─> features
BMKG ──────┘                                                  │        └─> dashboard/src/api
                                                              ├─> ai (penjelasan; templat bila gagal)
                                                              └─> push ─> mobile/core/notifications
```

- Kredensial MAGMA hanya ada di `server/`. `mobile/` dan `dashboard/` hanya berbicara dengan server GEOSIGA.
- Peta dan rute luring hidup sepenuhnya di `mobile/` (`packages/geosiga_map` + `assets/map`), dengan aset dari `tools/map-assets/`.

## 8. Catatan

- Rust belum terpasang di laptop ini (dicek 11 Des 2026); BE-01 butuh `rustup` lebih dulu. Flutter 3.35.7, Node 24, dan Java 23 sudah ada.
- Nama subfolder di `server/src` dan `mobile/lib` boleh berubah saat implementasi; yang dijaga adalah pemisahan sumber data, aturan, dan tampilan.
