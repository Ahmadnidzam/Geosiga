# GEOSIGA — Rules Project

## Tujuan
GEOSIGA adalah aplikasi pendamping warga pada bencana geologi (pra, saat, pasca) yang mengubah status resmi MAGMA Indonesia menjadi peringatan bertingkat, langkah aksi, dan paket evakuasi yang tetap berfungsi offline. Dibangun untuk MAGMA API Hack 2026.

Sumber rujukan konsep: `plan/konsep-geosiga.md`. Aturan resmi: `Peraturan_MAGMA_API_Hack_2026.pdf`.

## Status
- Sprint 0 (11 Des 2026); kerangka `mobile/` dan `server/` (Laravel 13, MySQL) sudah ada. Perencanaan ada di `plan/`; status kerja di `plan/PM/`.
- Akses API MAGMA sudah diuji berhasil (10–11 Des 2026); alamat dasar `https://vsi.esdm.go.id/data`; kredensial berakhir 13 Des 2026 pukul 07.00 WIB. Kredensial ada di `plan/MAGMA.env`; jangan tampilkan nilainya dan jangan masukkan ke repositori.
- Kerahasiaan: informasi dan kredensial dari PVMBG tidak boleh dibagikan ke pihak lain tanpa persetujuan tertulis.

## Batasan wajib (Peraturan & Ketentuan Teknis)
- Jangan pernah memprediksi atau menafsirkan ulang status gunung api; status selalu mengikuti MAGMA (8.3).
- Setiap tampilan info bencana mencantumkan "Sumber: MAGMA Indonesia, PVMBG", waktu update, dan "bukan kanal peringatan resmi PVMBG" (8.1).
- Data cache kedaluwarsa tidak boleh ditampilkan sebagai data terkini (8.4).
- Zona bahaya (KRB, zona rekomendasi, ZKGT, peta potensi/prakiraan) ditampilkan apa adanya dari PVMBG; jangan diprediksi atau dihitung ulang. Rute boleh menghindari zona.
- AI hanya memperjelas informasi resmi dan riwayat kejadian; tidak membuat informasi baru. Aturan AI bersama berlaku untuk AI daring dan luring.
- Semua pemakaian API MAGMA wajib mengikuti bagian "Aturan penggunaan API MAGMA" di bawah.
- Komponen runtime harus open source. Layanan proprietary (AI API, notif, peta) hanya boleh dipakai jika tersedia pengganti open source atau ada izin tertulis panitia (10.5-10.6).
- Jangan memakai logo PVMBG, Badan Geologi, atau ESDM yang memberi kesan layanan resmi (8.5).
- Patuhi UU PDP No. 27/2022. Data individu (lokasi GPS, token notifikasi, permintaan bantuan) hanya diproses setelah persetujuan eksplisit terpisah saat aplikasi pertama dibuka, untuk menentukan penerima peringatan. Nama dan nomor HP hanya dengan persetujuan terpisah yang menyebut penerimanya (pemda/BPBD setempat), dan hanya terlihat oleh akun pemda wilayah itu saat wilayahnya terdampak, dengan log akses dan tanpa ekspor massal. Bukti persetujuan disimpan; persetujuan bisa dicabut dan datanya dihapus. Selain itu pemda melihat statistik agregat. Rincian di `plan/PM/KEPUTUSAN.md` (Data pribadi, 11 Des 2026).

## Aturan penggunaan API MAGMA (wajib, Ketentuan Teknis 2–6 dan 8)
Berlaku untuk setiap kode, skrip, uji, dan perintah manual yang menyentuh API MAGMA. Pelanggaran dapat berujung pencabutan akses atau diskualifikasi. Bila ragu apakah sebuah langkah melanggar, berhenti dan tanyakan.

**Kredensial dan token (2)**
- Hanya satu pasang kredensial tim (App ID + Secret Key). Dilarang memakai kredensial tim lain atau lebih dari satu pasang (3.5).
- Secret Key dan token hanya dibaca dari environment variable di server. Dilarang menulisnya di kode sumber, berkas yang di-commit, riwayat Git, log, pesan error, keluaran AI, atau kode klien (2.5).
- Login dan semua permintaan ke MAGMA hanya dari `server/`. `mobile/` dan halaman pemda di browser (Blade/JavaScript) tidak pernah menerima atau menyimpan token dan hanya memanggil server GEOSIGA (2.6).
- Token dipakai ulang untuk setiap permintaan dan disimpan aman di sisi server (2.3).
- Bila kredensial atau token terbuka ke publik atau hilang: hentikan pekerjaan dan beri tahu pengguna agar segera dilaporkan ke panitia (2.7). Kebocoran kedua dihitung pelanggaran (2.9).

**Batas pemakaian (3)**
- Login paling banyak 1 kali per jam per kredensial (3.2). Jangan login ulang di setiap permintaan, setiap restart saat pengembangan, atau di setiap uji; simpan dan pakai ulang token.
- Patuhi batas permintaan per menit dan per hari sesuai dokumentasi API resmi (3.1). Saat ditolak karena batas, tunggu sesuai `Retry-After`; jangan mengulang terus-menerus.
- Cache wajib. Polling tidak boleh lebih cepat dari sekali per 3 detik per endpoint (3.4); pakai interval sewajarnya sesuai kebutuhan data.
- Dilarang berupaya melewati batas pemakaian dengan cara apa pun (3.5).
- Uji otomatis tidak memanggil API MAGMA asli; pakai data contoh atau tiruan (mock). Panggilan ke API asli hanya bila memang perlu dan sesedikit mungkin.

