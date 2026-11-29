import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:battery_notification_manager/models/battery_mode.dart';
import 'package:battery_notification_manager/providers/settings_provider.dart';
import 'package:battery_notification_manager/widgets/mode_selector_card.dart';
import '../helpers/mocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeStorageService fakeStorage;
  late FakeStartupService fakeStartup;
  late FakeTrayService fakeTray;
  late SettingsProvider settingsProvider;

  setUp(() {
    fakeStorage = FakeStorageService();
    fakeStartup = FakeStartupService();
    fakeTray = FakeTrayService();
    settingsProvider = SettingsProvider(fakeStorage, fakeStartup, fakeTray);
  });

  Widget buildTestWidget() {
    return ChangeNotifierProvider.value(
      value: settingsProvider,
      child: const MaterialApp(
        home: Scaffold(
          body: ModeSelectorCard(),
        ),
      ),
    );
  }

  group('ModeSelectorCard widget tests', () {
    testWidgets('renders all three modes', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Battery Health Mode'), findsOneWidget);
      expect(find.text('Balanced Mode'), findsOneWidget);
      expect(find.text('Performance Mode'), findsOneWidget);
    });

    testWidgets('tapping mode changes selected mode in settingsProvider', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(settingsProvider.selectedMode, BatteryHealthMode.balanced);

      // Tap on Performance Mode
      await tester.tap(find.text('Performance Mode'));
      await tester.pumpAndSettle();

      expect(settingsProvider.selectedMode, BatteryHealthMode.performance);

      // Tap on Battery Health Mode
      await tester.tap(find.text('Battery Health Mode'));
      await tester.pumpAndSettle();

      expect(settingsProvider.selectedMode, BatteryHealthMode.batteryHealth);
    });
  });
}
