# Pengungkapan Penggunaan AI

[← Kembali ke README](../README.md)

## AI sebagai alat bantu pengembangan

| Asisten | Kegunaan |
|---|---|
| Claude (Claude Code) | Membantu menulis dan memeriksa kode, menyusun uji, dan menyusun dokumentasi |
| opencode | Agen pembantu pengelolaan daftar kerja dan catatan perubahan |
| Generator gambar AI | Rancangan awal tampilan aplikasi serta ilustrasi di aplikasi dan halaman web |

Keputusan produk, pengujian di perangkat, dan tanggung jawab atas seluruh kode yang diserahkan ada pada tim GEOSIGA.

## AI di dalam aplikasi

| AI | Kegunaan | Data yang diterima |
|---|---|---|
| **AI online** (z.ai) | Menyusun langkah dari bahan bersumber, meringkas laporan resmi, dan menjawab pertanyaan warga | Informasi resmi, nama wilayah, panduan, dan pertanyaan warga; GEOSIGA tidak mengirim kredensial, nama, nomor HP, atau koordinat warga |
| **AI offline** (Qwen3.5-2B melalui llama.cpp) | Mengenali jenis pertanyaan warga saat tanpa sinyal | Diproses di HP dan tidak dikirim keluar |

Pengaman yang diterapkan:

- AI tidak menentukan status, tingkat peringatan, tujuan evakuasi, atau rute.
- Keluaran AI diberi label. Langkah yang disusun AI mencantumkan sumbernya.
- Keluaran AI online diperiksa server. Bila tidak lolos, aplikasi memakai templat atau asisten berbasis aturan.
- AI online bersifat opsional (`GEOSIGA_AI_ENABLED`). Tanpa layanan itu, penggantinya adalah templat dan AI offline yang open source.

Aturan yang diberikan kepada AI: [`aturan-ai.md`](../server/resources/ai/aturan-ai.md).
