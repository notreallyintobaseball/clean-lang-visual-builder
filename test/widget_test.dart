import 'package:flutter_test/flutter_test.dart';

import 'package:clean_print/main.dart';

void main() {
  testWidgets('shows editor and diagram', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Color'), findsWidgets);
    expect(find.text('Car'), findsOneWidget);
    expect(find.text('Customer Wants To Buy A New Car'), findsOneWidget);
  });
}
