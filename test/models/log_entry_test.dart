import 'package:flutter_test/flutter_test.dart';
import 'package:battery_notification_manager/models/log_entry.dart';

void main() {
  group('LogEntry model tests', () {
    test('serialization toMap and deserialization fromMap', () {
      final now = DateTime.now();
      final entry = LogEntry(
        timestamp: now,
        message: 'Battery charged to 80%',
        type: 'info',
      );

      final map = entry.toMap();
      expect(map['timestamp'], now.toIso8601String());
      expect(map['message'], 'Battery charged to 80%');
      expect(map['type'], 'info');

      final reconstructed = LogEntry.fromMap(map);
      expect(reconstructed.timestamp, now);
      expect(reconstructed.message, entry.message);
      expect(reconstructed.type, entry.type);
    });

    test('toJson and fromJson string encode/decode', () {
      final now = DateTime.utc(2026, 11, 29, 12, 0, 0);
      final entry = LogEntry(
        timestamp: now,
        message: 'Charger connected.',
        type: 'success',
      );

      final jsonStr = entry.toJson();
      expect(jsonStr, contains('"message":"Charger connected."'));
      expect(jsonStr, contains('"type":"success"'));

      final reconstructed = LogEntry.fromJson(jsonStr);
      expect(reconstructed.timestamp, now);
      expect(reconstructed.message, 'Charger connected.');
      expect(reconstructed.type, 'success');
    });
  });
}
