import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/sensor_model.dart';
import '../services/esp_service.dart';
import '../utils/constants.dart';

enum ConnectionStatus { disconnected, connecting, connected, simulating }

class SensorProvider with ChangeNotifier {
  final EspService _espService = EspService();
  
  // Connection states
  ConnectionStatus _status = ConnectionStatus.disconnected;
  String _espIp = AppConstants.defaultEspIp;
  String _wsPort = AppConstants.defaultWsPort;
  String _errorMessage = '';

  // Data states
  SensorModel _currentData = SensorModel.initial();
  final List<SensorModel> _history = [];
  bool _isTracking = true;

  // Simulation variables
  Timer? _simulationTimer;
  double _sunAngleX = 90.0;
  double _sunAngleY = 90.0;
  double _simTime = 0.0;

  // Stream subscription
  StreamSubscription? _wsSubscription;

  // Getters
  ConnectionStatus get status => _status;
  String get espIp => _espIp;
  String get wsPort => _wsPort;
  String get errorMessage => _errorMessage;
  SensorModel get currentData => _currentData;
  List<SensorModel> get history => _history;
  bool get isTracking => _isTracking;

  // Update ESP IP & WebSocket Port
  void updateConnectionSettings(String ip, String wsPort) {
    _espIp = ip;
    _wsPort = wsPort;
    notifyListeners();
  }

  // Connect to ESP32 Websocket
  void connect() {
    if (_status == ConnectionStatus.simulating) {
      stopSimulation();
    }
    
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
        onError: (err) {
          _handleDisconnect('Connection error: $err');
        },
        onDone: () {
          _handleDisconnect('Connection closed by ESP32.');
        },
      );

