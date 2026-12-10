# GEOSIGA — Konsep Aplikasi (draft 1, 9 Des 2026)

> Status: draft brainstorming. Bagian bertanda **(usulan)** adalah isian/penyesuaian dari Claude, belum diputuskan tim.

## 1. Masalah

Saat bencana geologi mengancam, warga bingung harus berbuat apa: informasi status ada (MAGMA), tetapi belum diterjemahkan menjadi langkah aksi yang personal, dan saat bencana terjadi jaringan sering putus sehingga informasi tidak bisa diakses tepat ketika paling dibutuhkan.

## 2. Solusi Inti

GEOSIGA adalah aplikasi pendamping warga di tiga fase bencana — **sebelum, saat, dan sesudah** — yang mengubah status resmi MAGMA menjadi **peringatan bertingkat + langkah aksi + paket evakuasi yang tetap berfungsi offline**.

Prinsip:
- Status selalu mengikuti sumber resmi MAGMA. GEOSIGA **tidak memprediksi** status gunung api.
- Persiapan dilakukan **sebelum** jaringan hilang: begitu level naik, semua yang dibutuhkan diunduh ke perangkat.
- Bisa dipakai kelompok rentan, termasuk penyandang disabilitas.

## 3. Pengguna (Role)

| Role | Kebutuhan |
|---|---|
| Warga | Tahu kondisi, tahu harus apa, tahu harus ke mana, tetap terbantu saat offline |
| Pemerintah (Pemda/BPBD) | Mengelola edukasi, titik kumpul/jalur evakuasi, kebutuhan posko; melihat ringkasan situasi |

## 4. Fitur per Fase

### A. Sebelum bencana (pra)
1. **Pemantauan status resmi** — gunung api, gempa bumi, tsunami, gerakan tanah dari API MAGMA.
2. **Peringatan bertingkat sesuai level** (Normal → Waspada → Siaga → Awas):
   - Level rendah: notifikasi biasa.
   - Makin tinggi: notifikasi makin mendesak.
   - Level tertinggi: layar penuh + **sirene/suara peringatan berulang** ("Gunung X masuk level berbahaya, ikuti panduan").
3. **Kartu "Apa yang harus saya lakukan"** — muncul saat app dibuka setelah notif: rekomendasi resmi PVMBG dari MAGMA, disajikan sebagai checklist langkah aksi sesuai posisi pengguna terhadap zona bahaya.
4. **Edukasi** — materi diunggah pemerintah, dibaca warga. **(usulan)** + mode latihan/simulasi evakuasi berlabel jelas "SIMULASI".
5. **Paket evakuasi offline** — otomatis diunduh saat level naik: peta sekitar, rute ke titik kumpul terdekat, panduan.
   - **(usulan)** Rute dihitung mesin routing open source di atas peta jalan OpenStreetMap + data ketinggian/kontur tanah + zona bahaya (KRB/radius dari rekomendasi resmi). Tujuan = titik kumpul yang diinput pemda.
   - AI **menjelaskan** rute dalam bahasa sehari-hari ("jalan ke utara 800 m, hindari lembah sungai X"), bukan mengarang rute.
6. **Asisten AI** — online memakai AI API; offline memakai AI lokal/panduan tersimpan.

### B. Saat bencana
7. **Mode darurat offline** — peta, rute, panduan, dan kontak darurat tersimpan di perangkat; tetap jalan tanpa jaringan.
8. **Pendamping AI offline** — menemani dan memandu korban langkah demi langkah.
9. **Aksesibilitas**
   - Suara: perintah suara & jawaban dibacakan (membantu tunanetra, lansia, warga yang sulit membaca).
   - **(usulan)** Untuk tuli: peringatan visual (layar berkedip), pola getar, teks besar & ikon.

### C. Sesudah bencana (pasca)
10. **(usulan, pengganti donasi langsung)** Papan kebutuhan posko: pemda mencatat kebutuhan (logistik, relawan), warga/donatur melihat dan diarahkan ke kanal donasi resmi. GEOSIGA tidak menghimpun/memegang uang (menghindari kewajiban izin PUB Kemensos).
11. **(usulan)** Notifikasi saat status resmi turun + panduan kembali dengan aman.

### D. Dashboard Pemerintah **(usulan isi)**
- Kelola konten edukasi.
- Kelola titik kumpul, shelter, dan jalur evakuasi resmi daerah.
- Peta ringkasan: gunung/wilayah yang statusnya naik, kejadian gempa & gerakan tanah terkini.
- Statistik agregat anonim (mis. jumlah pengguna aktif di zona rawan) — patuh UU PDP No. 27/2022.
- Kelola kebutuhan posko pascabencana.

## 5. Pemanfaatan API MAGMA
Status & laporan aktivitas gunung api beserta rekomendasi, peta KRB, informasi gempa bumi, tsunami, dan gerakan tanah. Detail endpoint menyusul setelah technical briefing.

> Pembaruan 10 Des 2026: dokumentasi API sudah tersedia dan akses sudah diuji berhasil. Daftar endpoint yang dipakai beserta jadwal pengambilannya belum dicatat dalam dokumen tersendiri.

