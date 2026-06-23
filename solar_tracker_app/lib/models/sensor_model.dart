class SensorModel {
  final int ldr1;
  final int ldr2;
  final int ldr3;
  final int ldr4;
  final double servoX;
  final double servoY;
  final double kpH;
  final double kiH;
  final double kdH;
  final double kpV;
  final double kiV;
  final double kdV;
  final String mode;
  final double voltage;
  final double current;
  final double power;
  final double lastErrorX;
  final double lastErrorY;

  SensorModel({
    required this.ldr1,
    required this.ldr2,
    required this.ldr3,
    required this.ldr4,
    required this.servoX,
    required this.servoY,
    required this.kpH,
    required this.kiH,
    required this.kdH,
    required this.kpV,
    required this.kiV,
    required this.kdV,
    required this.mode,
    required this.voltage,
    required this.current,
    required this.power,
    required this.lastErrorX,
    required this.lastErrorY,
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
      kpH: parseDouble(json['kp_h'] ?? json['kph'] ?? json['kp']),
      kiH: parseDouble(json['ki_h'] ?? json['kih'] ?? json['ki']),
      kdH: parseDouble(json['kd_h'] ?? json['kdh'] ?? json['kd']),
      kpV: parseDouble(json['kp_v'] ?? json['kpv'] ?? json['kp']),
      kiV: parseDouble(json['ki_v'] ?? json['kiv'] ?? json['ki']),
      kdV: parseDouble(json['kd_v'] ?? json['kdv'] ?? json['kd']),
      mode: json['mode']?.toString() ?? 'Auto',
      voltage: parseDouble(json['voltage']),
      current: parseDouble(json['current']),
      power: parseDouble(json['power']),
      lastErrorX: parseDouble(json['errX']),
      lastErrorY: parseDouble(json['errY']),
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
      'kp_h': kpH,
      'ki_h': kiH,
      'kd_h': kdH,
      'kp_v': kpV,
      'ki_v': kiV,
      'kd_v': kdV,
      'mode': mode,
      'voltage': voltage,
      'current': current,
      'power': power,
      'errX': lastErrorX,
      'errY': lastErrorY,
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
      kpH: 1.0,
      kiH: 0.0,
      kdH: 0.0,
      kpV: 1.0,
      kiV: 0.0,
      kdV: 0.0,
      mode: 'Auto',
      voltage: 0.0,
      current: 0.0,
      power: 0.0,
      lastErrorX: 0.0,
      lastErrorY: 0.0,
    );
  }

  SensorModel copyWith({
    int? ldr1,
    int? ldr2,
    int? ldr3,
    int? ldr4,
    double? servoX,
    double? servoY,
    double? kpH,
    double? kiH,
    double? kdH,
    double? kpV,
    double? kiV,
    double? kdV,
    String? mode,
    double? voltage,
    double? current,
    double? power,
    double? lastErrorX,
    double? lastErrorY,
  }) {
    return SensorModel(
      ldr1: ldr1 ?? this.ldr1,
      ldr2: ldr2 ?? this.ldr2,
      ldr3: ldr3 ?? this.ldr3,
      ldr4: ldr4 ?? this.ldr4,
      servoX: servoX ?? this.servoX,
      servoY: servoY ?? this.servoY,
      kpH: kpH ?? this.kpH,
      kiH: kiH ?? this.kiH,
      kdH: kdH ?? this.kdH,
      kpV: kpV ?? this.kpV,
      kiV: kiV ?? this.kiV,
      kdV: kdV ?? this.kdV,
      mode: mode ?? this.mode,
      voltage: voltage ?? this.voltage,
      current: current ?? this.current,
      power: power ?? this.power,
      lastErrorX: lastErrorX ?? this.lastErrorX,
      lastErrorY: lastErrorY ?? this.lastErrorY,
    );
  }
}
