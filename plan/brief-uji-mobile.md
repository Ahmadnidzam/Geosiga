# Brief Uji Mobile GEOSIGA (uji akhir di HP)

Disusun 11 Des 2026. Dipakai oleh sesi berikutnya untuk menjalankan uji aplikasi mobile di HP sungguhan, lalu mencatat hasilnya di `plan/PM/`.

## Tujuan

Memastikan aplikasi mobile berjalan di HP Android sesuai PRD, referensi UI (`referensi_UI_Mobile.jpeg`, hanya acuan), dan aturan di `AGENTS.md`. Uji ini juga menjadi uji akhir AI luring.

Butir yang diuji: UI-02, UI-03, U-01 (AI luring di aplikasi), U-02 (peta dan rute luring), MB-14, MB-04/MB-05 (push lalu paket tersimpan), dan langkah 3 checkpoint Sprint 1 (`plan/PM/SPRINT.md`).

## Batasan wajib selama uji

- Jangan menampilkan isi `server/.env` atau `plan/MAGMA.env`.
- API MAGMA hanya dipanggil oleh server lewat jadwal atau perintah `geosiga:fetch` yang sudah ada. Login paling banyak 1 kali per jam; token dipakai ulang. Jangan memanggil API MAGMA dari HP, browser, atau skrip baru.
- Kredensial MAGMA berakhir 13 Des 2026 pukul 07.00 WIB. Setelah itu aplikasi harus menampilkan "data tidak tersedia" atau "tidak terkini" dengan jujur. Keadaan itu ikut diuji (bagian J).
- Tangkapan layar yang memuat lokasi, nama, atau nomor HP tidak dimasukkan ke repositori.
- Bila menemukan kerentanan pada sistem PVMBG: hentikan uji dan beri tahu pengguna.

## Prasyarat

| Hal | Cara |
|---|---|
| HP | Android 13 ke atas. Untuk AI luring RAM minimal 6 GB (Redmi Note 10 5G sudah pernah dipakai uji). Ruang kosong minimal 2 GB. |
| Jaringan | HP dan laptop di Wi-Fi yang sama. Siapkan juga data seluler untuk uji A4b. |
| Basis data | XAMPP MySQL menyala, basis data `geosiga`. |
| Server | Di `server/`: `php artisan serve --host=0.0.0.0 --port=8000`, `php artisan queue:work` (push), `php artisan schedule:work` (ambil data terjadwal). |
| IP laptop | Cek dengan `ipconfig`. APK yang sudah ada memakai `192.168.0.103`. Bila IP berbeda, build ulang (perintah di bawah). |
| APK | `mobile/build/app/outputs/flutter-apk/app-debug.apk`. Build debug karena build rilis menolak HTTP; server lokal belum HTTPS. |

Build ulang APK bila IP berubah atau kode berubah:

```
cd mobile
flutter build apk --debug --dart-define=GEOSIGA_API=http://<IP-laptop>:8000 --dart-define=GEOSIGA_AI_LURING=true
```

Opsional, untuk uji rute di dalam KRB Merapi tanpa pergi ke sana: tambahkan `--dart-define=GEOSIGA_DEV_LOCATION=<lat>,<lon>`. Hanya berlaku di build debug.

Pasang APK lewat `flutter install` (HP tersambung USB dengan debugging aktif), atau salin berkasnya ke HP. Untuk uji instal pertama, hapus aplikasi lama atau datanya dulu.

## Daftar uji

Isi kolom Hasil dengan Lulus, Gagal (beserta penjelasan singkat), atau Tidak diuji (beserta alasan).

### A. Intro: pintu awal (UI-02)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| A1 | Instal baru, buka aplikasi dengan server menyala | Foto intro, logo, "GeoSiga", "Siap · Pahami · Selamat". Daftar langkah status, berita, edukasi, dan peta berubah menjadi "siap". | |
| A2 | Lanjutkan | Layar persetujuan privasi tampil di dalam alur intro. Ada tiga centang terpisah; tombol aktif hanya bila centang peringatan dan 18+ dicentang. | |
| A3 | Setujui lokasi | Tampil "Sebelum mulai": bukan kanal resmi, paket tersimpan otomatis, 112. Ada tombol izin Notifikasi, Lokasi, dan Mikrofon (opsional). Tiap tombol memunculkan dialog izin sistem, lalu berubah menjadi centang. Tidak ada teks yang terpotong. | |
| A3b | Ulangi A1–A3 tetapi tolak lokasi (pilih wilayah manual) | Baris izin Lokasi tidak tampil. | |
| A4a | Tekan Lanjut saat memakai Wi-Fi | Beranda terbuka. Unduhan AI offline berjalan di latar; persennya hanya terlihat di Pengaturan → AI offline. | |
| A4b | Instal baru memakai data seluler saja (Wi-Fi mati) | Unduhan tidak mulai sendiri; tombol "Unduh (1,2 GB)" ada di Pengaturan → AI offline. | |
| A5 | Tutup lalu buka lagi | Intro singkat. Persetujuan dan "Sebelum mulai" tidak muncul lagi. AI berstatus "siap" bila unduhan sudah selesai. | |
| A6 | Matikan server, buka aplikasi | Langkah tertulis "salinan tersimpan, bukan data terkini" atau "tidak tersedia". Tombol "Lewati" masuk ke aplikasi. | |