## 6. Pembeda dari MAGMA Indonesia (versi 22 Okt 2026)
MAGMA sudah punya: notif perubahan status, rekomendasi, location awareness terhadap KRB, CAP, CCTV, seismogram, laporan warga.
GEOSIGA menambah: (1) paket evakuasi + rute yang tetap jalan offline, (2) pendamping AI online/offline, (3) aksesibilitas disabilitas, (4) alat kerja pemda (titik kumpul, edukasi, posko), (5) alur utuh pra → saat → pasca.

## 7. Batasan Wajib (dari Peraturan & Ketentuan Teknis)
- Tidak memprediksi/menafsirkan ulang status gunung api (Ketentuan Teknis 8.3).
- Setiap tampilan info bencana: "Sumber: MAGMA Indonesia, PVMBG" + waktu update + "bukan kanal peringatan resmi PVMBG" (8.1).
- Data cache kedaluwarsa tidak boleh tampil sebagai data terkini (8.4).
- Semua panggilan API MAGMA lewat backend; Secret Key/token tidak di klien (2.5–2.6). Login ≤ 1×/jam, polling ≥ 3 detik, cache wajib (3.2, 3.4).
- Komponen runtime open source; layanan proprietary (AI API, notif, peta) hanya jika ada pengganti open source atau izin tertulis panitia (10.5–10.6).
- Tidak memakai logo PVMBG/Badan Geologi/ESDM yang memberi kesan layanan resmi (8.5).

## 8. Anti-goal
- Bukan kanal peringatan resmi.
- Bukan alat prediksi erupsi.
- Tidak memegang dana publik.

## 9. Masih Terbuka
- ~~Komposisi & keahlian tim → platform (Android native/Flutter vs PWA).~~ Diputuskan 10 Des 2026: Flutter (lihat bagian 10).
- ~~Disabilitas sasaran: tuli, tunanetra, atau keduanya.~~ Diputuskan 10 Des 2026: keduanya.
- ~~Cakupan AI lokal untuk demo 4 hari (LLM di perangkat vs panduan offline berbasis aturan).~~ Diputuskan 10 Des 2026: model di perangkat, dengan panduan berbasis aturan sebagai pengganti.
- ~~Penggunaan data BMKG (syarat izin integrasi pihak ketiga) — cek saat briefing.~~ Diputuskan 10 Des 2026: Data Terbuka BMKG resmi (lihat bagian 10).
- Arti/kepanjangan nama GEOSIGA.

## 10. Keputusan 10 Des 2026

Rincian masing-masing keputusan ada di `plan/draft-fitur-peringatan-dan-asisten-ai.md` dan `plan/PRD-geosiga.md`.

1. **Sumber data:** MAGMA sebagai sumber utama; Data Terbuka BMKG resmi sebagai pelengkap untuk gempa terkini dan peringatan dini cuaca. Setiap panel mencantumkan sumber datanya sendiri.
2. **Waktu:** disimpan dalam UTC dan ditampilkan mengikuti zona waktu perangkat.
3. **Gempa:** satu peristiwa tampil sebagai satu kartu; fakta dari BMKG, kajian MAGMA ditempelkan ke kartu yang sama.
4. **Pembagian tugas AI:** keputusan tentang tingkat peringatan dan langkah diambil aturan tetap di server; AI hanya menulis penjelasannya.
5. **Panduan:** langkah berasal dari panduan yang diunggah pemda/BPBD. Rekomendasi resmi MAGMA ditambahkan setelah terbit.
6. **Stack:** server Axum (Rust), aplikasi mobile Flutter, dasbor pemda React. Versi Android minimum 13.
7. **AI daring:** z.ai API, dengan syarat pada ketentuan penyedianya.
8. **AI luring:** model Qwen3.5-2B varian Q4_0 dengan llama.cpp. Sudah terbukti berjalan di Redmi Note 10 5G.
9. **Aksesibilitas:** sasaran tuli dan tunanetra.
10. **Pengujian berikutnya:** model dari dalam aplikasi Flutter, peta dan rute saat luring, notifikasi lokal, dan pembacaan suara Indonesia.
11. **Notifikasi:** push memakai FCM, dengan notifikasi dalam aplikasi sebagai cadangan dan kanal push yang bisa ditukar.
12. **Pencatatan perubahan:** Git sebagai catatan yang dijamin, ditambah plugin pengingat di opencode.
13. **Wilayah demo:** Kabupaten Magelang (Merapi).
14. **Hosting demo:** jaringan lokal lewat hotspot satu ponsel yang menghubungkan ponsel lain dan laptop, dengan server di laptop.
15. **Repositori kode:** https://github.com/Agelino/Geosiga (publik).
16. **Stack diganti (11 Des 2026):** server memakai Laravel (PHP) fullstack, dengan halaman role pemerintah memakai Blade; Axum dan React tidak dipakai. Menggantikan butir 6.
17. **Basis data (11 Des 2026):** MySQL.
18. **Peta dan rute:** peta dasar Kabupaten Magelang disimpan di aplikasi; rute dan penanda digambar di atasnya melalui pustaka `geosiga_map`. Rincian di `plan/rancangan-peta-dan-rute.md`.

Masih terbuka pada 10 Des 2026: mesin routing (usulan GraphHopper), basis data server (usulan SQLite), arti nama GEOSIGA, izin mengirim isi MAGMA ke layanan AI, dan nama layer peta KRB.
