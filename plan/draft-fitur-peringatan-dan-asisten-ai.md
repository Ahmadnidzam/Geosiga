# GEOSIGA — Draf Fitur: Peringatan Bertingkat, Popup Tindakan, dan Asisten AI (draft 2, 10 Des 2026)

> Status: draft. Bagian yang sudah diputuskan ditandai dengan tanggal keputusannya; bagian bertanda **(usulan)** masih perlu disetujui tim. Ringkasan keputusan ada di `plan/konsep-geosiga.md` bagian 10.
> Rujukan: `plan/konsep-geosiga.md`, jawaban panitia (peserta boleh memakai sumber data dan teknologi lain selama mengikuti ketentuan penyedianya).

## 1. Alur dari kejadian sampai pengguna

1. **Deteksi.** Backend mengambil data MAGMA dan BMKG sesuai jadwal, lalu membandingkannya dengan hasil sebelumnya.
2. **Keputusan.** Aturan tetap di backend menentukan jenis kejadian, tingkat peringatan, pengguna yang terdampak, dan panduan yang dipakai.
3. **Notifikasi.** Notifikasi darurat langsung dikirim memakai teks templat, tanpa menunggu AI.
4. **Penulisan.** AI daring (z.ai API) mengubah fakta, panduan, dan ringkasan rute menjadi bahasa sehari-hari. Hasilnya disimpan per kejadian dan zona, bukan per pengguna.
5. **Popup.** Saat aplikasi dibuka, pengguna langsung melihat popup tindakan berisi langkah, peta, dan rute (bila ada).
6. **Penyimpanan.** Seluruh isi kejadian disimpan di perangkat sampai server menyatakan situasi terkendali.
7. **Offline.** Tanpa jaringan, asisten di perangkat menjawab pertanyaan pengguna berdasarkan data yang tersimpan.

| Tahap | Keterlambatan maksimal |
|---|---|
| Kejadian sampai terdeteksi server | 2 menit (status gunung api, gempa terbaru, peringatan cuaca) sampai 15 menit (gerakan tanah) |
| Server sampai notifikasi terkirim | Di bawah 1 menit setelah terdeteksi |
| Teks AI siap | Beberapa detik; bila belum siap, popup memakai teks templat lalu diganti |
| Server sampai aplikasi yang terbuka memperbarui tampilan | Di bawah 1 menit |

## 2. Notifikasi bertingkat (usulan)

Tingkat peringatan mengikuti angka resmi dari sumber data. Aplikasi tidak membuat tingkat bahaya sendiri.

| Tingkat | Pemicu | Bentuk | Bunyi dan getar | Saat dibuka |
|---|---|---|---|---|
| 1 | Level gunung api II; gempa yang wilayah pengguna tercantum sebagai merasakan; peringatan hujan tingkat sedang | Notifikasi biasa | Bunyi notifikasi standar | Kartu di beranda |
| 2 | Level gunung api III; peringatan hujan tingkat tinggi atau ekstrem; kejadian gerakan tanah di wilayah pengguna | Notifikasi mendesak | Getar berulang dan bunyi peringatan | Popup tindakan |
| 3 | Level gunung api IV; gempa berpotensi tsunami menurut BMKG dan pengguna berada di zona tsunami | Layar penuh dan sirene | Sirene berulang, layar berkedip, getar panjang | Popup tindakan layar penuh |

- Hanya pengguna yang terdampak yang menerima notifikasi.
- Bila beberapa kejadian aktif bersamaan, yang tingkatnya tertinggi ditampilkan lebih dahulu.
- Saat tingkat turun atau situasi dinyatakan terkendali, pengguna menerima pemberitahuan beserta panduan kembali.
- Setiap notifikasi memuat sumber dan waktu kejadian.

## 3. Popup tindakan

Isi popup, dari atas ke bawah:

1. Judul kejadian, tingkat peringatan, sumber, dan waktu kejadian.
2. Ringkasan singkat dalam bahasa sehari-hari (ditulis AI, atau templat bila AI belum siap).
3. Daftar langkah yang harus dilakukan, berupa centang.
4. Peta dan rute evakuasi, hanya bila tahapnya mengharuskan.
5. Tombol: **Bacakan**, **Pandu langkah demi langkah**, **Tanya asisten**, dan **Tutup sementara**.
6. Keterangan bukan kanal peringatan resmi PVMBG.

