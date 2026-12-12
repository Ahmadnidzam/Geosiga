<x-layouts.panel title="Warga terdampak">
    <p class="eyebrow">{{ $region->name }}</p>
    <h1 class="display text-4xl lg:text-6xl mt-1">Warga terdampak</h1>

    <div class="mt-6 sheet border-l-4 !border-l-accent p-5 max-w-3xl">
        <p class="font-bold">Data pribadi, dilindungi UU PDP No. 27/2022.</p>
        <p class="mt-1 text-ink-soft">Hanya warga yang menyetujui berbagi nama dan nomor HP dengan pemda/BPBD setempat. Setiap pembukaan halaman ini dicatat atas nama akun Anda. Gunakan hanya untuk menjangkau warga dalam keadaan darurat; jangan disalin, dicetak, atau dibagikan.</p>
    </div>

    @if (! $threats)
        <section class="mt-8 sheet p-10 text-center">
            <h2 class="text-2xl">Wilayah sedang tidak terdampak</h2>
            <p class="mt-2 text-ink-soft max-w-lg mx-auto">Data warga perorangan hanya terbuka saat ada peringatan tingkat 2 ke atas untuk {{ $region->name }}. Statistik agregat tetap ada di Ringkasan.</p>
        </section>
    @else
        <section aria-labelledby="why-h" class="mt-6">
            <h2 id="why-h" class="eyebrow">Alasan terbuka</h2>
            <ul class="mt-2 list-disc pl-5">@foreach ($threats as $t) <li>{{ $t }}</li> @endforeach</ul>
            <x-source-note class="mt-2" />
        </section>

        <section aria-labelledby="map-h" class="mt-6 sheet p-6 no-print">
            <h2 id="map-h" class="text-2xl">Sebaran</h2>
            <p class="text-sm text-ink-soft mt-1 flex flex-wrap items-center gap-x-2"><span class="inline-block size-3 rounded-full bg-danger align-middle"></span> minta bantuan · <span class="inline-block size-3 rounded-full bg-slate align-middle"></span> warga lain</p>
            <div class="map mt-4" role="img" aria-label="Peta {{ $residents->count() }} warga; daftar lengkap ada di tabel di bawah"
                 data-map='@json(['boundary' => $region->boundary, 'points' => $points])'></div>
        </section>

        <div class="mt-6 sheet overflow-x-auto no-print">
            <table class="table-ledger">
                <caption class="text-left px-5 pt-5 pb-2 font-bold">{{ $residents->count() }} warga, yang minta bantuan di atas</caption>
                <thead><tr><th scope="col">Nama</th><th scope="col">Nomor HP</th><th scope="col">Lokasi terakhir</th><th scope="col">Bantuan</th></tr></thead>
                <tbody>
                    @forelse ($residents as $d)
                        @php $help = $d->helpRequests->first(); @endphp
                        <tr @class(['bg-danger-wash' => $help])>
                            <td class="font-bold max-sm:!text-lg">{{ $d->name ?? 'Tanpa nama' }}</td>
                            <td class="data" data-label="Nomor HP">@if ($d->phone) <a href="tel:{{ $d->phone }}" class="text-accent underline underline-offset-4">{{ $d->phone }}</a> @else <span class="text-ink-soft">Belum terverifikasi</span> @endif</td>
                            <td class="data text-sm" data-label="Lokasi terakhir"><div>{{ number_format($d->latitude, 5) }}, {{ number_format($d->longitude, 5) }}<br>
                                <span class="text-ink-soft">{{ $d->location_at?->timezone('Asia/Jakarta')->format('d/m H.i') ?? '—' }}</span></div></td>
                            <td data-label="Bantuan"><div>
                                @if ($help)
                                    <p class="font-bold text-danger">Minta bantuan</p>
                                    <p class="data text-sm">{{ $help->created_at->timezone('Asia/Jakarta')->format('d/m H.i') }} WIB</p>
                                    <form method="POST" action="{{ route('pemda.help.resolve', $help) }}" class="mt-2" data-confirm="Tandai permintaan bantuan {{ $d->name ?? 'warga ini' }} sudah ditangani?">
                                        @csrf <button class="btn-quiet">Tandai ditangani</button>
                                    </form>
                                @else — @endif
                            </div></td>
                        </tr>
                    @empty
                        <tr><td colspan="4" class="py-10 text-center text-ink-soft">Belum ada warga di wilayah ini yang menyetujui berbagi data.</td></tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    @endif
</x-layouts.panel>
