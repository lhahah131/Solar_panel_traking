import 'package:flutter_test/flutter_test.dart';
import 'package:solar_tracker_app/models/sensor_model.dart';

void main() {
  group('SensorModel Tests', () {
    test('Should parse JSON correctly from ESP32 telemetry schema', () {
      final json = {
        "ldr1": 745,
        "ldr2": 690,
        "ldr3": 720,
        "ldr4": 680,
        "servoX": 60.5,
        "servoY": 45.0,
        "kp": 1.5,
        "ki": 0.3,
        "kd": 0.7,
        "mode": "Auto",
        "voltage": 12.5,
        "current": 1.4,
        "power": 17.5
      };

      final model = SensorModel.fromJson(json);

      expect(model.ldr1, equals(745));
      expect(model.ldr2, equals(690));
      expect(model.ldr3, equals(720));
      expect(model.ldr4, equals(680));
      expect(model.servoX, equals(60.5));
      expect(model.servoY, equals(45.0));
      expect(model.kp, equals(1.5));
      expect(model.ki, equals(0.3));
      expect(model.kd, equals(0.7));
      expect(model.mode, equals("Auto"));
      expect(model.voltage, equals(12.5));
      expect(model.current, equals(1.4));
      expect(model.power, equals(17.5));
      // efficiency = (17.5 / 20.0) * 100 = 87.5%
      expect(model.efficiency, equals(87.5));
    });

    test('Should handle nulls and incorrect types gracefully', () {
      final json = {
        "ldr1": "500", // parsed from string
        "ldr2": null,
        "servoX": 90, // parsed from int to double
        "kp": "2.1", // parsed from string to double
        "mode": null,
      };

      final model = SensorModel.fromJson(json);

      expect(model.ldr1, equals(500));
      expect(model.ldr2, equals(0));
      expect(model.servoX, equals(90.0));
      expect(model.kp, equals(2.1));
      expect(model.mode, equals('Auto')); // Default fallback
    });

    test('Should copyWith new parameters correctly', () {
      final initial = SensorModel.initial();
      final updated = initial.copyWith(
        ldr1: 800,
        servoX: 120.0,
        mode: 'Manual',
      );

      expect(initial.ldr1, equals(0));
      expect(updated.ldr1, equals(800));
      expect(updated.servoX, equals(120.0));
      expect(updated.mode, equals('Manual'));
    });
  });
}
