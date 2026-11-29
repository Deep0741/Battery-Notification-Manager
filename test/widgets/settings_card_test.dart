import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:battery_notification_manager/providers/settings_provider.dart';
import 'package:battery_notification_manager/widgets/settings_card.dart';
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
          body: SingleChildScrollView(
            child: SettingsCard(),
          ),
        ),
      ),
    );
  }

  group('SettingsCard widget tests', () {
    testWidgets('renders all settings controls and titles', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Application Settings'), findsOneWidget);
      expect(find.text('Start with Windows'), findsOneWidget);
      expect(find.text('Enable Alert Sounds'), findsOneWidget);
      expect(find.text('High-Intensity Alert Sound'), findsOneWidget);
      expect(find.text('Test High-Intensity Alarm'), findsOneWidget);
      expect(find.text('Enable Toast Notifications'), findsOneWidget);
      expect(find.text('Flash System Tray Icon'), findsOneWidget);
      expect(find.text('Bring Window to Front on Warning'), findsOneWidget);
      expect(find.text('Custom Warning Delay'), findsOneWidget);
      expect(find.text('5 min'), findsOneWidget);
      expect(find.text('Exit Application'), findsOneWidget);
      expect(find.byType(Switch), findsNWidgets(6));
    });

    testWidgets('toggling switches updates settingsProvider', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final switches = find.byType(Switch);

      // Toggle 'Start with Windows' (first switch)
      expect(settingsProvider.startWithWindows, isFalse);
      await tester.tap(switches.at(0));
      await tester.pumpAndSettle();
      expect(settingsProvider.startWithWindows, isTrue);

      // Toggle 'Enable Alert Sounds' (second switch)
      expect(settingsProvider.enableSounds, isTrue);
      await tester.tap(switches.at(1));
      await tester.pumpAndSettle();
      expect(settingsProvider.enableSounds, isFalse);

      // Re-enable sounds
      await tester.tap(switches.at(1));
      await tester.pumpAndSettle();
      expect(settingsProvider.enableSounds, isTrue);

      // Toggle 'High-Intensity Alert Sound' (third switch)
      expect(settingsProvider.highIntensityAlert, isTrue);
      await tester.tap(switches.at(2));
      await tester.pumpAndSettle();
      expect(settingsProvider.highIntensityAlert, isFalse);
      expect(find.text('Test Warning Chime'), findsOneWidget);

      // Toggle 'Bring Window to Front on Warning' (sixth switch)
      expect(settingsProvider.bringToFrontOnWarning, isFalse);
      await tester.ensureVisible(switches.at(5));
      await tester.tap(switches.at(5));
      await tester.pumpAndSettle();
      expect(settingsProvider.bringToFrontOnWarning, isTrue);
    });

    testWidgets('tapping Exit Application shows confirmation dialog and Cancel dismisses it', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final exitButton = find.text('Exit Application');
      await tester.ensureVisible(exitButton);
      await tester.tap(exitButton);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Exit Application?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(fakeTray.isDestroyed, isFalse);
    });
  });
}
