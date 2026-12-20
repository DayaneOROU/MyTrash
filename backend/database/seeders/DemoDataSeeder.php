<?php

namespace Database\Seeders;

use App\Enums\ChangeRequestStatus;
use App\Enums\ReportStatus;
use App\Enums\Role as RoleEnum;
use App\Models\Role;
use App\Models\Sector;
use Database\Seeders\Demo\DemoNames;
use Database\Seeders\Demo\DemoWriter;
use Database\Seeders\Demo\Geometry;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use RuntimeException;

/**
 * Données de démonstration complètes pour le panneau web et l'application mobile.
 *
 * Contenu : 7 secteurs de Cotonou en contours irréguliers (database/data/sectors.geojson),
 * comptes de tous les rôles, ~250 signalements répartis sur 30 jours, 8 demandes de
 * changement de secteur, ~60 entrées de journal d'audit et la dernière position
 * connue de chaque éboueur actif.
 *
 * Reproductibilité : graine mt_srand fixe + insertions en lots. Les dates sont
 * relatives à « maintenant » pour que le tableau de bord ait toujours des données
 * récentes. Hors production uniquement.
 */
class DemoDataSeeder extends Seeder
{
    /** Mot de passe commun des comptes de démonstration. */
    private const DEMO_PASSWORD = 'password';

    /** Mot de passe historique des comptes de test existants (inchangé). */
    private const LEGACY_PASSWORD = 'ChangeMe-123';

    /** Graine fixe : deux exécutions produisent les mêmes volumes et les mêmes choix. */
    private const RANDOM_SEED = 20260223;

    /** Secteur « central » qui accueille les comptes de test historiques. */
    private const CENTRAL_CODE = 'GBG-01';

    /** Nombre de signalements visés sur 30 jours. */
    private const REPORTS_TARGET = 250;

    private DemoWriter $writer;

    /** @var array<string, int> identifiants de rôles indexés par nom */
    private array $roleIds = [];

    /** @var array<string, Sector> secteurs indexés par code */
    private array $sectors = [];

    /** @var array<string, int> identifiants d'utilisateurs indexés par e-mail */
    private array $userIds = [];

    /** @var array<int, int> secteur final de chaque éboueur (après mutations) */
    private array $collectorSector = [];

    /** @var array<int, string> éboueur muté => date de décision (Y-m-d H:i:s) */
    private array $collectorMovedAt = [];

    /** @var array<int, array<string, mixed>> signalements créés (échantillon pour l'audit) */
    private array $reports = [];

    /** @var array<int, array<string, mixed>> demandes de secteur créées */
    private array $changeRequests = [];

    /** @var array<int, string> e-mails des comptes désactivés (pour l'audit) */
    private array $disabledEmails = [];

    /** @var array<int, array<int, int>> éboueurs indexés par identifiant de secteur */
    private array $collectorsBySector = [];

    /** @var array<int, Sector> secteurs indexés par identifiant */
    private array $sectorById = [];

    public function run(): void
    {
        // Aucune donnée de démonstration en production
        if (app()->environment('production')) {
            $this->command?->warn('DemoDataSeeder ignoré en production.');

            return;
        }

        // Garde-fou : la démo n'est pas rejouable sur une base déjà remplie
        if (DB::table('users')->where('email', 'superadmin.demo@example.test')->exists()) {
            $this->command?->warn('DemoDataSeeder : les données de démonstration sont déjà présentes, rien à faire.');

            return;
        }

        $startedAt = microtime(true);

        mt_srand(self::RANDOM_SEED);
        $this->writer = new DemoWriter();
        $this->roleIds = Role::pluck('id', 'name')->all();

        $this->seedSectors();
        $this->seedUsers();
        // Les mutations de secteur précèdent les signalements : un signalement
        // ramassé doit toujours l'être par un éboueur du secteur du signalement.
        $this->seedSectorChangeRequests();
        $this->seedReports();
        $this->seedAuditLogs();

        $this->command?->info(sprintf(
            'Démo : %d secteurs, %d comptes, %d signalements, %d demandes, %d entrées d\'audit en %.1f s.',
            count($this->sectors),
            count($this->userIds),
            DB::table('reports')->count(),
            count($this->changeRequests),
            DB::table('audit_logs')->count(),
            microtime(true) - $startedAt
        ));
    }

    /**
     * Les 7 secteurs sont lus dans database/data/sectors.geojson (aucun appel réseau).
     * La géométrie est stockée telle quelle en GeoJSON Polygon ([longitude, latitude]).
     */
    private function seedSectors(): void
    {
        $path = database_path('data/sectors.geojson');

        if (! is_file($path)) {
            throw new RuntimeException("Fichier de contours introuvable : {$path}");
        }

        $collection = json_decode((string) file_get_contents($path), true);

        if (! is_array($collection) || ! isset($collection['features'])) {
            throw new RuntimeException('database/data/sectors.geojson est illisible ou invalide.');
        }

        foreach ($collection['features'] as $feature) {
            $properties = $feature['properties'] ?? [];
            $geometry = $feature['geometry'] ?? null;

            $sector = Sector::updateOrCreate(
                ['code' => $properties['code']],
                [
                    'name' => $properties['name'],
                    'description' => $properties['description'] ?? null,
                    'boundary' => $geometry,
                ]
            );

            $this->sectors[$sector->code] = $sector;
        }
    }

