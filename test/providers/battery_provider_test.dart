import 'package:flutter_test/flutter_test.dart';
import 'package:battery_notification_manager/models/battery_mode.dart';
import 'package:battery_notification_manager/providers/battery_provider.dart';
import 'package:battery_notification_manager/providers/log_provider.dart';
import 'package:battery_notification_manager/providers/settings_provider.dart';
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
    batteryProvider.dispose();
    fakeBattery.dispose();
  });

  group('BatteryProvider tests', () {
    test('initializes and polls initial status correctly', () async {
      fakeBattery.level = 75;
      fakeBattery.charging = false;

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      // Wait for _init async work
      await pumpEventQueue();

      expect(batteryProvider.batteryLevel, 75);
      expect(batteryProvider.isCharging, isFalse);
      expect(batteryProvider.isWarningActive, isFalse);
      expect(fakeTray.lastReportedLevel, 75);
      expect(fakeTray.lastReportedCharging, isFalse);
    });

    test('charges below threshold - no alert triggered', () async {
      fakeBattery.level = 70;
      fakeBattery.charging = true;

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await pumpEventQueue();

      expect(batteryProvider.batteryLevel, 70);
      expect(batteryProvider.isCharging, isTrue);
      expect(batteryProvider.isWarningActive, isFalse);
      expect(fakeNotification.notifications, isEmpty);
      expect(fakeSound.notificationSoundCount, 0);
    });

    test('reaches threshold while charging - triggers notification and sound', () async {
      // Balanced mode threshold is 90%
      fakeBattery.level = 90;
      fakeBattery.charging = true;

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await pumpEventQueue();

      expect(fakeNotification.notifications.length, 1);
      expect(fakeNotification.notifications.first['title'], 'Battery Charged — 90%');
      expect(fakeNotification.notifications.first['body'], contains('90%'));
      expect(fakeNotification.notifications.first['actions'], ['Snooze 10m', 'Dismiss']);
      expect(fakeSound.notificationSoundCount, 1);
      expect(batteryProvider.timeRemaining, isNotNull);
      expect(batteryProvider.warningStartTime, isNotNull);
    });

    test('performance mode suppresses all alerts even at 100% charging', () async {
      await settingsProvider.setSelectedMode(BatteryHealthMode.performance);

      fakeBattery.level = 100;
      fakeBattery.charging = true;

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await pumpEventQueue();

      expect(fakeNotification.notifications, isEmpty);
      expect(fakeSound.notificationSoundCount, 0);
      expect(fakeSound.warningSoundCount, 0);
      expect(batteryProvider.isWarningActive, isFalse);
    });

    test('disconnecting charger resets alerts and stops warning', () async {
      // First reach threshold
      fakeBattery.level = 95;
      fakeBattery.charging = true;

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await pumpEventQueue();
      expect(fakeNotification.notifications.length, 1);
      expect(batteryProvider.warningStartTime, isNotNull);

      // Now unplug charger
      fakeBattery.charging = false;
      await batteryProvider.checkBatteryStatus();

      expect(batteryProvider.isCharging, isFalse);
      expect(batteryProvider.isWarningActive, isFalse);
      expect(batteryProvider.warningStartTime, isNull);
      expect(batteryProvider.timeRemaining, isNull);
      expect(fakeTray.isFlashing, isFalse);
    });

    test('respects disable notifications and disable sounds settings', () async {
      await settingsProvider.setEnableNotifications(false);
      await settingsProvider.setEnableSounds(false);

      fakeBattery.level = 92;
      fakeBattery.charging = true;

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await pumpEventQueue();

      expect(fakeNotification.notifications, isEmpty);
      expect(fakeSound.notificationSoundCount, 0);
      // But warning timer should still be tracking
      expect(batteryProvider.warningStartTime, isNotNull);
    });

    test('triggers high-intensity alert sound when warning activates', () async {
      fakeBattery.level = 95;
      fakeBattery.charging = true;

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await pumpEventQueue();
      expect(fakeSound.notificationSoundCount, 1);

      // Fast-forward warning countdown by setting delay to 0
      await settingsProvider.setWarningDelay(0);
      await pumpEventQueue();

      expect(batteryProvider.isWarningActive, isTrue);
      expect(fakeSound.highIntensityAlertCount, greaterThanOrEqualTo(1));
    });

    test('snoozeWarning stops active warning, stops tray flashing, and sets snooze state', () async {
      fakeBattery.level = 95;
      fakeBattery.charging = true;

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await pumpEventQueue();
      await settingsProvider.setWarningDelay(0);
      await pumpEventQueue();

      expect(batteryProvider.isWarningActive, isTrue);
      expect(fakeTray.isFlashing, isTrue);

      batteryProvider.snoozeWarning(duration: const Duration(minutes: 10));

      expect(batteryProvider.isWarningActive, isFalse);
      expect(batteryProvider.isSnoozed, isTrue);
      expect(batteryProvider.snoozeUntil, isNotNull);
      expect(batteryProvider.warningStartTime, isNull);
      expect(batteryProvider.timeRemaining, isNull);
      expect(fakeTray.isFlashing, isFalse);
      expect(fakeTray.isSnoozedMenu, isTrue);
    });

    test('dismissWarning stops active warning without re-triggering on next poll', () async {
      fakeBattery.level = 95;
      fakeBattery.charging = true;

      batteryProvider = BatteryProvider(
        fakeBattery,
        fakeNotification,
        fakeSound,
        fakeTray,
        settingsProvider,
        logProvider,
      );

      await pumpEventQueue();
      await settingsProvider.setWarningDelay(0);
      await pumpEventQueue();

      expect(batteryProvider.isWarningActive, isTrue);
      final notificationCountBeforeDismiss = fakeNotification.notifications.length;

      batteryProvider.dismissWarning();

      expect(batteryProvider.isWarningActive, isFalse);
      expect(batteryProvider.isSnoozed, isFalse);
      expect(batteryProvider.warningStartTime, isNull);
      expect(batteryProvider.timeRemaining, isNull);
      expect(fakeTray.isFlashing, isFalse);

      // Next poll while still charging at 95% should not re-trigger threshold notification
      await batteryProvider.checkBatteryStatus();
      expect(fakeNotification.notifications.length, notificationCountBeforeDismiss);
      expect(batteryProvider.isWarningActive, isFalse);
    });
  });
}
