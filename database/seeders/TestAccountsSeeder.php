<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use RuntimeException;

class TestAccountsSeeder extends Seeder
{
    public function run(): void
    {
        if (! app()->environment(['local', 'testing'])) {
            throw new RuntimeException('Test accounts can only be seeded in local or testing environments.');
        }

        $password = config('crafthive.test_account_password');

        if (! is_string($password) || mb_strlen($password) < 12) {
            $this->command?->warn(
                'CraftHive test accounts were skipped. Set CRAFTHIVE_TEST_ACCOUNT_PASSWORD to a password of at least 12 characters in .env.'
            );

            return;
        }

        $accounts = [
            [
                'name' => 'CraftHive Admin',
                'email' => 'admin@crafthive.test',
                'role' => 'admin',
            ],
            [
                'name' => 'CraftHive Moderator',
                'email' => 'moderator@crafthive.test',
                'role' => 'moderator',
            ],
            [
                'name' => 'CraftHive Anggota',
                'email' => 'anggota@crafthive.test',
                'role' => 'member',
            ],
            [
                'name' => 'CraftHive Kreator',
                'email' => 'kreator@crafthive.test',
                'role' => 'member',
            ],
        ];

        foreach ($accounts as $account) {
            User::updateOrCreate(
                ['email' => $account['email']],
                [
                    'name' => $account['name'],
                    'role' => $account['role'],
                    'is_active' => true,
                    'password' => Hash::make($password),
                    'email_verified_at' => now(),
                ],
            );
        }

        $this->command?->info('Seeded 4 CraftHive test accounts (admin, moderator, and 2 members).');
    }
}
