<?php

namespace App\Console\Commands;

use App\Models\User;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;

#[Signature('app:promote-user-to-admin {email : Email address of the existing account}')]
#[Description('Promote an existing CraftHive account to administrator')]
class PromoteUserToAdmin extends Command
{
    public function handle(): int
    {
        $user = User::where('email', $this->argument('email'))->first();

        if (! $user) {
            $this->error('Akun dengan alamat email tersebut tidak ditemukan.');

            return self::FAILURE;
        }

        $user->forceFill([
            'role' => 'admin',
            'is_active' => true,
        ])->save();

        $this->info("{$user->email} sekarang memiliki peran admin.");

        return self::SUCCESS;
    }
}
