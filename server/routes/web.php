<?php

use App\Http\Controllers\LandingController;
use App\Http\Controllers\Pemda;
use App\Http\Middleware\EnsurePemdaRegion;
use Illuminate\Support\Facades\Route;

Route::get('/', [LandingController::class, 'index'])->name('landing');
Route::get('/unduh', [LandingController::class, 'download'])->name('download');

// Pemda/BPBD pages (AD-01, AD-02). No public registration: accounts come from `geosiga:user`.
Route::middleware('guest')->group(function () {
    Route::get('/masuk', [Pemda\SessionController::class, 'create'])->name('login');
    Route::post('/masuk', [Pemda\SessionController::class, 'store'])->middleware('throttle:20,1');
});

Route::middleware('auth')->group(function () {
    Route::post('/keluar', [Pemda\SessionController::class, 'destroy'])->name('logout');

    Route::middleware(EnsurePemdaRegion::class)->prefix('pemda')->name('pemda.')->group(function () {
        Route::get('/', Pemda\DashboardController::class)->name('dashboard');
        Route::resource('titik-kumpul', Pemda\AssemblyPointController::class)->except('show')
            ->names('assembly')->parameters(['titik-kumpul' => 'assembly']);
        Route::resource('panduan', Pemda\LocalGuideController::class)->except('show')
            ->names('guides')->parameters(['panduan' => 'guide']);
        Route::resource('edukasi', Pemda\EducationController::class)->except('show')
            ->names('education')->parameters(['edukasi' => 'education']);
        Route::get('/warga', [Pemda\ResidentController::class, 'index'])->name('residents');
        Route::post('/bantuan/{help}/selesai', [Pemda\ResidentController::class, 'resolve'])->name('help.resolve');
    });
});
