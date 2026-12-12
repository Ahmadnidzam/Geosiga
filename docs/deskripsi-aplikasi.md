# Deskripsi Aplikasi

[← Kembali ke README](../README.md)

## Nama dan ringkasan

**GEOSIGA** (Siap · Pahami · Selamat) adalah aplikasi pendamping warga pada tiga fase bencana geologi: sebelum, saat, dan sesudah. Aplikasi ini terdiri dari aplikasi Android untuk warga dan panel web untuk BPBD kabupaten/kota.

## Masalah yang diselesaikan

MAGMA Indonesia sudah menyediakan status dan rekomendasi resmi. Di lapangan, warga masih perlu menjawab tiga pertanyaan:

1. **Apakah ini menyangkut saya?** Informasi perlu dikaitkan dengan lokasi warga.
2. **Apa yang harus saya lakukan?** Status perlu disertai langkah yang mudah diikuti.
3. **Ke mana saya pergi bila sinyal hilang?** Peta, rute, dan panduan harus sudah ada di HP sebelum jaringan terputus.

GEOSIGA menjawab ketiganya dengan tetap merujuk pada informasi resmi.

## Pengguna

| Pengguna | Yang didapat |
|---|---|
| Warga | Peringatan sesuai lokasi, langkah, rute evakuasi, edukasi, dan asisten |
| Penyandang tuli dan tunanetra | Getar dan tampilan darurat, pembacaan suara, teks besar, serta kontras tinggi |
| BPBD kabupaten/kota | Pengelolaan titik kumpul, panduan lokal, edukasi, dan permintaan bantuan warga |

## Fitur utama

### Sebelum bencana
- **Beranda sesuai lokasi:** keadaan di sekitar warga berdasarkan peringatan resmi yang berlaku.
- **Peta nasional:** gunung api, peringatan aktif, zona bahaya PVMBG, wilayah cuaca BMKG, dan titik kumpul BPBD.
- **Edukasi dan berita:** materi dari BPBD dan siaran resmi MAGMA, tersimpan untuk dibaca tanpa sinyal.
- **Simulasi:** delapan skenario latihan yang selalu berlabel "SIMULASI".

### Saat bencana
- **Peringatan bertingkat:** suara dan getar berbeda untuk tiap tingkat, dengan layar penuh pada tingkat tertinggi.
- **Langkah tindakan:** disusun dari rekomendasi resmi, panduan BNPB, dan panduan BPBD, beserta sumbernya.
- **Rute evakuasi jalan kaki:** dihitung di HP dan menghindari zona bahaya PVMBG yang tersimpan.
- **Paket evakuasi otomatis:** peta, rute, langkah, dan titik kumpul diunduh ketika peringatan diterima.
- **Asisten AI online dan offline:** menjawab dari data resmi atau data yang tersimpan.
- **Minta bantuan:** mengirim lokasi ke BPBD setempat, dengan 112 tetap sebagai jalur darurat utama.

### Sesudah bencana
- Pemberitahuan saat status resmi turun dan berita resmi terbaru.

## Nilai tambah

MAGMA memberi tahu **apa yang terjadi**. BPBD memberi tahu warga **harus ke mana**. GEOSIGA menyatukan keduanya di satu aplikasi yang:

1. tetap berguna tanpa sinyal;
2. menghitung rute dengan mempertimbangkan zona bahaya PVMBG;
3. dirancang untuk dipakai penyandang tuli dan tunanetra;
4. menyediakan alat kerja bagi BPBD;
5. membatasi AI pada sumber resmi yang bisa ditelusuri.

## Dasar panel BPBD

| Dasar hukum | Kaitan dengan panel |
|---|---|
| UU 24/2007 Pasal 5, 8, dan 18 | Tanggung jawab pemerintah daerah dan pembentukan BPBD |
| PP 21/2008 Pasal 19 ayat (4) dan (7) | Koordinasi tindakan masyarakat: panduan lokal dan titik kumpul |
| Permendagri 101/2018 Pasal 3 dan 4 | Informasi rawan bencana, kesiapsiagaan, serta penyelamatan dan evakuasi |

Aturan tersebut mengatur tugas BPBD dan menjadi alasan rancangan panel. Akun Kabupaten Magelang adalah akun demo dan bukan tanda kerja sama resmi dengan BPBD.

## Cakupan dan pengembangan lanjutan

Wilayah demo adalah Kabupaten Magelang (Gunung Merapi), dengan peta jalan yang sudah dibundel dalam aplikasi. Di luar Magelang, jalan dan zona di sekitar warga terdampak disiapkan server secara otomatis.

Arah pengembangan berikutnya:

- menambah wilayah dengan mengimpor batas kabupaten/kota lewat satu perintah;
- mengesahkan templat langkah, yang kini berlabel CONTOH, bersama BPBD;
- meng-host sendiri layanan ubin peta, push, dan relai SMS dengan perangkat lunak open source.
