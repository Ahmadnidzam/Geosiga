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
| A4a | Tekan Lanjut saat memakai Wi-Fi | Unduhan AI luring mulai sendiri dan persennya naik. "Lanjut, unduh di latar" membuka beranda, dan unduhan tetap berjalan (lihat tab Offline). | |
| A4b | Instal baru memakai data seluler saja (Wi-Fi mati) | Unduhan tetap mulai sendiri, dengan teks "memakai data seluler". | |
| A5 | Tutup lalu buka lagi | Intro singkat. Persetujuan dan "Sebelum mulai" tidak muncul lagi. AI berstatus "siap" bila unduhan sudah selesai. | |
| A6 | Matikan server, buka aplikasi | Langkah tertulis "salinan tersimpan, bukan data terkini" atau "tidak tersedia". Tombol "Lewati" masuk ke aplikasi. | |

### B. Beranda (MB-02, UI-02)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| B1 | Bandingkan kartu status dengan `GET /api/status` | Nama gunung dan teks status sama persis, misalnya "Level III (Siaga)". Ada tanggal berlaku, waktu diperbarui, dan "Sumber: MAGMA Indonesia, PVMBG · bukan kanal peringatan resmi". | |
| B2 | Logo di bar atas | Logo putih terlihat jelas di atas bar oranye. | |
| B3 | Ketuk 6 pintasan satu per satu | Masing-masing membuka Peta Risiko, Jalur Evakuasi, Paket Offline, Edukasi, Asisten AI, dan lembar Kontak Darurat (112). | |
| B4 | Matikan server, tarik untuk memuat ulang | Muncul snackbar "Data tidak terkini". Kartu status dan footer menampilkan "TIDAK TERKINI". | |
| B5 | Tombol SOS (bila setuju) | Dialog konfirmasi muncul. Setelah "Ya", tampil pesan dari server atau pengingat 112. | |

### C. Checklist Aksi dan Peringatan Darurat (MB-03, UI-02)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| C1 | Buka peringatan aktif tingkat 1–2 | Judul "Checklist Aksi", kotak status berisi status resmi, langkah bercentang beserta label dan sumber, panduan pemda sebagai kartu tips, Telepon 112, serta sumber dan waktu terbit. | |
| C2 | Profil → Latihan (simulasi), pilih skenario tingkat tertinggi | Layar merah penuh berlabel "SIMULASI", sirene berdenyut, "PERINGATAN DARURAT", status besar, Langkah Cepat (maksimal 3), "Saya Mengerti" membuka checklist. Tidak ada tombol Simpan. | |
| C3 | Aktifkan "Hapus animasi" di Opsi pengembang HP lalu ulangi C2 | Sirene tidak berdenyut. | |
| C4 | Mode pesawat, buka peringatan dari beranda | Langkah tetap tampil dari paket tersimpan dan footer menampilkan "DATA TIDAK TERKINI". | |

### D. Peta dan rute luring (U-02, MB-14)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| D1 | Tab Peta, GPS menyala | Peta Magelang tampil dengan titik biru posisi, rute ke titik aman terdekat, jarak dan waktu, serta langkah belokan. Tab Peta tidak punya tombol kembali. | |
| D2 | Tombol lapisan | Lapisan zona PVMBG dan legendanya tampil apa adanya (tidak ada zona buatan sendiri). | |
| D3 | Mode pesawat, buka Peta | Rute tetap dihitung di HP. | |
| D4 | GPS mati | Pesan "Lokasi Anda belum didapat" dan tombol "Coba lagi". | |
| D5 | (Opsional) build dengan `GEOSIGA_DEV_LOCATION` di dalam KRB | Muncul keterangan "berada di dalam zona bahaya menurut peta PVMBG" dan rute keluar zona. | |

### E. Paket Offline (MB-05, UI-02)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| E1 | Tab Offline | Status paket, waktu simpan, daftar isi dengan centang, tombol "Perbarui paket", dan kartu AI luring. | |
| E2 | Perbarui paket saat online, lalu saat mode pesawat | Online: "Paket diperbarui." Luring: "paket lama tetap tersimpan." | |

### F. Asisten AI (MB-06, MB-13, UI-03, U-01)

| ID | Langkah | Yang diharapkan | Hasil |
|---|---|---|---|
| F1 | Online, ketik "Bagaimana status Merapi?" | Jawaban berlabel "AI DARING" beserta sumber dan keterangan bukan kanal resmi, dalam gelembung dengan avatar. | |
| F2 | Ketuk mikrofon, izinkan, ucapkan "apa yang harus saya lakukan" | Ucapan berubah menjadi teks di kolom lalu terkirim otomatis; tombol berubah menjadi Stop saat mendengar. Bila pengenal suara tidak ada, muncul pesan yang jelas. | |
| F3 | Mode pesawat dan model sudah terunduh: ketik pertanyaan bebas | Label "ASISTEN LURING (AI LURING + ATURAN)" dan isi jawaban dari data tersimpan. Catat waktu jawab. | |
| F4 | Mode pesawat, tombol pertanyaan cepat | Jawaban dari aturan, berlabel bukan data terkini bila memang tidak terkini. | |
| F5 | Kartu AI luring → "Hapus model" | Ruang 1,2 GB kembali; F3 kini memakai aturan saja. | |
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
