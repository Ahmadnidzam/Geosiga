import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';

/// Privacy policy bundled with the app so it reads offline (DOC-03).
class PolicyPage extends StatelessWidget {
  const PolicyPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kebijakan Privasi')),
    body: const SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 40),
      child: PolicyText(),
    ),
  );
}

/// The policy itself, also shown in place in Pengaturan → Privasi (UI-06).
class PolicyText extends StatelessWidget {
  const PolicyText({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return FutureBuilder<String>(
      future: rootBundle.loadString('assets/kebijakan-privasi.md'),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final line in snap.data!.split('\n'))
              if (line.startsWith('# '))
                Text(line.substring(2), style: t.headlineMedium)
              else if (line.startsWith('## '))
                Padding(
                  padding: const EdgeInsets.only(top: 20, bottom: 4),
                  child: Semantics(
                    header: true,
                    child: Text(line.substring(3), style: t.titleLarge),
                  ),
                )
              else if (line.startsWith('- '))
                Padding(
                  padding: const EdgeInsets.only(left: 8, top: 2),
                  child: Text('•  ${line.substring(2)}', style: t.bodyLarge),
                )
              else if (line.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    line,
                    style: t.bodyLarge?.copyWith(color: Palette.ink),
                  ),
                ),
          ],
        );
      },
    );
  }
}
