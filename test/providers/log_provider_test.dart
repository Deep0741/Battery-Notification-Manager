import 'package:flutter_test/flutter_test.dart';
import 'package:battery_notification_manager/providers/log_provider.dart';
import '../helpers/mocks.dart';

void main() {
  late FakeStorageService fakeStorage;
  late LogProvider logProvider;

  setUp(() {
    fakeStorage = FakeStorageService();
    logProvider = LogProvider(fakeStorage);
  });

  group('LogProvider tests', () {
    test('initializes with logs from storage', () {
      expect(logProvider.logs, isEmpty);
    });

    test('addLog adds to front of list and notifies listeners', () async {
      bool notified = false;
      logProvider.addListener(() {
        notified = true;
      });

      await logProvider.addLog('Test notification', 'info');

      expect(notified, isTrue);
      expect(logProvider.logs.length, 1);
      expect(logProvider.logs.first.message, 'Test notification');
      expect(logProvider.logs.first.type, 'info');
      expect(fakeStorage.logs.length, 1);
    });

    test('addLog limits log list to 100 items', () async {
      for (int i = 0; i < 110; i++) {
        await logProvider.addLog('Event $i', 'info');
      }

      expect(logProvider.logs.length, 100);
      expect(logProvider.logs.first.message, 'Event 109');
    });

    test('clearLogs empties log list and notifies listeners', () async {
      await logProvider.addLog('Event 1', 'info');
      expect(logProvider.logs.length, 1);

      bool notified = false;
      logProvider.addListener(() {
        notified = true;
      });

      await logProvider.clearLogs();
      expect(notified, isTrue);
      expect(logProvider.logs, isEmpty);
      expect(fakeStorage.logs, isEmpty);
    });
  });
}
