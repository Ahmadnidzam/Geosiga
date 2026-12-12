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
| 11 Des 2026 | Arahan AI | Alur: info resmi masuk → aturan tetap menentukan jenis, tingkat, dan pengguna terdampak → notifikasi templat langsung terkirim → AI daring menyesuaikan templat arahan ala BPBD per jenis bencana memakai rekomendasi resmi MAGMA, zona dari `my-location`, dan lokasi kasar pengguna. AI boleh memilih/mengurutkan langkah templat dan mengisi detail lokasi (desa, arah, jarak, sungai, radius, titik kumpul); tidak boleh menambah langkah di luar templat atau mengubah level/status. Server memeriksa hasil AI; bila melanggar atau AI gagal, dipakai templat asli **Diganti 11 Des: lihat "Arahan AI (diubah)".** |
| 11 Des 2026 | Rute evakuasi | AI menentukan asal, titik kumpul tujuan, dan zona yang dihindari; mesin routing menghitung jalur di atas jalan OpenStreetMap; `geosiga_map` menimpa jalur ke peta luring di HP. AI tidak menggambar garis jalur **Diganti 11 Des: lihat "Tujuan evakuasi".** |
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
| 13 Des 2026 | Mode perjalanan (diubah) | Hanya jalan kaki; mode motor dihapus atas permintaan pengguna (menggantikan keputusan 11 Des: jalan kaki dan motor) |
| 11 Des 2026 | Fitur bawaan | Edukasi (materi dari pemda) dan berita (siaran resmi MAGMA) masuk ruang lingkup sebagai fitur bawaan |
| 11 Des 2026 | Jadwal polling (diubah) | Menggantikan baris Jadwal polling: status gunung api dan VEN tiap 1 menit, gerakan tanah 3 menit, laporan khusus/kajian gempa/VAR Merapi 5 menit (≈ 4.250 dari 5.000 permintaan/hari termasuk login); `PollingBudgetTest` menjaga ≤ 85% kuota |
| 11 Des 2026 | Data MAGMA untuk AI | Berdasarkan pernyataan panitia, pengguna menutup syarat izin: data riwayat kejadian (fakta) boleh menjadi bahan AI, termasuk z.ai. AI memperjelas informasi resmi, tidak membuat informasi baru, tidak memprediksi, tidak mengubah status. Tidak ada kredensial atau data pribadi warga yang dikirim ke AI |
| 11 Des 2026 | Zona bahaya | KRB, zona rekomendasi, ZKGT, dan peta potensi/prakiraan ditampilkan apa adanya dari WMS PVMBG; tidak diprediksi atau dihitung ulang. Rute yang menghindari zona bahaya diizinkan panitia (data baru yang tidak mengubah makna zona) |
| 11 Des 2026 | Lapisan peta PVMBG | WMS publik `api/public/geohazard/map-layer/wms`, layer `pmbgi:KRB_GA_2023_KSP`, `pmbgi:ga_rek`, `pmbgi:zkgt_indonesia`, `pmbgi:prakiraan_{tahun}_{bulan}`, `pmbgi:krb_gempa_bumi_indonesia`; tsunami tidak dipakai (Magelang tidak di pesisir). Server mengambil satu gambar GetMap + legenda per layer untuk kotak wilayah, cache harian; HP mengambil dari server GEOSIGA (luring, tanpa tile massal ke PVMBG). Rute menghindari KRB dan zona rekomendasi; ZKGT hanya penalti |
| 11 Des 2026 | Asisten daring | Disetujui pengguna (sebelumnya di luar PRD): saat online, pertanyaan bebas dijawab z.ai lewat server GEOSIGA hanya dari konteks resmi (status, peringatan wilayah, riwayat kejadian, templat, titik kumpul, panduan pemda); jawaban divalidasi server, gagal → asisten aturan. Saat luring tetap asisten aturan + Qwen |
| 11 Des 2026 | Format tile WMS | Disetujui panitia: tile GetMap 256×256 EPSG:3857 persis contoh dokumentasi, sekitar 25 tile per layer di zoom 12 untuk wilayah Magelang, sekali sehari, cache server. Pengambilan massal wilayah atau zoom lain secara berulang tidak boleh (batasnya pada pengambilan massal; panitia tidak membatasi data ke Magelang, WMS-nya publik dan boleh dipanggil dari peta); sumber dan waktu pembaruan wajib tampil; kedaluwarsa tidak ditampilkan sebagai terkini |
| 11 Des 2026 | Aturan AI bersama | Satu berkas aturan (boleh/dilarang/format sumber) dipakai AI daring dan luring; salinan server dan aset aplikasi dijaga identik oleh uji |
| 11 Des 2026 | Pengalaman peta | Layar rute mengikuti pola aplikasi peta umum (peta layar penuh, lembar bawah ringkasan jarak/waktu dan langkah belokan, tombol lokasi saya, pilih lapisan, legenda); tanpa merek atau tampilan aplikasi lain |
| 11 Des 2026 | Arahan AI (diubah) | Arahan tidak bergantung pada langkah/rekomendasi dari API (sering tidak ada). AI daring menulis langkah sendiri, tetapi hanya dari bahan valid yang dikirim server: rekomendasi resmi di laporan aktivitas MAGMA terbaru (bila ada), templat bersumber Buku Saku BNPB, panduan pemda, status resmi, dan zona PVMBG. Tiap langkah wajib menyebut sumbernya dari daftar bahan; server menolak langkah tanpa sumber valid, status selain teks resmi, atau prediksi, lalu memakai templat. AI tidak memilih titik kumpul |
| 11 Des 2026 | Tujuan evakuasi | Tujuan dihitung sistem di HP secara matematis, luring, tanpa API dan tanpa AI: titik jalan terdekat (lewat jalan) di luar zona yang dihindari (KRB II–III, zona rekomendasi; juga di luar KRB I) dan minimal 500 m (jarak jalan) dari zona itu, berlabel "Titik aman terdekat (hitungan sistem, di luar zona PVMBG)". Titik kumpul pemda, bila ada, ikut ditampilkan sebagai pilihan |
| 11 Des 2026 | Peran AI | AI daring: arahan (lihat "Arahan AI (diubah)"), ringkasan berita dari isi laporan resmi, dan asisten tanya-jawab. AI luring (Qwen di HP) dipakai setiap kali server tak terjangkau, terdampak atau tidak |
| 11 Des 2026 | Model AI daring | Ditegaskan pengguna: AI hanya dua macam, daring (z.ai berbayar) dan luring (Qwen di HP). Arahan harus cepat dan disusun z.ai dengan model `glm-5.3-flash`; ringkasan berita boleh lama (berjalan di latar). `reasoning_effort=low` dipakai karena model ini selalu berpikir |
| 13 Des 2026 | Navigasi dan beranda | Bawah: Beranda, Peta, Evakuasi, Berita, Waspada. Pintasan: Peta Risiko, Jalur Evakuasi, Gunung Api, Waspada, Edukasi, Simulasi, Berita. Halaman Paket Offline dihapus; unduhan otomatis saat bencana tetap |
| 13 Des 2026 | Siapa yang terdampak | Gunung api: jarak paling jauh 30 km dari puncak, aturan GEOSIGA dan selalu disebut bukan zona resmi. Level III–IV membuka prosedur evakuasi; Level II hanya pemberitahuan. "Aman" tidak pernah tampil bila data tidak terkini atau lokasi belum diketahui |
| 13 Des 2026 | Pemda menggantikan sistem | Bila pemda mengisi panduan atau titik kumpul, itu yang dipakai; templat dan titik aman hitungan menjadi cadangan. Pengecualian: titik kumpul yang tidak terjangkau jalan atau berada di dalam zona yang dihindari tidak didahulukan. Mengubah baris "Tujuan evakuasi" |
| 13 Des 2026 | Peta nasional | Tab Peta menampilkan seluruh Indonesia secara daring: gunung api, peringatan aktif, zona PVMBG, wilayah cuaca BMKG, dan titik kumpul pemda; tanpa rute. Ubin zona diambil server hanya saat dilihat, di-cache 24 jam, dibatasi per menit dan per hari; bukan pengambilan massal. Ubin yang gagal disebutkan, tidak dianggap kosong. Ini tafsir tim atas jawaban panitia |
| 13 Des 2026 | Rute di luar Magelang | Saat warga terdampak di luar Magelang, server menyiapkan jalan OpenStreetMap dan zona PVMBG di sekitar lokasinya (per petak, dipakai bersama), lalu HP mengunduhnya. Bila belum tersedia, aplikasi mengatakannya dan menampilkan langkah serta 112 |
| 13 Des 2026 | Simulasi | Perlu internet; memakai peta, rute, dan arahan asli Kabupaten Magelang dengan posisi latihan di dalam KRB Merapi; semua layar berlabel SIMULASI; satu latihan untuk tiap jenis dan tingkat peringatan, latihan tsunami berisi langkah tanpa rute |
| 13 Des 2026 | Keterangan sumber dan waktu | Diringkas, tidak dihapus (Ketentuan Teknis 8.1 dan 8.4): satu baris sumber dan keterangan bukan kanal resmi per layar, waktu terbit di tiap peringatan, waktu pembaruan di balik bulatan status dan tampil di baris sumber bila data tidak terkini. Daftar lengkap sumber dan teknologi di Pengaturan, berupa nama tanpa logo PVMBG/ESDM (8.5). Atribusi OpenStreetMap tetap di peta karena diwajibkan lisensinya |
| 13 Des 2026 | Keterangan bukan kanal resmi | Permintaan pengguna: di tiap layar aplikasi ditulis "Aplikasi pendamping, peringatan resmi di kanal PVMBG dan BMKG"; intro dan persetujuan tetap menyebut langsung "bukan kanal peringatan resmi" (Ketentuan Teknis 8.1). Catatan 30 km di tab Evakuasi dihapus, mengubah bagian "selalu disebut bukan zona resmi" pada "Siapa yang terdampak" |
| 13 Des 2026 | Istilah AI di aplikasi | Pengguna: pakai "AI online" dan "AI offline", bukan daring/luring, dan jangan sebut nama model. Nama model hanya di dokumentasi komponen |
| 13 Des 2026 | Web publik | Landing page di `/`, unduhan APK di `/unduh`, teks singkat kecuali di panel pemda; stack tetap Blade + Tailwind. Pihak sumber data ditulis "Sumber dan teknologi", bukan "mitra", dan tanpa logo agar tidak memberi kesan layanan resmi (8.5). Aset gambar hanya yang bebas lisensi, buatan tim, atau milik organisasi sumbernya |

