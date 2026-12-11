# PRD: GEOSIGA (versi lomba MAGMA API Hack 2026)

> Status: **disetujui 10 Desember 2026**. Belum ada kode yang ditulis.
> Repositori kode: https://github.com/Agelino/Geosiga (publik, masih kosong).
> Rujukan: `plan/konsep-geosiga.md`, `plan/draft-fitur-peringatan-dan-asisten-ai.md`, `Peraturan_MAGMA_API_Hack_2026.pdf`.

## Goal

Mengubah status resmi MAGMA Indonesia dan data resmi BMKG menjadi peringatan bertingkat, langkah yang harus dilakukan, dan paket evakuasi yang tetap jalan saat offline, untuk warga di sekitar bencana geologi.

## Problem / Why

Warga bingung harus berbuat apa saat bencana geologi mengancam. Status resmi sudah tersedia, tetapi belum diterjemahkan menjadi langkah yang sesuai posisi pengguna, dan saat bencana terjadi jaringan sering putus. Kajian dan rekomendasi resmi juga terbit lebih lambat daripada kejadiannya, sehingga warga perlu panduan yang sudah tersedia lebih dulu.

## Target user

- **Warga** di sekitar gunung api dan wilayah rawan bencana geologi, termasuk penyandang disabilitas (tuli dan tunanetra).
- **Pemerintah daerah atau BPBD**, yang mengelola panduan, titik kumpul, dan melihat ringkasan situasi.

## Scope

### Yang dibangun untuk lomba

**Server (Laravel, PHP)**

- Mengambil data MAGMA (status gunung api, laporan aktivitas, kajian gempa, tanggapan gerakan tanah, laporan khusus, zona bahaya per titik) dan data BMKG (gempa terkini, gempa yang dirasakan, peringatan dini cuaca) sesuai jadwal, dengan cache.
- Mendeteksi perubahan (misalnya level naik, gempa baru, peringatan baru) dan menentukan tingkat peringatan serta pengguna yang terdampak memakai aturan tetap.
- Menyimpan hasilnya dan menyajikannya ke aplikasi mobile dan dasbor pemda.
- Meminta AI daring (z.ai API) menulis penjelasan dan ringkasan siaran resmi, lalu menyimpan hasilnya.

**Aplikasi mobile (Flutter, Android 13 ke atas)**

- Beranda berisi status di sekitar pengguna dan ringkasan siaran resmi.
- **Berita** (fitur bawaan, 11 Des 2026): daftar siaran resmi MAGMA terbaru dengan sumber, waktu terbit, dan tautan asli; ringkasan AI berlabel bila tersedia; tersimpan untuk dibaca luring.
- **Edukasi** (fitur bawaan, 11 Des 2026): materi dari pemda/BPBD yang bisa dibaca, termasuk saat luring.
- Notifikasi bertingkat dan popup tindakan berisi langkah, peta, serta rute bila tahapnya mewajibkan. Notifikasi push memakai FCM, dengan notifikasi dalam aplikasi sebagai cadangan dan kanal push yang bisa ditukar.
- Penyimpanan paket kejadian di perangkat sampai situasi dinyatakan terkendali.
- Asisten AI: daring memakai z.ai API, luring memakai model Qwen3.5-2B (llama.cpp) yang hanya menjawab dari data tersimpan. Pada ponsel dengan memori tidak cukup, asisten luring memakai panduan berbasis aturan tanpa model.
- Aksesibilitas: pembacaan suara, teks besar, layar berkedip, dan getar.
- Mode latihan berlabel jelas "SIMULASI".

**Halaman pemda (Laravel Blade, bagian dari server)**

- Login, pengelolaan panduan, titik kumpul, dan materi edukasi, serta peta ringkasan status.

**Dokumentasi wajib lomba**

- Panduan instalasi, daftar komponen beserta lisensi, hasil audit dependensi, dan pengungkapan asisten AI.

### Tidak dibangun untuk lomba ini

- Pengelolaan atau penampungan dana donasi.
- Prakiraan cuaca, CCTV, seismogram, dan rincian pemberitahuan abu vulkanik.
- Akun untuk warga dan versi iOS. (Persetujuan privasi warga diminta saat aplikasi pertama dibuka, tanpa akun; lihat KEPUTUSAN 11 Des 2026.)
- Fitur papan kebutuhan posko setelah bencana (usulan di konsep; belum disetujui).

## Acceptance criteria

- [ ] Status dan tingkat aktivitas gunung api di aplikasi sama dengan MAGMA, dan setiap panel informasi bencana memuat sumber, waktu, serta keterangan bukan kanal peringatan resmi.
- [ ] Data gempa terbaru dari BMKG tampil di aplikasi maksimal 2 menit setelah terbit.
- [ ] Perubahan tingkat aktivitas gunung api terdeteksi maksimal 2 menit, lalu memicu peringatan kepada pengguna yang terdampak.
- [ ] Saat aplikasi dibuka setelah peringatan, popup menampilkan langkah dari panduan dan rute bila tahapnya mewajibkan.
- [ ] Dalam mode pesawat, aplikasi masih menampilkan paket evakuasi, rute, dan asisten luring yang menjawab dari data tersimpan.
- [ ] Gempa dari BMKG dan kajian dari MAGMA untuk peristiwa yang sama tampil pada satu kartu.
- [ ] Semua keluaran AI diberi label sebagai hasil AI.
- [ ] Jawaban asisten luring tidak memuat langkah yang tidak ada dalam panduan tersimpan.
- [ ] Dasbor pemda dapat login dan mengelola panduan serta titik kumpul.
- [ ] Secret Key, token, dan kunci API hanya ada di server, dan `.env.example` disediakan.
- [ ] Hasil audit dependensi dan daftar komponen beserta lisensi dilampirkan di dokumentasi.
- [ ] Dokumentasi dan video demo selesai sebelum 14 Desember 2026.

