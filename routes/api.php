<?php

use App\Http\Controllers\Api\AdminUserController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\FollowController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\PostCommentController;
use App\Http\Controllers\Api\PostController;
use App\Http\Controllers\Api\ReportController;
use Illuminate\Support\Facades\Route;

Route::prefix('auth')->group(function (): void {
    Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:5,1');
    Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:5,1');
});

Route::get('/categories', [CategoryController::class, 'index']);
Route::get('/posts', [PostController::class, 'index'])->middleware('api.token:optional');
Route::get('/posts/{post}', [PostController::class, 'show'])->middleware('api.token:optional');
Route::get('/posts/{post}/comments', [PostCommentController::class, 'index']);
Route::get('/users/{user}', [AdminUserController::class, 'showProfile']);

Route::middleware('api.token')->group(function (): void {
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::delete('/auth/logout', [AuthController::class, 'logout']);
    Route::get('/dashboard', DashboardController::class);

    Route::post('/posts', [PostController::class, 'store']);
    Route::put('/posts/{post}', [PostController::class, 'update']);
    Route::delete('/posts/{post}', [PostController::class, 'destroy']);
    Route::put('/posts/{post}/like', [PostController::class, 'like']);
    Route::delete('/posts/{post}/like', [PostController::class, 'unlike']);
    Route::post('/posts/{post}/comments', [PostCommentController::class, 'store']);
    Route::post('/posts/{post}/reports', [ReportController::class, 'reportPost'])->middleware('throttle:10,1');
    Route::delete('/comments/{comment}', [PostCommentController::class, 'destroy']);
    Route::post('/comments/{comment}/reports', [ReportController::class, 'reportComment'])->middleware('throttle:10,1');

    Route::post('/users/{user}/follow', [FollowController::class, 'store']);
    Route::delete('/users/{user}/follow', [FollowController::class, 'destroy']);

    Route::middleware('role:admin')->group(function (): void {
        Route::post('/categories', [CategoryController::class, 'store']);
        Route::put('/categories/{category}', [CategoryController::class, 'update']);
        Route::delete('/categories/{category}', [CategoryController::class, 'destroy']);
        Route::get('/admin/users', [AdminUserController::class, 'index']);
        Route::patch('/admin/users/{user}', [AdminUserController::class, 'update']);
    });

    Route::middleware('role:admin,moderator')->group(function (): void {
        Route::get('/moderation/reports', [ReportController::class, 'index']);
        Route::patch('/moderation/reports/{report}', [ReportController::class, 'update']);
    });

    Route::get('/notifications', [NotificationController::class, 'index']);
    Route::post('/notifications/read-all', [NotificationController::class, 'readAll']);
    Route::post('/notifications/{notificationId}/read', [NotificationController::class, 'read']);
});
