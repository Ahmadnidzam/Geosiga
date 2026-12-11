<?php

namespace App\Console\Commands;

use App\Models\Region;
use App\Models\User;
use Illuminate\Console\Command;
use Illuminate\Support\Str;

// The only way to create pemda/admin accounts: there is no public registration (BE-08).
class CreateUser extends Command
{
    protected $signature = 'geosiga:user {email} {--name=} {--role=pemda : admin or pemda} {--region= : Region slug (required for pemda)}';

    protected $description = 'Create a pemda or admin account with a random password shown once';

    public function handle(): int
    {
        $role = $this->option('role');
        if (! in_array($role, ['admin', 'pemda'], true) || ! filter_var($this->argument('email'), FILTER_VALIDATE_EMAIL)) {
            $this->error('Invalid role or email.');

            return self::FAILURE;
        }
        $region = $this->option('region') ? Region::firstWhere('slug', $this->option('region')) : null;
        if ($role === 'pemda' && $region === null) {
            $this->error('A pemda account needs an existing --region.');

            return self::FAILURE;
        }

        $password = Str::password(16);
        User::create([
            'name' => $this->option('name') ?? $this->argument('email'),
            'email' => $this->argument('email'),
            'password' => $password,
            'role' => $role,
            'region_id' => $region?->id,
        ]);
        $this->info("Account created. Password (shown once, store it safely): {$password}");

        return self::SUCCESS;
    }
}
