# Kebijakan Privasi GEOSIGA

Versi 2026-12-13b

GEOSIGA membantu Anda bersiap dan bertindak saat bencana geologi. GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG. Kebijakan ini menjelaskan data apa yang kami proses, untuk apa, dan apa hak Anda, sesuai Undang-Undang No. 27 Tahun 2022 tentang Pelindungan Data Pribadi (UU PDP).

## Siapa pengendali data

Tim pengembang GEOSIGA (peserta MAGMA API Hack 2026).
Kontak: costumerservic@gesoiga.com

## Dasar pemrosesan

Kami memproses data Anda hanya berdasarkan persetujuan eksplisit yang Anda berikan di layar persetujuan saat aplikasi pertama dibuka (UU PDP Pasal 20 ayat (2) huruf a). Ada dua persetujuan terpisah. Anda boleh memberi yang pertama saja.

Anda harus berusia 18 tahun ke atas, atau didampingi orang tua/wali yang menyetujui atas nama Anda (Pasal 25).

## Persetujuan 1: peringatan di sekitar Anda

Data yang diproses:
- Lokasi GPS terakhir perangkat (lintang, bujur, dan waktunya).
- Token notifikasi perangkat (Firebase Cloud Messaging).
- Permintaan bantuan bila Anda menekan tombol "Minta bantuan" (lokasi dan waktu).

Tujuan: menentukan apakah Anda berada di wilayah yang terkena peringatan, lalu mengirim notifikasi peringatan ke perangkat Anda.

Kami tidak meminta akun, email, atau kata sandi. Perangkat Anda dikenali dengan kode acak yang hanya disimpan sebagai hash di server.

## Persetujuan 2: nama dan nomor HP untuk pemda/BPBD setempat

Data yang diproses:
- Nama yang Anda isi.
- Nomor HP yang sudah Anda verifikasi lewat kode SMS (boleh dilewati).
- Lokasi terakhir dan permintaan bantuan dari Persetujuan 1.

Penerima: hanya akun pemda/BPBD kabupaten/kota tempat Anda berada.

Kapan terlihat: hanya selama wilayah Anda sedang terdampak, yaitu ada peringatan tingkat 2 ke atas untuk wilayah itu, sampai peringatan berakhir atau tingkatnya turun. Di luar waktu itu pemda hanya melihat jumlah (statistik), bukan data perorangan.

Tujuan: membantu pemda/BPBD menjangkau dan menolong warga di wilayah terdampak.

Pengamanan: setiap kali petugas membuka data Anda, kami mencatat siapa, kapan, dan data siapa yang dibuka. Tidak ada fitur unduh atau ekspor massal. Nama, nomor HP, dan token notifikasi disimpan terenkripsi.

Bantuan tidak dijamin. Dalam keadaan darurat tetap hubungi 112 atau BPBD setempat.

## Pihak lain yang terlibat

- Google Firebase Cloud Messaging mengirim notifikasi ke perangkat Anda; yang diterima Google adalah token notifikasi dan isi peringatan.
- Kode verifikasi dikirim lewat SMS dari ponsel gateway milik tim GEOSIGA. Nomor HP dan isi SMS itu melewati layanan relai SMS Gateway for Android (sms-gate.app) sebelum sampai ke ponsel gateway.
- AI online (z.ai) menerima nama wilayah, data resmi, serta pertanyaan yang Anda ketik atau ucapkan ke asisten. GEOSIGA tidak mengirim koordinat, nama, maupun nomor HP Anda; jangan menuliskan data pribadi di pertanyaan.
- Bila Anda memakai mikrofon, suara diubah menjadi teks oleh layanan pengenal suara bawaan HP Anda. GEOSIGA tidak menerima rekamannya.
- Peta dasar di tab Peta diambil langsung dari server OpenStreetMap. Seperti membuka situs web, server itu menerima alamat IP Anda dan bagian peta yang Anda lihat; GEOSIGA tidak mengirim nama, nomor HP, atau titik GPS Anda ke sana.
- Data bencana berasal dari MAGMA Indonesia (PVMBG) dan Data Terbuka BMKG. Data Anda tidak dikirim ke mereka.

## Berapa lama disimpan

Data disimpan sampai Anda mencabut persetujuan, atau sampai layanan notifikasi menyatakan perangkat Anda tidak aktif lagi. Saat itu data perangkat, lokasi, nama, nomor HP, dan permintaan bantuan dihapus. Yang tersisa hanya catatan bahwa persetujuan pernah diberikan dan dicabut (tanggal dan versi kebijakan), sebagai bukti yang diwajibkan Pasal 24, tanpa data yang menunjuk diri Anda.

## Hak Anda

- Mendapat informasi tentang pemrosesan data Anda (kebijakan ini).
- Memberi atau mencabut Persetujuan 2 kapan saja di Pengaturan; saat dicabut, nama dan nomor HP langsung dihapus dan peringatan tetap berjalan.
- Mengisi atau mengubah nomor HP di Pengaturan.
- Mencabut semua persetujuan dan menghapus data: tekan "Keluar" di Pengaturan (seluruh data perangkat langsung dihapus dari server), atau kirim email ke kontak di atas.
- Mengajukan keberatan atau pertanyaan lewat kontak di atas.

## Perubahan kebijakan

Bila isi kebijakan berubah, aplikasi akan menampilkan versi baru dan meminta persetujuan Anda lagi.
