import 'package:flutter/material.dart';

import '../../core/open_link.dart';
import '../../core/theme.dart';

/// Full-screen red alarm for the highest tier (UI-02), shown before the
/// checklist. Text is the official status verbatim and the first stored
/// steps; nothing is added. The siren pulses at 1 Hz as a visual alarm for
/// deaf users, unless the phone asks to reduce motion.
class EmergencyView extends StatefulWidget {
  const EmergencyView({
    super.key,
    required this.alert,
    required this.steps,
    required this.simulation,
    required this.footer,
    required this.onAcknowledge,
  });

  final Map<String, dynamic> alert;
  final List<String> steps;
  final bool simulation;
  final String footer;
  final VoidCallback onAcknowledge;

  @override
  State<EmergencyView> createState() => _EmergencyViewState();
}

class _EmergencyViewState extends State<EmergencyView>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _pulse.stop();
    } else {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final a = widget.alert;
    final official = a['official_level'];
    const white = Colors.white;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.danger, Color(0xFF7A1410)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              if (widget.simulation)
                Text(
                  'SIMULASI · BUKAN PERINGATAN SUNGGUHAN',
                  textAlign: TextAlign.center,
                  style: t.titleMedium?.copyWith(color: white),
                ),
              Center(
                child: ScaleTransition(
                  scale: Tween(begin: 1.0, end: 1.12).animate(_pulse),
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: white.withValues(alpha: 0.15),
                      border: Border.all(
                        color: white.withValues(alpha: 0.4),
                        width: 3,
                      ),
                    ),
                    child: const Icon(Icons.campaign, size: 64, color: white),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                header: true,
                child: Column(
                  children: [
                    Text(
                      'PERINGATAN DARURAT',
                      textAlign: TextAlign.center,
                      style: t.titleLarge?.copyWith(
                        color: white,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Official status exactly as published (8.2-8.3).
                    Text(
                      '${official ?? a['title']}',
                      textAlign: TextAlign.center,
                      style: t.headlineMedium?.copyWith(
                        color: white,
                        fontSize: 36,
                      ),
                    ),
                    if (official != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${a['title']}',
                        textAlign: TextAlign.center,
                        style: t.titleMedium?.copyWith(color: white),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Langkah Cepat:', style: t.titleLarge),
                    const SizedBox(height: 6),
                    if (widget.steps.isEmpty)
                      Text(
                        'Ikuti arahan petugas dan BPBD setempat.',
                        style: t.bodyLarge,
                      ),
                    for (final (i, s) in widget.steps.take(3).indexed)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: Palette.danger,
                              foregroundColor: white,
                              child: Text('${i + 1}'),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(s, style: t.bodyLarge)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: white,
                  foregroundColor: Palette.danger,
                  minimumSize: const Size.fromHeight(60),
                  shape: const StadiumBorder(),
                ),
                onPressed: widget.onAcknowledge,
                icon: const Icon(Icons.check_circle),
                label: const Text('Saya Mengerti'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: white,
                  side: const BorderSide(color: white),
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => openLink(context, 'tel:112'),
                icon: const Icon(Icons.call),
                label: const Text('Telepon 112'),
              ),
              const SizedBox(height: 16),
              Text(
                widget.footer,
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(color: white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
