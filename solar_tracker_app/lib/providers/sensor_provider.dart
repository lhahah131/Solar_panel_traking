import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/sensor_model.dart';
import '../services/esp_service.dart';
import '../utils/constants.dart';

enum ConnectionStatus { disconnected, connecting, connected, simulating }

// ──────────────────────────────────────────────────────────────────────────────
// Control Performance Metrics model
// ──────────────────────────────────────────────────────────────────────────────
class PerformanceMetrics {
  final double riseTime;       // seconds to go from 10% to 90% of target
  final double settlingTime;   // seconds to stay within ±5% of target
  final double overshoot;      // percentage above target
  final double steadyStateError;
  final double maxError;
  final double minError;

  const PerformanceMetrics({
    this.riseTime = 0.0,
    this.settlingTime = 0.0,
    this.overshoot = 0.0,
    this.steadyStateError = 0.0,
    this.maxError = 0.0,
    this.minError = 0.0,
  });
}

// ──────────────────────────────────────────────────────────────────────────────
// CSV Log Entry
// ──────────────────────────────────────────────────────────────────────────────
class LogEntry {
  final DateTime timestamp;
  final double errorH;
  final double errorV;
  final double servoH;
  final double servoV;
  final double kp;
  final double ki;
  final double kd;

  const LogEntry({
    required this.timestamp,
    required this.errorH,
    required this.errorV,
    required this.servoH,
    required this.servoV,
    required this.kp,
    required this.ki,
    required this.kd,
  });

  String toCsvRow() {
    return '${timestamp.toIso8601String()},$errorH,$errorV,$servoH,$servoV,$kp,$ki,$kd';
  }

