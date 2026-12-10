# Catatan Perubahan

Entri terbaru di atas. Format: tanggal, yang diubah, berkas, butir backlog.

## 11 Des 2026

- Setup kunci: Firebase dibuat (`google-services.json` di `mobile/android/app/`, paket `id.geosiga.geosiga`); kunci service account dipindah ke luar repo dan pola `*firebase-adminsdk*.json` ditambahkan ke `.gitignore`; kunci z.ai dan kredensial MAGMA diisi di `server/.env` (tidak di-commit). Status MB-04, U-05, BE-02 dan daftar Menunggu diperbarui; catatan lanjutan di SPRINT. Butir: MB-04, U-05, BE-02.

- BE-01 selesai: kerangka Laravel 13 di `server/` dengan MySQL (XAMPP, basis data `geosiga`), `config/magma.php` (alamat dasar, kredensial dari env, batas resmi), entri z.ai dan FCM di `config/services.php`, `.env.example` tanpa nilai rahasia, `GET /api/health`, tanpa rute pendaftaran publik. Uji: 5 lulus (SQLite in-memory); `composer audit` bersih. Berkas pedoman AI bawaan Laravel di `server/` dihapus; aturan proyek tetap di `AGENTS.md` akar. Butir: BE-01.

- Membaca data API MAGMA (12 endpoint contoh). Mencatat keputusan alur arahan AI, rute evakuasi, paket otomatis, dan alamat API. Butir baru BE-11 (templat arahan) dan MB-11 (pustaka peta); BE-07 diperjelas. Berkas: `plan/PM/*`, `plan/draft-fitur-peringatan-dan-asisten-ai.md`, `AGENTS.md`. Butir: BE-07, BE-11, MB-11.

- Jadwal per tanggal dihapus; sprint dieksekusi berurutan dengan target seluruh kode selesai 12 Des. Edukasi dan berita ditetapkan sebagai fitur bawaan: butir baru BE-09, BE-10, AD-02, MB-09, MB-10. Hosting dibahas saat Sprint 3. Berkas: `plan/PM/*`, `plan/PRD-geosiga.md`, `AGENTS.md`. Butir: BE-09, BE-10, AD-02, MB-09, MB-10, OPS-01.

- Menyelaraskan butir backlog dengan stack Laravel + Blade dan MySQL: BE-01 (MySQL), BE-06 (API hanya untuk mobile), BE-08 (sisi server role pemda) dan AD-01 (tampilan Blade) dipisah tanpa tumpang tindih. Menandai `plan/usulan-agent-pm.md` sebagai dokumen lama. Berkas: `plan/PM/BACKLOG.md`, `plan/usulan-agent-pm.md`. Butir: BE-01, BE-06, BE-08, AD-01.

- Basis data server diputuskan MySQL (lokal memakai XAMPP MariaDB 10.11). Berkas: `AGENTS.md`, `plan/PM/KEPUTUSAN.md`, `plan/PRD-geosiga.md`, `plan/struktur-folder.md`, `plan/konsep-geosiga.md`. Butir: BE-01, BE-04.

- Stack server diganti dari Axum (Rust) ke Laravel (PHP) fullstack dengan Blade untuk role pemerintah; React tidak dipakai. Kerangka `dashboard/` dihapus. Dokumen rencana, struktur folder, backlog, dan keputusan diperbarui. Berkas: `AGENTS.md`, `plan/*`, `dashboard/` (dihapus). Butir: BE-01, AD-01.

- Menambah bagian "Aturan penggunaan API MAGMA" di `AGENTS.md` (kredensial, batas pemakaian, larangan akses, kerentanan, penyajian data; Ketentuan Teknis 2–6 dan 8). Berkas: `AGENTS.md`. Butir: tanpa butir (aturan proyek).

- Struktur folder disetujui. Membuat kerangka aplikasi Flutter (`id.geosiga.geosiga`, minSdk 33) dengan pustaka lokal `packages/geosiga_map`; `flutter analyze` dan `flutter test` lulus. Berkas: `mobile/`. Butir: SETUP-04, MB-01.
- Membuat kerangka dasbor React + TypeScript (Vite); lint, build, dan `npm audit` (0 kerentanan) lulus. Berkas: `dashboard/`. Butir: AD-01.
- Memasang Rust 1.100.1 (MSVC) lewat rustup; build Axum uji coba berhasil. Butir: BE-01 (prasyarat).

- Membuat agent `pm` (primary), perintah `/status` `/sprint` `/backlog` `/changelog`, dan plugin pengingat CHANGELOG untuk opencode 1.19.6; agent, perintah, dan plugin terverifikasi termuat, logika plugin diuji 4 skenario. Berkas: `.opencode/agents/pm.md`, `.opencode/commands/*.md`, `.opencode/plugins/pengingat-pm.ts`. Butir: SETUP-03.
- Menyusun usulan struktur folder repositori dan alur data antarfolder. Berkas: `plan/struktur-folder.md`. Butir: SETUP-04.

- Membuat repositori Git privat dan `.gitignore` untuk kredensial. Berkas: `.gitignore`. Butir: SETUP-01.
- Menunda keputusan hosting sampai semua pengujian lulus; menambah butir OPS-01. Berkas: `AGENTS.md`, `plan/PRD-geosiga.md`. Butir: OPS-01.
- Membuat `plan/PM/` (BACKLOG, SPRINT, CHANGELOG, KEPUTUSAN) dan aturan manajemen kerja di `AGENTS.md`. Jadwal sprint disesuaikan (usulan). Berkas: `plan/PM/*`, `AGENTS.md`. Butir: SETUP-02.

## 9–10 Des 2026 (persiapan)

- Menyusun konsep, PRD, draf fitur peringatan dan asisten AI, rancangan peta dan rute, serta usulan agent PM. Berkas: `plan/*.md`.
- Menguji akses API MAGMA (berhasil) dan model luring di Redmi Note 10 5G.
