import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geosiga/core/a11y.dart';
import 'package:geosiga/core/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('accessibility options are stored and read back', () async {
    SharedPreferences.setMockInitialValues({});
    await A11y.setFlag(A11y.highContrast, true);
    await A11y.setRate(A11y.slowRate);
    A11y.highContrast.value = false;
    A11y.speechRate.value = A11y.normalRate;

    await A11y.load();
    expect(A11y.highContrast.value, isTrue);
    expect(A11y.boldText.value, isFalse);
    expect(A11y.speechRate.value, A11y.slowRate);
  });

  test('theme follows contrast and touch-size options', () {
    final plain = geosigaTheme();
    final strong = geosigaTheme(highContrast: true, bigTargets: true);
    expect(plain.appBarTheme.backgroundColor, Palette.brand);
    expect(strong.appBarTheme.backgroundColor, Colors.black);
    expect(strong.textTheme.bodySmall?.color, Colors.black);
    expect(strong.visualDensity.vertical, greaterThan(0));
  });
}
