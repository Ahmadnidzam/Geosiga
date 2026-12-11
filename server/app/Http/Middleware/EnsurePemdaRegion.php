<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

// Every pemda page is scoped to the account's region; accounts without one (e.g. admin) see nothing here.
class EnsurePemdaRegion
{
    public function handle(Request $request, Closure $next): Response
    {
        abort_if($request->user()?->region === null, 403, 'Akun ini belum terhubung ke wilayah pemda.');

        return $next($request);
    }
}
