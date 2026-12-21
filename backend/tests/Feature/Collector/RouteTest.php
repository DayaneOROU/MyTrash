<?php

namespace Tests\Feature\Collector;

use App\Enums\ReportStatus;
use App\Models\Report;
use App\Models\Role;
use App\Models\Sector;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class RouteTest extends TestCase
{
    use RefreshDatabase;

    private User $collector;

    protected function setUp(): void
    {
        parent::setUp();

        $sector = Sector::create(['name' => 'Gbégamey', 'code' => 'GBG-01']);
        $role = Role::create(['name' => 'collector', 'label' => 'Éboueur']);
        $householdRole = Role::create(['name' => 'household', 'label' => 'Ménage']);

        $this->collector = User::create([
            'name' => 'Éboueur Test',
            'email' => 'collector@example.test',
            'password' => 'password',
            'role_id' => $role->id,
            'sector_id' => $sector->id,
            'is_active' => true,
        ]);

        $household = User::create([
            'name' => 'Ménage Test',
            'email' => 'household@example.test',
            'password' => 'password',
            'role_id' => $householdRole->id,
            'sector_id' => $sector->id,
            'is_active' => true,
        ]);

        Report::create([
            'household_id' => $household->id,
            'sector_id' => $sector->id,
            'latitude' => 6.3712,
            'longitude' => 2.3915,
            'status' => ReportStatus::Pending,
            'pending_household_id' => $household->id,
        ]);

        Sanctum::actingAs($this->collector);
    }

    private function fakeLeg(array $coordinates): array
    {
        return [
            'type' => 'FeatureCollection',
            'features' => [[
                'type' => 'Feature',
                'geometry' => ['type' => 'LineString', 'coordinates' => $coordinates],
                'properties' => ['summary' => ['distance' => 120.5]],
            ]],
        ];
    }

    public function test_trace_routier_renvoye_avec_la_cle(): void
    {
        config(['services.ors.key' => 'test-key']);

        Http::fake([
            'api.heigit.org/*' => Http::response($this->fakeLeg([[2.3912, 6.3703], [2.3915, 6.3712]])),
        ]);

        $response = $this->getJson('/api/collector/route?latitude=6.3703&longitude=2.3912');

        $response->assertOk()
            ->assertJsonPath('data.mode', 'road')
            ->assertJsonPath('data.geometry', [[6.3703, 2.3912], [6.3712, 2.3915]])
            ->assertJsonPath('data.count', 1)
            ->assertJsonStructure(['data' => ['start', 'steps' => [['step', 'id', 'latitude', 'longitude', 'distance_from_previous_m']], 'total_m']]);

        Http::assertSent(function ($request) {
            return $request->url() === 'https://api.heigit.org/openrouteservice/v2/directions/driving-car/geojson'
                && $request->hasHeader('Authorization', 'test-key')
                && $request['coordinates'] === [[2.3912, 6.3703], [2.3915, 6.3712]];
        });
    }

    public function test_decoupage_au_dela_de_50_points(): void
    {
        config(['services.ors.key' => 'test-key']);

        Http::fake(function ($request) {
            // ORS renvoie [longitude, latitude] : on réémet les points demandés.
            return Http::response($this->fakeLeg($request['coordinates']));
        });

        $sectorId = $this->collector->sector_id;

        for ($i = 0; $i < 60; $i++) {
            Report::create([
                'household_id' => 2,
                'sector_id' => $sectorId,
                'latitude' => 6.3600 + $i * 0.001,
                'longitude' => 2.3900 + $i * 0.001,
                'status' => ReportStatus::Pending,
            ]);
        }

        $response = $this->getJson('/api/collector/route?latitude=6.3500&longitude=2.3800');

        $response->assertOk()
            ->assertJsonPath('data.mode', 'road')
            ->assertJsonPath('data.count', 61)
            ->assertJsonCount(62, 'data.geometry');

        Http::assertSentCount(2);
    }

    public function test_repli_en_mode_approximatif_si_ors_echoue(): void
    {
        config(['services.ors.key' => 'test-key']);

        Http::fake(['api.heigit.org/*' => Http::response(['error' => 'quota'], 429)]);

        $this->getJson('/api/collector/route?latitude=6.3703&longitude=2.3912')
            ->assertOk()
            ->assertJsonPath('data.mode', 'approximate')
            ->assertJsonPath('data.geometry', [[6.3703, 2.3912], [6.3712, 2.3915]])
            ->assertJsonPath('data.count', 1);
    }

    public function test_repli_sans_cle_api(): void
    {
        config(['services.ors.key' => null]);

        Http::fake();

        $this->getJson('/api/collector/route?latitude=6.3703&longitude=2.3912')
            ->assertOk()
            ->assertJsonPath('data.mode', 'approximate')
            ->assertJsonPath('data.geometry', [[6.3703, 2.3912], [6.3712, 2.3915]]);

        Http::assertNothingSent();
    }

    public function test_sans_etape_aucun_appel_externe_et_geometrie_vide(): void
    {
        config(['services.ors.key' => 'test-key']);

        Http::fake();

        Report::query()->update(['status' => ReportStatus::Collected, 'pending_household_id' => null]);

        $this->getJson('/api/collector/route?latitude=6.3703&longitude=2.3912')
            ->assertOk()
            ->assertJsonPath('data.mode', 'approximate')
            ->assertJsonPath('data.geometry', [])
            ->assertJsonPath('data.count', 0);

        Http::assertNothingSent();
    }
}