## Belum diputuskan

| Hal | Usulan | Menahan |
|---|---|---|
| Arti nama GEOSIGA | — | DOC-01 |

## Menunggu pihak lain

| Hal | Dari | Menahan |
|---|---|---|
| ~~Izin mengirim isi MAGMA ke layanan AI~~ | Panitia | Terpenuhi 11 Des (baris Data MAGMA untuk AI) |
| ~~Nama layer peta KRB~~ | Panitia | Terpenuhi 11 Des (baris Lapisan peta PVMBG) |
| ~~Kunci API z.ai~~ | Tim | Terpenuhi 11 Des: tersimpan di `server/.env` |
| ~~Proyek Firebase~~ | Tim | Terpenuhi 11 Des: proyek dibuat, `google-services.json` di `mobile/android/app/`, kunci service account di luar repo (path di `FCM_CREDENTIALS`) |
| ~~Isi panduan pemda/BPBD Magelang~~ | Tim | Diputuskan 11 Des: templat disusun dari contoh arahan publik BPBD/BNPB di internet (BE-11), dengan sumber dicantumkan |

## Tampilan mobile dan uji AI luring (11 Des 2026)
- Tampilan mobile mengikuti referensi UI pengguna sebagai acuan, bukan salinan persis; aturan data tetap (status apa adanya, sumber/waktu/keterangan, zona PVMBG apa adanya, tanpa zona hitungan sendiri).
- Navigasi bawah: Beranda, Peta, Berita, Offline, Profil. Edukasi, Asisten, dan Kontak Darurat dibuka dari pintasan beranda.
- Halaman intro adalah pintu awal (diubah 11 Des): muat data → persetujuan privasi (pertama kali) → info yang wajib diketahui + permintaan izin notifikasi, lokasi (hanya bila setuju lokasi), mikrofon (opsional) → unduh AI luring otomatis, boleh lewat data seluler (ukuran 1,2 GB ditampilkan, bisa lanjut ke aplikasi sambil mengunduh). Model AI luring hanya aktif di build rilis atau dengan `--dart-define=GEOSIGA_AI_LURING=true`, sehingga diuji sungguhan hanya di tahap uji akhir (U-01).
- Mikrofon asisten memakai pengenal suara bawaan HP lewat `speech_to_text` (BSD-3). **(usulan, perlu dikonfirmasi tim)** Mesin pengenal suara bawaan Android umumnya layanan Google (proprietary, bisa daring); dianggap setara mesin TTS yang sudah dipakai, karena bisa diganti mesin open source di pengaturan HP (Peraturan 10.5–10.6). GEOSIGA tidak menerima rekaman suara.