### Rute evakuasi menurut jenis dan tahap kejadian (usulan)

| Kejadian dan tahap | Rute evakuasi |
|---|---|
| Gunung api Level II | Tidak ada. Hanya titik kumpul terdekat dan daftar persiapan |
| Gunung api Level III dan IV | Ada, menuju titik kumpul yang diinput pemda |
| Gempa dirasakan tanpa potensi tsunami | Tidak ada. Hanya panduan keselamatan |
| Gempa berpotensi tsunami, pengguna di zona tsunami | Ada, menuju titik kumpul atau kawasan tinggi |
| Hujan lebat, pengguna di zona rawan gerakan tanah | Tidak ada untuk tingkat sedang; ada untuk tingkat tinggi dan ekstrem |
| Kejadian gerakan tanah di wilayah pengguna | Ada |

- Rute dihitung mesin routing open source di atas peta OpenStreetMap, menghindari zona bahaya dari MAGMA.
- Rute disiapkan lebih dulu saat level naik, lalu disimpan di perangkat. Saat offline, rute dihitung ulang di perangkat dari data tersimpan bila posisi pengguna berpindah.
- Setiap rute diberi waktu perhitungan. Bila pengguna berada di luar jangkauan rute tersimpan, aplikasi menyatakan itu dan menunjukkan titik kumpul terdekat.
- AI hanya menjelaskan rute hasil perhitungan, misalnya "jalan ke utara 800 m", dan tidak mengubah rutenya.

## 4. Pembagian tugas: keputusan dan penulisan

> Diperbarui 11 Des 2026: AI daring kini juga menyesuaikan templat arahan dan menentukan asal/tujuan rute, dalam batas yang tercatat di `plan/PM/KEPUTUSAN.md` (baris Arahan AI dan Rute evakuasi). Tabel di bawah adalah rancangan awal.

| Tugas | Pelaksana | Keterangan |
|---|---|---|
| Menentukan jenis kejadian dan tingkat | Aturan tetap di backend | Berdasarkan angka resmi MAGMA dan BMKG |
| Memilih langkah | Aturan tetap di backend | Dari panduan pemda/BPBD dan teks resmi |
| Menghitung rute | Mesin routing | Bukan AI |
| Menulis penjelasan | AI daring (z.ai API) | Hanya memakai bahan yang sudah ditentukan |
| Menjawab pertanyaan saat offline | Model AI di perangkat | Hanya berdasarkan data tersimpan |

Ketentuan penulisan AI:

- AI tidak boleh menambah langkah, mengubah tingkat, atau menyebut status yang tidak ada di bahan.
- Teks selalu ditandai sebagai hasil AI dan siap dibacakan.
- Bila AI gagal atau menjawab terlalu lama, aplikasi memakai teks templat, sehingga peringatan tidak pernah tertunda.
- Tidak ada data pribadi pengguna yang dikirim ke AI daring. Yang dikirim hanya teks resmi dan label zona secara kasar.

## 5. Penyimpanan di perangkat

Yang disimpan per kejadian aktif: fakta dan sumbernya, waktu kejadian dan waktu pengambilan, daftar langkah, peta, rute, teks resmi, panduan, dan kontak darurat.

- Data tetap tersimpan meskipun aplikasi ditutup atau perangkat dimatikan.
- Data dihapus atau dipindahkan ke riwayat hanya bila server menyatakan situasi terkendali atau mengirim pembaharuan.
- Selama offline, data lama tetap ditampilkan dengan label waktu terakhir pembaruan, bukan sebagai data terkini.

## 6. Asisten AI: dua mode

| | Daring | Luring |
|---|---|---|
| Model | z.ai API (berbayar) | Model open source di perangkat |
| Dipakai saat | Ada jaringan | Tidak ada jaringan |
| Bahan jawaban | Data terbaru dari backend | Data kejadian yang tersimpan di perangkat |
| Aturan penyedia | Ketentuan z.ai: tidak untuk pengambilan keputusan, wajib ungkap pemakaian model, keluaran ditandai AI | Lisensi model open source |

Saat ada kejadian aktif, pertanyaan tentang kejadian itu dijawab berdasarkan data kejadian, baik daring maupun luring.

## 7. Model AI luring (usulan)

