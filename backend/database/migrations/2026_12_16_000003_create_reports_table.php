<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('reports', function (Blueprint $table) {
            $table->id();
            $table->foreignId('household_id')->constrained('users')->restrictOnDelete();
            $table->foreignId('sector_id')->constrained()->restrictOnDelete();
            $table->decimal('latitude', 10, 7);
            $table->decimal('longitude', 10, 7);
            $table->string('status', 20)->default('pending')->index();
            $table->timestamp('reported_at')->useCurrent();
            $table->timestamp('collected_at')->nullable();
            $table->foreignId('collected_by')->nullable()->constrained('users')->nullOnDelete();
            // Non NULL uniquement tant que status = 'pending' : un seul signalement en attente par ménage.
            $table->unsignedBigInteger('pending_household_id')->nullable()->unique();
            $table->timestamps();
            $table->softDeletes();
            $table->index(['sector_id', 'status']);
            $table->index(['household_id', 'reported_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('reports');
    }
};
