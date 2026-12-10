# Usulan: Agent PM, Sprint, Backlog, dan Pencatatan Perubahan

> Catatan 11 Des 2026: dokumen ini usulan awal dan tidak diperbarui lagi. Backlog dan sprint terkini ada di `plan/PM/`; stack terkini (Laravel + Blade, MySQL) ada di `plan/PM/KEPUTUSAN.md`.
>
> Status: **disetujui 10 Desember 2026**. Penyiapan agent PM, repositori Git, dan plugin pengingat dilakukan pada sesi berikutnya. Repositori kode: https://github.com/Agelino/Geosiga (publik, masih kosong).

## Tujuan

Setiap sesi kerja, termasuk sesi baru, selalu: tahu pekerjaan yang sudah direncanakan, mengerjakan sesuai backlog, dan meninggalkan catatan perubahan yang bisa dibaca sesi berikutnya.

## Cara membuatnya tetap berjalan di sesi baru

Ada tiga lapis, karena sebuah agent di opencode hanya aktif bila dipilih, sedangkan aturan proyek selalu dimuat di setiap sesi.

| Lapis | Berkas | Kapan berjalan |
|---|---|---|
| 1. Aturan proyek | `AGENTS.md` (bagian baru tentang manajemen kerja) | Selalu, di setiap sesi |
| 2. Agent PM dan perintah | `.opencode/agent/pm.md` dan `.opencode/command/*.md` | Saat agent PM dipilih atau perintah dijalankan |
| 3. Pencatatan otomatis | Repositori Git dan plugin pengingat di `.opencode/plugins/` | Git: setiap commit; plugin: di akhir setiap giliran |

**Lapis 1** berisi tiga kewajiban untuk setiap sesi: membaca backlog di awal, mencatat perubahan di akhir, dan memperbarui status butir backlog.

**Lapis 2** adalah agent bernama `pm` yang bisa dipilih dengan Tab dan empat perintah: `/sprint`, `/backlog`, `/changelog`, dan `/status`.

**Lapis 3 diputuskan 10 Desember 2026: pilihan A dan C.**

| Pilihan | Cara kerja | Yang dijamin sistem |
|---|---|---|
| A. Git sebagai catatan (dipilih) | Setiap butir backlog yang selesai di-commit dengan pesan yang menyebut ID butirnya | Riwayat lengkap beserta isi perubahan |
| B. Plugin pencatat berkas (tidak dipilih) | Plugin opencode menambahkan daftar berkas yang berubah | Daftar berkas yang berubah |
| C. Plugin pengingat (dipilih) | Plugin meminta sesi menulis catatan perubahan dan memperbarui backlog di akhir giliran | Pemicunya; isinya tetap ditulis model |

Git menjadi catatan yang dijamin, dan plugin pengingat memastikan catatan yang mudah dibaca manusia tetap dibuat. Plugin pengingat baru dibuat setelah cara menulisnya dicocokkan dengan versi opencode yang terpasang (1.19.6).

Keterbatasan: lapis 1, 2, dan pilihan C dijalankan oleh model, sehingga bisa terlewat. Hanya Git (pilihan A) yang dijamin sistem.

## Berkas yang dikelola

| Berkas | Isi |
|---|---|
| `plan/PM/BACKLOG.md` | Daftar pekerjaan: ID, butir, sprint, prioritas (wajib, penting, opsional), dan status |
| `plan/PM/SPRINT.md` | Daftar sprint: tanggal, tujuan, dan syarat selesai |
| `plan/PM/CHANGELOG.md` | Catatan perubahan per sesi: waktu, yang diubah, berkas terkait, dan butir backlog terkait |
| `plan/PM/KEPUTUSAN.md` | Daftar keputusan yang sudah diambil, agar sesi baru tidak menanyakan ulang |

## Tugas agent PM

1. Membuat dan memperbarui sprint berdasarkan tenggat.
2. Menambah, memecah, dan mengurutkan backlog. Butir yang masih bertanda usulan harus disetujui lebih dulu.
3. Mencatat setiap perubahan dan mengaitkannya dengan butir backlog.
4. Melaporkan status: apa yang selesai, sedang dikerjakan, terblokir, dan tersisa.
5. Mencatat keputusan baru ke `KEPUTUSAN.md`.

## Perilaku wajib di setiap sesi (isi lapis 1)

- **Awal sesi:** membaca `plan/PM/SPRINT.md` dan `plan/PM/BACKLOG.md`.
- **Sebelum mengubah kode:** menyebutkan butir backlog yang dikerjakan. Bila belum ada, menambahkannya lebih dulu.
- **Setelah perubahan:** menambahkan entri di `plan/PM/CHANGELOG.md` dan memperbarui status butir.
- **Bila diminta mengubah di luar PRD:** bertanya lebih dulu dan mencatatnya sebagai usulan.
- **Sesi persiapan:** tetap mencatat perubahan dokumen di `plan/`.

## Rancangan awal sprint

