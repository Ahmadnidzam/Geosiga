import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Accessibility preferences (MB-07, UI-05), stored on the phone. They help
/// everyday use of the app, not only during an emergency.
class A11y {
  A11y._();

  static final largeText = ValueNotifier<bool>(false);
  static final autoRead = ValueNotifier<bool>(false);
  static final highContrast = ValueNotifier<bool>(false);
  static final bigTargets = ValueNotifier<bool>(false);
  static final boldText = ValueNotifier<bool>(false);
  static final reduceMotion = ValueNotifier<bool>(false);
  static final haptics = ValueNotifier<bool>(false);
  static final readAssistant = ValueNotifier<bool>(false);

  /// flutter_tts rate; 0.45 was the app's fixed rate before UI-05.
  static final speechRate = ValueNotifier<double>(normalRate);
  static const slowRate = 0.3, normalRate = 0.45, fastRate = 0.6;

  static final _flags = {
    'a11y_large_text': largeText,
    'a11y_auto_read': autoRead,
    'a11y_high_contrast': highContrast,
    'a11y_big_targets': bigTargets,
    'a11y_bold_text': boldText,
    'a11y_reduce_motion': reduceMotion,
    'a11y_haptics': haptics,
    'a11y_read_assistant': readAssistant,
  };

  /// Fires when any preference changes, to rebuild the app theme.
  static final all = Listenable.merge([..._flags.values, speechRate]);

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    for (final e in _flags.entries) {
      e.value.value = p.getBool(e.key) ?? false;
    }
    speechRate.value = p.getDouble('a11y_speech_rate') ?? normalRate;
  }

  static Future<void> setFlag(ValueNotifier<bool> flag, bool on) async {
    flag.value = on;
    final key = _flags.entries.firstWhere((e) => e.value == flag).key;
    await (await SharedPreferences.getInstance()).setBool(key, on);
  }

  static Future<void> setRate(double rate) async {
    speechRate.value = rate;
    await (await SharedPreferences.getInstance()).setDouble(
      'a11y_speech_rate',
      rate,
    );
  }
}
