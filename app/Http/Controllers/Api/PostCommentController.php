<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Post;
use App\Models\PostComment;
use App\Notifications\ActivityNotification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PostCommentController extends Controller
{
    public function index(Post $post): JsonResponse
    {
        abort_unless($post->status === 'published', 404);

        return response()->json(
            $post->comments()
                ->where('status', 'visible')
                ->with('author:id,name')
                ->latest()
                ->paginate(30)
        );
    }

    public function store(Request $request, Post $post): JsonResponse
    {
        abort_unless($post->status === 'published', 404);

        $validated = $request->validate([
            'body' => ['required', 'string', 'max:10000'],
        ]);

        $comment = $post->comments()->create([
            'user_id' => $request->user()->id,
            'body' => $validated['body'],
            'status' => 'visible',
        ]);
        $comment->load('author:id,name');

        if ($post->user_id !== $request->user()->id) {
            $post->author->notify(new ActivityNotification('comment', 'Postingan Anda mendapat komentar baru.', [
                'post_id' => $post->id,
                'comment_id' => $comment->id,
            ]));
        }

        return response()->json(['data' => $comment], 201);
    }

    public function destroy(Request $request, PostComment $comment): JsonResponse
    {
        abort_unless(
            $comment->user_id === $request->user()->id
            || in_array($request->user()->role, ['admin', 'moderator'], true),
            403
        );

        $comment->delete();

        return response()->json(['message' => 'Komentar berhasil dihapus.']);
    }
}