    /**
     * Comptes : 2 super_admin, 1 sector_admin par secteur (+ le compte de test
     * historique admin.centre), 4 à 6 éboueurs par secteur, 25 à 40 ménages par secteur.
     */
    private function seedUsers(): void
    {
        $now = now();
        $rows = [];

        // --- Super administrateurs -------------------------------------------
        $secondarySuperAdmin = [
            'name' => 'Rachid ADJOVI',
            'email' => 'superadmin.demo@example.test',
            'phone' => DemoNames::phone(),
            'role' => RoleEnum::SuperAdmin,
            'sector' => null,
            'password' => self::DEMO_PASSWORD,
        ];

        // --- Administrateurs de secteur ---------------------------------------
        $adminEmails = [];
        $sectorAdminIds = [];

        foreach ($this->sectors as $code => $sector) {
            $slug = DemoNames::slug($sector->name);
            $email = 'admin.'.$slug.'@example.test';
            $adminEmails[$code] = $email;

            $rows[] = [
                'name' => DemoNames::fullName(),
                'email' => $email,
                'phone' => DemoNames::phone(),
                'role' => RoleEnum::SectorAdmin,
                'sector' => $sector,
                'password' => self::DEMO_PASSWORD,
                'created_at' => $now->copy()->subDays(DemoNames::between(60, 120))->format('Y-m-d H:i:s'),
            ];
        }

        // Compte de test historique conservé, rattaché au secteur central, et seul
        // sector_admin à devoir changer son mot de passe (test de la redirection /profile).
        $central = $this->sectors[self::CENTRAL_CODE];
        $rows[] = [
            'name' => 'Admin Centre',
            'email' => 'admin.centre@example.test',
            'phone' => DemoNames::phone(),
            'role' => RoleEnum::SectorAdmin,
            'sector' => $central,
            'password' => self::LEGACY_PASSWORD,
            'must_change_password' => true,
            'created_at' => $now->copy()->subDays(90)->format('Y-m-d H:i:s'),
        ];

        // --- Éboueurs ----------------------------------------------------------
        $collectorEmails = [];
        $collectorTotal = 0;
        $collectorsToDisable = [];

        foreach ($this->sectors as $code => $sector) {
            $slug = DemoNames::slug($sector->name);
            // 4 à 6 éboueurs par secteur
            $count = DemoNames::between(4, 6);

            for ($i = 1; $i <= $count; $i++) {
                $email = 'eboueur.'.$slug.'.'.str_pad((string) $i, 2, '0', STR_PAD_LEFT).'@example.test';
                $collectorEmails[$code][] = $email;

                $rows[] = [
                    'name' => DemoNames::fullName(),
                    'email' => $email,
                    'phone' => DemoNames::phone(),
                    'role' => RoleEnum::Collector,
                    'sector' => $sector,
                    'password' => self::DEMO_PASSWORD,
                ];
                $collectorTotal++;
            }
        }

        // Compte de test historique conservé (même mot de passe qu'avant)
        $rows[] = [
            'name' => 'Éboueur Centre 1',
            'email' => 'eboueur1@example.test',
            'phone' => DemoNames::phone(),
            'role' => RoleEnum::Collector,
            'sector' => $central,
            'password' => self::LEGACY_PASSWORD,
            'must_change_password' => true,
            'created_at' => $now->copy()->subDays(90)->format('Y-m-d H:i:s'),
        ];
        $collectorEmails[self::CENTRAL_CODE][] = 'eboueur1@example.test';

        // --- Ménages -----------------------------------------------------------
        $householdEmails = [];
        $householdTotal = 0;

        foreach ($this->sectors as $code => $sector) {
            $slug = DemoNames::slug($sector->name);
            $ring = Geometry::ring($sector->boundary);
            // 25 à 32 ménages par secteur
            $count = DemoNames::between(25, 32);

            for ($i = 1; $i <= $count; $i++) {
                $email = 'menage.'.$slug.'.'.str_pad((string) $i, 2, '0', STR_PAD_LEFT).'@example.test';
                $householdEmails[$code][] = $email;

                // Position tirée À L'INTÉRIEUR du polygone du secteur (ray casting)
                $point = Geometry::randomPoint($ring);

                if ($point === null) {
                    throw new RuntimeException("Impossible de placer un ménage dans le secteur {$sector->name}.");
                }

                $rows[] = [
                    'name' => DemoNames::fullName(),
                    'email' => $email,
                    'phone' => DemoNames::phone(),
                    'role' => RoleEnum::Household,
                    'sector' => $sector,
                    'password' => self::DEMO_PASSWORD,
                    'latitude' => round($point[1], 7),
                    'longitude' => round($point[0], 7),
                    'address' => DemoNames::address($sector->name),
                ];
                $householdTotal++;
            }
        }

        // Compte de test historique conservé, positionné dans le secteur central
        $centralRing = Geometry::ring($central->boundary);
        $centralPoint = Geometry::randomPoint($centralRing);
        $rows[] = [
            'name' => 'Ménage Test 1',
            'email' => 'menage1@example.test',
            'phone' => DemoNames::phone(),
            'role' => RoleEnum::Household,
            'sector' => $central,
            'password' => self::LEGACY_PASSWORD,
            'latitude' => round($centralPoint[1], 7),
            'longitude' => round($centralPoint[0], 7),
            'address' => DemoNames::address($central->name),
            'created_at' => $now->copy()->subDays(90)->format('Y-m-d H:i:s'),
        ];
        $householdEmails[self::CENTRAL_CODE][] = 'menage1@example.test';

        // --- Insertion ---------------------------------------------------------
        $hashDemo = $this->writer->hashedPassword(self::DEMO_PASSWORD);
        $hashLegacy = $this->writer->hashedPassword(self::LEGACY_PASSWORD);
        $insertRows = [];

        foreach ($rows as $row) {
            $createdAt = $row['created_at'] ?? $now->copy()->subDays(DemoNames::between(1, 60))->format('Y-m-d H:i:s');

            $insertRows[] = [
                'name' => $row['name'],
                'email' => $row['email'],
                'phone' => $row['phone'],
                'password' => $row['password'] === self::LEGACY_PASSWORD ? $hashLegacy : $hashDemo,
                'role_id' => $this->roleId($row['role']),
                'sector_id' => $row['sector']?->id,
                'latitude' => $row['latitude'] ?? null,
                'longitude' => $row['longitude'] ?? null,
                'address_note' => $row['address'] ?? null,
                'is_active' => true,
                'must_change_password' => (bool) ($row['must_change_password'] ?? false),
                'failed_login_attempts' => 0,
                'last_login_at' => DemoNames::chance(0.75)
                    ? $now->copy()->subHours(DemoNames::between(1, 300))->format('Y-m-d H:i:s')
                    : null,
                'created_at' => $createdAt,
                'updated_at' => $createdAt,
            ];
        }

        $this->writer->insert('users', $insertRows);

        // Identifiants par e-mail, nécessaires aux relations des étapes suivantes
        $this->userIds = DB::table('users')->pluck('id', 'email')->all();

        // Renseigne created_by (créé par l'administrateur du secteur) et désactive
        // quelques comptes pour tester les états inactifs du panneau.
        $this->assignCreator($adminEmails);
        $this->disableSomeAccounts($collectorEmails, $householdEmails);
        $this->rememberCollectors($collectorEmails);

        $this->command?->info(sprintf(
            'Comptes : 2 super_admin, %d sector_admin, %d éboueurs, %d ménages.',
            count($adminEmails) + 1,
            $collectorTotal + 1,
            $householdTotal + 1
        ));
    }

