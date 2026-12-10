# Daftar Keputusan

Keputusan yang sudah diambil tim. Jangan ditanyakan ulang; perubahan dicatat sebagai baris baru.

| Tanggal | Keputusan | Rincian |
|---|---|---|
| 10 Des 2026 | Sumber data | MAGMA utama; Data Terbuka BMKG resmi sebagai pelengkap. Setiap panel mencantumkan sumbernya |
| 10 Des 2026 | Waktu | Disimpan dalam UTC, ditampilkan sesuai zona waktu perangkat |
| 10 Des 2026 | Kartu gempa | Satu peristiwa satu kartu; fakta dari BMKG, kajian MAGMA ditempelkan |
| 10 Des 2026 | Pembagian tugas AI | Tingkat peringatan dan langkah ditentukan aturan tetap di server; AI hanya menulis penjelasan |
| 10 Des 2026 | Panduan | Langkah dari panduan pemda/BPBD; rekomendasi resmi MAGMA ditambahkan setelah terbit |
| 10 Des 2026 | Stack | ~~Server Axum (Rust), mobile Flutter, dasbor React~~; diganti 11 Des |
| 10 Des 2026 | AI daring | z.ai API, mengikuti ketentuan penyedianya |
| 10 Des 2026 | AI luring | Qwen3.5-2B Q4_0 dengan llama.cpp; panduan berbasis aturan sebagai pengganti |
| 10 Des 2026 | Aksesibilitas | Sasaran tuli dan tunanetra |
| 10 Des 2026 | Notifikasi | FCM, cadangan notifikasi dalam aplikasi, kanal push yang bisa ditukar |
| 10 Des 2026 | Pencatatan perubahan | Git sebagai catatan, ditambah plugin pengingat di opencode |
| 10 Des 2026 | Wilayah demo | Kabupaten Magelang (Merapi) |
| 10 Des 2026 | Peta dan rute | Peta dasar Magelang di aplikasi; rute dan penanda lewat pustaka `geosiga_map` |
| 10 Des 2026 | Pengujian | Baterai/panas jangka panjang dan ponsel RAM kecil tidak diuji |
| 11 Des 2026 | Repositori | https://github.com/Ahmadnidzam/Geosiga (privat) |
| 11 Des 2026 | Struktur folder | Disetujui sesuai `plan/struktur-folder.md` |
| 11 Des 2026 | ~~Kerangka dasbor~~ | ~~React + TypeScript dengan Vite~~; dibatalkan, digantikan baris Stack 11 Des |
| 11 Des 2026 | Stack | Server Laravel (PHP) fullstack; halaman role pemerintah memakai Blade (tanpa React); mobile Flutter; Android 13 minimum |
| 11 Des 2026 | Basis data | MySQL (driver `mysql` Laravel; MySQL Community berlisensi GPLv2). Lokal: XAMPP MariaDB 10.11 yang kompatibel MySQL |
| 11 Des 2026 | Hosting | Ditunda; dibahas setelah semua pengujian aplikasi lulus. Hotspot + laptop tidak lagi menjadi hosting penilaian |

## Belum diputuskan

| Hal | Usulan | Menahan |
|---|---|---|
| Mesin routing offline dan mode perjalanan | GraphHopper; jalan kaki sebagai bawaan | U-02 |
| Hosting | — | OPS-01 |
| Arti nama GEOSIGA | — | DOC-01 |
| Jadwal sprint yang disesuaikan | Lihat `SPRINT.md` | — |

## Menunggu pihak lain

| Hal | Dari | Menahan |
|---|---|---|
| Izin mengirim isi MAGMA ke layanan AI | Panitia | U-05, ringkasan siaran resmi |
| Nama layer peta KRB | Panitia | Zona bahaya di peta |
| Kunci API z.ai | Tim | U-05 |
| Proyek Firebase (satu akun Google) | Tim | MB-04 |
| Isi panduan pemda/BPBD Magelang | Tim | MB-03, pengujian asisten |
