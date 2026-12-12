<?php

namespace Database\Seeders;

use App\Models\GuidanceTemplate;
use Illuminate\Database\Seeder;

// Example templates (CONTOH) paraphrased from the BNPB public pocket guide, labelled CONTOH until a pemda approves them.
class GuidanceTemplateSeeder extends Seeder
{
    private const SOURCE = 'BNPB, Buku Saku Tanggap Tangkas Tangguh Menghadapi Bencana, Edisi 2012';

    private const URL = 'https://www.bnpb.go.id/storage/app/media/uploads/migration/pubs/478.pdf';

    public function run(): void
    {
        $templates = [
            ['volcano', 1, 'Gunung api: tetap waspada', 'hlm. 1-3, 13-14', [
                'Ikuti informasi resmi tingkat aktivitas gunung api dari MAGMA Indonesia (PVMBG) dan arahan pemerintah daerah.',
                'Siapkan tas siaga bencana.',
                'Kenali kawasan rawan bencana, arah penyelamatan diri, dan lokasi pengungsian di wilayah Anda.',
            ]],
            ['volcano', 2, 'Gunung api: bersiap mengungsi', 'hlm. 1-3, 13-16', [
                'Ikuti informasi resmi tingkat aktivitas gunung api dari MAGMA Indonesia (PVMBG) dan arahan pemerintah daerah.',
                'Hindari daerah rawan bencana seperti lereng gunung, lembah, dan daerah aliran lahar.',
                'Siapkan tas siaga bencana, masker atau kain penutup mulut dan hidung, baju lengan panjang, celana panjang, dan topi.',
                'Kenali arah penyelamatan diri dan lokasi pengungsian, lalu bersiap berangkat bila diarahkan petugas.',
            ]],
            ['volcano', 3, 'Gunung api: segera menjauh dari wilayah terancam', 'hlm. 13-16', [
                'Segera tinggalkan wilayah yang direkomendasikan untuk dikosongkan dan menuju lokasi pengungsian.',
                'Hindari lereng gunung, lembah, dan daerah aliran lahar.',
                'Di tempat terbuka, lindungi diri dari abu: pakai masker atau kain penutup mulut dan hidung, dan jangan memakai lensa kontak.',
                'Kenakan baju lengan panjang, celana panjang, dan topi.',
                'Ikuti arahan petugas.',
            ]],
            ['earthquake', 1, 'Gempa bumi: lindungi diri', 'hlm. 3-6', [
                'Saat guncangan, lindungi kepala: berlindung di bawah meja, atau pakai bantal bila tidak ada meja.',
                'Matikan kompor bila sedang menyala.',
                'Jangan memakai lift.',
                'Setelah guncangan mereda, keluar dengan tenang ke tempat lapang; jangan berdiri dekat gedung, tiang, dan pohon.',
                'Jauhi bangunan yang retak dan waspada gempa susulan.',
                'Ikuti informasi dari pihak berwenang; jangan bertindak karena informasi yang belum jelas.',
            ]],
            ['tsunami', 3, 'Tsunami: segera ke tempat tinggi', 'hlm. 3, 8-10', [
                'Bila berada di sekitar pantai, segera lari ke tempat tinggi (perbukitan atau bangunan tinggi) sambil memberi tahu orang lain.',
                'Bila berada di perahu di tengah laut, jangan mendekat ke pantai; arahkan perahu ke laut.',
                'Setelah gelombang pertama surut, jangan segera turun ke daerah rendah karena gelombang berikutnya bisa datang.',
                'Tunggu sampai gelombang benar-benar mereda dan ikuti informasi resmi.',
            ]],
            ['ground_movement', 2, 'Gerakan tanah: jauhi lereng', 'hlm. 3, 22-26', [
                'Waspadai tanda longsor: retakan tegak pada tebing, air tanah muncul tiba-tiba, air sumur di sekitar tebing menjadi keruh, longsoran batu kecil.',
                'Bila tanda longsor muncul, langsung menjauh ke tempat aman.',
                'Waspada ketika curah hujan tinggi.',
                'Laporkan tanda longsor kepada kepala desa atau petugas.',
            ]],
            ['weather', 1, 'Hujan lebat: waspada banjir dan longsor', 'hlm. 18-19, 26', [
                'Waspada ketika curah hujan tinggi.',
                'Hindari berjalan di dekat saluran air agar tidak terseret arus.',
                'Amankan barang berharga ke tempat yang lebih tinggi.',
            ]],
            ['weather', 2, 'Hujan lebat: bersiap mengungsi', 'hlm. 18-20', [
                'Hindari berjalan di dekat saluran air agar tidak terseret arus.',
                'Mengungsi ke daerah aman atau posko sedini mungkin, selagi genangan masih bisa dilewati.',
                'Matikan aliran listrik di rumah, atau hubungi PLN.',
                'Amankan barang berharga ke tempat yang lebih tinggi.',
                'Bila air terus meninggi, hubungi kantor kepala desa, lurah, atau camat.',
            ]],
        ];

        foreach ($templates as [$kind, $tier, $title, $pages, $steps]) {
            GuidanceTemplate::updateOrCreate(['kind' => $kind, 'tier' => $tier], [
                'title' => $title,
                'steps' => $steps,
                'source' => self::SOURCE.', '.$pages,
                'source_url' => self::URL,
                'is_example' => true,
            ]);
        }
    }
}
