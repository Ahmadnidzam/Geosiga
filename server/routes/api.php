<?php

use App\Http\Controllers\Api\AssistantController;
use App\Http\Controllers\Api\DeviceController;
use App\Http\Controllers\Api\EducationController;
use App\Http\Controllers\Api\HazardController;
use App\Http\Controllers\Api\HealthController;
use App\Http\Controllers\Api\RegionController;
use App\Http\Middleware\AuthenticateDevice;
use Illuminate\Support\Facades\Route;

Route::get('/health', HealthController::class);

Route::controller(HazardController::class)->middleware('throttle:60,1')->group(function () {
    Route::get('/status', 'status');
    Route::get('/alerts', 'alerts');
    Route::get('/news', 'news');
    Route::get('/guidance', 'guidance');
    Route::get('/alerts/{alert}/guidance', 'alertGuidance');
});

// Citizen devices (BE-12, BE-13). Personal data only after explicit consent.
Route::post('/devices', [DeviceController::class, 'register'])->middleware('throttle:10,1');
Route::middleware([AuthenticateDevice::class, 'throttle:30,1'])->prefix('devices/me')->controller(DeviceController::class)->group(function () {
    Route::patch('/', 'update');
    Route::delete('/', 'destroy');
    Route::post('/phone', 'startPhone');
    Route::post('/phone/verify', 'verifyPhone');
    Route::post('/help', 'help');
});

// Education materials from pemda (BE-09).
Route::controller(EducationController::class)->middleware('throttle:60,1')->prefix('education')->group(function () {
    Route::get('/', 'index');
    Route::get('/{material}', 'show');
    Route::get('/{material}/file', 'file');
});

// Regions with assembly points and local guides (BE-08; used by MB-05, MB-11, MB-12).
Route::middleware('throttle:60,1')->group(function () {
    Route::get('/regions', [RegionController::class, 'index']);
    Route::get('/regions/{region:slug}', [RegionController::class, 'show']);
});

// Online assistant (BE-14): z.ai over official data only; tight limit keeps AI cost and load low.
Route::post('/assistant/ask', [AssistantController::class, 'ask'])->middleware('throttle:10,1');
