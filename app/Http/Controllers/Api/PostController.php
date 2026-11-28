<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PostResource;
use App\Models\Post;
use App\Notifications\ActivityNotification;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Storage;

class PostController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate([
            'search' => ['sometimes', 'string', 'max:255'],
            'category_id' => ['sometimes', 'integer', 'exists:categories,id'],
            'topic' => ['sometimes', 'string', 'max:100'],
            'author' => ['sometimes', 'string', 'max:255'],
            'min_likes' => ['sometimes', 'integer', 'min:0'],
            'sort' => ['sometimes', 'in:newest,likes,trending'],
            'per_page' => ['sometimes', 'integer', 'min:1', 'max:50'],
        ]);

        $posts = Post::query()
            ->where('status', 'published')
            ->with(['author:id,name', 'category:id,name,slug'])
            ->withCount(['likes', 'visibleComments as comments_count'])
            ->when($request->user(), fn (Builder $query) => $query->withExists([
                'likes as liked_by_user' => fn (Builder $likes) => $likes->where('users.id', $request->user()->id),
            ]))
            ->when($request->filled('category_id'), fn (Builder $query) => $query->where('category_id', $request->integer('category_id')))
            ->when($request->filled('topic'), fn (Builder $query) => $query->where('topic', $request->string('topic')->toString()))
            ->when($request->filled('min_likes'), fn (Builder $query) => $query->has('likes', '>=', $request->integer('min_likes')))
            ->when($request->filled('author'), fn (Builder $query) => $query->whereHas(
                'author',
                fn (Builder $author) => $author->where('name', 'like', '%'.$request->string('author')->toString().'%')
            ))
            ->when($request->filled('search'), function (Builder $query) use ($request): void {
                $search = '%'.$request->string('search')->toString().'%';
                $query->where(function (Builder $searchQuery) use ($search): void {
                    $searchQuery->where('title', 'like', $search)
                        ->orWhere('body', 'like', $search)
                        ->orWhere('topic', 'like', $search)
                        ->orWhereHas('author', fn (Builder $author) => $author->where('name', 'like', $search));
                });
            });

        match ($request->query('sort', 'newest')) {
            'likes', 'trending' => $posts->orderByDesc('likes_count')->orderByDesc('created_at')->orderByDesc('id'),
            default => $posts->orderByDesc('created_at')->orderByDesc('id'),
        };

        return PostResource::collection(
            $posts->paginate(max(1, min($request->integer('per_page', 15), 50)))->withQueryString()
        );
    }

    public function show(Request $request, Post $post): JsonResponse
    {
        abort_unless($post->status === 'published', 404);

        if ($request->user()) {
            $post->views()->create([
                'user_id' => $request->user()->id,
                'viewed_at' => now(),
            ]);
        }

        $post->load(['author:id,name', 'category:id,name,slug'])
            ->loadCount(['likes', 'visibleComments as comments_count']);

        if ($request->user()) {
            $post->setAttribute('liked_by_user', $post->likes()->where('users.id', $request->user()->id)->exists());
        }

        return (new PostResource($post))->response();
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'max:255'],
            'body' => ['required', 'string', 'max:50000'],
            'topic' => ['nullable', 'string', 'max:100'],
            'category_id' => ['nullable', 'exists:categories,id'],
            'image' => ['nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ]);

        $imagePath = $request->file('image')?->store('posts', 'public');
        $post = $request->user()->posts()->create([
            ...collect($validated)->except('image')->all(),
            'image_path' => $imagePath,
            'status' => 'published',
        ]);

        $post->load(['author:id,name', 'category:id,name,slug'])->loadCount(['likes', 'visibleComments as comments_count']);
        $request->user()->followers()->chunk(100, function ($followers) use ($post): void {
            foreach ($followers as $follower) {
                $follower->notify(new ActivityNotification('new_post', 'Kreator yang Anda ikuti menerbitkan postingan baru.', [
                    'post_id' => $post->id,
                ]));
            }
        });

        return (new PostResource($post))->response()->setStatusCode(201);
    }

    public function update(Request $request, Post $post): JsonResponse
    {
        abort_unless($post->user_id === $request->user()->id || in_array($request->user()->role, ['admin', 'moderator'], true), 403);

        $validated = $request->validate([
            'title' => ['sometimes', 'required', 'string', 'max:255'],
            'body' => ['sometimes', 'required', 'string', 'max:50000'],
            'topic' => ['sometimes', 'nullable', 'string', 'max:100'],
            'category_id' => ['sometimes', 'nullable', 'exists:categories,id'],
            'image' => ['sometimes', 'nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ]);

        unset($validated['image']);
        if ($request->hasFile('image')) {
            $newImagePath = $request->file('image')->store('posts', 'public');
            if ($post->image_path) {
                Storage::disk('public')->delete($post->image_path);
            }
            $validated['image_path'] = $newImagePath;
        }

        $post->update($validated);
        $post->refresh()->load(['author:id,name', 'category:id,name,slug'])->loadCount(['likes', 'visibleComments as comments_count']);
        $post->setAttribute('liked_by_user', $post->likes()->where('users.id', $request->user()->id)->exists());

        return (new PostResource($post))->response();
    }

    public function destroy(Request $request, Post $post): JsonResponse
    {
        abort_unless($post->user_id === $request->user()->id || in_array($request->user()->role, ['admin', 'moderator'], true), 403);

        if ($post->image_path) {
            Storage::disk('public')->delete($post->image_path);
        }

        $post->delete();

        return response()->json(['message' => 'Postingan berhasil dihapus.']);
    }

    public function like(Request $request, Post $post): JsonResponse
    {
        abort_unless($post->status === 'published', 404);

        $attached = $post->likes()->syncWithoutDetaching([$request->user()->id])['attached'];
        if ($attached !== [] && $post->user_id !== $request->user()->id) {
            $post->author->notify(new ActivityNotification('like', 'Postingan Anda disukai.', [
                'post_id' => $post->id,
                'user_id' => $request->user()->id,
            ]));
        }

        return response()->json([
            'liked' => true,
            'likes_count' => $post->likes()->count(),
        ]);
    }

    public function unlike(Request $request, Post $post): JsonResponse
    {
        $post->likes()->detach($request->user()->id);

        return response()->json([
            'liked' => false,
            'likes_count' => $post->likes()->count(),
        ]);
    }
}
