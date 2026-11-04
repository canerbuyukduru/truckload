// test/widget_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:truckload/features/driver/presentation/driver_main_shell.dart';
import 'package:truckload/main.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('App launches directly into DriverMainShell guest mode', (WidgetTester tester) async {
    await tester.pumpWidget(const TruckLoadApp());
    await tester.pump();

    expect(find.byType(DriverMainShell), findsOneWidget);
    expect(find.text('İş arıyorum'), findsOneWidget);
    expect(find.text('Sohbet'), findsOneWidget);
    expect(find.text('İlanlar'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });
}