## Hosting penilaian (11 Des 2026)
- Server: VPS Ubuntu 24.04 (1 CPU, 2 GB RAM) di belakang NAT; domain `geosigaa.my.id`. Stack: Nginx, PHP 8.3-FPM, MariaDB 10.11, penjadwal Laravel lewat cron.
- HTTPS lewat Cloudflare Tunnel (`cloudflared`, Apache-2.0) karena port 443 publik tidak diteruskan ke VPS NAT. Pengganti open source bila diperlukan: Let's Encrypt langsung di VPS dengan port 443 terbuka, atau reverse tunnel open source (mis. frp).
- Akses SSH hanya dengan key; kredensial VPS, MAGMA, z.ai, dan FCM hanya ada di VPS (`.env` server, `/etc/geosiga/`), tidak di repositori.
- Saat penjadwal VPS aktif, penjadwal lokal dimatikan agar satu kredensial MAGMA tidak login/polling dari dua mesin.

## Navigasi mobile (12 Des 2026, UI-04)
- Tanpa halaman/tab Profil; pengaturan dan SOS lewat menu ☰ kanan atas. Pengaturan tidak mengulang isi kebijakan privasi.
- Asisten AI berupa gelembung melayang di tab utama (bukan layar penuh), dengan chat dan mikrofon; proses AI ditampilkan bertahap.
- Grid beranda: Simulasi dan Berita menggantikan Asisten AI dan Kontak Darurat.

