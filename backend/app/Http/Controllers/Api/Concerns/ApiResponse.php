<?php

namespace App\Http\Controllers\Api\Concerns;

use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Http\JsonResponse;

/**
 * Format de réponse uniforme de l'API : {"message": "...", "data": ...}.
 * Les listes paginées ajoutent un bloc "meta".
 */
trait ApiResponse
{
    protected function ok(string $message, mixed $data = null, int $status = 200): JsonResponse
    {
        return response()->json(['message' => $message, 'data' => $data], $status);
    }

    protected function created(string $message, mixed $data = null): JsonResponse
    {
        return $this->ok($message, $data, 201);
    }

    protected function paginated(string $message, LengthAwarePaginator $paginator, ?callable $transformer = null): JsonResponse
    {
        // Transformation optionnelle de chaque élément avant sérialisation.
        $items = $transformer === null
            ? $paginator->items()
            : array_map($transformer, $paginator->items());

        return response()->json([
            'message' => $message,
            'data' => $items,
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'per_page' => $paginator->perPage(),
                'last_page' => $paginator->lastPage(),
                'total' => $paginator->total(),
            ],
        ]);
    }
}
