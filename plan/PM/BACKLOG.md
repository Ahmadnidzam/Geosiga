# Backlog

Status: `Belum` · `Berjalan` · `Selesai` · `Terblokir`. Prioritas: wajib, penting, opsional.
Setiap commit menyebut ID butir yang dikerjakan. Butir bertanda usulan harus disetujui tim lebih dulu.

| ID | Butir | Sprint | Prioritas | Status | Catatan |
|---|---|---|---|---|---|
| SETUP-01 | Repositori Git privat dan `.gitignore` untuk kredensial | 0 | Wajib | Selesai | 11 Des |
| SETUP-02 | `plan/PM/` dan aturan manajemen kerja di `AGENTS.md` | 0 | Wajib | Selesai | 11 Des |
| SETUP-03 | Agent PM, perintah `/sprint` `/backlog` `/changelog` `/status`, dan plugin pengingat di opencode | 0 | Penting | Selesai | 11 Des; diverifikasi di opencode 1.19.6 |
| SETUP-04 | Rancangan struktur folder repositori (`plan/struktur-folder.md`) | 0 | Wajib | Selesai | Disetujui 11 Des |
| BE-01 | Kerangka server Laravel (API mobile + halaman pemda Blade), konfigurasi lewat environment variable, `.env.example` | 0 | Wajib | Selesai | PHP 8.5 dan Composer tersedia; basis data MySQL (lokal XAMPP) |
| BE-02 | Klien MAGMA: login sekali, token disimpan, retry sesuai `Retry-After` | 0 | Wajib | Belum | Login ≤ 1×/jam; kredensial sudah di `server/.env`; data tiruan dari contoh respons 11 Des; kredensial berakhir 13 Des 07.00 WIB |
| BE-03 | Klien BMKG: gempa terkini, gempa dirasakan, peringatan dini cuaca | 1 | Wajib | Belum | Maks. 60 permintaan/menit/IP |
| BE-04 | Penjadwal pengambilan data dan cache | 1 | Wajib | Belum | Polling ≥ 3 detik |
| BE-05 | Deteksi perubahan dan aturan tingkat peringatan | 1 | Wajib | Belum | |
| BE-06 | API JSON untuk aplikasi mobile (halaman pemda memakai Blade, tanpa API terpisah) | 1 | Wajib | Belum | |
| BE-07 | AI daring (z.ai): arahan spesifik dari templat + rekomendasi resmi + zona, penentuan asal/tujuan/zona hindari untuk rute, ringkasan berita; validasi hasil dan cadangan templat | 2 | Wajib | Belum | Batas AI di KEPUTUSAN (Arahan AI); ringkasan berita menunggu izin panitia |
| BE-11 | Templat arahan per jenis bencana dan tingkat (gunung api, gempa, tsunami, gerakan tanah, hujan lebat) ala BPBD, beserta sumber; data awal (seed) berlabel CONTOH sampai disetujui tim | 1 | Wajib | Belum | Isi perlu disetujui tim; sumber panduan BPBD/BNPB publik |
| BE-08 | Sisi server role pemda: autentikasi tanpa pendaftaran publik, akun dibuat admin, model dan migrasi panduan serta titik kumpul, validasi masukan dan unggahan | 3 | Wajib | Belum | Unggah wajib login dan validasi jenis/ukuran (Ketentuan Teknis 7.1) |
| BE-09 | Edukasi sisi server: model dan migrasi materi edukasi, unggahan tervalidasi (jenis/ukuran) hanya oleh akun pemda, API daftar dan isi materi untuk mobile | 3 | Wajib | Belum | Fitur bawaan (keputusan 11 Des) |
| BE-10 | Berita sisi server: ambil siaran resmi MAGMA (laporan aktivitas gunung api, laporan khusus, pemberitahuan letusan, tanggapan gerakan tanah, kajian gempa), simpan dengan sumber dan waktu terbit, API untuk mobile | 1 | Wajib | Belum | Fitur bawaan (keputusan 11 Des); ringkasan AI lewat BE-07, tanpa AI tampil judul resmi + tautan |
| MB-01 | Kerangka aplikasi Flutter (Android 13) | 0 | Wajib | Selesai | 11 Des; minSdk 33, pustaka `geosiga_map` terhubung; analyze dan test lulus |
| MB-02 | Beranda status beserta sumber, waktu, dan keterangan bukan kanal resmi | 1 | Wajib | Belum | |
| MB-03 | Popup tindakan berisi langkah, peta, dan rute | 2 | Wajib | Belum | |
| MB-04 | Notifikasi bertingkat: FCM, cadangan notifikasi dalam aplikasi, kanal push yang bisa ditukar | 2 | Wajib | Belum | Firebase siap (11 Des); kunci service account di luar repo |
| MB-05 | Penyimpanan paket kejadian di perangkat | 2 | Wajib | Belum | |
| MB-06 | Model luring Qwen3.5-2B Q4_0 lewat llama.cpp, serta panduan berbasis aturan untuk ponsel bermemori kecil | 2 | Wajib | Belum | |
| MB-07 | Aksesibilitas: suara, teks besar, layar berkedip, getar | 3 | Wajib | Belum | |
| MB-08 | Mode latihan berlabel "SIMULASI" | 3 | Penting | Belum | |
| MB-11 | Pustaka `geosiga_map`: peta dasar Magelang luring, lapis zona/titik/rute, rute dihitung di perangkat, cadangan arah garis lurus | 2 | Wajib | Belum | Menunggu keputusan mesin routing; aset dari `tools/map-assets/` (U-02) |
| MB-09 | Edukasi di aplikasi: daftar dan baca materi dari pemda, tersimpan untuk dibaca luring | 3 | Wajib | Belum | Fitur bawaan; memakai BE-09 |
| MB-10 | Berita di aplikasi: daftar siaran resmi terbaru (ringkasan AI berlabel bila ada), sumber, waktu terbit, tautan asli, keterangan bukan kanal resmi; tersimpan untuk dibaca luring | 2 | Wajib | Belum | Fitur bawaan; memakai BE-10 |
| AD-02 | Tampilan Blade role pemda: kelola materi edukasi (unggah, ubah, hapus) | 3 | Wajib | Belum | Memakai BE-09 |
| AD-01 | Tampilan Blade role pemda: halaman login, kelola panduan dan titik kumpul, peta ringkasan (MapLibre + OpenFreeMap) | 3 | Wajib | Belum | Memakai BE-08; kerangka React dihapus 11 Des |
| OPS-01 | Hosting yang dapat diakses panitia, dengan HTTPS | 3 | Wajib | Belum | Dibahas saat Sprint 3 dimulai (keputusan 11 Des) |
| DOC-01 | Dokumentasi lomba, daftar komponen dan lisensi, hasil audit dependensi, pengungkapan AI, alternatif open source untuk layanan proprietary | 3 | Wajib | Belum | |
| DOC-02 | Video demo | 3 | Wajib | Belum | |
| U-01 | Uji: model luring dijalankan dari dalam aplikasi Flutter | 0 | Wajib | Belum | |
| U-02 | Uji: peta dasar, penimpaan lapisan, dan rute saat luring | 0 | Wajib | Terblokir | Menunggu keputusan mesin routing; rincian `plan/rancangan-peta-dan-rute.md` |
| U-03 | Uji: notifikasi lokal bertingkat, getar, dan layar penuh | 0 | Wajib | Belum | |
| U-04 | Uji: pembacaan suara berbahasa Indonesia | 0 | Wajib | Belum | |
| U-05 | Uji: AI daring (z.ai API) | 1 | Wajib | Belum | Kunci z.ai di `server/.env` (11 Des); isi MAGMA asli menunggu izin panitia |

Tidak diuji (keputusan 10 Des 2026): pemakaian baterai dan panas selama pemakaian lama, serta ponsel dengan RAM lebih kecil.
