import 'package:flutter_test/flutter_test.dart';
import 'package:battery_notification_manager/models/battery_mode.dart';

void main() {
  group('BatteryHealthMode tests', () {
    test('BatteryHealthMode.batteryHealth properties', () {
      const mode = BatteryHealthMode.batteryHealth;
      expect(mode.name, 'Battery Health Mode');
      expect(mode.id, 'health');
      expect(mode.thresholdPercentage, 80);
      expect(mode.warningDelayMinutes, 5);
      expect(mode.description, contains('80%'));
    });

    test('BatteryHealthMode.balanced properties', () {
      const mode = BatteryHealthMode.balanced;
      expect(mode.name, 'Balanced Mode');
      expect(mode.id, 'balanced');
      expect(mode.thresholdPercentage, 90);
      expect(mode.warningDelayMinutes, 5);
      expect(mode.description, contains('90%'));
    });

    test('BatteryHealthMode.performance properties', () {
      const mode = BatteryHealthMode.performance;
      expect(mode.name, 'Performance Mode');
      expect(mode.id, 'performance');
      expect(mode.thresholdPercentage, 100);
      expect(mode.warningDelayMinutes, 0);
      expect(mode.description, contains('Disables alerts'));
    });

    test('BatteryHealthModeExtension.fromId conversion', () {
      expect(BatteryHealthModeExtension.fromId('health'), BatteryHealthMode.batteryHealth);
      expect(BatteryHealthModeExtension.fromId('balanced'), BatteryHealthMode.balanced);
      expect(BatteryHealthModeExtension.fromId('performance'), BatteryHealthMode.performance);
      expect(BatteryHealthModeExtension.fromId('unknown_id'), BatteryHealthMode.performance);
    });
  });
}
