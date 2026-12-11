<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Last successful fetch per feed, so stale cache is never shown as current (8.4).
        Schema::create('source_states', function (Blueprint $table) {
            $table->string('key')->primary();
            $table->timestamp('fetched_at')->nullable();
            $table->string('error')->nullable();
            $table->timestamp('error_at')->nullable();
        });

        // Volcano activity levels exactly as published by MAGMA (8.2-8.3).
        Schema::create('volcano_statuses', function (Blueprint $table) {
            $table->id();
            $table->string('name')->unique();
            $table->unsignedTinyInteger('level');
            $table->string('status');
            $table->date('valid_from')->nullable();
            $table->timestamps();
        });

        // Detected events. `tier` (1-3) comes from fixed rules over official values; null = info only.
        Schema::create('hazard_alerts', function (Blueprint $table) {
            $table->id();
            $table->string('kind', 32);
            $table->string('external_id');
            $table->string('source', 16);
            $table->unsignedTinyInteger('tier')->nullable();
            $table->string('official_level')->nullable();
            $table->string('title');
            $table->text('description')->nullable();
            $table->text('area')->nullable();
            $table->decimal('latitude', 9, 6)->nullable();
            $table->decimal('longitude', 9, 6)->nullable();
            $table->string('url')->nullable();
            $table->timestamp('published_at');
            $table->timestamp('expires_at')->nullable();
            $table->json('raw')->nullable();
            $table->timestamps();
            $table->unique(['kind', 'external_id']);
            $table->index('published_at');
        });

        // Official MAGMA releases shown as news (BE-10).
        Schema::create('news_items', function (Blueprint $table) {
            $table->id();
            $table->string('kind', 32);
            $table->string('external_id');
            $table->string('title');
            $table->string('url')->nullable();
            $table->string('volcano_code', 8)->nullable();
            $table->timestamp('published_at');
            $table->text('ai_summary')->nullable();
            $table->timestamps();
            $table->unique(['kind', 'external_id']);
            $table->index('published_at');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('news_items');
        Schema::dropIfExists('hazard_alerts');
        Schema::dropIfExists('volcano_statuses');
        Schema::dropIfExists('source_states');
    }
};
