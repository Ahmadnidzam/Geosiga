import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'a11y.dart';

/// Shared text-to-speech at the user's chosen rate (UI-05).
abstract final class Speech {
  static final _tts = FlutterTts();

  static Future<void> say(String text) async {
    await _tts.stop();
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(A11y.speechRate.value);
    await _tts.speak(text);
  }

  static Future<void> stop() => _tts.stop();
}

/// App-bar button that reads the page's main content aloud (UI-05), for
/// pages without the main menu, which has its own entry (UI-06).
class ReadPageButton extends StatelessWidget {
  const ReadPageButton({super.key, required this.text});

  /// Builds what to read when pressed, from the data on screen.
  final Future<String> Function() text;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Bacakan halaman',
    icon: const Icon(Icons.record_voice_over_outlined),
    onPressed: () async => Speech.say(await text()),
  );
}
