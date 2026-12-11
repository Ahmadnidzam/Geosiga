<?php

namespace Tests\Feature;

use App\Models\AssemblyPoint;
use App\Models\Device;
use App\Models\EducationMaterial;
use App\Models\HelpRequest;
use App\Models\PemdaAccessLog;
use App\Models\Region;
use App\Models\User;
use App\Models\VolcanoStatus;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class PemdaPanelTest extends TestCase
{
    use RefreshDatabase;

    private Region $region;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();
        $this->withoutVite();
        $square = ['type' => 'Polygon', 'coordinates' => [[[0, 0], [10, 0], [10, 10], [0, 10], [0, 0]]]];
        $this->region = Region::create(['slug' => 'a', 'name' => 'Kabupaten A', 'province' => 'Jawa Tengah', 'volcanoes' => ['Contoh'], 'boundary' => $square]);
        $this->user = User::create(['name' => 'Op', 'email' => 'op@a.test', 'password' => 'rahasia-panjang', 'region_id' => $this->region->id]);
    }

    private function resident(float $lat = 1): Device
    {
        return Device::create(['token_hash' => uniqid(), 'latitude' => $lat, 'longitude' => 1, 'name' => 'Siti', 'phone' => '+6281234567890',
            'phone_verified_at' => now(), 'consent_alerts_at' => now(), 'consent_pemda_at' => now(), 'policy_version' => 'v']);
    }

    public function test_guest_is_sent_to_login_and_login_is_throttled(): void
    {
        $this->get('/pemda')->assertRedirect('/masuk');
        $this->get('/masuk')->assertOk()->assertSee('Tidak ada pendaftaran mandiri');

        for ($i = 0; $i < 5; $i++) {
            $this->post('/masuk', ['email' => 'op@a.test', 'password' => 'salah']);
        }
        $this->post('/masuk', ['email' => 'op@a.test', 'password' => 'rahasia-panjang'])->assertSessionHasErrors('email');
        $this->assertGuest();
    }

    public function test_login_and_dashboard_show_source_and_stale_notice(): void
    {
        $this->post('/masuk', ['email' => 'op@a.test', 'password' => 'rahasia-panjang'])->assertRedirect('/pemda');
        VolcanoStatus::create(['name' => 'Contoh', 'level' => 3, 'status' => 'Level III (Siaga)']);

        $this->get('/pemda')->assertOk()->assertSee('Level III (Siaga)')
            ->assertSee('bukan kanal peringatan resmi PVMBG')->assertSee('Data status gunung api tidak terkini');
    }

    public function test_account_without_region_is_forbidden(): void
    {
        $admin = User::create(['name' => 'Ad', 'email' => 'ad@a.test', 'password' => 'x', 'role' => 'admin']);
        $this->actingAs($admin)->get('/pemda')->assertForbidden();
    }

    public function test_residents_closed_without_threat_and_logged_when_open(): void
    {
        $this->resident();
        $this->resident(20); // outside the region

        $this->actingAs($this->user)->get('/pemda/warga')->assertOk()->assertSee('sedang tidak terdampak')->assertDontSee('Siti');
        $this->assertSame(0, PemdaAccessLog::count());

        VolcanoStatus::create(['name' => 'Contoh', 'level' => 3, 'status' => 'Level III (Siaga)']);
        $this->get('/pemda/warga')->assertOk()->assertSee('Siti')->assertSee('+6281234567890')
            ->assertHeader('Cache-Control', 'no-store, private');
        $this->assertSame(1, PemdaAccessLog::where('action', 'view_list')->count());
    }

    public function test_help_request_resolve_is_logged_and_region_scoped(): void
    {
        VolcanoStatus::create(['name' => 'Contoh', 'level' => 3, 'status' => 'Level III (Siaga)']);
        $inside = HelpRequest::create(['device_id' => $this->resident()->id, 'latitude' => 1, 'longitude' => 1]);
        $outside = HelpRequest::create(['device_id' => $this->resident(20)->id, 'latitude' => 20, 'longitude' => 1]);

        $this->actingAs($this->user)->post("/pemda/bantuan/{$outside->id}/selesai")->assertNotFound();
        $this->post("/pemda/bantuan/{$inside->id}/selesai")->assertRedirect();
        $this->assertNotNull($inside->fresh()->resolved_at);
        $this->assertSame(1, PemdaAccessLog::where('action', 'resolve_help')->count());
    }

    public function test_assembly_point_must_be_inside_region_and_owned(): void
    {
        $this->actingAs($this->user)->post('/pemda/titik-kumpul', ['name' => 'Luar', 'latitude' => 20, 'longitude' => 1])->assertSessionHasErrors('latitude');
        $this->post('/pemda/titik-kumpul', ['name' => 'Balai desa', 'latitude' => 1, 'longitude' => 1, 'capacity' => 200])->assertRedirect('/pemda/titik-kumpul');
        $this->get('/pemda/titik-kumpul')->assertSee('Balai desa');

        $other = Region::create(['slug' => 'b', 'name' => 'B', 'province' => 'P', 'volcanoes' => [], 'boundary' => $this->region->boundary]);
        $foreign = AssemblyPoint::create(['region_id' => $other->id, 'name' => 'X', 'latitude' => 1, 'longitude' => 1]);
        $this->get("/pemda/titik-kumpul/{$foreign->id}/edit")->assertNotFound();
        $this->delete("/pemda/titik-kumpul/{$foreign->id}")->assertNotFound();
    }

    public function test_guides_and_education_upload(): void
    {
        Storage::fake('local');
        $this->actingAs($this->user)->post('/pemda/panduan', ['kind' => 'volcano', 'title' => 'Jalur Srumbung', 'body' => 'Langkah'])->assertRedirect('/pemda/panduan');
        $this->get('/pemda/panduan')->assertSee('Jalur Srumbung');

        $this->post('/pemda/edukasi', ['title' => 'Tas siaga', 'body' => 'Isi', 'file' => UploadedFile::fake()->create('a.exe', 10, 'application/x-msdownload')])->assertSessionHasErrors('file');
        $this->post('/pemda/edukasi', ['title' => 'Tas siaga', 'body' => 'Isi', 'file' => UploadedFile::fake()->create('tas.pdf', 50, 'application/pdf')])->assertRedirect('/pemda/edukasi');
        $m = EducationMaterial::sole();
        Storage::disk('local')->assertExists($m->file_path);
        $this->get("/pemda/edukasi/{$m->id}/edit")->assertOk();
    }
}
