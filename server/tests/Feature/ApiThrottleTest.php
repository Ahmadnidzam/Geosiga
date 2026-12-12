<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

// Each route group has its own request counter (BE-16): the app's normal reads (status, tiles)
// must not use up the small budget of consent registration or the assistant.
class ApiThrottleTest extends TestCase
{
    use RefreshDatabase;

    public function test_reads_do_not_use_up_the_write_limits(): void
    {
        for ($i = 0; $i < 15; $i++) {
            $this->getJson('/api/regions')->assertOk();
        }

        $this->postJson('/api/assistant/ask', [])->assertStatus(422);
        $this->postJson('/api/devices', [])->assertStatus(422);
    }

    public function test_a_group_limit_still_applies(): void
    {
        for ($i = 0; $i < 10; $i++) {
            $this->postJson('/api/assistant/ask', [])->assertStatus(422);
        }

        $this->postJson('/api/assistant/ask', [])->assertStatus(429);
    }
}
