<?php

namespace Tests\Feature;

use App\Models\Device;
use App\Models\HazardAlert;
use App\Models\Region;
use App\Models\User;
use App\Models\VolcanoStatus;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RegionTest extends TestCase
{
    use RefreshDatabase;

    private function region(): Region
    {
        // Square 0..10 with a hole 4..6 (like Kota Magelang inside Kabupaten Magelang).
        return Region::create([
            'slug' => 'contoh', 'name' => 'Kabupaten Contoh', 'province' => 'Jawa Tengah', 'volcanoes' => ['Contoh'],
            'boundary' => ['type' => 'Polygon', 'coordinates' => [
                [[0, 0], [10, 0], [10, 10], [0, 10], [0, 0]],
                [[4, 4], [6, 4], [6, 6], [4, 6], [4, 4]],
            ]],
        ]);
    }

    public function test_contains_respects_holes(): void
    {
        $region = $this->region();

        $this->assertTrue($region->contains(1, 1));
        $this->assertFalse($region->contains(5, 5)); // inside the hole
        $this->assertFalse($region->contains(11, 1));
        $this->assertFalse($region->contains(null, 1));
    }

    public function test_threats_follow_volcano_level_and_local_alerts(): void
    {
        $region = $this->region();
        VolcanoStatus::create(['name' => 'Contoh', 'level' => 2, 'status' => 'Level II (Waspada)']);
        $this->assertSame([], $region->activeThreats()); // level II = tier 1, not "terdampak"

        VolcanoStatus::where('name', 'Contoh')->update(['level' => 3, 'status' => 'Level III (Siaga)']);
        HazardAlert::create(['kind' => 'earthquake', 'external_id' => 'far', 'source' => 'BMKG', 'tier' => 3, 'title' => 'Gempa jauh', 'latitude' => 50, 'longitude' => 50, 'published_at' => now()]);
        HazardAlert::create(['kind' => 'weather', 'external_id' => 'w', 'source' => 'BMKG', 'tier' => 2, 'title' => 'Hujan', 'official_level' => 'Severe', 'area' => 'Jawa Tengah', 'published_at' => now(), 'expires_at' => now()->addHour()]);
        HazardAlert::create(['kind' => 'weather', 'external_id' => 'old', 'source' => 'BMKG', 'tier' => 2, 'title' => 'Hujan lama', 'area' => 'Jawa Tengah', 'published_at' => now()->subDay(), 'expires_at' => now()->subHour()]);

        $threats = $region->activeThreats();
        $this->assertCount(2, $threats);
        $this->assertStringContainsString('Level III (Siaga)', $threats[0]);
    }

    public function test_consenting_devices_inside_region_only(): void
    {
        $region = $this->region();
        $make = fn (string $h, float $lat, ?bool $pemda) => Device::create(['token_hash' => $h, 'latitude' => $lat, 'longitude' => 1, 'consent_alerts_at' => now(), 'consent_pemda_at' => $pemda ? now() : null, 'policy_version' => 'v']);
        $make('a', 1, true);
        $make('b', 1, false);  // no pemda consent
        $make('c', 20, true);  // outside

        $this->assertSame(['a'], $region->consentingDevices()->pluck('token_hash')->all());
    }

    public function test_user_command_creates_pemda_with_region_only(): void
    {
        $this->region();

        $this->artisan('geosiga:user', ['email' => 'p@contoh.test', '--region' => 'nope'])->assertFailed();
        $this->artisan('geosiga:user', ['email' => 'p@contoh.test', '--region' => 'contoh'])->assertSuccessful();
        $this->assertSame('contoh', User::sole()->region->slug);
    }
}
