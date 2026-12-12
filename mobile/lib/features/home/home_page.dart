import 'package:flutter/material.dart';

import '../../core/live_data.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../drill/drill_page.dart';
import '../education/education_page.dart';
import '../volcano/volcano_page.dart';
import 'highlights.dart';
import 'nearby_card.dart';

/// The tabs of the shell, in order; home shortcuts jump to them.
enum AppTab { home, map, evacuation, news, alerts }

/// Home (MB-02, UI-07): what official alerts say about the user's
/// surroundings, what to do when affected, shortcuts, news and education.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.live,
    required this.onTab,
    required this.onAlert,
    this.menu,
  });

  final LiveData live;
  final ValueChanged<AppTab> onTab;
  final ValueChanged<Map<String, dynamic>> onAlert;

  /// Top-right menu (settings, SOS) from the shell (UI-04).
  final Widget Function(Future<String> Function() readText)? menu;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _highlights = GlobalKey<HomeHighlightsState>();

  LiveData get live => widget.live;

  Future<void> _refresh() => Future.wait([
    live.refresh(),
    live.locate(),
    ?_highlights.currentState?.reload(),
  ]);

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Row(
          children: [
            // White mark: the full logo is orange and vanishes on the orange bar.
            Image.asset(
              'assets/brand/logo-mark-white.png',
              width: 34,
              height: 34,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 10),
            const Flexible(child: Text('GeoSiga', softWrap: false)),
          ],
        ),
        actions: [?widget.menu?.call(() async => _readText())],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListenableBuilder(
          listenable: live,
          builder: (context, _) => ListView(
            // Room for the floating assistant under the last card.
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              Appear(
                child: NearbyCard(live: live, onOpen: widget.onAlert),
              ),
              // Only while a disaster affects the user (UI-07).
              if (live.threat != null) _todo(live.threat!),
              const SizedBox(height: 16),
              Appear(key: const ValueKey('grid'), order: 2, child: _grid()),
              Appear(
                key: const ValueKey('highlights'),
                order: 3,
                child: HomeHighlights(
                  key: _highlights,
                  api: live.api,
                  onAllNews: () => widget.onTab(AppTab.news),
                  onAllEducation: () => _open(EducationPage(api: live.api)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _todo(Map<String, dynamic> alert) {
    final t = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      color: Palette.dangerWash,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Apa yang harus saya lakukan?', style: t.titleLarge),
            const SizedBox(height: 4),
            Text('Ikuti langkah untuk ${alert['title']}', style: t.bodyMedium),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Palette.danger),
              onPressed: () => widget.onTab(AppTab.evacuation),
              icon: const Icon(Icons.directions_run),
              label: const Text('Buka langkah dan rute'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid() {
    final tiles = [
      _Shortcut(
        Icons.map_outlined,
        'Peta Risiko',
        () => widget.onTab(AppTab.map),
      ),
      _Shortcut(
        Icons.directions_run,
        'Jalur Evakuasi',
        () => widget.onTab(AppTab.evacuation),
      ),
      _Shortcut(
        Icons.volcano_outlined,
        'Gunung Api',
        () => _open(VolcanoPage(live: live)),
      ),
      _Shortcut(
        Icons.notifications_active_outlined,
        'Waspada',
        () => widget.onTab(AppTab.alerts),
        badge: live.active.length,
      ),
      _Shortcut(
        Icons.menu_book_outlined,
        'Edukasi',
        () => _open(EducationPage(api: live.api)),
      ),
      _Shortcut(
        Icons.school_outlined,
        'Simulasi',
        () => _open(DrillPage(api: live.api)),
      ),
      _Shortcut(
        Icons.campaign_outlined,
        'Berita',
        () => widget.onTab(AppTab.news),
      ),
    ];
    // Four per row; three when large text would not fit.
    final per = MediaQuery.textScalerOf(context).scale(1) > 1.2 ? 3 : 4;
    return LayoutBuilder(
      builder: (context, box) {
        // Floored so rounding never pushes the last tile to the next row.
        final width = ((box.maxWidth - 10 * (per - 1)) / per).floorToDouble();
        return Wrap(
          spacing: 10,
          runSpacing: 14,
          alignment: WrapAlignment.center,
          children: [for (final s in tiles) SizedBox(width: width, child: s)],
        );
      },
    );
  }

  /// Main content for "Bacakan halaman" (UI-05).
  String _readText() => [
    switch (live.nearby) {
      NearbyState.safe => 'Aman. Tidak ada peringatan bencana di sekitar Anda.',
      NearbyState.threat || NearbyState.notice =>
        'Peringatan di sekitar Anda: ${live.mine.take(3).map((a) => a['title']).join('. ')}.',
      _ => 'Keadaan di sekitar Anda belum bisa dipastikan.',
    },
    if (live.alerts != null)
      'Ada ${live.active.length} peringatan aktif di Indonesia.',
    'Diperbarui ${live.updated}.',
    if (live.notCurrent) 'Data tidak terkini.',
    'Sumber: MAGMA Indonesia, PVMBG, dan BMKG. GEOSIGA bukan kanal peringatan resmi.',
  ].join(' ');
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.icon, this.label, this.onTap, {this.badge = 0});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: onTap,
    child: Column(
      children: [
        Badge.count(
          count: badge,
          isLabelVisible: badge > 0,
          backgroundColor: Palette.danger,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Palette.sheet,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Palette.rule),
            ),
            child: Icon(icon, size: 30, color: Palette.brand),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Palette.ink, height: 1.2),
        ),
      ],
    ),
  );
}
