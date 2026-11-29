import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:battery_notification_manager/providers/battery_provider.dart';
import 'package:battery_notification_manager/providers/log_provider.dart';
import 'package:battery_notification_manager/providers/settings_provider.dart';
import 'package:battery_notification_manager/widgets/battery_status_card.dart';
import '../helpers/mocks.dart';

class _PendingBatteryService extends FakeBatteryService {
  final Completer<int> _completer = Completer<int>();

  @override
  Future<int> getBatteryLevel() => _completer.future;

  void complete(int value) {
    if (!_completer.isCompleted) {
      _completer.complete(value);
    }
  }
}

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

    testWidgets('renders loading state before initial battery check completes', (tester) async {
      final pendingBattery = _PendingBatteryService();

      batteryProvider = BatteryProvider(
        pendingBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.text('--'), findsOneWidget);
      expect(find.text('Checking battery status...'), findsOneWidget);

      pendingBattery.complete(75);
      await tester.pumpAndSettle();

      expect(find.text('75'), findsOneWidget);

      batteryProvider.dispose();
      pendingBattery.dispose();
    });

    testWidgets('shows warning banner with Snooze 10m and Dismiss actions when warning is active', (tester) async {
      fakeBattery.level = 95;
      fakeBattery.charging = true;
      await settingsProvider.setWarningDelay(0);

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text('Disconnect charger warning active!'), findsOneWidget);
      expect(find.text('Snooze 10m'), findsOneWidget);
      expect(find.text('Dismiss'), findsOneWidget);

      // Tap Snooze 10m
      await tester.tap(find.text('Snooze 10m'));
      await tester.pumpAndSettle();

      expect(batteryProvider.isSnoozed, isTrue);
      expect(find.textContaining('Alerts snoozed until'), findsOneWidget);

      batteryProvider.dispose();
    });

    testWidgets('Dismiss button clears active warning banner', (tester) async {
      fakeBattery.level = 95;
      fakeBattery.charging = true;
      await settingsProvider.setWarningDelay(0);

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text('Disconnect charger warning active!'), findsOneWidget);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();

      expect(batteryProvider.isWarningActive, isFalse);
      expect(find.text('Disconnect charger warning active!'), findsNothing);

      batteryProvider.dispose();
    });
  });
}
