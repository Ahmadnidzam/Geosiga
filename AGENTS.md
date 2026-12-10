# GEOSIGA — Rules Project

## Tujuan
GEOSIGA adalah aplikasi pendamping warga pada bencana geologi (pra, saat, pasca) yang mengubah status resmi MAGMA Indonesia menjadi peringatan bertingkat, langkah aksi, dan paket evakuasi yang tetap berfungsi offline. Dibangun untuk MAGMA API Hack 2026.

Sumber rujukan konsep: `plan/konsep-geosiga.md`. Aturan resmi: `Peraturan_MAGMA_API_Hack_2026.pdf`.

## Status
- Sprint 0 (11 Des 2026); kerangka `mobile/` dan `dashboard/` sudah ada, `server/` belum. Perencanaan ada di `plan/`; status kerja di `plan/PM/`.
- Akses API MAGMA sudah diuji berhasil (10 Des 2026). Kredensial ada di `plan/MAGMA.env`; jangan tampilkan nilainya dan jangan masukkan ke repositori.
- Kerahasiaan: informasi dan kredensial dari PVMBG tidak boleh dibagikan ke pihak lain tanpa persetujuan tertulis.

## Batasan wajib (Peraturan & Ketentuan Teknis)
- Jangan pernah memprediksi atau menafsirkan ulang status gunung api; status selalu mengikuti MAGMA (8.3).
- Setiap tampilan info bencana mencantumkan "Sumber: MAGMA Indonesia, PVMBG", waktu update, dan "bukan kanal peringatan resmi PVMBG" (8.1).
- Data cache kedaluwarsa tidak boleh ditampilkan sebagai data terkini (8.4).
- Semua panggilan API MAGMA lewat backend; Secret Key/token tidak boleh ada di klien (2.5-2.6). Login paling banyak 1x per jam, polling minimal 3 detik, cache wajib (3.2, 3.4).
- Komponen runtime harus open source. Layanan proprietary (AI API, notif, peta) hanya boleh dipakai jika tersedia pengganti open source atau ada izin tertulis panitia (10.5-10.6).
- Jangan memakai logo PVMBG, Badan Geologi, atau ESDM yang memberi kesan layanan resmi (8.5).
- Patuhi UU PDP No. 27/2022: data pengguna hanya statistik agregat anonim.

## Anti-goal
- Bukan kanal peringatan resmi.
- Bukan alat prediksi erupsi.
- Tidak menghimpun atau memegang dana publik (donasi diarahkan ke kanal resmi).

## Prinsip teknis
- Persiapan dilakukan sebelum jaringan hilang: begitu level status naik, paket evakuasi (peta, rute, panduan, kontak) diunduh ke perangkat.
- Rute dihitung mesin routing open source di atas OpenStreetMap; AI hanya menjelaskan rute, tidak mengarang.
- Aksesibilitas wajib: suara, teks besar, peringatan visual, pola getar.
- Mode simulasi/latihan harus berlabel jelas "SIMULASI".

## Sudah diputuskan (10 Des 2026) - jangan tanya ulang
- Stack: server Axum (Rust), mobile Flutter, dasbor pemda React; Android 13 minimum.
- Sumber data: MAGMA utama, Data Terbuka BMKG resmi sebagai pelengkap.
- AI daring: z.ai API. AI luring: Qwen3.5-2B varian Q4_0 dengan llama.cpp.
- Sasaran aksesibilitas: tuli dan tunanetra.
- Notifikasi push: FCM, dengan notifikasi dalam aplikasi sebagai cadangan dan kanal push yang bisa ditukar.
- Pencatatan perubahan: Git sebagai catatan, ditambah plugin pengingat di opencode.
- Wilayah demo: Kabupaten Magelang (Merapi).
- Repositori kode (11 Des 2026): https://github.com/Ahmadnidzam/Geosiga (privat), menggantikan repositori publik Agelino/Geosiga. `plan/MAGMA.env` dan kredensial lain tidak boleh masuk ke repositori. Dokumen rahasia lain tidak boleh disimpan di folder proyek ini sama sekali.
- Struktur folder (11 Des 2026): sesuai `plan/struktur-folder.md` (`server/`, `mobile/`, `dashboard/`, `tools/`, `docs/`).
- Hosting (11 Des 2026): ditunda, dibahas setelah semua pengujian aplikasi lulus. Keputusan 10 Des (hotspot + server di laptop) tidak lagi berlaku sebagai hosting penilaian.

## Belum diputuskan (tanyakan dulu, jangan asumsikan)
- Mesin routing offline (usulan: GraphHopper).
- Basis data server (usulan: SQLite).
- Arti/kepanjangan nama GEOSIGA.

## Manajemen kerja (wajib setiap sesi)
Daftar pekerjaan, jadwal, dan keputusan ada di `plan/PM/`; itu sumber kebenaran, bukan daftar di berkas ini.
- **Awal sesi:** baca `plan/PM/SPRINT.md` dan `plan/PM/BACKLOG.md`; cek `plan/PM/KEPUTUSAN.md` sebelum bertanya hal yang mungkin sudah diputuskan.
- **Sebelum mengubah kode:** sebutkan ID butir backlog yang dikerjakan. Bila belum ada, tambahkan lebih dulu.
- **Setelah perubahan:** tambah entri di `plan/PM/CHANGELOG.md`, perbarui status butir, dan sebut ID butir di pesan commit.
- **Keputusan baru:** catat di `plan/PM/KEPUTUSAN.md`.
- **Permintaan di luar PRD:** tanya dulu dan catat sebagai usulan.
- Di opencode: agent `pm` (Tab) dan perintah `/status`, `/sprint`, `/backlog`, `/changelog` ada di `.opencode/`. Plugin `.opencode/plugins/pengingat-pm.ts` mengingatkan bila ada perubahan yang belum tercatat di CHANGELOG.

## Cara bekerja
- Bagian bertanda **(usulan)** di dokumen konsep belum diputuskan tim; jangan perlakukan sebagai keputusan.
- Jangan menambahkan fitur di luar dokumen konsep tanpa dikonfirmasi.
- Dokumen rahasia tim disimpan di luar folder proyek. Jangan menyalin, menyebut nama, lokasi, atau isinya di berkas proyek, `.gitignore`, pesan commit, maupun deskripsi PR. Sebelum commit, periksa diff dan pesan commit untuk hal ini.
- Komunikasi dengan pengguna dalam Bahasa Indonesia; kode, identifier, dan commit message dalam bahasa Inggris.
