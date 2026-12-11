<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\Storage;

class EducationMaterial extends Model
{
    /** Upload rules (Ketentuan Teknis 7.1): allowed types and max size in KB. */
    public const FILE_RULES = ['nullable', 'file', 'mimes:pdf,jpg,jpeg,png,webp', 'max:5120'];

    protected $guarded = ['id'];

    protected $hidden = ['file_path', 'user_id'];

    public function region(): BelongsTo
    {
        return $this->belongsTo(Region::class);
    }

    protected static function booted(): void
    {
        static::deleting(fn (self $m) => $m->file_path && Storage::disk('local')->delete($m->file_path));
    }
}
