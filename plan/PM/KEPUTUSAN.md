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
| 11 Des 2026 | Mesin routing | ~~GraphHopper (Apache-2.0) di atas OpenStreetMap; integrasi dengan Flutter diverifikasi lewat U-02~~; diubah 11 Des (baris Rute luring hibrida) |
| 11 Des 2026 | Notifikasi bertingkat | Tiap level punya suara (nada buatan sendiri, `tools/sounds/`) dan pola getar sendiri; getar sepanjang suara. Tingkat tertinggi (darurat; tingkat 3 di aturan BE-05, level 4 di aplikasi uji U-03): layar penuh, jalur alarm, volume alarm dinaikkan ke maksimum lalu dikembalikan, tampil ulang tiap 30 detik maksimal 3 kali sampai pengguna menekan "Saya sudah melihat" |
| 11 Des 2026 | Jadwal polling | MAGMA: status gunung api tiap 2 menit, VEN tiap 5 menit, gerakan tanah/laporan khusus/kajian gempa/VAR Merapi tiap 15 menit (≈ 1.500 dari 5.000 permintaan/hari); BMKG tiap menit. Hanya endpoint di dokumentasi resmi Postman panitia |
| 11 Des 2026 | Templat arahan | Sumber awal BNPB "Buku Saku Tanggap Tangkas Tangguh Menghadapi Bencana" Edisi 2012; berlabel CONTOH sampai disetujui tim |
| 11 Des 2026 | Data pribadi warga | Menggantikan "hanya statistik agregat" untuk pemrosesan. Persetujuan eksplisit diminta saat aplikasi pertama dibuka (tanpa akun warga), terpisah dari hal lain dan berbahasa sederhana (UU PDP Pasal 22); bukti persetujuan dan versi kebijakan disimpan (Pasal 24); bisa dicabut dengan penghapusan data (Pasal 9); pernyataan 18+ atau didampingi orang tua/wali (Pasal 25); kebijakan privasi memuat isi Pasal 21. Data individu: lokasi GPS terakhir, token FCM, tombol minta bantuan. Tujuan: menentukan penerima peringatan. Pemda hanya melihat statistik agregat anonim (termasuk jumlah permintaan bantuan per wilayah). Disimpan sampai persetujuan dicabut (juga dihapus bila FCM menyatakan token tidak berlaku). Usulan: pengguna yang menolak tetap menerima peringatan dengan memilih wilayah manual |
| 11 Des 2026 | Data warga untuk pemda | Mengubah baris "Data pribadi warga": pemda boleh melihat nama, nomor HP, dan lokasi **semua warga yang setuju** di wilayah yang sedang terdampak. Nama dan nomor HP diisi di layar persetujuan saat pertama buka aplikasi, dengan centang terpisah yang menyebut penerimanya (pemda/BPBD setempat); tanpa centang itu data hanya dipakai untuk peringatan. Pengamanan wajib: hanya akun pemda wilayah itu, hanya selama ada peringatan aktif di wilayah itu, setiap akses tercatat (siapa, kapan, data siapa), tanpa unduh/ekspor massal, nomor HP disimpan terenkripsi, warga bisa mencabut kapan saja. Aplikasi menyatakan bantuan tidak dijamin dan tetap mengarahkan ke 112/BPBD |
| 11 Des 2026 | Wilayah terdampak | Wilayah dianggap terdampak sejak ada peringatan tingkat 2 ke atas di wilayah itu sampai peringatan berakhir (`expires_at`) atau level turun; menentukan kapan pemda boleh melihat data warga |
| 11 Des 2026 | Verifikasi nomor HP | Wajib sebelum nomor disimpan dan terlihat pemda. SMS OTP lewat SMS Gateway for Android (capcom6, Apache-2.0) di HP Android cadangan ber-SIM milik tim; kredensial gateway hanya di `server/.env`. OTP 6 digit, berlaku 5 menit, disimpan sebagai hash, maksimal 5 kali salah, batas kirim ulang per nomor dan per perangkat |
| 11 Des 2026 | Rute luring hibrida | Graf jalan OpenStreetMap Kabupaten Magelang dibundel di aplikasi; rute dihitung di HP (A* dalam Dart) sehingga jalan tanpa sinyal. GraphHopper di server menjadi opsional untuk rute daring, ditambah bila waktu cukup. Alasan: GraphHopper (Java) di dalam Flutter belum terbukti |
| 11 Des 2026 | Peta dasar luring | Vektor sederhana: jalan, sungai, dan nama tempat dari OpenStreetMap (sekali ambil lewat Overpass) digambar aplikasi dengan flutter_map; atribusi © OpenStreetMap contributors (ODbL) |
| 11 Des 2026 | Mode perjalanan | Jalan kaki (bawaan) dan motor. Motor tidak lewat jalan setapak/tangga dan mematuhi jalan satu arah |
| 11 Des 2026 | Fitur bawaan | Edukasi (materi dari pemda) dan berita (siaran resmi MAGMA) masuk ruang lingkup sebagai fitur bawaan |

## Belum diputuskan

| Hal | Usulan | Menahan |
|---|---|---|
| Arti nama GEOSIGA | — | DOC-01 |

## Menunggu pihak lain

| Hal | Dari | Menahan |
|---|---|---|
| Izin mengirim isi MAGMA ke layanan AI | Panitia | U-05, ringkasan siaran resmi |
| Nama layer peta KRB | Panitia | Zona bahaya di peta |
| ~~Kunci API z.ai~~ | Tim | Terpenuhi 11 Des: tersimpan di `server/.env` |
| ~~Proyek Firebase~~ | Tim | Terpenuhi 11 Des: proyek dibuat, `google-services.json` di `mobile/android/app/`, kunci service account di luar repo (path di `FCM_CREDENTIALS`) |
| ~~Isi panduan pemda/BPBD Magelang~~ | Tim | Diputuskan 11 Des: templat disusun dari contoh arahan publik BPBD/BNPB di internet (BE-11), dengan sumber dicantumkan |
