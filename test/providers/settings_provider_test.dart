import 'package:flutter_test/flutter_test.dart';
import 'package:battery_notification_manager/models/battery_mode.dart';
import 'package:battery_notification_manager/providers/settings_provider.dart';
import '../helpers/mocks.dart';

void main() {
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

  group('SettingsProvider tests', () {
    test('loads initial settings correctly', () {
      expect(settingsProvider.selectedMode, BatteryHealthMode.balanced);
      expect(settingsProvider.startWithWindows, isFalse);
      expect(settingsProvider.enableSounds, isTrue);
      expect(settingsProvider.highIntensityAlert, isTrue);
      expect(settingsProvider.enableNotifications, isTrue);
      expect(settingsProvider.flashTrayIcon, isTrue);
      expect(settingsProvider.bringToFrontOnWarning, isFalse);
      expect(settingsProvider.warningDelay, 5);
      expect(fakeTray.isPerformanceMenuChecked, isFalse);
    });

    test('setSelectedMode updates storage, tray menu, and notifies listeners', () async {
      bool notified = false;
      settingsProvider.addListener(() {
        notified = true;
      });

      await settingsProvider.setSelectedMode(BatteryHealthMode.performance);

      expect(settingsProvider.selectedMode, BatteryHealthMode.performance);
      expect(fakeStorage.selectedMode, BatteryHealthMode.performance);
      expect(fakeTray.isPerformanceMenuChecked, isTrue);
      expect(notified, isTrue);
    });

    test('setStartWithWindows updates storage, startup service, and notifies listeners', () async {
      bool notified = false;
      settingsProvider.addListener(() {
        notified = true;
      });

      await settingsProvider.setStartWithWindows(true);

      expect(settingsProvider.startWithWindows, isTrue);
      expect(fakeStorage.startWithWindows, isTrue);
      expect(fakeStartup.launchAtStartupEnabled, isTrue);
      expect(notified, isTrue);
    });

    test('setEnableSounds updates storage and notifies listeners', () async {
      bool notified = false;
      settingsProvider.addListener(() {
        notified = true;
      });

      await settingsProvider.setEnableSounds(false);

      expect(settingsProvider.enableSounds, isFalse);
      expect(fakeStorage.enableSounds, isFalse);
      expect(notified, isTrue);
    });

    test('setHighIntensityAlert updates storage and notifies listeners', () async {
      bool notified = false;
      settingsProvider.addListener(() {
        notified = true;
      });

      await settingsProvider.setHighIntensityAlert(false);

      expect(settingsProvider.highIntensityAlert, isFalse);
      expect(fakeStorage.highIntensityAlert, isFalse);
      expect(notified, isTrue);
    });

    test('setEnableNotifications updates storage and notifies listeners', () async {
      bool notified = false;
      settingsProvider.addListener(() {
        notified = true;
      });

      await settingsProvider.setEnableNotifications(false);

      expect(settingsProvider.enableNotifications, isFalse);
      expect(fakeStorage.enableNotifications, isFalse);
      expect(notified, isTrue);
    });

    test('setFlashTrayIcon updates storage and notifies listeners', () async {
      bool notified = false;
      settingsProvider.addListener(() {
        notified = true;
      });

      await settingsProvider.setFlashTrayIcon(false);

      expect(settingsProvider.flashTrayIcon, isFalse);
      expect(fakeStorage.flashTrayIcon, isFalse);
      expect(notified, isTrue);
    });

    test('setWarningDelay updates storage and notifies listeners', () async {
      bool notified = false;
      settingsProvider.addListener(() {
        notified = true;
      });

      await settingsProvider.setWarningDelay(15);

      expect(settingsProvider.warningDelay, 15);
      expect(fakeStorage.warningDelay, 15);
      expect(notified, isTrue);
    });

    test('setBringToFrontOnWarning updates storage and notifies listeners', () async {
      bool notified = false;
      settingsProvider.addListener(() {
        notified = true;
      });

      await settingsProvider.setBringToFrontOnWarning(true);

      expect(settingsProvider.bringToFrontOnWarning, isTrue);
      expect(fakeStorage.bringToFrontOnWarning, isTrue);
      expect(notified, isTrue);
    });
  });
}
