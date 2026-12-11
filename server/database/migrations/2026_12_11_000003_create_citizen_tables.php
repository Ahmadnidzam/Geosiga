<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Citizen data (BE-12, BE-13). Processed only with explicit consent (UU PDP Pasal 20-25);
// see plan/PM/KEPUTUSAN.md "Data pribadi warga", "Data warga untuk pemda", "Verifikasi nomor HP".
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('devices', function (Blueprint $table) {
            $table->id();
            $table->string('token_hash', 64)->unique(); // sha256 of the device token; the token itself is never stored
            $table->text('fcm_token')->nullable(); // encrypted
            $table->decimal('latitude', 9, 6)->nullable();
            $table->decimal('longitude', 9, 6)->nullable();
            $table->timestamp('location_at')->nullable();
            $table->text('name')->nullable(); // encrypted
            $table->text('phone')->nullable(); // encrypted, set only after OTP verification
            $table->timestamp('phone_verified_at')->nullable();
            $table->timestamp('consent_alerts_at');
            $table->timestamp('consent_pemda_at')->nullable();
            $table->string('policy_version', 16);
            $table->timestamps();
        });

        // Proof of consent (Pasal 24). Kept without identity after the device is deleted.
        Schema::create('consent_records', function (Blueprint $table) {
            $table->id();
            $table->foreignId('device_id')->nullable()->constrained()->nullOnDelete();
            $table->string('purpose', 16); // alerts | pemda
            $table->boolean('granted');
            $table->string('policy_version', 16);
            $table->timestamp('created_at');
        });

        Schema::create('phone_verifications', function (Blueprint $table) {
            $table->id();
            $table->foreignId('device_id')->constrained()->cascadeOnDelete();
            $table->text('name'); // encrypted
            $table->text('phone'); // encrypted
            $table->string('code_hash', 64);
            $table->unsignedTinyInteger('attempts')->default(0);
            $table->timestamp('expires_at');
            $table->timestamps();
        });

        Schema::create('help_requests', function (Blueprint $table) {
            $table->id();
            $table->foreignId('device_id')->constrained()->cascadeOnDelete();
            $table->decimal('latitude', 9, 6);
            $table->decimal('longitude', 9, 6);
            $table->timestamp('resolved_at')->nullable();
            $table->timestamps();
        });

        // Every pemda view of individual citizen data (keputusan 11 Des).
        Schema::create('pemda_access_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('device_id')->nullable()->constrained()->nullOnDelete();
            $table->string('action', 32);
            $table->timestamp('created_at');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pemda_access_logs');
        Schema::dropIfExists('help_requests');
        Schema::dropIfExists('phone_verifications');
        Schema::dropIfExists('consent_records');
        Schema::dropIfExists('devices');
    }
};