## Constraints

- **Aturan lomba:** tidak menafsirkan ulang status gunung api; atribusi dan keterangan bukan kanal resmi di setiap tampilan; panggilan MAGMA hanya lewat backend dengan login maksimal 1 per jam dan polling minimal 3 detik; komponen runtime open source; HTTPS untuk demo daring.
- **Ketentuan penyedia:** atribusi BMKG wajib dan maksimal 60 permintaan per menit per IP; z.ai tidak boleh dipakai untuk pengambilan keputusan dan pemakaiannya wajib diungkapkan.
- **Kerahasiaan:** kredensial dan informasi dari PVMBG tidak boleh dibagikan ke pihak lain tanpa persetujuan tertulis.
- **Stack:** server Laravel (PHP) fullstack dengan Blade untuk halaman pemda, mobile Flutter (diganti 11 Desember 2026 dari Axum + React). Model luring Qwen3.5-2B varian Q4_0 dengan llama.cpp (diputuskan 10 Desember 2026).
- **Perangkat rujukan pengujian:** Redmi Note 10 5G (Android 13, RAM 7,5 GB).
- **Tenggat:** pengembangan berakhir 13 Desember 2026 dan hasil dikumpulkan sebelum 14 Desember 2026.

## Rencana pengujian

Model luring sudah terbukti berjalan di perangkat rujukan lewat program baris perintah. Empat pengujian berikut dilaksanakan pada sesi berikutnya, sebelum pekerjaan sprint dimulai.

| ID | Pengujian | Syarat lulus |
|---|---|---|
| U-1 | Model luring dijalankan dari dalam aplikasi Flutter | Satu pertanyaan dijawab di perangkat tanpa aplikasi berhenti, dengan waktu muat model maksimal 15 detik |
| U-2 | Peta dasar, penimpaan lapisan, dan rute evakuasi saat luring; rincian di `plan/rancangan-peta-dan-rute.md` bagian 7 | Peta Kabupaten Magelang, rute, titik kumpul, dan zona tampil dalam mode pesawat, dan rute tidak melewati zona terlarang |
| U-3 | Notifikasi bertingkat, getar, dan layar penuh | Setiap tingkat peringatan tampil sesuai rancangan pada layar terkunci dan layar terbuka |
| U-4 | Pembacaan suara berbahasa Indonesia | Teks panduan dibacakan dengan suara Indonesia |
| U-5 | AI daring (z.ai API): koneksi, ketepatan isi terhadap sumber, bahasa, waktu respons, dan kegagalan | Hasil AI tidak mengubah angka atau status dari sumber; saat API gagal, aplikasi memakai teks templat |

- **Mesin routing diputuskan (11 Des 2026):** GraphHopper. Wilayah demo sudah ditetapkan, yaitu Kabupaten Magelang.
- **U-5 menunggu dua syarat:** kunci API z.ai dari tim, dan konfirmasi tertulis panitia untuk mengirim isi MAGMA ke layanan AI. Pengujian koneksi, waktu respons, dan kegagalan bisa memakai teks contoh buatan tim.
- **U-3 menguji notifikasi lokal saja.** Notifikasi push lewat FCM diuji terpisah setelah proyek Firebase disiapkan oleh tim.
- **Tidak diuji** (keputusan 10 Desember 2026): pemakaian baterai dan panas selama pemakaian lama, serta ponsel dengan RAM lebih kecil. Risiko ponsel bermemori kecil ditangani dengan panduan berbasis aturan tanpa model.

## Perlu keputusan sebelum atau selama pengerjaan

| Hal | Pilihan | Status |
|---|---|---|
| Kanal notifikasi saat aplikasi tertutup | FCM, dengan notifikasi dalam aplikasi sebagai cadangan dan kanal push yang bisa ditukar | Diputuskan 10 Desember 2026 |
| Wilayah demo | Kabupaten Magelang (Merapi) | Diputuskan 10 Desember 2026 |
| Hosting demo | Panitia mewajibkan deploy yang dapat diakses untuk penilaian (arahan panitia, 10 Des). Rencana hotspot + laptop tidak cukup | Ditunda 11 Desember 2026: dibahas setelah semua pengujian lulus |
| Basis data server | MySQL (lokal: XAMPP MariaDB 10.11) | Diputuskan 11 Desember 2026 |
| Mesin routing offline | GraphHopper (lisensi Apache-2.0); integrasi dengan Flutter diverifikasi lewat U-02 | Diputuskan 11 Des 2026 |
| Izin mengirim isi MAGMA ke layanan AI | Perlu konfirmasi tertulis panitia | Menunggu |
| Nama layer peta KRB | Perlu dari panitia | Menunggu |

Catatan hosting: aturan lomba mewajibkan HTTPS untuk aplikasi yang didemokan secara daring. Menurut bacaan kami, demo lewat jaringan lokal tidak termasuk demo daring, sehingga HTTPS tidak wajib di sana. Hotspot perlu diberi kata sandi. Bila panitia meminta demo daring, HTTPS harus disiapkan dan caranya belum diteliti. Server di laptop tetap memerlukan koneksi internet untuk mengambil data MAGMA dan BMKG.

## Files touched

Belum ada. Struktur yang direncanakan: `server/` (Laravel, termasuk halaman pemda), `mobile/` (Flutter), `docs/` (dokumentasi lomba), dan `plan/` (perencanaan).

Berkas berikut tidak boleh masuk ke repositori: `plan/MAGMA.env` dan berkas kredensial lain.