    /**
     * Identifiant d'un rôle (jamais d'identifiant en dur).
     */
    private function roleId(RoleEnum $role): int
    {
        $id = $this->roleIds[$role->value] ?? null;

        if ($id === null) {
            throw new RuntimeException("Rôle introuvable en base : {$role->value}");
        }

        return (int) $id;
    }

    /**
     * Renseigne created_by : chaque compte est créé par l'administrateur de son secteur.
     *
     * @param  array<string, string>  $adminEmails  email de l'admin indexé par code secteur
     */
    private function assignCreator(array $adminEmails): void
    {
        foreach ($adminEmails as $code => $email) {
            $adminId = $this->userIds[$email] ?? null;
            $sectorId = $this->sectors[$code]->id;

            if ($adminId === null) {
                continue;
            }

            DB::table('users')
                ->where('sector_id', $sectorId)
                ->where('id', '!=', $adminId)
                ->update(['created_by' => $adminId]);
        }
    }

    /**
     * Désactive 2 éboueurs et 3 ménages (états inactifs du panneau).
     *
     * @param  array<string, array<int, string>>  $collectorEmails
     * @param  array<string, array<int, string>>  $householdEmails
     */
    private function disableSomeAccounts(array $collectorEmails, array $householdEmails): void
    {
        $collectorPool = array_merge(...array_values($collectorEmails));
        $householdPool = array_merge(...array_values($householdEmails));

        // Les comptes de test historiques restent actifs (utilisés par les tests existants)
        $protected = ['eboueur1@example.test', 'menage1@example.test'];

        $this->disabledEmails = array_merge(
            $this->pickN(array_values(array_diff($collectorPool, $protected)), 2),
            $this->pickN(array_values(array_diff($householdPool, $protected)), 3)
        );

        DB::table('users')->whereIn('email', $this->disabledEmails)->update(['is_active' => false]);
    }