| Kandidat | Lisensi | Ukuran | Catatan |
|---|---|---|---|
| Qwen3.5-2B | Apache-2.0 | 2 miliar parameter | Diputuskan 10 Des 2026 sebagai model bawaan |
| Qwen3.5-4B | Apache-2.0 | 4 miliar parameter | Cadangan bila 2B kurang memadai (usulan) |
| Qwen3-4B | Apache-2.0 | 4 miliar parameter | Alternatif seri sebelumnya |
| Gemma 3n E4B | Lisensi khusus Gemma, aksesnya dibatasi | efektif 4 miliar parameter | Tidak diusulkan karena lisensinya bukan open source menurut bacaan kami |

- **Runtime:** llama.cpp (lisensi MIT).
- **Kewajiban lisensi Apache-2.0:** menyertakan salinan lisensi dan mencatat perubahan bila model dimodifikasi. Model dan runtime wajib dicantumkan dalam daftar komponen dokumentasi aplikasi (nama, versi, sumber, lisensi).
- **Model diunduh saat pemasangan** atau bersama paket evakuasi lewat Wi-Fi, dan disimpan di penyimpanan pribadi aplikasi.
- **Varian terpilih: Q4_0** (diputuskan 10 Desember 2026), berukuran sekitar 1,16 GB.
- **Pada ponsel dengan memori tidak cukup** untuk model, asisten luring memakai panduan berbasis aturan tanpa model (usulan).
- **Ukuran berkas siap pakai** (GGUF dari repositori `unsloth` di Hugging Face):

| Kuantisasi | Qwen3.5-4B | Qwen3.5-2B |
|---|---|---|
| Q3_K_M | sekitar 2,2 GB | sekitar 1,1 GB |
| Q4_K_M | sekitar 2,6 GB | sekitar 1,2 GB |
| Q8_0 | sekitar 4,3 GB | sekitar 1,9 GB |

### Hasil uji di ponsel (10 Des 2026)

Pengujian di Redmi Note 10 5G (Android 13, RAM 7,5 GB) dengan llama.cpp yang dibangun untuk `arm64-v8a`:

| Ukuran | Q4_0 | Q4_K_M |
|---|---|---|
| Ukuran berkas | sekitar 1,16 GB | sekitar 1,22 GB |
| Waktu muat model | 5,0 sampai 5,7 detik | 5,6 sampai 7,9 detik |
| Memori puncak | sekitar 2,5 GB | sekitar 2,3 GB |
| Kecepatan menulis jawaban | 6,9 sampai 7,3 token per detik | 5,5 sampai 6,5 token per detik |

- Model dapat berjalan di perangkat ini tanpa akses root. Suhu baterai setelah pengujian adalah 36,7 derajat Celsius.
- Kedua varian menjawab dalam Bahasa Indonesia yang baik dan ringkas.
- **Model menambah detail yang tidak ada di bahan.** Contohnya, bahan hanya menyebut "dokumen penting dan obat", tetapi jawaban menambahkan KTP, paspor, kartu keluarga, dan uang tunai. Karena itu, keluaran asisten luring perlu dibatasi pada isi panduan.
- Kecepatan runtuh saat diuji berulang, kemungkinan karena panas perangkat.

### Pengujian tahap berikutnya

Dilaksanakan pada sesi berikutnya, sebelum pekerjaan sprint dimulai:

| ID | Pengujian | Syarat lulus |
|---|---|---|
| U-1 | Model luring dijalankan dari dalam aplikasi Flutter | Satu pertanyaan dijawab di perangkat tanpa aplikasi berhenti, dengan waktu muat model maksimal 15 detik |
| U-2 | Peta dan rute evakuasi saat luring | Peta dan rute ke titik kumpul tampil dalam mode pesawat |
| U-3 | Notifikasi bertingkat, getar, dan layar penuh | Setiap tingkat peringatan tampil sesuai rancangan pada layar terkunci dan layar terbuka |
| U-4 | Pembacaan suara berbahasa Indonesia | Teks panduan dibacakan dengan suara Indonesia |

Tidak diuji (keputusan 10 Desember 2026): pemakaian baterai dan panas selama pemakaian lama, serta ponsel dengan RAM lebih kecil.

### Dukungan Android (diperiksa 10 Des 2026)

