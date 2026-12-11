<?php

namespace App\Http\Middleware;

use App\Models\Device;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

// Citizen devices authenticate with the random token issued at consent; only its hash is stored.
class AuthenticateDevice
{
    public function handle(Request $request, Closure $next): Response
    {
        $token = $request->bearerToken();
        $device = $token ? Device::firstWhere('token_hash', Device::hashToken($token)) : null;
        if ($device === null) {
            return response()->json(['message' => 'Perangkat tidak dikenal.'], 401);
        }

        $request->attributes->set('device', $device);

        return $next($request);
    }
}