    /**
     * Mémorise les éboueurs par secteur et leur donne une dernière position connue
     * à l'intérieur de leur secteur.
     *
     * Il n'existe pas de table de positions : la dernière position connue d'un
     * éboueur est portée par `users.latitude` / `users.longitude` (voir docs/SEED.md).
     *
     * @param  array<string, array<int, string>>  $collectorEmails
     */
    private function rememberCollectors(array $collectorEmails): void
    {
        foreach ($collectorEmails as $code => $emails) {
            $sector = $this->sectors[$code];
            $ring = Geometry::ring($sector->boundary);
            $this->collectorsBySector[$sector->id] = [];
            $this->sectorById[$sector->id] = $sector;

            foreach ($emails as $email) {
                $id = $this->userIds[$email] ?? null;

                if ($id === null) {
                    continue;
                }

                $this->collectorSector[$id] = $sector->id;
                $this->collectorsBySector[$sector->id][] = $id;

                $point = Geometry::randomPoint($ring);

                if ($point !== null) {
                    DB::table('users')->where('id', $id)->update([
                        'latitude' => round($point[1], 7),
                        'longitude' => round($point[0], 7),
                    ]);
                }
            }
        }

        // Index secteur par identifiant, réutilisé par les signalements et les mutations
        foreach ($this->sectors as $sector) {
            $this->sectorById[$sector->id] = $sector;
        }
    }

    /**
     * 8 demandes de changement de secteur : 3 en attente, 3 approuvées, 2 refusées.
     *
     * Les demandes viennent d'éboueurs : c'est le seul rôle qui peut en créer côté
     * API (POST /api/collector/sector-change-requests), et l'approbation déplace
     * réellement le compte vers le secteur cible.
     */
    private function seedSectorChangeRequests(): void
    {
        $now = now();
        $deciderId = $this->userIds['superadmin.demo@example.test'] ?? null;

        // Effectif courant des éboueurs par secteur : les mutations doivent laisser
        // chaque secteur entre 4 et 6 éboueurs.
        $sectorCounts = [];
        foreach ($this->collectorsBySector as $sectorId => $ids) {
            $sectorCounts[$sectorId] = count($ids);
        }

        // Un seul candidat par secteur source, et seulement si le secteur peut perdre
        // un éboueur sans descendre sous 4. Compte de test historique exclu.
        $candidates = [];
        foreach ($this->collectorsBySector as $sectorId => $ids) {
            if (count($ids) < 5) {
                continue;
            }

            $eligible = array_values(array_filter(
                $ids,
                fn (int $id): bool => array_search($id, $this->userIds, true) !== 'eboueur1@example.test'
            ));

            if ($eligible !== []) {
                $candidates[] = DemoNames::pick($eligible);
            }
        }

        $movers = $this->pickN($candidates, 3);
        $rows = [];

        $reasons = [
            'Je réside désormais du côté de mon nouveau quartier.',
            'Mon équipe a été réaffectée à un autre arrondissement.',
            'Trajet plus court pour rejoindre la tournée du matin.',
            'Demande de rapprochement familial.',
        ];

        $notes = [
            'Secteur cible déjà couvert par une équipe complète.',
            'Aucune place disponible dans la tournée demandée pour le moment.',
        ];

        // --- 3 demandes approuvées : le compte change réellement de secteur -----
        foreach ($movers as $userId) {
            $fromSectorId = $this->collectorSector[$userId];

            // Secteur cible : différent du secteur d'origine et capable d'accueillir
            // un éboueur de plus (maximum 6 par secteur).
            $toSectorId = $this->otherSectorId($fromSectorId, static function (int $candidate) use ($sectorCounts): bool {
                return ($sectorCounts[$candidate] ?? 0) <= 5;
            });

            $sectorCounts[$fromSectorId]--;
            $sectorCounts[$toSectorId] = ($sectorCounts[$toSectorId] ?? 0) + 1;

            $decidedAt = $now->copy()->subDays(DemoNames::between(4, 20))
                ->setTime(DemoNames::between(8, 17), DemoNames::between(0, 59));

            $rows[] = [
                'user_id' => $userId,
                'from_sector_id' => $fromSectorId,
                'to_sector_id' => $toSectorId,
                'reason' => DemoNames::pick($reasons),
                'status' => ChangeRequestStatus::Approved->value,
                'decided_by' => $deciderId,
                'decided_at' => $decidedAt->format('Y-m-d H:i:s'),
                'decision_note' => 'Secteur accepté, mutation effective.',
                'pending_user_id' => null,
                'created_at' => $decidedAt->copy()->subDays(DemoNames::between(1, 4))->format('Y-m-d H:i:s'),
            ];

            // Mutation réelle + nouvelle position à l'intérieur du nouveau polygone
            $point = Geometry::randomPoint(Geometry::ring($this->sectorById[$toSectorId]->boundary));

            DB::table('users')->where('id', $userId)->update([
                'sector_id' => $toSectorId,
                'latitude' => $point === null ? null : round($point[1], 7),
                'longitude' => $point === null ? null : round($point[0], 7),
            ]);

            // Le secteur retenu pour les signalements devient le nouveau
            $this->collectorSector[$userId] = $toSectorId;
            $this->collectorMovedAt[$userId] = $decidedAt->format('Y-m-d H:i:s');
        }

        // Demandes refusées et en attente : n'importe quel éboueur convient (aucune
        // mutation d'effectif), hors compte de test et hors éboueurs déjà mutés.
        $requestCandidates = array_values(array_diff(
            array_keys($this->collectorSector),
            $movers,
            [array_search('eboueur1@example.test', $this->userIds, true)]
        ));

        // --- 2 demandes refusées, avec motif -----------------------------------
        $rejectedUserIds = $this->pickN($requestCandidates, 2);

        foreach ($rejectedUserIds as $userId) {
            $fromSectorId = $this->collectorSector[$userId];
            $decidedAt = $now->copy()->subDays(DemoNames::between(2, 15))
                ->setTime(DemoNames::between(9, 16), DemoNames::between(0, 59));

            $rows[] = [
                'user_id' => $userId,
                'from_sector_id' => $fromSectorId,
                'to_sector_id' => $this->otherSectorId($fromSectorId),
                'reason' => DemoNames::pick($reasons),
                'status' => ChangeRequestStatus::Rejected->value,
                'decided_by' => $deciderId,
                'decided_at' => $decidedAt->format('Y-m-d H:i:s'),
                'decision_note' => DemoNames::pick($notes),
                'pending_user_id' => null,
                'created_at' => $decidedAt->copy()->subDays(DemoNames::between(1, 3))->format('Y-m-d H:i:s'),
            ];
        }

        // --- 3 demandes encore en attente --------------------------------------
        $pendingUserIds = $this->pickN(array_values(array_diff($requestCandidates, $rejectedUserIds)), 3);

        foreach ($pendingUserIds as $userId) {
            $fromSectorId = $this->collectorSector[$userId];

            $rows[] = [
                'user_id' => $userId,
                'from_sector_id' => $fromSectorId,
                'to_sector_id' => $this->otherSectorId($fromSectorId),
                'reason' => DemoNames::pick($reasons),
                'status' => ChangeRequestStatus::Pending->value,
                'decided_by' => null,
                'decided_at' => null,
                'decision_note' => null,
                // Tant que la demande est en attente, la colonne vaut l'id de l'utilisateur
                'pending_user_id' => $userId,
                'created_at' => $now->copy()->subDays(DemoNames::between(1, 9))->format('Y-m-d H:i:s'),
            ];
        }

        // updated_at : instant de la décision quand elle existe
        foreach ($rows as &$row) {
            $row['updated_at'] = $row['decided_at'] ?? $row['created_at'];
        }
        unset($row);

        $this->writer->insert('sector_change_requests', $rows);
        $this->changeRequests = $rows;
    }