- llama.cpp memiliki implementasi arsitektur Qwen3.5 (`src/models/qwen35.cpp`) dan jalur build resmi untuk Android `arm64-v8a` lewat NDK.
- llama.cpp menyediakan contoh aplikasi Kotlin (`examples/llama.android`) dengan `minSdk` 33 (Android 13) dan `compileSdk` 36.
- Versi Android minimum GEOSIGA diputuskan 10 Des 2026: **Android 13**.
- Sasaran aksesibilitas diputuskan 10 Des 2026: **tuli dan tunanetra** (pembacaan suara, getar, layar berkedip, teks besar, dan ikon).
- Kecepatan dan kebutuhan memori di ponsel lain belum diukur.

## 8. Ketentuan asisten luring

- Jawaban hanya bersumber dari data kejadian yang tersimpan. Bila jawabannya tidak ada di data, asisten menyatakannya dan menunjukkan kontak darurat.
- Asisten tidak mengarang status, tingkat aktivitas, lokasi kejadian lain, atau rute.
- Jawaban ditandai sebagai hasil AI dan dapat dibacakan.
- Tidak ada data yang meninggalkan perangkat.
- Pertanyaan di luar kejadian aktif diarahkan ke panduan umum yang tersimpan atau ke kontak darurat.

## 9. Fitur bawaan asisten

Tombol pintar saat ada kejadian aktif atau saat luring:

- "Apa yang harus saya lakukan sekarang?"
- "Bacakan panduannya"
- "Ke mana saya harus pergi?"
- "Apa status terakhir dan kapan diperbarui?"
- "Kontak darurat"
- "Tandai saya aman"
- "Tulis pesan minta bantuan" (teks siap disalin untuk dikirim lewat SMS)

Saat daring tanpa kejadian aktif:

- "Gunung api di dekat saya"
- "Apa arti tingkat aktivitas ini?"
- "Bagaimana cara bersiap sebelum bencana?"
- "Mulai latihan simulasi" (berlabel jelas **SIMULASI**)

## 10. Fitur bawaan aplikasi: edukasi dan ringkasan siaran resmi

- **Edukasi:** materi yang diunggah pemda atau BPBD, dibaca warga.
- **Ringkasan siaran resmi** (usulan): ringkasan berita terbaru yang ditulis AI daring (z.ai API) dari satu siaran resmi MAGMA, misalnya laporan khusus, laporan aktivitas gunung api, pemberitahuan letusan, tanggapan gerakan tanah, atau kajian gempa. Ringkasan ini tersimpan di perangkat agar tetap terbaca saat luring.

Ketentuan ringkasan:

- Satu ringkasan berasal dari satu siaran resmi dan ditautkan ke sumber aslinya.
- Ringkasan ditandai sebagai hasil AI, memuat waktu terbit, serta mencantumkan "Sumber: MAGMA Indonesia, PVMBG" dan keterangan bukan kanal resmi.
- Angka dan status dalam ringkasan diperiksa otomatis terhadap sumber aslinya. Bila AI gagal, aplikasi menampilkan judul resmi dan tautan saja.
- Ringkasan diposisikan sebagai ringkasan siaran resmi, bukan berita buatan AI.
- Fitur ini menunggu konfirmasi tertulis panitia bahwa isi MAGMA boleh dikirim ke layanan AI pihak ketiga.

## 11. Belum diputuskan dan perlu diperhatikan

- **Platform diputuskan 10 Desember 2026, diganti 11 Desember 2026:** mobile memakai Flutter; server memakai Laravel (PHP) fullstack dengan halaman pemda Blade.
- **Kanal notifikasi diputuskan 10 Desember 2026:** push memakai FCM, dengan notifikasi dalam aplikasi sebagai cadangan dan kanal push yang dibuat bisa ditukar. Pemakaiannya dicatat dalam dokumentasi berdasarkan jawaban tertulis panitia.
- **Spesifikasi minimum perangkat** (memori dan penyimpanan) belum ditetapkan. Hasil uji pada perangkat rujukan menunjukkan pemakaian memori puncak sekitar 2,5 GB.
- **Isi panduan pemda/BPBD** harus disiapkan sebelum fitur ini dapat diuji.
- **Kriteria tingkat 3 (layar penuh dan sirene)** perlu disetujui tim.
