import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:battery_notification_manager/providers/battery_provider.dart';
import 'package:battery_notification_manager/providers/log_provider.dart';
import 'package:battery_notification_manager/providers/settings_provider.dart';
import 'package:battery_notification_manager/widgets/battery_status_card.dart';
import '../helpers/mocks.dart';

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
  });

  tearDown(() {
    fakeBattery.dispose();
  });

  Widget buildTestWidget() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsProvider),
        ChangeNotifierProvider.value(value: logProvider),
        ChangeNotifierProvider.value(value: batteryProvider),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: BatteryStatusCard(),
        ),
      ),
    );
  }

  group('BatteryStatusCard widget tests', () {
    testWidgets('renders battery percentage and charging status correctly', (tester) async {
      fakeBattery.level = 82;
      fakeBattery.charging = true;

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('82'), findsOneWidget);
      expect(find.text('Charging (AC Power)'), findsOneWidget);
      expect(find.text('Active Mode: Balanced Mode'), findsOneWidget);

      batteryProvider.dispose();
    });

    testWidgets('displays discharging status when charger unplugged', (tester) async {
      fakeBattery.level = 45;
      fakeBattery.charging = false;

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('45'), findsOneWidget);
      expect(find.text('Discharging'), findsOneWidget);

      batteryProvider.dispose();
    });
  });
}