    /**
     * Identifiant d'un autre secteur, choisi au hasard parmi ceux acceptés par le filtre.
     *
     * @param  callable(int): bool|null  $accept  contrainte supplémentaire (ex. effectif)
     */
    private function otherSectorId(int $sectorId, ?callable $accept = null): int
    {
        $ids = array_values(array_filter(
            array_keys($this->sectorById),
            static fn (int $id): bool => $id !== $sectorId && ($accept === null || $accept($id))
        ));

        // Repli : si aucune destination ne satisfait la contrainte, on relâche le filtre
        if ($ids === []) {
            $ids = array_values(array_diff(array_keys($this->sectorById), [$sectorId]));
        }

        return DemoNames::pick($ids);
    }

    /**
     * Tirage sans remise, déterministe avec la graine fixe.
     *
     * @param  array<int, mixed>  $items
     * @return array<int, mixed>
     */
    private function pickN(array $items, int $count): array
    {
        $items = array_values($items);
        $picked = [];

        for ($i = 0; $i < $count && $items !== []; $i++) {
            $index = mt_rand(0, count($items) - 1);
            $picked[] = $items[$index];
            array_splice($items, $index, 1);
        }

        return $picked;
    }

    /**
     * Signalements : ~250 sur 30 jours, dont au moins 5 par jour sur les 7 derniers
     * et au moins 6 en attente + 6 ramassés aujourd'hui, sur plusieurs secteurs.
     */
    private function seedReports(): void
    {
        $now = now();

        // Ménages géolocalisés, groupés par secteur
        $households = DB::table('users')
            ->join('roles', 'roles.id', '=', 'users.role_id')
            ->where('roles.name', RoleEnum::Household->value)
            ->whereNotNull('users.sector_id')
            ->whereNotNull('users.latitude')
            ->whereNotNull('users.longitude')
            ->orderBy('users.id')
            ->get(['users.id', 'users.sector_id', 'users.latitude', 'users.longitude']);

        $bySector = [];
        foreach ($households as $household) {
            $bySector[(int) $household->sector_id][] = $household;
        }

        // Éboueurs par secteur FINAL (après les mutations approuvées)
        $collectorsBySector = [];
        $disabledIds = array_values(array_filter(array_map(
            fn (string $email): ?int => $this->userIds[$email] ?? null,
            $this->disabledEmails
        )));

        foreach ($this->collectorSector as $userId => $sectorId) {
            if (in_array($userId, $disabledIds, true)) {
                continue; // un compte désactivé ne ramasse rien
            }
            $collectorsBySector[$sectorId][] = $userId;
        }

        $sectorIds = array_keys($bySector);
        sort($sectorIds);
        $pendingUsed = [];
        $rows = [];

        // --- Aujourd'hui : 8 en attente + 8 ramassés, répartis sur les 7 secteurs ---
        for ($i = 0; $i < 8; $i++) {
            $sectorId = $sectorIds[$i % count($sectorIds)];
            $rows[] = $this->buildReport(
                $sectorId, $bySector[$sectorId], $collectorsBySector,
                ReportStatus::Pending, $now->copy()->subMinutes(DemoNames::between(60, 600)), $pendingUsed, $now
            );
        }

        for ($i = 0; $i < 8; $i++) {
            $sectorId = $sectorIds[($i + 3) % count($sectorIds)];
            $rows[] = $this->buildReport(
                $sectorId, $bySector[$sectorId], $collectorsBySector,
                ReportStatus::Collected, $now->copy()->subMinutes(DemoNames::between(90, 660)), $pendingUsed, $now
            );
        }

        // --- Jours 1 à 29 -------------------------------------------------------
        for ($day = 1; $day <= 29; $day++) {
            // Au moins 10 par jour sur les 7 derniers jours, 4 à 9 avant
            $count = $day <= 6 ? DemoNames::between(10, 16) : DemoNames::between(4, 9);

            for ($k = 0; $k < $count; $k++) {
                $sectorId = DemoNames::pick($sectorIds);
                $reportedAt = $now->copy()->subDays($day)
                    ->setTime(DemoNames::between(6, 19), DemoNames::between(0, 59));

                $rows[] = $this->buildReport(
                    $sectorId, $bySector[$sectorId], $collectorsBySector,
                    $this->randomStatus($day), $reportedAt, $pendingUsed, $now
                );
            }
        }

        // --- Complément pour atteindre la cible (~250) --------------------------
        $day = 3;
        while (count($rows) < self::REPORTS_TARGET) {
            $sectorId = DemoNames::pick($sectorIds);
            $reportedAt = $now->copy()->subDays($day % 28)
                ->setTime(DemoNames::between(6, 19), DemoNames::between(0, 59));

            $rows[] = $this->buildReport(
                $sectorId, $bySector[$sectorId], $collectorsBySector,
                $this->randomStatus($day), $reportedAt, $pendingUsed, $now
            );
            $day++;
        }

        // Horodatages et insertion par lots
        foreach ($rows as &$row) {
            $row['created_at'] = $row['reported_at'];
            $row['updated_at'] = $row['collected_at'] ?? $row['reported_at'];
        }
        unset($row);

        $this->writer->insert('reports', $rows);
    }

