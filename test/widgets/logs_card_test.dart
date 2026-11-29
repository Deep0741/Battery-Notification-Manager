import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:battery_notification_manager/providers/log_provider.dart';
import 'package:battery_notification_manager/widgets/logs_card.dart';
import '../helpers/mocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeStorageService fakeStorage;
  late LogProvider logProvider;

  setUp(() {
    fakeStorage = FakeStorageService();
    logProvider = LogProvider(fakeStorage);
  });

  Widget buildTestWidget() {
    return ChangeNotifierProvider.value(
      value: logProvider,
      child: const MaterialApp(
        home: Scaffold(
          body: LogsCard(),
        ),
      ),
    );
  }

  group('LogsCard widget tests', () {
    testWidgets('displays empty placeholder when no logs', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Recent Event Logs (0)'), findsOneWidget);
      expect(find.text('No logs recorded yet.'), findsOneWidget);
      expect(find.text('Clear'), findsNothing);
    });

    testWidgets('displays logs and clears them on clear button tap', (tester) async {
      await logProvider.addLog('Battery reached 90%', 'info');
      await logProvider.addLog('Charger disconnected', 'warning');

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Recent Event Logs (2)'), findsOneWidget);
      expect(find.text('Charger disconnected'), findsOneWidget);
      expect(find.text('Battery reached 90%'), findsOneWidget);
      expect(find.text('Clear'), findsOneWidget);

      // Tap clear to open confirmation dialog
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Clear Event Logs?'), findsOneWidget);

      // Cancel keeps logs intact
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Recent Event Logs (2)'), findsOneWidget);

      // Confirm clear removes logs
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Recent Event Logs (0)'), findsOneWidget);
      expect(find.text('No logs recorded yet.'), findsOneWidget);
    });
  });
}
