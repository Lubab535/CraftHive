<?php

namespace App\Notifications;

use Illuminate\Notifications\Notification;

class ActivityNotification extends Notification
{
    public function __construct(
        public string $activity,
        public string $message,
        public array $metadata = [],
    ) {}

    public function via(object $notifiable): array
    {
        return ['database'];
    }

    public function toDatabase(object $notifiable): array
    {
        return [
            'activity' => $this->activity,
            'message' => $this->message,
            'metadata' => $this->metadata,
        ];
    }
}
