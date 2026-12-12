# Cara Kerja, Arsitektur, dan Teknologi

[← Kembali ke README](../README.md)

## Alur data

```mermaid
flowchart LR
  MAGMA[API MAGMA] --> F[Pengambil data terjadwal]
  BMKG[Data Terbuka BMKG] --> F
  WMS[Peta zona PVMBG] --> T[Cache ubin zona]
  F --> DB[(MySQL)]
  DB --> R[Aturan tingkat peringatan]
  R --> P[Push FCM]
  DB --> API[API JSON GEOSIGA]
  T --> API
  DB <--> W[Panel BPBD]
  API --> A[Aplikasi Android]
  P --> A
  A --> O[Paket offline: peta, rute, langkah]
```

1. Server mengambil data resmi sesuai jadwal dan menyimpannya. HP dan browser tidak pernah menghubungi API MAGMA.
2. Aturan tetap menentukan seberapa mendesak pemberitahuan. Teks status resmi tidak diubah.
3. Peringatan dikirim kepada perangkat yang berada di wilayah atau radius terkait.
4. HP mengunduh paket evakuasi begitu peringatan diterima.
5. Bila sinyal hilang, HP memakai paket tersimpan dan menandai data yang tidak terkini.

## Tingkat pemberitahuan

Tingkat ini hanya mengatur suara, getar, dan tampilan. Yang dibaca warga tetap status resmi dari sumbernya.

| Kejadian | Tingkat 1 | Tingkat 2 | Tingkat 3 |
|---|---|---|---|
| Gunung api | Level II | Level III | Level IV |
| Gempa | Dirasakan | | Berpotensi tsunami menurut BMKG |
| Cuaca (CAP BMKG) | Moderate | Severe, Extreme | |
| Gerakan tanah | | Tanggapan PVMBG | |

Radius pemberitahuan: gunung api 30 km, gempa 100 km, tsunami 300 km, dan gerakan tanah 20 km. Angka ini adalah pengaturan GEOSIGA, bukan zona resmi PVMBG, dan bisa diubah di `server/config/geosiga.php`.

## Rute evakuasi

- Graf jalan OpenStreetMap disimpan di HP. Rute jalan kaki dihitung di perangkat, tidak oleh AI.
- Titik kumpul dari BPBD didahulukan bila terjangkau jalan dan berada di luar zona yang dihindari.
- Untuk gunung api, bila tidak ada titik kumpul yang sesuai, HP mencari titik jalan terdekat di luar zona KRB dan zona rekomendasi, ditambah jarak 500 m lewat jalan. Hasilnya diberi keterangan sebagai hitungan sistem.
- Zona ditampilkan sesuai peta PVMBG, tidak digambar ulang atau diprediksi.

## Batas peran AI

| Bagian | Penentu |
|---|---|
| Status dan tingkat aktivitas | MAGMA Indonesia, PVMBG |
| Tingkat pemberitahuan | Aturan tetap di server |
| Tujuan dan rute | Perhitungan di HP |
| Susunan kalimat langkah, ringkasan berita, jawaban asisten | AI online, hanya dari bahan bersumber |
| Pengenalan jenis pertanyaan saat offline | AI offline; isi jawaban diambil dari data tersimpan |

Keluaran AI online diperiksa server. Bila menyebut status yang bukan teks resmi, memuat kata prediksi yang disaring, atau tidak menyebut sumber langkah, hasilnya ditolak dan aplikasi memakai templat atau jawaban berbasis aturan. Aturan lengkap: [`server/resources/ai/aturan-ai.md`](../server/resources/ai/aturan-ai.md).

## Teknologi

| Bagian | Teknologi |
|---|---|
| Server dan panel | Laravel 13, PHP, MySQL/MariaDB, Blade, Tailwind CSS, MapLibre GL JS |
| Aplikasi Android | Flutter, flutter_map, llama.cpp |
| Peta dan rute | OpenStreetMap, algoritme A* dan Dijkstra dalam pustaka `geosiga_map` |
| Pemberitahuan | Firebase Cloud Messaging, dengan pemeriksaan dari dalam aplikasi sebagai cadangan |
| AI | z.ai (online) dan Qwen3.5-2B (offline) |

Versi, sumber, dan lisensi: [komponen-dan-lisensi.md](komponen-dan-lisensi.md).

## Peta kode sumber

| Yang dicari | Letak |
|---|---|
| Klien API MAGMA | [`server/app/Services/Magma/`](../server/app/Services/Magma/) |
| Jadwal dan pengambilan data | [`server/routes/console.php`](../server/routes/console.php), [`HazardFetcher.php`](../server/app/Services/Hazard/HazardFetcher.php) |
| Aturan tingkat dan penerima | [`AlertRules.php`](../server/app/Services/Hazard/AlertRules.php), [`AlertTargeting.php`](../server/app/Services/Hazard/AlertTargeting.php) |
| Cache zona PVMBG | [`HazardMap.php`](../server/app/Services/Hazard/HazardMap.php) |
| AI online dan pemeriksanya | [`server/app/Services/Ai/`](../server/app/Services/Ai/) |
| API untuk aplikasi | [`server/routes/api.php`](../server/routes/api.php) |
| Panel BPBD | [`server/app/Http/Controllers/Pemda/`](../server/app/Http/Controllers/Pemda/) |
| Halaman aplikasi Android | [`mobile/lib/features/`](../mobile/lib/features/) |
| Paket offline dan pemberitahuan | [`mobile/lib/core/`](../mobile/lib/core/) |
| Pustaka peta dan rute | [`mobile/packages/geosiga_map/`](../mobile/packages/geosiga_map/) |
| Uji otomatis | [`server/tests/`](../server/tests/), [`mobile/test/`](../mobile/test/) |
