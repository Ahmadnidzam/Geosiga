import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'offline_model.dart';

/// Status and download control for the offline AI (MB-06), shared by the
/// assistant and the offline-package page. The download keeps running when
/// the card is closed.
class OfflineModelCard extends StatefulWidget {
  const OfflineModelCard({super.key});

  @override
  State<OfflineModelCard> createState() => _OfflineModelCardState();
}

class _OfflineModelCardState extends State<OfflineModelCard> {
  final _m = OfflineModel.instance;
  bool? _supported;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final supported = await _m.supported;
    final ready = supported && await _m.downloaded;
    if (mounted) {
      setState(() {
        _supported = supported;
        _ready = ready;
      });
    }
  }

  Future<void> _download() async {
    try {
      await _m.download();
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unduhan gagal: $e')));
      }
    }
    await _check();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ValueListenableBuilder(
      valueListenable: _m.progress,
      builder: (context, p, _) {
        final String text;
        Widget? action;
        if (!OfflineModel.enabled) {
          text =
              'AI luring tidak dipasang di build pengembangan ini. Asisten tetap menjawab dari data tersimpan.';
        } else if (_supported == null) {
          text = 'Memeriksa AI luring...';
        } else if (_supported == false) {
          text =
              'AI luring tidak dipakai di HP ini (memori kurang dari 6 GB). Asisten tetap menjawab dari data tersimpan.';
        } else if (p != null) {
          text = 'Mengunduh AI luring... ${(p * 100).toStringAsFixed(0)}%';
          action = LinearProgressIndicator(value: p);
        } else if (_ready) {
          text =
              'AI luring siap (Qwen3.5-2B, Apache-2.0). AI hanya memahami pertanyaan; jawaban tetap dari data tersimpan.';
          action = TextButton(
            onPressed: () async {
              await _m.delete();
              await _check();
            },
            child: const Text('Hapus model (bebaskan 1,2 GB)'),
          );
        } else {
          text =
              'Opsional: unduh AI luring (1,2 GB) agar pertanyaan bebas lebih dipahami saat tanpa sinyal. Gunakan Wi-Fi.';
          action = OutlinedButton.icon(
            onPressed: _download,
            icon: const Icon(Icons.download),
            label: const Text('Unduh lewat Wi-Fi'),
          );
        }
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.memory, color: Palette.brandDark),
                    const SizedBox(width: 8),
                    Text('AI luring', style: t.titleMedium),
                  ],
                ),
                const SizedBox(height: 6),
                Semantics(
                  liveRegion: true,
                  child: Text(text, style: t.bodyMedium),
                ),
                if (action != null) ...[const SizedBox(height: 8), action],
              ],
            ),
          ),
        );
      },
    );
  }
}
