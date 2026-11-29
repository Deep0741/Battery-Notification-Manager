import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:battery_notification_manager/main.dart';
import 'package:battery_notification_manager/providers/battery_provider.dart';
import 'package:battery_notification_manager/providers/log_provider.dart';
import 'package:battery_notification_manager/providers/settings_provider.dart';
import 'helpers/mocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeBatteryService fakeBattery;
  late FakeNotificationService fakeNotification;
  late FakeSoundService fakeSound;
  late FakeTrayService fakeTray;
  late FakeStorageService fakeStorage;
  late FakeStartupService fakeStartup;
  late SettingsProvider settingsProvider;
  late LogProvider logProvider;
  late BatteryProvider batteryProvider;

  setUp(() {
    fakeBattery = FakeBatteryService();
    fakeNotification = FakeNotificationService();
    fakeSound = FakeSoundService();
    fakeTray = FakeTrayService();
    fakeStorage = FakeStorageService();
    fakeStartup = FakeStartupService();

    settingsProvider = SettingsProvider(fakeStorage, fakeStartup, fakeTray);
    logProvider = LogProvider(fakeStorage);
    batteryProvider = BatteryProvider(
      fakeBattery,
      fakeNotification,
      fakeSound,
      fakeTray,
      settingsProvider,
      logProvider,
    );
  });

  tearDown(() {
    fakeBattery.dispose();
  });

  testWidgets('App smoke test - launches and renders dashboard', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settingsProvider),
          ChangeNotifierProvider.value(value: logProvider),
          ChangeNotifierProvider.value(value: batteryProvider),
        ],
        child: const MyApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify app title header exists
    expect(find.text('Battery Notification Manager'), findsOneWidget);

    // Verify key sections exist
    expect(find.text('Battery Mode Selector'), findsOneWidget);
    expect(find.text('Application Settings'), findsOneWidget);
    expect(find.textContaining('Recent Event Logs'), findsOneWidget);

    batteryProvider.dispose();
  });

  testWidgets('App renders narrow responsive layout (<680px) without overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settingsProvider),
          ChangeNotifierProvider.value(value: logProvider),
          ChangeNotifierProvider.value(value: batteryProvider),
        ],
        child: const MyApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Battery Notification Manager'), findsOneWidget);
    expect(find.text('Battery Mode Selector'), findsOneWidget);
    expect(find.text('Application Settings'), findsOneWidget);
    expect(find.textContaining('Recent Event Logs'), findsOneWidget);

    batteryProvider.dispose();
  });
}