### B. Beranda (MB-02, UI-07)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| B1 | Buka aplikasi jauh dari kejadian, GPS menyala | Kartu hijau "Aman", waktu diperbarui, waktu lokasi dicek, sumber, dan "bukan kanal peringatan resmi". Panel "Apa yang harus saya lakukan?" tidak ada. | |
| B2 | Build debug dengan `GEOSIGA_DEV_LOCATION=-7.55,110.30` (dekat Merapi) | Kartu berwarna "Bencana di sekitar Anda" dengan status resmi Merapi; panel tindakan muncul dan membuka tab Evakuasi. | |
| B3 | Ketuk 7 pintasan satu per satu | Peta Risiko, Jalur Evakuasi, Gunung Api, Waspada, Edukasi, Simulasi, Berita terbuka. | |
| B4 | Matikan internet, tarik untuk memuat ulang | "TIDAK TERKINI" muncul dan tulisan "Aman" hilang. | |
| B5 | Tolak izin lokasi atau matikan GPS pada instal baru | "Keadaan sekitar belum diketahui", bukan "Aman". | |
| B6 | Berita terbaru dan Edukasi di beranda | Paling banyak 5 kartu berita dengan waktu terbit; ketukan membuka sumber asli. | |
| B7 | Halaman Gunung Api dan tab Waspada | Jumlah per level dan per kategori benar; status sama persis dengan `GET /api/status`; ketukan pada angka menyaring daftar. | |

### C. Checklist Aksi dan Peringatan Darurat (MB-03, UI-02)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| C1 | Buka peringatan aktif tingkat 1–2 | Judul "Checklist Aksi", kotak status berisi status resmi, langkah bercentang beserta label dan sumber, panduan pemda sebagai kartu tips, Telepon 112, serta sumber dan waktu terbit. | |
| C2 | Beranda → Simulasi (perlu internet), pilih skenario tingkat tertinggi | Layar merah penuh berlabel "SIMULASI", sirene berdenyut, "PERINGATAN DARURAT", status besar, Langkah Cepat (maksimal 3), "Saya Mengerti" membuka checklist. Tidak ada tombol Simpan. | |
| C3 | Aktifkan "Hapus animasi" di Opsi pengembang HP lalu ulangi C2 | Sirene tidak berdenyut. | |
| C4 | Mode pesawat, buka peringatan dari beranda | Langkah tetap tampil dari paket tersimpan dan footer menampilkan "DATA TIDAK TERKINI". | |

### D. Peta dan evakuasi (MB-14, MB-18, UI-07)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| D1 | Tab Peta saat online | Seluruh Indonesia: gunung api berwarna sesuai level, gempa, wilayah cuaca, titik kumpul, zona PVMBG. Tanpa rute. | |
| D2 | Tombol lapisan | Semua lapisan bisa dinyalakan dan legendanya tampil apa adanya dari PVMBG. | |
| D3 | Tab Peta saat mode pesawat | Keterangan bahwa zona belum bisa dimuat; tidak ada zona lama yang tampil sebagai terkini. | |
| D4 | Tab Evakuasi, tidak terdampak | "Tidak ada bencana di sekitar Anda". | |
| D5 | Tab Evakuasi dengan `GEOSIGA_DEV_LOCATION=-7.57,110.385` | Langkah, "Yang perlu disiapkan", keterangan berada di dalam zona PVMBG, dan rute keluar zona. Setelah paket tersimpan, rute tetap ada saat mode pesawat. | |
| D6 | Seperti D5 di dekat Semeru (`-8.15,112.95`) | Mula-mula "Menyiapkan peta jalan dan zona"; beberapa menit kemudian rute muncul sendiri. | |
| D7 | Simulasi → gunung api siaga → Lihat rute → Mulai | Penanda berjalan sendiri di sepanjang rute, belokan dibacakan, semua layar berlabel SIMULASI. | |

