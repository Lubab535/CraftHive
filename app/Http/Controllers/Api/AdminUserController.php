<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminUserController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json(
            User::query()
                ->select(['id', 'name', 'email', 'role', 'is_active', 'created_at'])
                ->latest()
                ->paginate(30)
        );
    }

    public function update(Request $request, User $user): JsonResponse
    {
        $validated = $request->validate([
            'role' => ['sometimes', 'required', 'in:member,moderator,admin'],
            'is_active' => ['sometimes', 'required', 'boolean'],
        ]);

        abort_if(
            $request->user()->is($user)
            && (
                array_key_exists('role', $validated)
                || ($request->exists('is_active') && ! $request->boolean('is_active'))
            ),
            422,
            'Anda tidak dapat mengubah peran atau menonaktifkan akun sendiri.'
        );

        $user->update($validated);

        return response()->json([
            'data' => $user->only(['id', 'name', 'email', 'role', 'is_active']),
        ]);
    }

    public function showProfile(Request $request, User $user): JsonResponse
    {
        abort_unless($user->is_active, 404);

        return response()->json([
            'data' => [
                'id' => $user->id,
                'name' => $user->name,
                'role' => $user->role,
                'posts_count' => $user->posts()->where('status', 'published')->count(),
                'followers_count' => $user->followers()->count(),
                'following_count' => $user->following()->count(),
                'is_following' => $request->user()
                    ? $request->user()->following()->where('users.id', $user->id)->exists()
                    : false,
            ],
        ]);
    }
}
