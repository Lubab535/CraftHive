<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PostResource;
use App\Models\Post;
use App\Models\PostView;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $trendingPosts = Post::query()
            ->where('status', 'published')
            ->with(['author:id,name', 'category:id,name,slug'])
            ->withCount(['likes', 'visibleComments as comments_count'])
            ->withExists([
                'likes as liked_by_user' => fn (Builder $likes) => $likes->where('users.id', $request->user()->id),
            ])
            ->orderByDesc('likes_count')
            ->orderByDesc('created_at')
            ->limit(10)
            ->get();

        $recentViews = PostView::query()
            ->whereBelongsTo($request->user())
            ->whereHas('post', fn (Builder $post) => $post->where('status', 'published'))
            ->with(['post.author:id,name', 'post.category:id,name,slug'])
            ->latest('viewed_at')
            ->limit(10)
            ->get()
            ->map(fn (PostView $view): array => [
                'viewed_at' => $view->viewed_at,
                'post' => new PostResource($view->post->loadCount(['likes', 'visibleComments as comments_count'])),
            ]);

        return response()->json([
            'data' => [
                'trending_posts' => PostResource::collection($trendingPosts),
                'recent_activity' => $recentViews,
            ],
        ]);
    }
}
