// test/widget_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:truckload/main.dart';

void main() {
  testWidgets('App launches with RoleSelectionScreen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const TruckLoadApp());
    await tester.pumpAndSettle();

    expect(find.text('YükBul'), findsOneWidget);
    expect(find.text('Rolünü seç'), findsOneWidget);
    expect(find.text('Taşıyıcıyım'), findsOneWidget);
  });
}
