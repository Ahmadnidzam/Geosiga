<?php

namespace Tests\Feature;

use App\Models\SourceState;
use App\Models\VolcanoStatus;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class LandingTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->withoutVite();
        VolcanoStatus::create(['name' => 'Contoh', 'level' => 3, 'status' => 'Level III (Siaga)']);
    }

    public function test_landing_links_login_and_download_and_shows_official_status(): void
    {
        SourceState::create(['key' => 'magma.volcano-status', 'fetched_at' => now()]);

        $this->get('/')->assertOk()->assertSee(route('login'))->assertSee(route('download'))->assertSee('embed/SvcBGSWxbro')
            ->assertSee('Level III (Siaga)')->assertSee('Sumber: MAGMA Indonesia, PVMBG')
            ->assertSee('Diperbarui')->assertSee('Bukan kanal peringatan resmi PVMBG');
    }

    public function test_stale_status_is_hidden(): void
    {
        SourceState::create(['key' => 'magma.volcano-status', 'fetched_at' => now()->subDay()]);

        $this->get('/')->assertOk()->assertDontSee('Level III (Siaga)')->assertSee('Data terkini tidak tersedia');
    }

    public function test_download_page_opens(): void
    {
        $this->get('/unduh')->assertOk()->assertSee('Android 13');
    }
}
