<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\TestAccountsSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use RuntimeException;
use Tests\TestCase;

class TestAccountsSeederTest extends TestCase
{
    use RefreshDatabase;

    public function test_it_seeds_four_role_specific_accounts_with_the_configured_password(): void
    {
        config(['crafthive.test_account_password' => 'local-test-password']);

        $this->seed(TestAccountsSeeder::class);

        $this->assertDatabaseCount('users', 4);
        $this->assertDatabaseHas('users', [
            'email' => 'admin@crafthive.test',
            'role' => 'admin',
            'is_active' => true,
        ]);
        $this->assertDatabaseHas('users', [
            'email' => 'moderator@crafthive.test',
            'role' => 'moderator',
        ]);
        $this->assertDatabaseHas('users', [
            'email' => 'anggota@crafthive.test',
            'role' => 'member',
        ]);
        $this->assertDatabaseHas('users', [
            'email' => 'kreator@crafthive.test',
            'role' => 'member',
        ]);

        $this->assertTrue(Hash::check(
            'local-test-password',
            User::where('email', 'admin@crafthive.test')->value('password'),
        ));
    }

    public function test_it_skips_test_accounts_when_no_test_password_is_configured(): void
    {
        config(['crafthive.test_account_password' => null]);

        $this->seed(TestAccountsSeeder::class);

        $this->assertDatabaseCount('users', 0);
    }

    public function test_it_refuses_to_seed_test_accounts_outside_local_or_testing(): void
    {
        config(['crafthive.test_account_password' => 'local-test-password']);
        app()->detectEnvironment(fn () => 'production');

        try {
            (new TestAccountsSeeder)->run();
            $this->fail('The seeder should refuse to create test accounts in production.');
        } catch (RuntimeException $exception) {
            $this->assertSame(
                'Test accounts can only be seeded in local or testing environments.',
                $exception->getMessage(),
            );
        }
    }
}