## Aksesibilitas sehari-hari (12 Des 2026, UI-05)
- Aksesibilitas membantu memakai aplikasi sehari-hari, bukan hanya saat darurat. Dipilih pengguna: kontras tinggi, tombol lebih besar, teks tebal, kurangi animasi, getar saat menekan, tombol bacakan halaman, kecepatan suara, jawaban asisten dibacakan otomatis. Semua bawaan mati, kecuali kecepatan suara Normal.
- Panel Aksesibilitas tanpa teks penjelasan.
- Diubah 12 Des (UI-06): tidak ada tombol di samping ☰, "Bacakan halaman" ada di dalam menu. Pengaturan = Aksesibilitas, Privasi, AI offline, dan Keluar di ujung bawah; tiap halaman langsung berisi kontrolnya, tiap pilihan diberi keterangan singkat (menggantikan butir di atas).
- Status dan progres AI offline hanya di Pengaturan → AI offline, tidak di intro, tab Offline, maupun asisten. **(usulan)** Karena ukuran 1,2 GB tidak lagi ditampilkan di intro, unduhan otomatis hanya lewat Wi-Fi; data seluler perlu ditekan sendiri (sebelumnya 11 Des: otomatis juga lewat data seluler).

## Persetujuan awal dan Keluar (12 Des 2026, MB-16)
- Lokasi dan 18+/wali wajib; pilih wilayah manual dihapus. Berbagi ke pemda tetap opsional (opsi tanpa risiko persetujuan dipaksa menurut UU PDP); bila dipilih, nama wajib, nomor HP boleh dilewati.
- Tanpa akun: "Keluar" di Pengaturan = cabut persetujuan + hapus data perangkat di server. Permintaan hapus juga lewat email tim (placeholder `costumerservic@gesoiga.com`).

## Mode SMS Gateway OTP (12 Des 2026)
- Server produksi (VPS NAT) tidak bisa menjangkau HP gateway, jadi dipakai mode cloud: `SMS_GATEWAY_URL=https://api.sms-gate.app/3rdparty/v1`, kredensial dibuat aplikasi di HP cadangan tim, hanya di `.env` VPS.
- Nomor HP dan teks OTP melewati server relai publik sms-gate.app (pesan diproses di-hash setelah 1 menit, dihapus setelah 30 hari, menurut kebijakan privasinya). Pengganti open source: server relai capcom6 di-self-host di VPS (cukup ganti `SMS_GATEWAY_URL`).
