<?php

namespace Tests\Feature;

use Tests\TestCase;

class HealthTest extends TestCase
{
    public function test_health_endpoint_returns_ok(): void
    {
        $this->getJson('/api/health')
            ->assertOk()
            ->assertJsonPath('status', 'ok')
            ->assertJsonStructure(['status', 'app', 'time']);
    }

    public function test_health_does_not_leak_magma_credentials(): void
    {
        config(['magma.app_id' => 'test-app-id', 'magma.secret_key' => 'test-secret']);

        $body = $this->getJson('/api/health')->getContent();

        $this->assertStringNotContainsString('test-app-id', $body);
        $this->assertStringNotContainsString('test-secret', $body);
    }

    public function test_public_registration_route_does_not_exist(): void
    {
        $this->get('/register')->assertNotFound();
    }
}
