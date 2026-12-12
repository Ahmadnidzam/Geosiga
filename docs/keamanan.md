# Keamanan dan Pemindaian Dependensi

[← Kembali ke README](../README.md)

## Hasil pemindaian dependensi

Dijalankan 13 Desember 2026.

| Bagian | Perintah | Hasil |
|---|---|---|
| Server (PHP) | `composer audit` | `No security vulnerability advisories found.` |
| Server (JavaScript) | `npm audit` | `found 0 vulnerabilities` |
| Aplikasi Android | 107 paket di `mobile/pubspec.lock` diperiksa lewat [OSV.dev](https://osv.dev) | 0 kerentanan diketahui |

## Penerapan ketentuan keamanan

| Ketentuan | Penerapan |
|---|---|
| Kredensial tidak ada di kode | Dibaca dari variabel lingkungan server; contoh di [`.env.example`](../server/.env.example) tanpa nilai rahasia |
| HTTPS | Situs dan API demo dilayani lewat HTTPS |
| Validasi masukan | Masukan API dan formulir panel divalidasi di server |
| Unggahan berkas | Hanya PDF, JPG, PNG, dan WebP, paling besar 5 MB, disimpan di penyimpanan privat |
| Fungsi admin dan unggah | Wajib login; akun panel dibatasi pada wilayahnya sendiri |
| Percobaan berulang | Batas permintaan pada login, pendaftaran perangkat, OTP, asisten, dan API data |

## Pelindungan data pribadi

Rancangan mengacu pada UU No. 27 Tahun 2022.

- Data diproses setelah persetujuan eksplisit. Berbagi nama dan nomor HP kepada BPBD adalah persetujuan terpisah dan opsional.
- Nama, nomor HP, dan token notifikasi disimpan terenkripsi. Kode OTP disimpan sebagai hash dan berlaku 5 menit.
- BPBD hanya melihat data warga yang setuju, di wilayahnya sendiri, selama wilayah itu terdampak. Setiap akses dicatat dan tidak ada fitur ekspor.
- Tombol "Keluar" di Pengaturan mencabut persetujuan dan menghapus data perangkat dari server.

Teks lengkap: [kebijakan privasi](../mobile/assets/kebijakan-privasi.md).