Tenggat: hasil dikumpulkan sebelum 14 Desember 2026. Asumsi yang belum dikonfirmasi: tim tersedia sekitar tiga hari penuh (11 sampai 13 Desember).

| Sprint | Waktu | Tujuan |
|---|---|---|
| 0 | Sesi berikutnya | Kerangka proyek berdiri dan empat pengujian awal selesai (lihat `plan/PRD-geosiga.md`, bagian Rencana pengujian) |
| 1 | 11 Des | Data mengalir: MAGMA dan BMKG diambil terjadwal, perubahan terdeteksi, dan tersaji ke aplikasi |
| 2 | 12 Des | Peringatan bekerja: tingkat peringatan, notifikasi, popup tindakan, paket offline, dan penjelasan AI |
| 3 | 13 Des | Siap dikumpulkan: aksesibilitas, dasbor pemda, dokumentasi, audit, dan video demo |

## Isi awal backlog

| ID | Butir | Sprint | Prioritas |
|---|---|---|---|
| BE-01 | Kerangka server Axum, konfigurasi lewat environment variable, `.env.example` | 0 | Wajib |
| BE-02 | Klien MAGMA: login sekali, token disimpan, retry sesuai `Retry-After` | 0 | Wajib |
| BE-03 | Klien BMKG: gempa terkini, gempa dirasakan, peringatan dini cuaca | 1 | Wajib |
| BE-04 | Penjadwal pengambilan data dan cache | 1 | Wajib |
| BE-05 | Deteksi perubahan dan aturan tingkat peringatan | 1 | Wajib |
| BE-06 | API untuk aplikasi mobile dan dasbor | 1 | Wajib |
| BE-07 | Penghubung AI daring untuk penjelasan dan ringkasan siaran resmi | 2 | Wajib |
| BE-08 | Login dasbor pemda serta pengelolaan panduan dan titik kumpul | 3 | Wajib |
| MB-01 | Kerangka aplikasi Flutter (Android 13) | 0 | Wajib |
| MB-02 | Beranda status beserta sumber, waktu, dan keterangan bukan kanal resmi | 1 | Wajib |
| MB-03 | Popup tindakan berisi langkah, peta, dan rute | 2 | Wajib |
| MB-04 | Notifikasi bertingkat (menunggu keputusan kanal) | 2 | Wajib |
| MB-05 | Penyimpanan paket kejadian di perangkat | 2 | Wajib |
| MB-06 | Model luring Qwen3.5-2B varian Q4_0 lewat llama.cpp, serta panduan berbasis aturan untuk ponsel bermemori kecil | 2 | Wajib |
| MB-07 | Aksesibilitas: suara, teks besar, layar berkedip, getar | 3 | Wajib |
| MB-08 | Mode latihan berlabel "SIMULASI" | 3 | Penting |
| AD-01 | Dasbor React: login, panduan, titik kumpul, peta ringkasan | 3 | Wajib |
| DOC-01 | Dokumentasi lomba, daftar komponen dan lisensi, hasil audit dependensi, pengungkapan AI | 3 | Wajib |
| DOC-02 | Video demo | 3 | Wajib |
| U-01 | Uji: model luring dijalankan dari dalam aplikasi Flutter | 0 | Wajib |
| U-02 | Uji: peta dasar, penimpaan lapisan, dan rute saat luring (menunggu mesin routing; rincian di `plan/rancangan-peta-dan-rute.md`) | 0 | Wajib |
| U-03 | Uji: notifikasi lokal bertingkat, getar, dan layar penuh | 0 | Wajib |
| U-04 | Uji: pembacaan suara berbahasa Indonesia | 0 | Wajib |
| U-05 | Uji: AI daring (menunggu kunci API z.ai; isi MAGMA asli menunggu konfirmasi panitia) | 1 | Wajib |

Pengujian yang tidak dilakukan (keputusan 10 Desember 2026): pemakaian baterai dan panas selama pemakaian lama, serta ponsel dengan RAM lebih kecil.

## Perubahan yang akan dibuat setelah persetujuan

1. Membuat `plan/PM/BACKLOG.md`, `SPRINT.md`, `CHANGELOG.md`, dan `KEPUTUSAN.md` berisi keputusan yang sudah diambil.
2. Membuat `.opencode/agent/pm.md` dan empat berkas perintah di `.opencode/command/`.
3. Menambah bagian manajemen kerja ke `AGENTS.md`, sekaligus memperbarui status dan daftar hal yang belum diputuskan.
4. Menambahkan `plan/MAGMA.env` dan berkas kredensial lain ke `.gitignore` bila repositori Git sudah dibuat.
5. Menyiapkan repositori Git (pilihan A) dan membuat plugin pengingat (pilihan C) setelah cocok dengan versi opencode yang terpasang.

Setelah konfigurasi disimpan, opencode harus dimulai ulang agar perubahan berlaku.

## Yang masih perlu diputuskan

1. Mesin routing offline; usulan GraphHopper, dan ini menahan pengujian U-2.
2. Basis data server (usulan SQLite).
3. Isi panduan pemda/BPBD untuk Kabupaten Magelang.
