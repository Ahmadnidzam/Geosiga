import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/hazard_kind.dart';
import '../../core/live_data.dart';
import '../../core/theme.dart';

/// Top panel of the home page (UI-07): what official alerts say about the
/// user's surroundings. "Aman" needs fresh data and a known position.
class NearbyCard extends StatelessWidget {
  const NearbyCard({super.key, required this.live, required this.onOpen});

  final LiveData live;
  final ValueChanged<Map<String, dynamic>> onOpen;

  static const heroAsset = 'assets/brand/home-hero.jpg';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final state = live.nearby;
    final alert = live.threat ?? live.mine.firstOrNull;
    final level = ((alert?['tier'] as num?)?.toInt() ?? 1).clamp(1, 3) + 1;
    final (color, icon, title, detail) = switch (state) {
      NearbyState.locating => (
        Palette.inkSoft,
        Icons.my_location,
        'Memeriksa sekitar Anda',
        'Mencocokkan lokasi Anda dengan peringatan resmi.',
      ),
      NearbyState.unavailable => (
        Palette.inkSoft,
        Icons.location_off_outlined,
        'Keadaan sekitar belum diketahui',
        live.failed
            ? 'Data tidak tersedia. Periksa koneksi lalu tarik ke bawah untuk mencoba lagi.'
            : 'Nyalakan GPS dan izinkan lokasi agar peringatan di sekitar Anda terlihat.',
      ),
      NearbyState.notCurrent => (
        Palette.inkSoft,
        Icons.history,
        'Keadaan sekitar belum bisa dipastikan',
        'Data resmi terakhir sudah tidak terkini. Pantau kanal resmi dan arahan petugas.',
      ),
      NearbyState.safe => (
        Palette.level[1]!,
        Icons.verified_user,
        'Aman',
        'Tidak ada peringatan bencana di sekitar Anda.',
      ),
      NearbyState.notice => (
        Palette.level[level]!,
        HazardKind.of(alert?['kind']).icon,
        'Perhatian di sekitar Anda',
        '${alert?['title']}',
      ),
      NearbyState.threat => (
        Palette.level[level]!,
        HazardKind.of(alert?['kind']).icon,
        'Bencana di sekitar Anda',
        '${alert?['title']}',
      ),
    };
    final fg = alert == null ? Colors.white : Palette.onLevel(level);
    final others = live.mine.length - 1;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alert == null ? null : () => onOpen(alert),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedContainer(
              duration: MediaQuery.of(context).disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 400),
              color: color,
              padding: const EdgeInsets.all(18),
              child: Semantics(
                liveRegion: true,
                child: Row(
                  children: [
                    _Pulse(
                      color: fg,
                      child: Icon(icon, size: 34, color: color),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: t.headlineSmall?.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            detail,
                            style: t.bodyLarge?.copyWith(
                              color: fg,
                              height: 1.35,
                            ),
                          ),
                          if (others > 0)
                            Text(
                              '+$others peringatan lain di sekitar Anda',
                              style: t.bodyMedium?.copyWith(
                                color: fg,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (alert != null) Icon(Icons.chevron_right, color: fg),
                  ],
                ),
              ),
            ),
            Image.asset(
              heroAsset,
              height: 110,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Text(
                [
                  'Diperbarui ${live.updated}${live.notCurrent ? ' · TIDAK TERKINI' : ''}'
                      '${live.session.pointAt == null ? '' : ' · lokasi dicek ${fmtTime(live.session.pointAt)}'}',
                  'Sumber: MAGMA Indonesia, PVMBG; BMKG · bukan kanal peringatan resmi',
                ].join('\n'),
                style: t.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icon disc with a ring spreading from it three times on arrival, then
/// still; no motion at all when the user reduces it.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _played = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_played || MediaQuery.of(context).disableAnimations) return;
    _played = true;
    _c.repeat(count: 3);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, child) => CustomPaint(
      painter: _Ring(_c.isAnimating ? _c.value : 0, widget.color),
      child: child,
    ),
    child: CircleAvatar(
      radius: 30,
      backgroundColor: widget.color,
      child: widget.child,
    ),
  );
}

class _Ring extends CustomPainter {
  _Ring(this.progress, this.color);

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0) return;
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width / 2 + 16 * progress,
      Paint()..color = color.withValues(alpha: 0.45 * (1 - progress)),
    );
  }

  @override
  bool shouldRepaint(_Ring old) =>
      old.progress != progress || old.color != color;
}
