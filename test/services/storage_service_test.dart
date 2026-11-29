import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:battery_notification_manager/core/constants.dart';
import 'package:battery_notification_manager/models/battery_mode.dart';
import 'package:battery_notification_manager/models/log_entry.dart';
import 'package:battery_notification_manager/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storageService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storageService = StorageService();
    await storageService.init();
  });

  group('StorageService tests', () {
    test('returns default values when preferences are empty', () {
      expect(storageService.getSelectedMode(), BatteryHealthMode.balanced);
      expect(storageService.getStartWithWindows(), AppConstants.defaultStartWithWindows);
      expect(storageService.getEnableSounds(), AppConstants.defaultEnableSounds);
      expect(storageService.getHighIntensityAlert(), AppConstants.defaultHighIntensityAlert);
      expect(storageService.getEnableNotifications(), AppConstants.defaultEnableNotifications);
      expect(storageService.getFlashTrayIcon(), AppConstants.defaultFlashTrayIcon);
      expect(storageService.getBringToFrontOnWarning(), AppConstants.defaultBringToFrontOnWarning);
      expect(storageService.getWarningDelay(), AppConstants.defaultWarningDelay);
      expect(storageService.getLogs(), isEmpty);
    });

    test('persists and retrieves mode selection', () async {
      await storageService.setSelectedMode(BatteryHealthMode.batteryHealth);
      expect(storageService.getSelectedMode(), BatteryHealthMode.batteryHealth);

      await storageService.setSelectedMode(BatteryHealthMode.performance);
      expect(storageService.getSelectedMode(), BatteryHealthMode.performance);
    });

    test('persists and retrieves boolean settings', () async {
      await storageService.setStartWithWindows(true);
      expect(storageService.getStartWithWindows(), isTrue);

      await storageService.setEnableSounds(false);
      expect(storageService.getEnableSounds(), isFalse);

      await storageService.setHighIntensityAlert(false);
      expect(storageService.getHighIntensityAlert(), isFalse);

      await storageService.setEnableNotifications(false);
      expect(storageService.getEnableNotifications(), isFalse);

      await storageService.setFlashTrayIcon(false);
      expect(storageService.getFlashTrayIcon(), isFalse);

      await storageService.setBringToFrontOnWarning(true);
      expect(storageService.getBringToFrontOnWarning(), isTrue);

      await storageService.setWarningDelay(15);
      expect(storageService.getWarningDelay(), 15);
    });

    test('persists and caps logs up to 100 entries', () async {
      final List<LogEntry> logs = List.generate(
        120,
        (i) => LogEntry(
          timestamp: DateTime.now(),
          message: 'Log message $i',
          type: 'info',
        ),
      );

      await storageService.saveLogs(logs);
      final savedLogs = storageService.getLogs();
      expect(savedLogs.length, 100);
      expect(savedLogs.first.message, 'Log message 0');
    });

    test('addLog inserts new entry at the beginning', () async {
      final entry1 = LogEntry(
        timestamp: DateTime.now(),
        message: 'First entry',
        type: 'info',
      );
      final entry2 = LogEntry(
        timestamp: DateTime.now(),
        message: 'Second entry',
        type: 'warning',
      );

      await storageService.addLog(entry1);
      await storageService.addLog(entry2);

      final logs = storageService.getLogs();
      expect(logs.length, 2);
      expect(logs[0].message, 'Second entry');
      expect(logs[1].message, 'First entry');
    });
  });
}
