import 'package:flutter_test/flutter_test.dart';

import 'package:geosiga/main.dart';

void main() {
  testWidgets('app starts and shows GEOSIGA', (WidgetTester tester) async {
    await tester.pumpWidget(const GeosigaApp());

    expect(find.text('GEOSIGA'), findsOneWidget);
  });
}