  static String csvHeader() {
    return 'timestamp,errorH,errorV,servoH,servoV,kp,ki,kd';
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// SensorProvider — main state hub
// ──────────────────────────────────────────────────────────────────────────────
class SensorProvider with ChangeNotifier {
  final EspService _espService = EspService();

  // Connection states
  ConnectionStatus _status = ConnectionStatus.disconnected;
  String _espIp = AppConstants.defaultEspIp;
  String _wsPort = AppConstants.defaultWsPort;
  String _errorMessage = '';

  // Data states
  SensorModel _currentData = SensorModel.initial();

  // 100-point history buffer for PID Analysis charts
  static const int maxHistory = 100;
  final List<SensorModel> _history = [];
  final List<DateTime> _historyTimestamps = [];

  bool _isTracking = true;

  // Simulation variables
  Timer? _simulationTimer;
  double _sunAngleX = 90.0;
  double _sunAngleY = 90.0;
  double _simTime = 0.0;

  // Stream subscription
  StreamSubscription? _wsSubscription;

  // Performance Metrics (computed live from history)
  PerformanceMetrics _metricsH = const PerformanceMetrics();
  PerformanceMetrics _metricsV = const PerformanceMetrics();

  // CSV Recording
  bool _isRecording = false;
  final List<LogEntry> _logEntries = [];

  // ── Getters ──────────────────────────────────────────────────────────────────
  ConnectionStatus get status => _status;
  String get espIp => _espIp;
  String get wsPort => _wsPort;
  String get errorMessage => _errorMessage;
  SensorModel get currentData => _currentData;
  List<SensorModel> get history => List.unmodifiable(_history);
  List<DateTime> get historyTimestamps => List.unmodifiable(_historyTimestamps);
  bool get isTracking => _isTracking;
  PerformanceMetrics get metricsH => _metricsH;
  PerformanceMetrics get metricsV => _metricsV;
  bool get isRecording => _isRecording;
  List<LogEntry> get logEntries => List.unmodifiable(_logEntries);

  // ── Connection Settings ───────────────────────────────────────────────────────
  void updateConnectionSettings(String ip, String wsPort) {
    _espIp = ip;
    _wsPort = wsPort;
    notifyListeners();
  }

  // ── Connect to ESP32 WebSocket ────────────────────────────────────────────────
  void connect() {
    if (_status == ConnectionStatus.simulating) stopSimulation();

    _status = ConnectionStatus.connecting;
    _errorMessage = '';
    notifyListeners();

    try {
      _espService.disconnectWebSocket();
      _wsSubscription?.cancel();

      final wsStream = _espService.connectWebSocket(_espIp, _wsPort);
      _wsSubscription = wsStream.listen(
        (data) {
          _status = ConnectionStatus.connected;
          _errorMessage = '';
          _parseAndAddData(data.toString());
        },
        onError: (err) => _handleDisconnect('Connection error: $err'),
        onDone: () => _handleDisconnect('Connection closed by ESP32.'),
      );

      Future.delayed(const Duration(seconds: 4), () {
        if (_status == ConnectionStatus.connecting) {
          _handleDisconnect('Connection timeout. Check IP address.');
        }
      });
    } catch (e) {
      _handleDisconnect('Failed to connect: $e');
    }
  }

  void disconnect() {
    _espService.disconnectWebSocket();
    _wsSubscription?.cancel();
    _status = ConnectionStatus.disconnected;
    notifyListeners();
  }

  void _handleDisconnect(String message) {
    _espService.disconnectWebSocket();
    _wsSubscription?.cancel();
    _status = ConnectionStatus.disconnected;
    _errorMessage = message;
    notifyListeners();
  }

  // ── Parse Incoming WebSocket Data ─────────────────────────────────────────────
  void _parseAndAddData(String jsonString) {
    debugPrint('WS Received: $jsonString');
    try {
      final Map<String, dynamic> parsed = json.decode(jsonString);
      final newData = SensorModel.fromJson(parsed);
      _updateCurrentData(newData);
    } catch (e) {
      debugPrint('WS Parse Error: $e');
    }
  }

  // ── Update History Buffer & Compute Metrics ────────────────────────────────────
  void _updateCurrentData(SensorModel newData) {
    _currentData = newData;
    final now = DateTime.now();

    _history.add(newData);
    _historyTimestamps.add(now);

    // Enforce max 100 points
    if (_history.length > maxHistory) {
      _history.removeAt(0);
      _historyTimestamps.removeAt(0);
    }

    // Compute performance metrics live
    _metricsH = _computeMetrics(
      errors: _history.map((s) => s.lastErrorX).toList(),
    );
    _metricsV = _computeMetrics(
      errors: _history.map((s) => s.lastErrorY).toList(),
    );

    // CSV recording
    if (_isRecording) {
      _logEntries.add(LogEntry(
        timestamp: now,
        errorH: newData.lastErrorX,
        errorV: newData.lastErrorY,
        servoH: newData.servoX,
        servoV: newData.servoY,
        kp: newData.kpH,
        ki: newData.kiH,
        kd: newData.kdH,
      ));
    }

    notifyListeners();
  }

  // ── Performance Metrics Calculator ────────────────────────────────────────────
  PerformanceMetrics _computeMetrics({required List<double> errors}) {
    if (errors.isEmpty) return const PerformanceMetrics();

    final double maxErr = errors.reduce(max);
    final double minErr = errors.reduce(min);

    // Steady state error: average of last 10% of history
    final int sWindow = max(1, (errors.length * 0.1).toInt());
    final List<double> tail = errors.sublist(errors.length - sWindow);
    final double steadyStateError = tail.reduce((a, b) => a + b) / tail.length;

    // Overshoot: how much the error exceeded 10% of its initial value
    double overshoot = 0.0;
    if (errors.isNotEmpty) {
      final double initialErr = errors.first.abs();
      if (initialErr > 0) {
        overshoot = ((maxErr.abs() - initialErr) / initialErr * 100.0)
            .clamp(0.0, double.infinity);
      }
    }

    // Rise Time: first index where |error| drops below 10% of initial
    double riseTime = 0.0;
    if (errors.length > 2) {
      final double threshold = errors.first.abs() * 0.1;
      final int idx = errors.indexWhere((e) => e.abs() <= threshold);
      if (idx != -1) {
        // Each sample = 250ms
        riseTime = idx * 0.25;
      }
    }

    // Settling Time: last index where |error| > 5% of initial
    double settlingTime = 0.0;
    if (errors.isNotEmpty) {
      final double band = errors.first.abs() * 0.05;
      int lastUnsettled = 0;
      for (int i = 0; i < errors.length; i++) {
        if (errors[i].abs() > band) lastUnsettled = i;
      }
      settlingTime = lastUnsettled * 0.25;
    }

    return PerformanceMetrics(
      riseTime: riseTime,
      settlingTime: settlingTime,
      overshoot: overshoot,
      steadyStateError: steadyStateError.abs(),
      maxError: maxErr,
      minError: minErr,
    );
  }

  // ── CSV Recording ─────────────────────────────────────────────────────────────
  void startRecording() {
    _logEntries.clear();
    _isRecording = true;
    notifyListeners();
  }

  void stopRecording() {
    _isRecording = false;
    notifyListeners();
  }

  void clearRecording() {
    _logEntries.clear();
    _isRecording = false;
    notifyListeners();
  }

  String buildCsv() {
    final buffer = StringBuffer();
    buffer.writeln(LogEntry.csvHeader());
    for (final entry in _logEntries) {
      buffer.writeln(entry.toCsvRow());
    }
    return buffer.toString();
  }

  // ── Clear Chart History ────────────────────────────────────────────────────────
  void clearHistory() {
    _history.clear();
    _historyTimestamps.clear();
    _metricsH = const PerformanceMetrics();
    _metricsV = const PerformanceMetrics();
    notifyListeners();
  }

  // ── Control Modes ─────────────────────────────────────────────────────────────
  Future<void> toggleTracking() async {
    if (_status == ConnectionStatus.simulating) {
      _isTracking = !_isTracking;
      notifyListeners();
      return;
    }
    final success = await _espService.toggleTracking(_espIp, !_isTracking);
    if (success) {
      _isTracking = !_isTracking;
      notifyListeners();
    }
  }

  Future<void> setMode(String newMode) async {
    if (_status == ConnectionStatus.simulating) {
      _currentData = _currentData.copyWith(mode: newMode);
      notifyListeners();
      return;
    }
    final success = await _espService.setMode(_espIp, newMode);
    if (success) {
      _currentData = _currentData.copyWith(mode: newMode);
      notifyListeners();
    }
  }

  // ── PID Configuration ─────────────────────────────────────────────────────────
  Future<bool> updatePid(String axis, double kp, double ki, double kd) async {
    if (_status == ConnectionStatus.simulating) {
      _applyPidLocal(axis, kp, ki, kd);
      return true;
    }
    final success = await _espService.updatePid(_espIp, axis, kp, ki, kd);
    if (success) _applyPidLocal(axis, kp, ki, kd);
    return success;
  }

  void _applyPidLocal(String axis, double kp, double ki, double kd) {
    if (axis == 'h') {
      _currentData = _currentData.copyWith(kpH: kp, kiH: ki, kdH: kd);
    } else {
      _currentData = _currentData.copyWith(kpV: kp, kiV: ki, kdV: kd);
    }
    notifyListeners();
  }

  void updatePidLocal(String axis, double kp, double ki, double kd) {
    _applyPidLocal(axis, kp, ki, kd);
  }

  // ── Manual Control ─────────────────────────────────────────────────────────────
  Future<void> sendManualCommand(String direction) async {
    if (_currentData.mode != 'Manual') return;

    if (_status == ConnectionStatus.simulating) {
      double step = 2.0;
      double newX = _currentData.servoX;
      double newY = _currentData.servoY;
      
      if (direction == 'left') {
        newX = (newX - step).clamp(0.0, 180.0);
      } else if (direction == 'right') {
        newX = (newX + step).clamp(0.0, 180.0);
      } else if (direction == 'up') {
        newY = (newY + step).clamp(30.0, 130.0);
      } else if (direction == 'down') {
        newY = (newY - step).clamp(30.0, 130.0);
      } else if (direction == 'upleft' || direction == 'up_left') {
        newX = (newX - step).clamp(0.0, 180.0);
        newY = (newY + step).clamp(30.0, 130.0);
      } else if (direction == 'upright' || direction == 'up_right') {
        newX = (newX + step).clamp(0.0, 180.0);
        newY = (newY + step).clamp(30.0, 130.0);
      } else if (direction == 'downleft' || direction == 'down_left') {
        newX = (newX - step).clamp(0.0, 180.0);
        newY = (newY - step).clamp(30.0, 130.0);
      } else if (direction == 'downright' || direction == 'down_right') {
        newX = (newX + step).clamp(0.0, 180.0);
        newY = (newY - step).clamp(30.0, 130.0);
      }

      _currentData = _currentData.copyWith(
        servoX: double.parse(newX.toStringAsFixed(1)),
        servoY: double.parse(newY.toStringAsFixed(1)),
      );
      notifyListeners();
      return;
    }
    await _espService.sendManualCommand(_espIp, direction);
  }

  Future<void> sendManualPositions(double servoX, double servoY) async {
    if (_currentData.mode != 'Manual') return;

    final targetX = servoX.clamp(0.0, 180.0);
    final targetY = servoY.clamp(30.0, 130.0);

    if (_status == ConnectionStatus.simulating) {
      _currentData = _currentData.copyWith(
        servoX: double.parse(targetX.toStringAsFixed(1)),
        servoY: double.parse(targetY.toStringAsFixed(1)),
      );
      notifyListeners();
      return;
    }

    final success = await _espService.sendManualPositions(_espIp, targetX, targetY);
    if (success) {
      _currentData = _currentData.copyWith(
        servoX: double.parse(targetX.toStringAsFixed(1)),
        servoY: double.parse(targetY.toStringAsFixed(1)),
      );
      notifyListeners();
    }
  }

  void updateServoPositionLocal(double servoX, double servoY) {
    if (_currentData.mode != 'Manual') return;
    
    _currentData = _currentData.copyWith(
      servoX: double.parse(servoX.clamp(0.0, 180.0).toStringAsFixed(1)),
      servoY: double.parse(servoY.clamp(30.0, 130.0).toStringAsFixed(1)),
    );
    notifyListeners();
  }

  // ── Simulation ────────────────────────────────────────────────────────────────
  void toggleSimulation() {
    if (_status == ConnectionStatus.simulating) {
      stopSimulation();
    } else {
      startSimulation();
    }
  }

  void startSimulation() {
    disconnect();
    _status = ConnectionStatus.simulating;
    _history.clear();
    _historyTimestamps.clear();
    _currentData = SensorModel(
      ldr1: 500, ldr2: 500, ldr3: 500, ldr4: 500,
      servoX: 90.0, servoY: 75.0,
      kpH: 1.5, kiH: 0.3, kdH: 0.7,
      kpV: 1.2, kiV: 0.2, kdV: 0.5,
      mode: 'Auto',
      voltage: 12.0, current: 1.0, power: 12.0,
      lastErrorX: 0.0, lastErrorY: 0.0,
    );
    _simTime = 0.0;
    _sunAngleX = 90.0;
    _sunAngleY = 75.0;

    _simulationTimer = Timer.periodic(
      const Duration(milliseconds: 250), (_) => _tickSimulation());
    notifyListeners();
  }

  void stopSimulation() {
    _simulationTimer?.cancel();
    _simulationTimer = null;
    _status = ConnectionStatus.disconnected;
    notifyListeners();
  }

  void _tickSimulation() {
    if (_status != ConnectionStatus.simulating) return;

    _simTime += 0.25;
    _sunAngleX = 90.0 + 45.0 * sin(_simTime * 0.5);
    _sunAngleY = 75.0 + 35.0 * cos(_simTime * 0.3);

    double currentX = _currentData.servoX;
    double currentY = _currentData.servoY;

    if (_isTracking && _currentData.mode == 'Auto') {
      double errX = _sunAngleX - currentX;
      double errY = _sunAngleY - currentY;
      currentX = (currentX + errX * 0.12 * _currentData.kpH).clamp(0.0, 180.0);
      currentY = (currentY + errY * 0.12 * _currentData.kpV).clamp(30.0, 130.0);
    }

    double diffX = currentX - _sunAngleX;
    double diffY = currentY - _sunAngleY;
    int baseLight = 1200;
    double distSq = (diffX * diffX) + (diffY * diffY);
    double alignmentFactor = max(0.0, 1.0 - (sqrt(distSq) / 120.0));

    double ldr1Factor = (1.0 - (diffX / 180.0).clamp(-0.5, 0.5)) *
        (1.0 + (diffY / 180.0).clamp(-0.5, 0.5));
    double ldr2Factor = (1.0 + (diffX / 180.0).clamp(-0.5, 0.5)) *
        (1.0 + (diffY / 180.0).clamp(-0.5, 0.5));
    double ldr3Factor = (1.0 - (diffX / 180.0).clamp(-0.5, 0.5)) *
        (1.0 - (diffY / 180.0).clamp(-0.5, 0.5));
    double ldr4Factor = (1.0 + (diffX / 180.0).clamp(-0.5, 0.5)) *
        (1.0 - (diffY / 180.0).clamp(-0.5, 0.5));

    int ldr1 = (baseLight + 2600 * alignmentFactor * ldr1Factor).round().clamp(0, 4095);
    int ldr2 = (baseLight + 2600 * alignmentFactor * ldr2Factor).round().clamp(0, 4095);
    int ldr3 = (baseLight + 2600 * alignmentFactor * ldr3Factor).round().clamp(0, 4095);
    int ldr4 = (baseLight + 2600 * alignmentFactor * ldr4Factor).round().clamp(0, 4095);

    double avgLightFactor = (ldr1 + ldr2 + ldr3 + ldr4) / 16380.0;
    double vYield = 8.0 + (13.6 - 8.0) * alignmentFactor * avgLightFactor;
    double aYield = 1.45 * alignmentFactor * avgLightFactor;
    if (!_isTracking && _currentData.mode == 'Auto') {
      aYield *= 0.3;
      vYield *= 0.7;
    }

    int avt = (ldr1 + ldr2) ~/ 2;
    int avd = (ldr3 + ldr4) ~/ 2;
    int avl = (ldr1 + ldr3) ~/ 2;
    int avr = (ldr2 + ldr4) ~/ 2;
    double simulatedErrorX = (avl - avr) / 4095.0;
    double simulatedErrorY = (avt - avd) / 4095.0;

    _updateCurrentData(SensorModel(
      ldr1: ldr1, ldr2: ldr2, ldr3: ldr3, ldr4: ldr4,
      servoX: double.parse(currentX.toStringAsFixed(1)),
      servoY: double.parse(currentY.toStringAsFixed(1)),
      kpH: _currentData.kpH, kiH: _currentData.kiH, kdH: _currentData.kdH,
      kpV: _currentData.kpV, kiV: _currentData.kiV, kdV: _currentData.kdV,
      mode: _currentData.mode,
      voltage: double.parse(vYield.toStringAsFixed(1)),
      current: double.parse(aYield.toStringAsFixed(2)),
      power: double.parse((vYield * aYield).toStringAsFixed(1)),
      lastErrorX: double.parse(simulatedErrorX.toStringAsFixed(4)),
      lastErrorY: double.parse(simulatedErrorY.toStringAsFixed(4)),
    ));
  }

  @override
  void dispose() {
    _simulationTimer?.cancel();
    _wsSubscription?.cancel();
    _espService.disconnectWebSocket();
    super.dispose();
  }
}
