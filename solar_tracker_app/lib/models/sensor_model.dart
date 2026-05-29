class SensorModel {
  final int ldr1;
  final int ldr2;
  final int ldr3;
  final int ldr4;
  final double servoX;
  final double servoY;
  final double kp;
  final double ki;
  final double kd;
  final String mode;
  final double voltage;
  final double current;
  final double power;

  SensorModel({
    required this.ldr1,
    required this.ldr2,
    required this.ldr3,
    required this.ldr4,
    required this.servoX,
    required this.servoY,
    required this.kp,
    required this.ki,
    required this.kd,
    required this.mode,
    required this.voltage,
    required this.current,
    required this.power,
  });

  // Calculate efficiency based on maximum solar panel capacity (e.g. 20W max output)
  double get efficiency {
    const double maxCapacity = 20.0; // W
    if (power <= 0) return 0.0;
    double eff = (power / maxCapacity) * 100;
    return eff > 100.0 ? 100.0 : double.parse(eff.toStringAsFixed(1));
  }

  factory SensorModel.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is int) return value.toDouble();
      if (value is double) return value;
      if (value is String) return double.tryParse(value) ?? 0.0;
      return 0.0;
    }

    int parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is double) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    return SensorModel(
      ldr1: parseInt(json['ldr1']),
      ldr2: parseInt(json['ldr2']),
      ldr3: parseInt(json['ldr3']),
      ldr4: parseInt(json['ldr4']),
      servoX: parseDouble(json['servoX']),
      servoY: parseDouble(json['servoY']),
      kp: parseDouble(json['kp']),
      ki: parseDouble(json['ki']),
      kd: parseDouble(json['kd']),
      mode: json['mode']?.toString() ?? 'Auto',
      voltage: parseDouble(json['voltage']),
      current: parseDouble(json['current']),
      power: parseDouble(json['power']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ldr1': ldr1,
      'ldr2': ldr2,
      'ldr3': ldr3,
      'ldr4': ldr4,
      'servoX': servoX,
      'servoY': servoY,
      'kp': kp,
      'ki': ki,
      'kd': kd,
      'mode': mode,
      'voltage': voltage,
      'current': current,
      'power': power,
    };
  }

  factory SensorModel.initial() {
    return SensorModel(
      ldr1: 0,
      ldr2: 0,
      ldr3: 0,
      ldr4: 0,
      servoX: 90.0,
      servoY: 90.0,
      kp: 1.0,
      ki: 0.0,
      kd: 0.0,
      mode: 'Auto',
      voltage: 0.0,
      current: 0.0,
      power: 0.0,
    );
  }

  SensorModel copyWith({
    int? ldr1,
    int? ldr2,
    int? ldr3,
    int? ldr4,
    double? servoX,
    double? servoY,
    double? kp,
    double? ki,
    double? kd,
    String? mode,
    double? voltage,
    double? current,
    double? power,
  }) {
    return SensorModel(
      ldr1: ldr1 ?? this.ldr1,
      ldr2: ldr2 ?? this.ldr2,
      ldr3: ldr3 ?? this.ldr3,
      ldr4: ldr4 ?? this.ldr4,
      servoX: servoX ?? this.servoX,
      servoY: servoY ?? this.servoY,
      kp: kp ?? this.kp,
      ki: ki ?? this.ki,
      kd: kd ?? this.kd,
      mode: mode ?? this.mode,
      voltage: voltage ?? this.voltage,
      current: current ?? this.current,
      power: power ?? this.power,
    );
  }
}
