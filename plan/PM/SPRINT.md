# Sprint

Tidak ada jadwal per tanggal (keputusan 11 Des 2026): sprint dikerjakan berurutan, langsung dieksekusi.
**Target: seluruh kode selesai paling lambat 12 Desember 2026.** Hasil dikumpulkan sebelum 14 Desember 2026 (Peraturan 5.4). Rujukan: `plan/PRD-geosiga.md`.

| Urutan | Tujuan | Syarat selesai | Status |
|---|---|---|---|
| Sprint 0 | Kerangka proyek berdiri dan pengujian awal selesai | BE-01, BE-02, MB-01 selesai; U-01, U-03, U-04 lulus atau hasilnya dicatat; U-02 berjalan bila mesin routing sudah diputuskan | Berjalan |
| Sprint 1 | Data mengalir: MAGMA dan BMKG diambil terjadwal, perubahan terdeteksi, berita resmi terkumpul, dan tersaji ke aplikasi | BE-03 sampai BE-06, BE-10, BE-11, MB-02 selesai | Belum mulai |
| Sprint 2 | Peringatan bekerja: tingkat peringatan, notifikasi, popup tindakan, paket offline, penjelasan AI, dan berita di aplikasi | BE-07, MB-03 sampai MB-06, MB-10, MB-11 selesai; U-05 dicatat | Belum mulai |
| Sprint 3 | Siap dikumpulkan: aksesibilitas, halaman pemda, edukasi, hosting, dokumentasi, audit, dan video demo | MB-07, MB-09, BE-08, BE-09, AD-01, AD-02, OPS-01, DOC-01, DOC-02 selesai | Belum mulai |

Hosting (OPS-01) dibahas saat Sprint 3 dimulai.

## Lanjut dari sini (akhir sesi 11 Des 2026)
- Selesai di Sprint 0: SETUP-01..04, MB-01, BE-01 (Laravel 13 + MySQL, `/api/health`, 5 uji lulus).
- Berikutnya: **BE-02** klien MAGMA. Alamat dasar `https://vsi.esdm.go.id/data`; login sekali lalu token disimpan di cache server; patuhi 60/menit, 5.000/hari, `Retry-After`; uji memakai `Http::fake` dengan data tiruan, bukan API asli. Endpoint `volcano/var` (daftar) sering timeout, pakai `var/{kode}`; `cap/feed` sempat 500.
- Sesudah itu: U-01, U-03, U-04 (perlu HP), lalu Sprint 1.
- Siap dipakai: kredensial MAGMA, kunci z.ai, dan Firebase sudah terisi di `server/.env` (jangan ditampilkan). XAMPP MySQL harus dinyalakan dulu; basis data `geosiga` sudah dimigrasi.
- Masih terbuka: mesin routing (usulan GraphHopper), izin panitia untuk AI, nama layer KRB (`map-layer/layers` kosong; `my-location` cukup untuk zona per titik).
