<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Pemda side (BE-08): regions, accounts created by an admin (no public sign-up), assembly points, local guides.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('regions', function (Blueprint $table) {
            $table->id();
            $table->string('slug')->unique();
            $table->string('name');
            $table->string('province');
            $table->json('boundary'); // GeoJSON Polygon/MultiPolygon from OpenStreetMap
            $table->json('volcanoes'); // MAGMA volcano names that threaten this region
            $table->timestamps();
        });

        Schema::table('users', function (Blueprint $table) {
            $table->string('role', 16)->default('pemda'); // admin | pemda
            $table->foreignId('region_id')->nullable()->constrained()->nullOnDelete();
        });

        Schema::create('assembly_points', function (Blueprint $table) {
            $table->id();
            $table->foreignId('region_id')->constrained()->cascadeOnDelete();
            $table->string('name');
            $table->decimal('latitude', 9, 6);
            $table->decimal('longitude', 9, 6);
            $table->unsignedInteger('capacity')->nullable();
            $table->text('description')->nullable();
            $table->timestamps();
        });

        Schema::create('local_guides', function (Blueprint $table) {
            $table->id();
            $table->foreignId('region_id')->constrained()->cascadeOnDelete();
            $table->string('kind', 32)->nullable(); // hazard kind, or null for general
            $table->string('title');
            $table->text('body');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('local_guides');
        Schema::dropIfExists('assembly_points');
        Schema::table('users', function (Blueprint $table) {
            $table->dropConstrainedForeignId('region_id');
            $table->dropColumn('role');
        });
        Schema::dropIfExists('regions');
    }
};
