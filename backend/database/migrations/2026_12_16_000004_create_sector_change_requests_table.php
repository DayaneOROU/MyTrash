<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('sector_change_requests', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users')->restrictOnDelete();
            $table->foreignId('from_sector_id')->constrained('sectors')->restrictOnDelete();
            $table->foreignId('to_sector_id')->constrained('sectors')->restrictOnDelete();
            $table->string('reason', 500)->nullable();
            $table->string('status', 20)->default('pending')->index();
            $table->foreignId('decided_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('decided_at')->nullable();
            $table->string('decision_note', 500)->nullable();
            // Non NULL uniquement tant que status = 'pending' : une seule demande en attente par utilisateur.
            $table->unsignedBigInteger('pending_user_id')->nullable()->unique();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sector_change_requests');
    }
};