      // Timeout safety for connecting state
      Future.delayed(const Duration(seconds: 4), () {
        if (_status == ConnectionStatus.connecting) {
          _handleDisconnect('Connection timeout. Check IP address.');
        }
      });
    } catch (e) {
      _handleDisconnect('Failed to connect: $e');
    }
  }

  // Disconnect from ESP32
  void disconnect() {
    _espService.disconnectWebSocket();
    _wsSubscription?.cancel();
    _status = ConnectionStatus.disconnected;
    notifyListeners();
  }

  // Handle Disconnect state
  void _handleDisconnect(String message) {
    _espService.disconnectWebSocket();
    _wsSubscription?.cancel();
    _status = ConnectionStatus.disconnected;
    _errorMessage = message;
    notifyListeners();
  }

  // Parse websocket payload
  void _parseAndAddData(String jsonString) {
    // Tampilkan pengiriman data yang diterima dari ESP32 di konsol run
    debugPrint("WS Received: $jsonString");
    try {
      final Map<String, dynamic> parsed = json.decode(jsonString);
      final newData = SensorModel.fromJson(parsed);
      _updateCurrentData(newData);
    } catch (e) {
      debugPrint("WS Parse Error: $e");
    }
  }

  // Update current telemetry and history
  void _updateCurrentData(SensorModel newData) {
    _currentData = newData;
    _history.add(_currentData);
    if (_history.length > 30) {
      _history.removeAt(0);
    }
    notifyListeners();
  }

  // Toggle Tracking (Start/Stop)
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

  // Set Control Mode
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

  // Update PID Configuration
  Future<bool> updatePid(double kp, double ki, double kd) async {
    if (_status == ConnectionStatus.simulating) {
      _currentData = _currentData.copyWith(kp: kp, ki: ki, kd: kd);
      notifyListeners();
      return true;
    }

    final success = await _espService.updatePid(_espIp, kp, ki, kd);
    if (success) {
      _currentData = _currentData.copyWith(kp: kp, ki: ki, kd: kd);
      notifyListeners();
      return true;
    }
    return false;
  }

  // Update PID locally (without sending to ESP32)
  void updatePidLocal(double kp, double ki, double kd) {
    _currentData = _currentData.copyWith(kp: kp, ki: ki, kd: kd);
    notifyListeners();
  }

  // Send Manual Servo Adjust Commands
  Future<void> sendManualCommand(String direction) async {
    if (_currentData.mode != 'Manual') return;

    if (_status == ConnectionStatus.simulating) {
      double step = 5.0;
      double newX = _currentData.servoX;
      double newY = _currentData.servoY;

      if (direction == 'left') newX = max(0, newX - step);
      if (direction == 'right') newX = min(180, newX + step);
      if (direction == 'up') newY = min(180, newY + step);
      if (direction == 'down') newY = max(0, newY - step);

      _currentData = _currentData.copyWith(servoX: newX, servoY: newY);
      notifyListeners();
      return;
    }

    await _espService.sendManualCommand(_espIp, direction);
  }

  // Toggle Mock Simulation Mode
  void toggleSimulation() {
    if (_status == ConnectionStatus.simulating) {
      stopSimulation();
    } else {
      startSimulation();
    }
  }

  // Start simulation loop
  void startSimulation() {
    disconnect();
    _status = ConnectionStatus.simulating;
    _history.clear();
    _currentData = SensorModel(
      ldr1: 500,
      ldr2: 500,
      ldr3: 500,
      ldr4: 500,
      servoX: 90.0,
      servoY: 90.0,
      kp: 1.5,
      ki: 0.3,
      kd: 0.7,
      mode: 'Auto',
      voltage: 12.0,
      current: 1.0,
      power: 12.0,
    );
    
    _simTime = 0.0;
    _sunAngleX = 90.0;
    _sunAngleY = 90.0;

    _simulationTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      _tickSimulation();
    });

    notifyListeners();
  }

  // Stop simulation loop
  void stopSimulation() {
    _simulationTimer?.cancel();
    _simulationTimer = null;
    _status = ConnectionStatus.disconnected;
    notifyListeners();
  }

  // Physics and PID simulation step
  void _tickSimulation() {
    if (_status != ConnectionStatus.simulating) return;

    _simTime += 0.05;
    
    // Simulate a slow-moving sun path
    // Moves back and forth across X (45 to 135 deg) and Y (30 to 150 deg)
    _sunAngleX = 90.0 + 45.0 * sin(_simTime * 0.5);
    _sunAngleY = 90.0 + 35.0 * cos(_simTime * 0.3);

    double currentX = _currentData.servoX;
    double currentY = _currentData.servoY;

    if (_isTracking) {
      if (_currentData.mode == 'Auto') {
        // PID loop emulation: Servos move towards sun angle
        // Step depends on Kp factor
        double errX = _sunAngleX - currentX;
        double errY = _sunAngleY - currentY;

        double responseRate = 0.12 * _currentData.kp;
        
        currentX = (currentX + errX * responseRate).clamp(0.0, 180.0);
        currentY = (currentY + errY * responseRate).clamp(0.0, 180.0);
      }
    }

    // Calculate LDR readings based on alignment between Servo angles and the virtual Sun position.
    // LDR Layout:
    // LDR1: Top-Left (TL)
    // LDR2: Top-Right (TR)
    // LDR3: Bottom-Left (BL)
    // LDR4: Bottom-Right (BR)
    
    double diffX = currentX - _sunAngleX;
    double diffY = currentY - _sunAngleY;

    // Base background light
    int baseLight = 1200;
    
    // Sunlight addition (max 2600) decreases with alignment error
    double distSq = (diffX * diffX) + (diffY * diffY);
    double alignmentError = sqrt(distSq);
    double alignmentFactor = max(0.0, 1.0 - (alignmentError / 120.0)); // 1.0 = perfect alignment

    // Individual LDR values based on which direction light is hitting
    // e.g. if diffX > 0 (servos turned too far right), then left sensors (LDR1, LDR3) get less light,
    // right sensors (LDR2, LDR4) get more light.
    double ldr1Factor = (1.0 - (diffX / 180.0).clamp(-0.5, 0.5)) * (1.0 + (diffY / 180.0).clamp(-0.5, 0.5));
    double ldr2Factor = (1.0 + (diffX / 180.0).clamp(-0.5, 0.5)) * (1.0 + (diffY / 180.0).clamp(-0.5, 0.5));
    double ldr3Factor = (1.0 - (diffX / 180.0).clamp(-0.5, 0.5)) * (1.0 - (diffY / 180.0).clamp(-0.5, 0.5));
    double ldr4Factor = (1.0 + (diffX / 180.0).clamp(-0.5, 0.5)) * (1.0 - (diffY / 180.0).clamp(-0.5, 0.5));

    int ldr1 = (baseLight + 2600 * alignmentFactor * ldr1Factor).round().clamp(0, 4095);
    int ldr2 = (baseLight + 2600 * alignmentFactor * ldr2Factor).round().clamp(0, 4095);
    int ldr3 = (baseLight + 2600 * alignmentFactor * ldr3Factor).round().clamp(0, 4095);
    int ldr4 = (baseLight + 2600 * alignmentFactor * ldr4Factor).round().clamp(0, 4095);

    // Calculate electrical yields based on alignment
    double maxVolt = 13.6;
    double maxAmp = 1.45;
    
    // Voltage increases with light intensity (average)
    double avgLightFactor = (ldr1 + ldr2 + ldr3 + ldr4) / 16380.0;
    double vYield = 8.0 + (maxVolt - 8.0) * alignmentFactor * avgLightFactor;
    double aYield = maxAmp * alignmentFactor * avgLightFactor;
    
    if (!_isTracking && _currentData.mode == 'Auto') {
      // If tracking stopped in Auto, performance drops over time as sun moves away
      aYield *= 0.3;
      vYield *= 0.7;
    }

    double voltage = double.parse((vYield).toStringAsFixed(1));
    double current = double.parse((aYield).toStringAsFixed(2));
    double power = double.parse((voltage * current).toStringAsFixed(1));

    _updateCurrentData(SensorModel(
      ldr1: ldr1,
      ldr2: ldr2,
      ldr3: ldr3,
      ldr4: ldr4,
      servoX: double.parse(currentX.toStringAsFixed(1)),
      servoY: double.parse(currentY.toStringAsFixed(1)),
      kp: _currentData.kp,
      ki: _currentData.ki,
      kd: _currentData.kd,
      mode: _currentData.mode,
      voltage: voltage,
      current: current,
      power: power,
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
