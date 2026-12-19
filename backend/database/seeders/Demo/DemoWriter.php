<?php

namespace Database\Seeders\Demo;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

/**
 * Écritures massives du seeder de démonstration.
 *
 * Les insertions passent par DB::table() en lots (`chunk`) plutôt que par Eloquent :
 * c'est ce qui permet de créer ~200 comptes et ~250 signalements en quelques
 * secondes. Aucun événement de modèle n'est donc déclenché, ce qui est sans effet
 * ici (l'application journalise l'audit explicitement dans ses contrôleurs).
 */
class DemoWriter
{
    /** Taille des lots d'insertion. */
    private int $chunk;

    /** Cache des empreintes de mot de passe (le hachage bcrypt est coûteux). */
    private array $hashes = [];

    public function __construct(int $chunk = 200)
    {
        $this->chunk = $chunk;
    }

    /**
     * Insère des lignes par lots.
     *
     * @param  array<int, array<string, mixed>>  $rows
     * @return int nombre de lignes insérées
     */
    public function insert(string $table, array $rows): int
    {
        if ($rows === []) {
            return 0;
        }

        foreach (array_chunk($rows, $this->chunk) as $chunk) {
            DB::table($table)->insert($chunk);
        }

        return count($rows);
    }

    /**
     * Empreinte bcrypt mémoïsée : un seul calcul par mot de passe en clair.
     * Le cast `hashed` du modèle User ne re-hache pas une valeur déjà hachée
     * (Hash::isHashed), l'empreinte reste donc valide pour la connexion.
     */
    public function hashedPassword(string $plain): string
    {
        return $this->hashes[$plain] ??= Hash::make($plain);
    }

    /**
     * Horodatages created_at/updated_at au format MySQL, dans le fuseau de l'application.
     *
     * @param  \DateTimeInterface|null  $moment
     * @return array{created_at: string, updated_at: string}
     */
    public function timestamps(?\DateTimeInterface $moment = null): array
    {
        $value = ($moment ?? now())->format('Y-m-d H:i:s');

        return ['created_at' => $value, 'updated_at' => $value];
    }
}
