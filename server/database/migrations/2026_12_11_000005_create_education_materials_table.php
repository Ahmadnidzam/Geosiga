<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Education materials written or uploaded by pemda accounts (BE-09).
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('education_materials', function (Blueprint $table) {
            $table->id();
            $table->foreignId('region_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('kind', 32)->nullable(); // hazard kind, or null for general
            $table->string('title');
            $table->text('body');
            $table->string('file_path')->nullable(); // private disk, served through the API
            $table->string('file_mime', 64)->nullable();
            $table->unsignedInteger('file_size')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('education_materials');
    }
};
