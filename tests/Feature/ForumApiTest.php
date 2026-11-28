<?php

namespace Tests\Feature;

use App\Models\ApiToken;
use App\Models\Category;
use App\Models\Post;
use App\Models\Report;
use App\Models\User;
use App\Notifications\ActivityNotification;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Str;
use Tests\TestCase;

class ForumApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_returns_a_member_account_and_hashed_bearer_token(): void
    {
        $response = $this->postJson('/api/auth/register', [
            'name' => 'Ayu',
            'email' => 'ayu@example.test',
            'password' => 'secret-password',
            'password_confirmation' => 'secret-password',
            'role' => 'admin',
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.role', 'member')
            ->assertJsonPath('data.email', 'ayu@example.test');

        $token = $response->json('token');
        $this->assertIsString($token);
        $this->assertDatabaseHas('api_tokens', [
            'token_hash' => hash('sha256', $token),
        ]);
        $this->assertDatabaseMissing('api_tokens', ['token_hash' => $token]);
        $this->assertDatabaseHas('users', ['email' => 'ayu@example.test', 'role' => 'member']);
    }

    public function test_private_endpoints_return_401_without_a_valid_token(): void
    {
        $this->getJson('/api/auth/me')->assertUnauthorized();

        $this->withToken('invalid-token')->getJson('/api/auth/me')->assertUnauthorized();
    }

    public function test_login_authenticates_the_account_and_rejects_an_incorrect_password(): void
    {
        $user = User::factory()->create(['password' => 'correct-password']);

        $this->postJson('/api/auth/login', [
            'email' => $user->email,
            'password' => 'correct-password',
        ])->assertOk()
            ->assertJsonPath('data.id', $user->id)
            ->assertJsonPath('token_type', 'Bearer');

        $this->postJson('/api/auth/login', [
            'email' => $user->email,
            'password' => 'incorrect-password',
        ])->assertUnauthorized();

        $this->assertDatabaseCount('api_tokens', 1);
        $this->assertDatabaseCount('notifications', 1);
    }

    public function test_post_creation_validates_content_and_persists_the_authenticated_author(): void
    {
        $author = User::factory()->create();
        $category = Category::create(['name' => 'Cerita', 'slug' => 'cerita']);
        $token = $this->issueToken($author);

        $this->withToken($token)->postJson('/api/posts', [
            'title' => 'Cerita komunitas',
            'body' => 'Isi cerita.',
            'category_id' => $category->id,
            'topic' => 'pengalaman',
        ])->assertCreated()
            ->assertJsonPath('data.title', 'Cerita komunitas')
            ->assertJsonPath('data.status', 'published')
            ->assertJsonPath('data.author.id', $author->id);

        $this->assertDatabaseHas('posts', [
            'user_id' => $author->id,
            'category_id' => $category->id,
            'title' => 'Cerita komunitas',
            'status' => 'published',
        ]);

        $this->withToken($token)->postJson('/api/posts', ['body' => 'Tidak ada judul'])
            ->assertUnprocessable()
            ->assertInvalid(['title']);

        $this->assertDatabaseCount('posts', 1);
    }

    public function test_like_is_idempotent_and_notifies_the_post_author_once(): void
    {
        $author = User::factory()->create();
        $reader = User::factory()->create();
        $post = Post::create([
            'user_id' => $author->id,
            'title' => 'Penemuan baru',
            'body' => 'Penjelasan.',
        ]);
        $token = $this->issueToken($reader);

        $this->withToken($token)->putJson("/api/posts/{$post->id}/like")
            ->assertOk()
            ->assertJsonPath('liked', true)
            ->assertJsonPath('likes_count', 1);
        $this->withToken($token)->putJson("/api/posts/{$post->id}/like")
            ->assertOk()
            ->assertJsonPath('likes_count', 1);

        $this->assertDatabaseCount('post_likes', 1);
        $this->assertDatabaseCount('notifications', 1);
        $this->assertDatabaseHas('notifications', [
            'notifiable_id' => $author->id,
            'type' => ActivityNotification::class,
        ]);
    }

    public function test_member_cannot_access_moderation_and_moderator_can_hide_reported_content(): void
    {
        $reporter = User::factory()->create();
        $moderator = User::factory()->create(['role' => 'moderator']);
        $author = User::factory()->create();
        $post = Post::create([
            'user_id' => $author->id,
            'title' => 'Postingan bermasalah',
            'body' => 'Konten yang ditinjau.',
        ]);

        $this->withToken($this->issueToken($reporter))->getJson('/api/moderation/reports')
            ->assertForbidden();

        $reportResponse = $this->withToken($this->issueToken($reporter))
            ->postJson("/api/posts/{$post->id}/reports", ['reason' => 'spam']);
        $reportResponse->assertCreated();

        $report = Report::firstOrFail();
        $this->withToken($this->issueToken($moderator))
            ->patchJson("/api/moderation/reports/{$report->id}", [
                'status' => 'resolved',
                'hide_content' => true,
            ])->assertOk()
            ->assertJsonPath('data.status', 'resolved');

        $this->assertDatabaseHas('posts', ['id' => $post->id, 'status' => 'hidden']);
        $this->getJson("/api/posts/{$post->id}")->assertNotFound();
    }

    public function test_authenticated_post_views_appear_in_dashboard_history(): void
    {
        $reader = User::factory()->create();
        $author = User::factory()->create();
        $post = Post::create([
            'user_id' => $author->id,
            'title' => 'Catatan untuk dibaca',
            'body' => 'Isi catatan.',
        ]);
        $token = $this->issueToken($reader);

        $this->withToken($token)->getJson("/api/posts/{$post->id}")->assertOk();
        $this->withToken($token)->getJson('/api/dashboard')
            ->assertOk()
            ->assertJsonPath('data.recent_activity.0.post.title', 'Catatan untuk dibaca');

        $this->assertDatabaseHas('post_views', [
            'post_id' => $post->id,
            'user_id' => $reader->id,
        ]);
    }

    public function test_post_feed_filters_by_search_category_topic_and_minimum_likes(): void
    {
        $category = Category::create(['name' => 'Diskusi', 'slug' => 'diskusi']);
        $popularPost = Post::create([
            'user_id' => User::factory()->create()->id,
            'category_id' => $category->id,
            'title' => 'CraftHive merangkai ide',
            'body' => 'Tentang komunitas.',
            'topic' => 'karya',
        ]);
        Post::create([
            'user_id' => User::factory()->create()->id,
            'category_id' => $category->id,
            'title' => 'CraftHive tanpa engagement',
            'body' => 'Belum populer.',
            'topic' => 'karya',
        ]);
        $popularPost->likes()->attach([
            User::factory()->create()->id,
            User::factory()->create()->id,
        ]);

        $response = $this->getJson('/api/posts?search=CraftHive&category_id='.$category->id.'&topic=karya&min_likes=2&sort=likes');

        $response->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $popularPost->id);
    }

    public function test_only_admins_can_manage_users_and_cannot_demote_themselves(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $member = User::factory()->create();

        $this->withToken($this->issueToken($member))->getJson('/api/admin/users')
            ->assertForbidden();

        $this->withToken($this->issueToken($admin))
            ->patchJson("/api/admin/users/{$member->id}", [
                'role' => 'moderator',
                'is_active' => false,
            ])->assertOk()
            ->assertJsonPath('data.role', 'moderator')
            ->assertJsonPath('data.is_active', false);

        $this->withToken($this->issueToken($admin))
            ->patchJson("/api/admin/users/{$admin->id}", ['role' => 'member'])
            ->assertUnprocessable();
        $this->withToken($this->issueToken($admin))
            ->patchJson("/api/admin/users/{$admin->id}", ['is_active' => '0'])
            ->assertUnprocessable();
        $this->assertDatabaseHas('users', ['id' => $admin->id, 'is_active' => true]);
    }

    public function test_trusted_cli_command_promotes_an_existing_account_to_admin(): void
    {
        $user = User::factory()->create();

        Artisan::call('app:promote-user-to-admin', ['email' => $user->email]);

        $this->assertDatabaseHas('users', [
            'id' => $user->id,
            'role' => 'admin',
            'is_active' => true,
        ]);
    }

    public function test_following_a_creator_notifies_followers_and_comments_are_public(): void
    {
        $follower = User::factory()->create();
        $creator = User::factory()->create();
        $token = $this->issueToken($follower);

        $this->withToken($token)->postJson("/api/users/{$creator->id}/follow")
            ->assertOk()
            ->assertJsonPath('following', true);
        $this->withToken($token)->postJson("/api/users/{$creator->id}/follow")->assertOk();

        $this->assertDatabaseCount('notifications', 1);

        $postResponse = $this->withToken($this->issueToken($creator))->postJson('/api/posts', [
            'title' => 'Karya terbaru',
            'body' => 'Berbagi hasil karya.',
        ]);
        $postResponse->assertCreated();
        $postId = $postResponse->json('data.id');

        $this->assertSame(
            'new_post',
            $follower->notifications()->latest()->firstOrFail()->data['activity']
        );

        $this->withToken($token)->postJson("/api/posts/{$postId}/comments", [
            'body' => 'Terima kasih sudah berbagi.',
        ])->assertCreated();

        $this->getJson("/api/posts/{$postId}/comments")
            ->assertOk()
            ->assertJsonPath('data.0.body', 'Terima kasih sudah berbagi.');
        $this->assertDatabaseCount('notifications', 3);
    }

    private function issueToken(User $user): string
    {
        $plainTextToken = Str::random(64);

        ApiToken::create([
            'user_id' => $user->id,
            'name' => 'test',
            'token_hash' => hash('sha256', $plainTextToken),
            'expires_at' => now()->addDays(30),
        ]);

        return $plainTextToken;
    }
}