### F. Asisten AI (MB-06, MB-13, UI-03, U-01)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| F1 | Online, ketik "Bagaimana status Merapi?" | Jawaban berlabel "AI DARING" beserta sumber dan keterangan bukan kanal resmi, dalam gelembung dengan avatar. | |
| F2 | Ketuk mikrofon, izinkan, ucapkan "apa yang harus saya lakukan" | Ucapan berubah menjadi teks di kolom lalu terkirim otomatis; tombol berubah menjadi Stop saat mendengar. Bila pengenal suara tidak ada, muncul pesan yang jelas. | |
| F3 | Mode pesawat dan model sudah terunduh: ketik pertanyaan bebas | Label "ASISTEN LURING (AI LURING + ATURAN)" dan isi jawaban dari data tersimpan. Catat waktu jawab. | |
| F4 | Mode pesawat, tombol pertanyaan cepat | Jawaban dari aturan, berlabel bukan data terkini bila memang tidak terkini. | |
| F5 | Pengaturan → AI offline → "Hapus model" | Ruang 1,2 GB kembali; F3 kini memakai aturan saja. | |
| F6 | Mikrofon saat mode pesawat | Catat apakah pengenal suara bawaan HP bisa bekerja luring (bahasa Indonesia luring perlu diunduh di pengaturan HP). | |

### G. Notifikasi dan push (MB-04, MB-05)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| G1 | Tunggu perubahan data asli lewat `schedule:work`, atau buat peringatan uji lewat data server lokal tanpa memanggil MAGMA | Push masuk; nada, getar, dan layar penuh sesuai tingkat. | |
| G2 | Setelah push masuk, nyalakan mode pesawat lalu ketuk notifikasi | Checklist Aksi terbuka dari salinan push dan paket tersimpan. | |

### H. Aksesibilitas (MB-07)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| H1 | Profil → Aksesibilitas → Teks besar, ditambah ukuran font HP maksimum | Semua layar terbaca tanpa luapan berpita kuning-hitam (terutama intro, beranda, dan darurat). | |
| H2 | TalkBack menyala, telusuri intro, beranda, darurat, dan asisten | Semua tombol punya label (Bicara, Kirim, Minta bantuan, Izinkan); urutan baca masuk akal. | |
| H3 | Bacakan langkah otomatis | Layar tindakan langsung dibacakan dalam bahasa Indonesia. | |

### I. Profil dan privasi (MB-12)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| I1 | Profil → Privasi → cabut semua | Data dihapus di server dan aplikasi kembali meminta persetujuan. | |

### J. Kejujuran data (Ketentuan Teknis 8.4 dan 2.10)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| J1 | Server mati selama lebih dari 1 jam, lalu buka semua tab | Tidak ada data lama yang tampil sebagai data terkini; semua bertanda tidak terkini atau tidak tersedia. | |

## Pencatatan hasil

1. Tambahkan entri di `plan/PM/CHANGELOG.md` dengan tanggal, HP yang dipakai, ringkasan lulus/gagal per bagian, dan temuan.
2. Perbarui status di `plan/PM/BACKLOG.md`: U-01, U-02, UI-02, UI-03, dan MB-14 menjadi Selesai bila lulus, atau tetap Berjalan dengan catatan temuan.
3. Perbarui bagian "Lanjut dari sini" di `plan/PM/SPRINT.md`.
4. Untuk setiap kegagalan, buat butir perbaikan atau catat di butir terkait, lalu perbaiki dengan perubahan sekecil mungkin. Ulangi uji yang gagal saja.
5. Jangan commit sebelum pengguna meminta. Saat commit, sebut ID butir dan periksa diff dari hal rahasia.

## Brief untuk sesi berikutnya

Tempel teks di bawah ini sebagai pesan pertama di sesi baru:

> Baca `AGENTS.md`, `plan/PM/SPRINT.md`, `plan/PM/BACKLOG.md`, lalu `plan/brief-uji-mobile.md`. Jalankan uji mobile sesuai brief itu bersama saya. Saya memegang HP; kamu menyiapkan server (MySQL, `artisan serve`, `queue:work`, `schedule:work`), mengecek IP laptop, build ulang APK bila perlu, memandu langkah uji per bagian (A sampai J), dan mencatat hasil di tabel. Patuhi aturan API MAGMA: jangan memanggil MAGMA di luar jadwal atau perintah yang sudah ada. Bila ada yang gagal, cari akar masalahnya, perbaiki dengan perubahan sekecil mungkin, jalankan `flutter analyze` dan `flutter test`, build ulang, lalu ulangi uji yang gagal. Di akhir, perbarui CHANGELOG, BACKLOG (U-01, U-02, UI-02, UI-03, MB-14), dan SPRINT. Jangan commit sebelum saya minta.

Catatan untuk sesi itu:

- Keputusan yang masih terbuka dan perlu ditanyakan bila muncul: mesin pengenal suara untuk mikrofon (usulan di KEPUTUSAN), dan hosting HTTPS untuk APK rilis (OPS-01).
- `adb` tidak ada di PATH laptop. Pakai `flutter install` dan `flutter logs`, atau tambahkan `platform-tools` dari Android SDK.
- Unduhan model 1,2 GB tidak bisa dijeda; bila terputus, unduhan mulai dari awal.