**Larangan akses (5)**
- Hanya akses endpoint yang tercantum di dokumentasi API resmi (5.1). Jangan menebak atau mencoba endpoint lain.
- Dilarang scanning, fuzzing, brute force, uji penetrasi, melewati autentikasi atau otorisasi, dan apa pun yang bisa membebani atau mengganggu layanan (5.2–5.4).
- Situs magma.esdm.go.id tidak boleh di-scrape; data hanya lewat API.

**Kerentanan (6)**
- Bila tanpa sengaja menemukan kerentanan pada API atau sistem PVMBG: hentikan, jangan dimanfaatkan atau disebarkan, dan beri tahu pengguna agar dilaporkan secara tertutup ke panitia dalam 1×24 jam (6.1–6.3).

**Penyajian data (8)**
- Status dan tingkat aktivitas ditampilkan persis seperti dari MAGMA; tidak diubah, ditafsirkan ulang, atau diprakirakan (8.2–8.3).
- Setiap tampilan mencantumkan sumber, waktu terbit atau pembaruan, dan keterangan bukan kanal peringatan resmi PVMBG (8.1). Data cache menyertakan waktu pembaruan dan tidak ditampilkan sebagai data terkini bila kedaluwarsa (8.4).
- Akses API berakhir setelah masa pengembangan (kecuali finalis); aplikasi harus tetap menampilkan keadaan "data tidak tersedia" dengan jujur, bukan data lama sebagai data terkini (2.10).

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
- Stack (diganti 11 Des 2026): server Laravel (PHP) fullstack, dengan halaman role pemerintah memakai Blade; mobile Flutter; Android 13 minimum. Tidak memakai Axum maupun React.
- Sumber data: MAGMA utama, Data Terbuka BMKG resmi sebagai pelengkap.
- AI daring: z.ai API. AI luring: Qwen3.5-2B varian Q4_0 dengan llama.cpp.
- Sasaran aksesibilitas: tuli dan tunanetra.
- Notifikasi push: FCM, dengan notifikasi dalam aplikasi sebagai cadangan dan kanal push yang bisa ditukar.
- Pencatatan perubahan: Git sebagai catatan, ditambah plugin pengingat di opencode.
- Wilayah demo: Kabupaten Magelang (Merapi).
- Repositori kode (11 Des 2026): https://github.com/Ahmadnidzam/Geosiga (privat), menggantikan repositori publik Agelino/Geosiga. `plan/MAGMA.env` dan kredensial lain tidak boleh masuk ke repositori. Dokumen rahasia lain tidak boleh disimpan di folder proyek ini sama sekali.
- Basis data server (11 Des 2026): MySQL (driver `mysql` Laravel). Lokal memakai XAMPP (MariaDB 10.11, kompatibel MySQL). Uji otomatis boleh memakai SQLite in-memory.
- Arahan AI dan rute (11 Des 2026, diubah): AI daring menulis langkah hanya dari bahan valid (rekomendasi resmi MAGMA bila ada, templat BNPB, panduan pemda, zona PVMBG), tiap langkah menyebut sumber, tanpa mengubah status; tujuan evakuasi dihitung sistem di HP (titik aman di luar zona PVMBG + 500 m); titik kumpul dan panduan pemda, bila ada, menggantikan hitungan dan templat sistem (13 Des); AI tidak memilih tujuan. AI daring juga meringkas berita dan menjadi asisten; AI luring dipakai setiap kali luring. Rincian di `plan/PM/KEPUTUSAN.md`.
- Jadwal (11 Des 2026): tanpa jadwal per tanggal; sprint dieksekusi berurutan; seluruh kode selesai paling lambat 12 Des 2026.
- Fitur bawaan (11 Des 2026): edukasi (materi pemda) dan berita (siaran resmi MAGMA), selain peringatan, popup tindakan, paket evakuasi, dan asisten.
- Struktur folder (11 Des 2026): sesuai `plan/struktur-folder.md` (`server/`, `mobile/`, `tools/`, `docs/`).
- Rute (11 Des 2026, menggantikan GraphHopper di HP): graf jalan OpenStreetMap Magelang dibundel, rute A* dihitung di HP (luring); GraphHopper di server opsional untuk rute daring. Peta dasar luring: vektor sederhana OSM digambar flutter_map. Mode: hanya jalan kaki (13 Des).
- Data pribadi warga (11 Des 2026): persetujuan saat pertama buka aplikasi (tanpa akun); data: lokasi GPS, token FCM, tombol minta bantuan, nama dan nomor HP; tujuan: menentukan penerima peringatan dan membantu pemda menjangkau warga di wilayah terdampak; disimpan sampai persetujuan dicabut.
- AI dan zona (11 Des 2026): data riwayat kejadian boleh untuk AI termasuk z.ai; asisten daring tanya-jawab bebas lewat server; lapisan WMS PVMBG (`pmbgi:*`) di-cache server, rute menghindari KRB/zona rekomendasi. Rincian di `plan/PM/KEPUTUSAN.md`.
- Alur aplikasi (13 Des 2026): navigasi bawah Beranda/Peta/Evakuasi/Berita/Waspada; Peta = seluruh Indonesia secara daring tanpa rute; Evakuasi = hanya bila lokasi warga terdampak; gunung api dihitung dekat sampai 30 km (aturan GEOSIGA, bukan zona resmi); di luar Magelang jalan dan zona diunduh otomatis saat terdampak; halaman Paket Offline dihapus. Rincian di `plan/PM/KEPUTUSAN.md`.
- Hosting (11 Des 2026): dibahas saat giliran Sprint 3 (OPS-01). Keputusan 10 Des (hotspot + server di laptop) tidak lagi berlaku sebagai hosting penilaian.

## Belum diputuskan (tanyakan dulu, jangan asumsikan)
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
