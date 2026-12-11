<?php

namespace Tests\Feature;

use App\Models\EducationMaterial;
use App\Models\Region;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Validator;
use Tests\TestCase;

class EducationApiTest extends TestCase
{
    use RefreshDatabase;

    private function material(array $extra = []): EducationMaterial
    {
        $region = Region::create(['slug' => 'r', 'name' => 'Kabupaten Contoh', 'province' => 'P', 'volcanoes' => [], 'boundary' => ['type' => 'Polygon', 'coordinates' => []]]);

        return EducationMaterial::create(['region_id' => $region->id, 'title' => 'Tas siaga', 'body' => 'Isi materi'] + $extra);
    }

    public function test_list_and_detail_name_the_pemda_source(): void
    {
        $m = $this->material();

        $this->getJson('/api/education')->assertOk()->assertJsonPath('materials.0.source', 'Pemda/BPBD Kabupaten Contoh')
            ->assertJsonMissingPath('materials.0.file_path');
        $this->getJson("/api/education/{$m->id}")->assertJsonPath('body', 'Isi materi');
    }

    public function test_file_download_and_missing_file(): void
    {
        Storage::fake('local');
        Storage::disk('local')->put('edukasi/a.pdf', '%PDF-1.4');
        $m = $this->material(['file_path' => 'edukasi/a.pdf', 'file_mime' => 'application/pdf', 'file_size' => 8]);

        $this->get("/api/education/{$m->id}/file")->assertOk()->assertHeader('X-Content-Type-Options', 'nosniff');
        $m->delete();
        Storage::disk('local')->assertMissing('edukasi/a.pdf');
    }

    public function test_upload_rules_reject_wrong_type_and_size(): void
    {
        $check = fn (UploadedFile $f) => Validator::make(['file' => $f], ['file' => EducationMaterial::FILE_RULES])->passes();

        $this->assertTrue($check(UploadedFile::fake()->create('a.pdf', 100, 'application/pdf')));
        $this->assertFalse($check(UploadedFile::fake()->create('a.exe', 10, 'application/x-msdownload')));
        $this->assertFalse($check(UploadedFile::fake()->create('a.pdf', 6000, 'application/pdf')));
    }
}
