# Daftar Keputusan

Keputusan yang sudah diambil tim. Jangan ditanyakan ulang; perubahan dicatat sebagai baris baru.

| Tanggal | Keputusan | Rincian |
|---|---|---|
| 10 Des 2026 | Sumber data | MAGMA utama; Data Terbuka BMKG resmi sebagai pelengkap. Setiap panel mencantumkan sumbernya |
| 10 Des 2026 | Waktu | Disimpan dalam UTC, ditampilkan sesuai zona waktu perangkat |
| 10 Des 2026 | Kartu gempa | Satu peristiwa satu kartu; fakta dari BMKG, kajian MAGMA ditempelkan |
| 10 Des 2026 | Pembagian tugas AI | ~~Tingkat peringatan dan langkah ditentukan aturan tetap di server; AI hanya menulis penjelasan~~; diperluas 11 Des (baris Arahan AI) |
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
| 11 Des 2026 | Hosting | Dibahas saat giliran Sprint 3 (OPS-01). Hotspot + laptop tidak lagi menjadi hosting penilaian |
| 11 Des 2026 | Arahan AI | Alur: info resmi masuk → aturan tetap menentukan jenis, tingkat, dan pengguna terdampak → notifikasi templat langsung terkirim → AI daring menyesuaikan templat arahan ala BPBD per jenis bencana memakai rekomendasi resmi MAGMA, zona dari `my-location`, dan lokasi kasar pengguna. AI boleh memilih/mengurutkan langkah templat dan mengisi detail lokasi (desa, arah, jarak, sungai, radius, titik kumpul); tidak boleh menambah langkah di luar templat atau mengubah level/status. Server memeriksa hasil AI; bila melanggar atau AI gagal, dipakai templat asli |
| 11 Des 2026 | Rute evakuasi | AI menentukan asal, titik kumpul tujuan, dan zona yang dihindari; mesin routing menghitung jalur di atas jalan OpenStreetMap; `geosiga_map` menimpa jalur ke peta luring di HP. AI tidak menggambar garis jalur |
| 11 Des 2026 | Paket otomatis | Saat kejadian khusus terjadi, arahan, rute, peta, dan kontak otomatis diunduh ke HP; saat tanpa sinyal, AI luring mendampingi dari data tersimpan |
| 11 Des 2026 | API MAGMA | Alamat dasar `https://vsi.esdm.go.id/data`. Kredensial berakhir 13 Des 2026 pukul 07.00 WIB; demo setelahnya memakai data cache berlabel waktu |
| 11 Des 2026 | Jadwal | Tanpa jadwal per tanggal; sprint dieksekusi berurutan. Seluruh kode selesai paling lambat 12 Des 2026 |
| 11 Des 2026 | Fitur bawaan | Edukasi (materi dari pemda) dan berita (siaran resmi MAGMA) masuk ruang lingkup sebagai fitur bawaan |

## Belum diputuskan

| Hal | Usulan | Menahan |
|---|---|---|
| Mesin routing offline dan mode perjalanan | GraphHopper; jalan kaki sebagai bawaan | U-02 |
| Arti nama GEOSIGA | — | DOC-01 |

## Menunggu pihak lain

| Hal | Dari | Menahan |
|---|---|---|
| Izin mengirim isi MAGMA ke layanan AI | Panitia | U-05, ringkasan siaran resmi |
| Nama layer peta KRB | Panitia | Zona bahaya di peta |
| ~~Kunci API z.ai~~ | Tim | Terpenuhi 11 Des: tersimpan di `server/.env` |
| ~~Proyek Firebase~~ | Tim | Terpenuhi 11 Des: proyek dibuat, `google-services.json` di `mobile/android/app/`, kunci service account di luar repo (path di `FCM_CREDENTIALS`) |
| ~~Isi panduan pemda/BPBD Magelang~~ | Tim | Diputuskan 11 Des: templat disusun dari contoh arahan publik BPBD/BNPB di internet (BE-11), dengan sumber dicantumkan |
