import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('App shows the finance dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const KeuanganApp());
    await tester.pump();

    expect(find.text('Keuanganku'), findsOneWidget);
  });
}
