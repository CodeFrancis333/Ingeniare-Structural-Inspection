import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:inspection_app/app/app.dart';

void main() {
  testWidgets('App loads projects screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: InspectionApp()));
    await tester.pumpAndSettle();

    expect(find.text('Projects'), findsOneWidget);
  });
}
