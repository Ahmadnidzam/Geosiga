import 'package:flutter/material.dart';

import 'live_data.dart';
import 'theme.dart';

/// Small dot beside the menu (UI-08): green online, grey offline, red when
/// online but data does not come in. Tapping tells the state and the time.
class LinkDot extends StatelessWidget {
  const LinkDot({super.key, required this.live});

  final LiveData live;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: live,
    builder: (context, _) => IconButton(
      // Read aloud too, so colour is never the only sign.
      tooltip: switch (live.link) {
        LinkState.online => 'Status data: online',
        LinkState.offline => 'Status data: offline',
        LinkState.trouble => 'Status data: ada data yang belum masuk',
      },
      onPressed: () => ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(live.linkText))),
      icon: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: switch (live.link) {
            LinkState.online => const Color(0xFF2E9E44),
            LinkState.offline => const Color(0xFF8A8A8A),
            LinkState.trouble => const Color(0xFFD0021B),
          },
          // White ring: the bar is orange, close to red and green in tone.
          border: Border.all(color: Colors.white, width: 2.5),
        ),
      ),
    ),
  );
}

/// The one source line of a screen (Technical Provisions 8.1).
class SourceStrip extends StatelessWidget {
  const SourceStrip({super.key, required this.live});

  final LiveData live;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: live,
    builder: (context, _) => Container(
      width: double.infinity,
      color: Palette.sheet,
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 2),
      child: Text(
        live.sourceLine,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(fontSize: 11, height: 1.25),
      ),
    ),
  );
}
