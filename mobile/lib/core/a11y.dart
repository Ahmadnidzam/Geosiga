import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Accessibility preferences (MB-07): larger text on top of the system
/// setting, and reading action steps aloud automatically for blind users.
class A11y {
  A11y._();

  static final largeText = ValueNotifier<bool>(false);
  static final autoRead = ValueNotifier<bool>(false);

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    largeText.value = p.getBool('a11y_large_text') ?? false;
    autoRead.value = p.getBool('a11y_auto_read') ?? false;
  }

  static Future<void> set({bool? large, bool? read}) async {
    final p = await SharedPreferences.getInstance();
    if (large != null) {
      largeText.value = large;
      await p.setBool('a11y_large_text', large);
    }
    if (read != null) {
      autoRead.value = read;
      await p.setBool('a11y_auto_read', read);
    }
  }
}
