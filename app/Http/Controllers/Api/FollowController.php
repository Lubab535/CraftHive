<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Notifications\ActivityNotification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FollowController extends Controller
{
    public function store(Request $request, User $user): JsonResponse
    {
        abort_unless($user->is_active, 404);
        abort_if($user->id === $request->user()->id, 422, 'Anda tidak dapat mengikuti akun sendiri.');

        $attached = $request->user()->following()->syncWithoutDetaching([$user->id])['attached'];
        if ($attached !== []) {
            $user->notify(new ActivityNotification('follow', 'Seseorang mulai mengikuti Anda.', [
                'user_id' => $request->user()->id,
            ]));
        }

        return response()->json([
            'following' => true,
            'followers_count' => $user->followers()->count(),
        ]);
    }

    public function destroy(Request $request, User $user): JsonResponse
    {
        $request->user()->following()->detach($user->id);

        return response()->json([
            'following' => false,
            'followers_count' => $user->followers()->count(),
        ]);
    }
}