    /**
     * Construit un signalement en respectant les règles métier de l'API :
     * - en attente : ni éboueur ni date de ramassage, pending_household_id = ménage ;
     * - ramassé : éboueur du MÊME secteur, collected_at postérieur à reported_at ;
     * - annulé : ni éboueur ni date de ramassage, pending_household_id NULL.
     *
     * @param  array<int, \stdClass>  $households  ménages du secteur
     * @param  array<int, array<int, int>>  $collectorsBySector
     * @param  array<int, bool>  $pendingUsed  ménages ayant déjà un signalement en attente
     * @return array<string, mixed>
     */
    private function buildReport(
        int $sectorId,
        array $households,
        array $collectorsBySector,
        ReportStatus $status,
        \DateTimeInterface $reportedAt,
        array &$pendingUsed,
        \DateTimeInterface $now,
    ): array {
        // Un ménage ne peut avoir qu'un seul signalement en attente à la fois.
        $available = array_values(array_filter($households, function (\stdClass $household) use ($pendingUsed): bool {
            return ! isset($pendingUsed[(int) $household->id]);
        }));

        $pool = $status === ReportStatus::Pending ? $available : $households;

        if ($pool === []) {
            $status = ReportStatus::Collected;
            $pool = $households;
        }

        /** @var \stdClass $household */
        $household = DemoNames::pick($pool);

        $reportedAt = \DateTime::createFromInterface($reportedAt);
        $collectedAt = null;
        $collectorId = null;
        $pendingHouseholdId = null;

        if ($status === ReportStatus::Collected) {
            // Éboueur du secteur du signalement, présent dans ce secteur à la date du signalement
            $candidates = array_values(array_filter(
                $collectorsBySector[$sectorId] ?? [],
                function (int $userId) use ($reportedAt): bool {
                    return ! isset($this->collectorMovedAt[$userId])
                        || $this->collectorMovedAt[$userId] <= $reportedAt->format('Y-m-d H:i:s');
                }
            ));

            if ($candidates === []) {
                // Aucun éboueur disponible : on retombe sur un statut compatible
                $status = isset($pendingUsed[(int) $household->id])
                    ? ReportStatus::Cancelled
                    : ReportStatus::Pending;
            } else {
                $collectorId = DemoNames::pick($candidates);

                // Ramassage entre 30 minutes et 10 heures après le signalement, jamais dans le futur
                $collectedAt = (clone $reportedAt)->modify('+'.DemoNames::between(30, 600).' minutes');
                $limit = \DateTime::createFromInterface($now)->modify('-2 minutes');

                if ($collectedAt > $limit) {
                    $collectedAt = $limit;
                }

                if ($collectedAt <= $reportedAt) {
                    $collectedAt = (clone $reportedAt)->modify('+10 minutes');
                }
            }
        }

        if ($status === ReportStatus::Pending) {
            // Dernier garde-fou : un seul signalement en attente par ménage
            if (isset($pendingUsed[(int) $household->id])) {
                $status = ReportStatus::Cancelled;
            } else {
                $pendingHouseholdId = (int) $household->id;
                $pendingUsed[$pendingHouseholdId] = true;
            }
        }

        return [
            'household_id' => (int) $household->id,
            'sector_id' => $sectorId,
            'latitude' => $household->latitude,
            'longitude' => $household->longitude,
            'status' => $status->value,
            'reported_at' => $reportedAt->format('Y-m-d H:i:s'),
            'collected_at' => $collectedAt?->format('Y-m-d H:i:s'),
            'collected_by' => $collectorId,
            'pending_household_id' => $pendingHouseholdId,
        ];
    }

