<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Post;
use App\Models\PostComment;
use App\Models\Report;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ReportController extends Controller
{
    public function reportPost(Request $request, Post $post): JsonResponse
    {
        abort_unless($post->status === 'published', 404);
        abort_if($post->user_id === $request->user()->id, 422, 'Anda tidak dapat melaporkan konten sendiri.');

        return $this->createReport($request, $post);
    }

    public function reportComment(Request $request, PostComment $comment): JsonResponse
    {
        abort_unless($comment->status === 'visible', 404);
        abort_unless($comment->post()->where('status', 'published')->exists(), 404);
        abort_if($comment->user_id === $request->user()->id, 422, 'Anda tidak dapat melaporkan konten sendiri.');

        return $this->createReport($request, $comment);
    }

    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'status' => ['sometimes', 'in:open,resolved,rejected'],
        ]);

        $reports = Report::query()
            ->with(['reporter:id,name', 'reportable'])
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->latest()
            ->paginate(30);

        return response()->json($reports);
    }

    public function update(Request $request, Report $report): JsonResponse
    {
        $validated = $request->validate([
            'status' => ['required', 'in:resolved,rejected'],
            'resolution_note' => ['nullable', 'string', 'max:2000'],
            'hide_content' => ['sometimes', 'boolean'],
        ]);

        DB::transaction(function () use ($request, $report, $validated): void {
            if ($request->boolean('hide_content')) {
                $content = $report->reportable;
                if ($content instanceof Post) {
                    $content->update(['status' => 'hidden']);
                } elseif ($content instanceof PostComment) {
                    $content->update(['status' => 'hidden']);
                }
            }

            $report->update([
                'status' => $validated['status'],
                'resolution_note' => $validated['resolution_note'] ?? null,
                'reviewed_by' => $request->user()->id,
                'reviewed_at' => now(),
            ]);
        });

        return response()->json(['data' => $report->fresh(['reporter:id,name', 'reportable'])]);
    }

    private function createReport(Request $request, Post|PostComment $content): JsonResponse
    {
        $validated = $request->validate([
            'reason' => ['required', 'in:spam,harassment,misinformation,inappropriate,other'],
            'details' => ['nullable', 'string', 'max:2000'],
        ]);

        $report = Report::create([
            'user_id' => $request->user()->id,
            'reportable_type' => $content::class,
            'reportable_id' => $content->id,
            ...$validated,
            'status' => 'open',
        ]);

        return response()->json(['data' => $report], 201);
    }
}
