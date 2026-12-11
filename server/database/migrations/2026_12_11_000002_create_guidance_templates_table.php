<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Action-step templates per hazard kind and alert tier (BE-11). AI may only pick,
        // order and localise these steps; it may never add new ones.
        Schema::create('guidance_templates', function (Blueprint $table) {
            $table->id();
            $table->string('kind', 32);
            $table->unsignedTinyInteger('tier');
            $table->string('title');
            $table->json('steps');
            $table->string('source');
            $table->string('source_url')->nullable();
            // True until the team approves the content; shown as "CONTOH" in the app.
            $table->boolean('is_example')->default(true);
            $table->timestamps();
            $table->unique(['kind', 'tier']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('guidance_templates');
    }
};