    /**
     * Mélange de statuts visé : ~25 % en attente, ~60 % ramassés, ~15 % annulés.
     * Plus un signalement est ancien, plus il est probable qu'il soit traité.
     */
    private function randomStatus(int $daysAgo): ReportStatus
    {
        if ($daysAgo <= 6) {
            return match (true) {
                DemoNames::chance(0.32) => ReportStatus::Pending,
                DemoNames::chance(0.22) => ReportStatus::Cancelled,
                default => ReportStatus::Collected,
            };
        }

        if ($daysAgo <= 13) {
            return match (true) {
                DemoNames::chance(0.26) => ReportStatus::Pending,
                DemoNames::chance(0.22) => ReportStatus::Cancelled,
                default => ReportStatus::Collected,
            };
        }

        return match (true) {
            DemoNames::chance(0.10) => ReportStatus::Pending,
            DemoNames::chance(0.22) => ReportStatus::Cancelled,
            default => ReportStatus::Collected,
        };
    }

    /**
     * Journal d'audit (~65 entrées) dérivé des données réellement créées :
     * chaque entrée référence un acteur, une cible et un horodatage cohérents.
     *
     * L'application journalise explicitement dans ses contrôleurs via AuditLogger ;
     * ici l'insertion est directe et horodatée, car AuditLogger écrit toujours à
     * l'instant présent (et la table est en ajout seul : pas d'UPDATE possible).
     */
    private function seedAuditLogs(): void
    {
        $now = now();
        $rows = [];

        $reportType = 'App\\Models\\Report';
        $requestType = 'App\\Models\\SectorChangeRequest';
        $userType = 'App\\Models\\User';
        $sectorType = 'App\\Models\\Sector';

        $webAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36';
        $mobileAgent = 'Dalvik/2.1.0 (Linux; U; Android 13; SM-A135F) MyTrash/1.0';

        $ip = static fn (): string => '196.207.'.DemoNames::between(2, 250).'.'.DemoNames::between(2, 250);

        // Rôle et secteur de chaque compte, pour renseigner actor_role correctement
        $roleNameById = array_flip($this->roleIds);
        $users = DB::table('users')
            ->get(['id', 'role_id', 'sector_id', 'created_by', 'created_at', 'is_active'])
            ->keyBy('id');

        $matches = static fn (int $userId): string => isset($users[$userId])
            ? (string) ($roleNameById[$users[$userId]->role_id] ?? '')
            : '';

        /**
         * Ajoute une entrée au journal.
         */
        $push = function (
            int $userId,
            string $event,
            string $auditableType,
            int $auditableId,
            ?array $old,
            ?array $new,
            string $createdAt,
            string $agent,
        ) use (&$rows, $matches, $ip): void {
            $rows[] = [
                'user_id' => $userId,
                'actor_role' => $matches($userId),
                'event' => $event,
                'auditable_type' => $auditableType,
                'auditable_id' => $auditableId,
                'old_values' => $old === null ? null : json_encode($old, JSON_UNESCAPED_UNICODE),
                'new_values' => $new === null ? null : json_encode($new, JSON_UNESCAPED_UNICODE),
                'ip_address' => $ip(),
                'user_agent' => $agent,
                'created_at' => $createdAt,
            ];
        };

        $reports = DB::table('reports')
            ->get(['id', 'household_id', 'sector_id', 'status', 'reported_at', 'collected_at', 'collected_by'])
            ->all();

        // --- Signalements créés (18) ------------------------------------------
        foreach ($this->pickN($reports, 18) as $report) {
            $push(
                (int) $report->household_id, 'report.created', $reportType, (int) $report->id, null,
                ['status' => 'pending', 'sector_id' => (int) $report->sector_id, 'household_id' => (int) $report->household_id],
                (string) $report->reported_at, $mobileAgent
            );
        }

        // --- Signalements ramassés (10) ---------------------------------------
        $collected = array_values(array_filter($reports, static fn ($report): bool => $report->collected_by !== null));
        foreach ($this->pickN($collected, 10) as $report) {
            $push(
                (int) $report->collected_by, 'report.collected', $reportType, (int) $report->id,
                ['status' => 'pending'],
                ['status' => 'collected', 'sector_id' => (int) $report->sector_id, 'household_id' => (int) $report->household_id],
                (string) $report->collected_at, $mobileAgent
            );
        }

        // --- Signalements annulés (4) -----------------------------------------
        $cancelled = array_values(array_filter($reports, static fn ($report): bool => $report->status === 'cancelled'));
        foreach ($this->pickN($cancelled, 4) as $report) {
            $push(
                (int) $report->household_id, 'report.cancelled', $reportType, (int) $report->id,
                ['status' => 'pending'], ['status' => 'cancelled'],
                (string) $report->reported_at, $mobileAgent
            );
        }

        // --- Demandes de changement de secteur (créations + décisions) --------
        $requests = DB::table('sector_change_requests')
            ->get(['id', 'user_id', 'from_sector_id', 'to_sector_id', 'status', 'decided_by', 'decided_at', 'created_at'])
            ->all();

        foreach ($requests as $request) {
            $push(
                (int) $request->user_id, 'sector_change_request.created', $requestType, (int) $request->id, null,
                ['from_sector_id' => (int) $request->from_sector_id, 'to_sector_id' => (int) $request->to_sector_id],
                (string) $request->created_at, $mobileAgent
            );

            if ($request->decided_by !== null && $request->decided_at !== null) {
                $approved = $request->status === 'approved';
                $push(
                    (int) $request->decided_by,
                    $approved ? 'sector_change_request.approved' : 'sector_change_request.rejected',
                    $requestType, (int) $request->id,
                    ['status' => 'pending', 'sector_id' => (int) $request->from_sector_id],
                    $approved
                        ? ['status' => 'approved', 'sector_id' => (int) $request->to_sector_id]
                        : ['status' => 'rejected', 'decision_note' => 'Secteur cible déjà couvert.'],
                    (string) $request->decided_at, $webAgent
                );
            }
        }

        // --- Comptes créés (8) -------------------------------------------------
        $created = array_values(array_filter(
            $users->all(),
            static fn ($user): bool => $user->created_by !== null
        ));

        foreach ($this->pickN($created, 8) as $user) {
            // Le journal reste étalé sur les 30 derniers jours : un compte créé plus
            // anciennement est journalisé à l'entrée de cette fenêtre.
            $moment = \Illuminate\Support\Carbon::parse($user->created_at);
            $floor = $now->copy()->subDays(29);

            if ($moment->lessThan($floor)) {
                $moment = $floor->copy()->addHours(DemoNames::between(1, 20));
            }

            $push(
                (int) $user->created_by, 'user.created', $userType, (int) $user->id, null,
                ['role' => $matches((int) $user->id), 'sector_id' => $user->sector_id === null ? null : (int) $user->sector_id],
                $moment->format('Y-m-d H:i:s'), $webAgent
            );
        }

        // --- Comptes désactivés (2 éboueurs + 3 ménages) -----------------------
        $disabled = DB::table('users')->where('is_active', false)->get(['id', 'created_by', 'sector_id'])->all();

        foreach ($disabled as $user) {
            $actorId = (int) ($user->created_by ?? 0);
            $actorId = $actorId > 0 ? $actorId : (int) array_key_first($this->userIds);

            $push(
                $actorId, 'user.deactivated', $userType, (int) $user->id,
                ['is_active' => true], ['is_active' => false],
                $now->copy()->subDays(DemoNames::between(1, 12))
                    ->setTime(DemoNames::between(8, 18), DemoNames::between(0, 59))->format('Y-m-d H:i:s'), $webAgent
            );
        }

        // --- Comptes modifiés (4) ---------------------------------------------
        foreach ($this->pickN($created, 4) as $user) {
            $push(
                (int) $user->created_by, 'user.updated', $userType, (int) $user->id,
                ['phone' => DemoNames::phone()], ['phone' => DemoNames::phone()],
                $now->copy()->subDays(DemoNames::between(1, 25))->format('Y-m-d H:i:s'), $webAgent
            );
        }

        // --- Déconnexions du panneau web (4) ----------------------------------
        $admins = DB::table('users')
            ->whereIn('role_id', [$this->roleId(RoleEnum::SuperAdmin), $this->roleId(RoleEnum::SectorAdmin)])
            ->get(['id'])
            ->all();

        foreach ($this->pickN($admins, 4) as $admin) {
            $push(
                (int) $admin->id, 'auth.web.logout', $userType, (int) $admin->id, null, null,
                $now->copy()->subDays(DemoNames::between(1, 20))->format('Y-m-d H:i:s'), $webAgent
            );
        }

        // --- Secteurs mis à jour (2) ------------------------------------------
        $superAdminId = $this->userIds['superadmin.demo@example.test'] ?? null;

        if ($superAdminId !== null) {
            foreach ($this->pickN(array_keys($this->sectorById), 2) as $sectorId) {
                $push(
                    $superAdminId, 'sector.updated', $sectorType, (int) $sectorId,
                    ['description' => null], ['description' => 'Périmètre confirmé avec la mairie.'],
                    $now->copy()->subDays(DemoNames::between(2, 28))->format('Y-m-d H:i:s'), $webAgent
                );
            }
        }

        // Ordre chronologique, puis insertion en lots
        usort($rows, static fn (array $a, array $b): int => strcmp($a['created_at'], $b['created_at']));

        $this->writer->insert('audit_logs', $rows);
    }

}
