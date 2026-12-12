<?php

use App\Http\Controllers\Api\AreaController;
use App\Http\Controllers\Api\AssistantController;
use App\Http\Controllers\Api\DeviceController;
use App\Http\Controllers\Api\EducationController;
use App\Http\Controllers\Api\HazardController;
use App\Http\Controllers\Api\HazardMapController;
use App\Http\Controllers\Api\HealthController;
use App\Http\Controllers\Api\RegionController;
use App\Http\Middleware\AuthenticateDevice;
use Illuminate\Support\Facades\Route;

// Each throttle has its own prefix: without it Laravel shares one counter (domain + IP) across all routes (BE-16).

Route::get('/health', HealthController::class);

Route::controller(HazardController::class)->middleware('throttle:60,1,hazard')->group(function () {
    Route::get('/status', 'status');
    Route::get('/alerts', 'alerts');
    Route::get('/map', 'map');
    Route::get('/news', 'news');
    Route::get('/guidance', 'guidance');
    Route::get('/alerts/{alert}/guidance', 'alertGuidance');
});

// Citizen devices (BE-12, BE-13). Personal data only after explicit consent.
Route::post('/devices', [DeviceController::class, 'register'])->middleware('throttle:10,1,register');
Route::middleware([AuthenticateDevice::class, 'throttle:30,1,device'])->prefix('devices/me')->controller(DeviceController::class)->group(function () {
    Route::patch('/', 'update');
    Route::delete('/', 'destroy');
    Route::post('/phone', 'startPhone');
    Route::post('/phone/verify', 'verifyPhone');
    Route::post('/help', 'help');
});

// Education materials from pemda (BE-09).
Route::controller(EducationController::class)->middleware('throttle:60,1,education')->prefix('education')->group(function () {
    Route::get('/', 'index');
    Route::get('/{material}', 'show');
    Route::get('/{material}/file', 'file');
});

// Regions with assembly points and local guides (BE-08; used by MB-05, MB-11, MB-12).
Route::middleware('throttle:60,1,regions')->group(function () {
    Route::get('/regions', [RegionController::class, 'index']);
    Route::get('/regions/{region:slug}', [RegionController::class, 'show']);
    // Cached PVMBG hazard map tiles (BE-15); keys come from config, coordinates are integers.
    Route::get('/regions/{region:slug}/hazard-map', [HazardMapController::class, 'show']);
    Route::get('/hazard-map', [HazardMapController::class, 'national']);
    Route::get('/area', [AreaController::class, 'show']);
});

// Online assistant (BE-14): z.ai over official data only; tight limit keeps AI cost and load low.
Route::post('/assistant/ask', [AssistantController::class, 'ask'])->middleware('throttle:10,1,assistant');

// Tile files for the evacuation package; many per download, so a looser limit.
Route::middleware('throttle:600,1,tiles')->controller(HazardMapController::class)->group(function () {
    Route::get('/hazard-map/{key}/{z}/{x}/{y}.png', 'tile')->whereIn('key', array_keys(config('geosiga.hazard_map.layers')))
        ->whereNumber(['z', 'x', 'y']);
    // National online map: fetched from PVMBG on first view, with the server's own quota.
    Route::get('/hazard-live/{key}/{z}/{x}/{y}.png', 'liveTile')->whereIn('key', array_keys(config('geosiga.hazard_map.layers')))
        ->whereNumber(['z', 'x', 'y']);
    Route::get('/hazard-live/{key}/legend.png', 'liveLegend')->whereIn('key', array_keys(config('geosiga.hazard_map.layers')));
    Route::get('/area/{key}/{file}.bin', [AreaController::class, 'file'])
        ->where('key', '-?\d+\.\d{2}_\d+\.\d{2}')->whereIn('file', ['base', 'graph']);
    Route::get('/hazard-map/{key}/legend.png', 'legend')->whereIn('key', array_keys(config('geosiga.hazard_map.layers')));
});
