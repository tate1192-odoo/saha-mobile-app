import 'package:flutter_test/flutter_test.dart';

import 'package:saha_mobile_app/main.dart';

void main() {
  testWidgets('açılışta Saha başlığı görünür', (WidgetTester tester) async {
    await tester.pumpWidget(const SahaApp());

    expect(find.text('Saha'), findsWidgets);
    expect(find.text('Softteknik saha operasyon'), findsOneWidget);
  });
}
