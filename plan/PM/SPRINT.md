# Sprint

Tidak ada jadwal per tanggal (keputusan 11 Des 2026): sprint dikerjakan berurutan, langsung dieksekusi.
**Target: seluruh kode selesai paling lambat 12 Desember 2026.** Hasil dikumpulkan sebelum 14 Desember 2026 (Peraturan 5.4). Rujukan: `plan/PRD-geosiga.md`.

| Urutan | Tujuan | Syarat selesai | Status |
|---|---|---|---|
| Sprint 0 | Kerangka proyek berdiri dan pengujian awal selesai | BE-01, BE-02, MB-01 selesai; U-01, U-03, U-04 lulus atau hasilnya dicatat; U-02 berjalan (GraphHopper) | Berjalan |
| Sprint 1 | Data mengalir: MAGMA dan BMKG diambil terjadwal, perubahan terdeteksi, berita resmi terkumpul, dan tersaji ke aplikasi | BE-03 sampai BE-06, BE-10, BE-11, MB-02 selesai | Kode selesai; menunggu uji checkpoint dengan data asli |
| Sprint 2 | Peringatan bekerja: tingkat peringatan, notifikasi, popup tindakan, paket offline, penjelasan AI, dan berita di aplikasi | BE-07, BE-12, BE-13, MB-03 sampai MB-06, MB-10, MB-11, MB-12, DOC-03 selesai; U-05 dicatat | Belum mulai |
| Sprint 3 | Siap dikumpulkan: aksesibilitas, halaman pemda, edukasi, hosting, dokumentasi, audit, dan video demo | MB-07, MB-09, BE-08, BE-09, AD-01, AD-02, OPS-01, DOC-01, DOC-02 selesai | Belum mulai |

Hosting (OPS-01) dibahas saat Sprint 3 dimulai.

## Lanjut dari sini (11 Des 2026, checkpoint Sprint 1)
- Selesai: Sprint 0 kecuali U-01 dan U-02; kode Sprint 1 (BE-03..BE-06, BE-10, BE-11, MB-02). Mesin routing: GraphHopper.
- Uji manual dilakukan sekali setelah semua kode (server, web pemda, mobile) selesai (keputusan pengguna 11 Des). Data BMKG asli sudah berhasil diambil.
- **Hasil 11 Des 13.11–13.18 WIB:** langkah 1, 2, dan 4 lulus (semua tugas `ok`, tanpa peringatan ganda; rincian di CHANGELOG). Tinggal langkah 3 (HP).
- **Uji checkpoint dengan data asli (saat uji akhir):**
  1. `php artisan geosiga:fetch magma.volcano-status` → 1 login + 1 permintaan; cek `GET /api/status` menampilkan status Merapi persis seperti MAGMA.
  2. Jalankan tugas lain sekali: `magma.eruption`, `magma.ground-movement`, `magma.press-release`, `magma.earthquake-review`, `magma.volcano-report`, `bmkg.earthquake`, `bmkg.weather` (6 permintaan MAGMA, token dipakai ulang).
  3. `php artisan serve --host=0.0.0.0 --port=8000`, lalu di HP `flutter run --dart-define=GEOSIGA_API=http://<IP-laptop>:8000`; cek beranda, lalu matikan server dan cek banner "Data tidak terkini".
  4. Opsional: `php artisan schedule:work` beberapa menit; pastikan tidak ada peringatan ganda dan `stale` tetap false.
- Sesudah checkpoint: U-01 (model luring di HP; lokasi berkas model perlu ditanyakan), U-02 (GraphHopper di Flutter), Sprint 2. Uji AI luring hanya di tahap akhir: `flutter run --release` (atau debug + `--dart-define=GEOSIGA_AI_LURING=true`); build debug biasa tidak menawarkan unduhan model (UI-02).
- **Uji mobile di HP (11 Des):** ikuti `plan/brief-uji-mobile.md` (bagian A–J; berisi teks pembuka untuk sesi berikutnya). APK uji: `mobile/build/app/outputs/flutter-apk/app-debug.apk` (server `192.168.0.103:8000`, AI luring aktif).
- Catatan: uji otomatis memakai `Http::fake`; `Http::preventStrayRequests()` aktif di `tests/TestCase.php`. Dokumentasi endpoint resmi: Postman dari panitia. Daftar `volcano/var` sering timeout, pakai `var/{kode}`; `cap/feed` sempat 500.
- Siap dipakai: kredensial MAGMA, kunci z.ai, dan Firebase di `server/.env` (jangan ditampilkan). XAMPP MySQL harus menyala; basis data `geosiga` sudah dimigrasi dan templat arahan sudah di-seed.
- Masih terbuka: mode perjalanan rute (usulan jalan kaki), izin panitia untuk AI, nama layer KRB, persetujuan tim atas templat CONTOH. Pengguna terdampak ditentukan dari lokasi yang disetujui warga (BE-12).
