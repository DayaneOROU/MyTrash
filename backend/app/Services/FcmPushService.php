<?php

namespace App\Services;

use App\Models\DeviceToken;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Throwable;

class FcmPushService
{
    private const TOKEN_CACHE_KEY = 'fcm_oauth_access_token';

    private const OAUTH_TOKEN_URL = 'https://oauth2.googleapis.com/token';

    private const FCM_SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

    public function isConfigured(): bool
    {
        $projectId = config('services.firebase.project_id');
        $credentialsPath = config('services.firebase.credentials');

        return is_string($projectId)
            && trim($projectId) !== ''
            && is_string($credentialsPath)
            && trim($credentialsPath) !== ''
            && is_file($credentialsPath)
            && is_readable($credentialsPath);
    }

    /**
     * @param  array<int>  $userIds
     * @param  array<string, string>  $data
     */
    public function sendToUsers(array $userIds, string $title, string $body, array $data = []): int
    {
        if ($userIds === [] || ! $this->isConfigured()) {
            return 0;
        }

        $tokens = DeviceToken::whereIn('user_id', $userIds)->pluck('token')->unique()->values()->all();

        if ($tokens === []) {
            return 0;
        }

        $accessToken = $this->getAccessToken();

        if ($accessToken === null) {
            return 0;
        }

        $projectId = trim((string) config('services.firebase.project_id'));
        $endpoint = "https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send";
        $stringData = array_map(fn ($value) => (string) $value, $data);
        $sent = 0;

        foreach ($tokens as $token) {
            try {
                $response = Http::withToken($accessToken)
                    ->timeout(5)
                    ->post($endpoint, [
                        'message' => [
                            'token' => $token,
                            'notification' => [
                                'title' => $title,
                                'body' => $body,
                            ],
                            'data' => $stringData,
                        ],
                    ]);

                if ($response->successful()) {
                    $sent++;

                    continue;
                }

                if ($this->isUnregisteredToken($response->status(), $response->body())) {
                    DeviceToken::where('token', $token)->delete();
                } else {
                    Log::warning('FCM send failed', [
                        'status' => $response->status(),
                        'body' => $response->body(),
                    ]);
                }
            } catch (Throwable $exception) {
                Log::warning('FCM send exception', ['error' => $exception->getMessage()]);
            }
        }

        return $sent;
    }

    private function getAccessToken(): ?string
    {
        $cached = Cache::get(self::TOKEN_CACHE_KEY);

        if (is_string($cached) && $cached !== '') {
            return $cached;
        }

        try {
            $raw = file_get_contents((string) config('services.firebase.credentials'));

            if ($raw === false) {
                return null;
            }

            $credentials = json_decode($raw, true);

            if (! is_array($credentials)
                || empty($credentials['client_email'])
                || empty($credentials['private_key'])) {
                Log::warning('FCM credentials JSON is missing client_email or private_key.');

                return null;
            }

            $now = time();
            $header = $this->base64UrlEncode((string) json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
            $claim = $this->base64UrlEncode((string) json_encode([
                'iss' => $credentials['client_email'],
                'scope' => self::FCM_SCOPE,
                'aud' => self::OAUTH_TOKEN_URL,
                'iat' => $now,
                'exp' => $now + 3600,
            ]));

            $signature = '';
            $signed = openssl_sign("{$header}.{$claim}", $signature, $credentials['private_key'], 'sha256WithRSAEncryption');

            if (! $signed) {
                Log::warning('FCM JWT signing failed.');

                return null;
            }

            $jwt = "{$header}.{$claim}.".$this->base64UrlEncode($signature);

            $response = Http::asForm()
                ->timeout(5)
                ->post(self::OAUTH_TOKEN_URL, [
                    'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                    'assertion' => $jwt,
                ]);

            if (! $response->successful()) {
                Log::warning('FCM OAuth token exchange failed', ['status' => $response->status()]);

                return null;
            }

            $token = $response->json('access_token');

            if (! is_string($token) || $token === '') {
                return null;
            }

            Cache::put(self::TOKEN_CACHE_KEY, $token, now()->addMinutes(55));

            return $token;
        } catch (Throwable $exception) {
            Log::warning('FCM access token error', ['error' => $exception->getMessage()]);

            return null;
        }
    }

    private function isUnregisteredToken(int $status, string $body): bool
    {
        return $status === 404 || str_contains($body, 'UNREGISTERED');
    }

    private function base64UrlEncode(string $input): string
    {
        return rtrim(strtr(base64_encode($input), '+/', '-_'), '=');
    }
}
