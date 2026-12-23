<?php

namespace Tests\Feature\Notifications;

use App\Enums\Platform;
use App\Enums\ReportStatus;
use App\Models\DeviceToken;
use App\Models\Report;
use App\Models\Role;
use App\Models\Sector;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class PushNotificationTest extends TestCase
{
    use RefreshDatabase;

    private string $credentialsPath;

    private User $household;

    private User $collector;

    private User $otherSectorCollector;

    private Sector $sector;

    protected function setUp(): void
    {
        parent::setUp();

        Cache::flush();

        $this->sector = Sector::create(['name' => 'Gbégamey', 'code' => 'GBG-01']);
        $otherSector = Sector::create(['name' => 'Cadjehoun', 'code' => 'CDJ-01']);
        $householdRole = Role::create(['name' => 'household', 'label' => 'Ménage']);
        $collectorRole = Role::create(['name' => 'collector', 'label' => 'Éboueur']);

        $this->household = User::create([
            'name' => 'Ménage',
            'email' => 'menage@example.test',
            'password' => 'Password123',
            'role_id' => $householdRole->id,
            'sector_id' => $this->sector->id,
            'latitude' => 6.3703,
            'longitude' => 2.3912,
            'is_active' => true,
        ]);

        $this->collector = User::create([
            'name' => 'Éboueur',
            'email' => 'eboueur@example.test',
            'password' => 'Password123',
            'role_id' => $collectorRole->id,
            'sector_id' => $this->sector->id,
            'is_active' => true,
        ]);

        $this->otherSectorCollector = User::create([
            'name' => 'Éboueur 2',
            'email' => 'eboueur2@example.test',
            'password' => 'Password123',
            'role_id' => $collectorRole->id,
            'sector_id' => $otherSector->id,
            'is_active' => true,
        ]);

        DeviceToken::create([
            'user_id' => $this->household->id,
            'token' => 'token-household',
            'platform' => Platform::Android,
        ]);
        DeviceToken::create([
            'user_id' => $this->collector->id,
            'token' => 'token-collector',
            'platform' => Platform::Android,
        ]);
        DeviceToken::create([
            'user_id' => $this->otherSectorCollector->id,
            'token' => 'token-other-collector',
            'platform' => Platform::Android,
        ]);

        $sslConfig = [
            'private_key_bits' => 2048,
            'private_key_type' => OPENSSL_KEYTYPE_RSA,
        ];
        $cnf = dirname(PHP_BINARY).'/extras/ssl/openssl.cnf';
        if (is_file($cnf)) {
            $sslConfig['config'] = $cnf;
        }

        $key = openssl_pkey_new($sslConfig);
        $this->assertNotFalse($key, 'Impossible de générer la clé RSA de test.');
        openssl_pkey_export($key, $privateKeyPem, null, $sslConfig);

        $this->credentialsPath = tempnam(sys_get_temp_dir(), 'fcm_test_');
        file_put_contents($this->credentialsPath, json_encode([
            'client_email' => 'test@mytrash.iam.gserviceaccount.com',
            'private_key' => $privateKeyPem,
        ]));
    }

    protected function tearDown(): void
    {
        if (isset($this->credentialsPath) && is_file($this->credentialsPath)) {
            unlink($this->credentialsPath);
        }

        parent::tearDown();
    }

    private function flushAfterCommit(): void
    {
        $connection = DB::connection();
        app('db.transactions')->commit(
            $connection->getName(),
            $connection->transactionLevel(),
            0,
        );
    }

    public function test_does_nothing_when_firebase_is_not_configured(): void
    {
        config([
            'services.firebase.project_id' => null,
            'services.firebase.credentials' => null,
        ]);
        Http::fake();

        $report = Report::create([
            'household_id' => $this->household->id,
            'sector_id' => $this->sector->id,
            'latitude' => 6.3703,
            'longitude' => 2.3912,
            'status' => ReportStatus::Pending,
            'pending_household_id' => $this->household->id,
        ]);

        $report->update([
            'status' => ReportStatus::Collected,
            'collected_at' => now(),
            'collected_by' => $this->collector->id,
            'pending_household_id' => null,
        ]);
        $this->flushAfterCommit();

        Http::assertNothingSent();
    }

    public function test_notifies_sector_collectors_on_create_and_household_on_collect(): void
    {
        config([
            'services.firebase.project_id' => 'mytrash-test',
            'services.firebase.credentials' => $this->credentialsPath,
        ]);

        Http::fake([
            'https://oauth2.googleapis.com/token' => Http::response(['access_token' => 'fake-access-token']),
            'https://fcm.googleapis.com/*' => Http::response(['name' => 'projects/mytrash-test/messages/1']),
        ]);

        $report = Report::create([
            'household_id' => $this->household->id,
            'sector_id' => $this->sector->id,
            'latitude' => 6.3703,
            'longitude' => 2.3912,
            'status' => ReportStatus::Pending,
            'pending_household_id' => $this->household->id,
        ]);
        $this->flushAfterCommit();

        Http::assertSent(fn ($request) => str_contains($request->url(), 'fcm.googleapis.com')
            && $request->data()['message']['token'] === 'token-collector'
            && $request->data()['message']['data']['type'] === 'report_created'
        );

        Http::assertNotSent(fn ($request) => str_contains($request->url(), 'fcm.googleapis.com')
            && $request->data()['message']['token'] === 'token-other-collector'
        );

        $report->update([
            'status' => ReportStatus::Collected,
            'collected_at' => now(),
            'collected_by' => $this->collector->id,
            'pending_household_id' => null,
        ]);
        $this->flushAfterCommit();

        Http::assertSent(fn ($request) => str_contains($request->url(), 'fcm.googleapis.com')
            && $request->data()['message']['token'] === 'token-household'
            && $request->data()['message']['data']['type'] === 'report_collected'
        );
    }

    public function test_deletes_unregistered_token(): void
    {
        config([
            'services.firebase.project_id' => 'mytrash-test',
            'services.firebase.credentials' => $this->credentialsPath,
        ]);

        Http::fake([
            'https://oauth2.googleapis.com/token' => Http::response(['access_token' => 'fake-access-token']),
            'https://fcm.googleapis.com/*' => Http::response([
                'error' => ['status' => 'NOT_FOUND', 'details' => [['errorCode' => 'UNREGISTERED']]],
            ], 404),
        ]);

        Report::create([
            'household_id' => $this->household->id,
            'sector_id' => $this->sector->id,
            'latitude' => 6.3703,
            'longitude' => 2.3912,
            'status' => ReportStatus::Pending,
            'pending_household_id' => $this->household->id,
        ]);
        $this->flushAfterCommit();

        $this->assertDatabaseMissing('device_tokens', ['token' => 'token-collector']);
        $this->assertDatabaseHas('device_tokens', ['token' => 'token-household']);
    }
}
