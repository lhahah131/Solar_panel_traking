import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

class EspService {
  WebSocketChannel? _channel;

  // Set PID parameters on ESP32 via HTTP GET (often preferred for ESP32 simplicity)
  Future<bool> updatePid(String ip, String axis, double kp, double ki, double kd) async {
    try {
      final String urlStr;
      if (axis == 'h') {
        urlStr = 'http://$ip/api/pid?axis=h&kp=$kp&ki=$ki&kd=$kd&kph=$kp&kih=$ki&kdh=$kd';
      } else {
        urlStr = 'http://$ip/api/pid?axis=v&kp=$kp&ki=$ki&kd=$kd&kpv=$kp&kiv=$ki&kdv=$kd';
      }
      final url = Uri.parse(urlStr);
      final response = await http.get(url).timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // Set Control Mode (Auto / Manual) on ESP32 via HTTP GET
  Future<bool> setMode(String ip, String mode) async {
    try {
      final url = Uri.parse('http://$ip/api/mode?val=$mode');
      final response = await http.get(url).timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // Send Manual Control Direction Command on ESP32 via HTTP GET
  Future<bool> sendManualCommand(String ip, String direction) async {
    try {
      final url = Uri.parse('http://$ip/api/manual?dir=$direction');
      final response = await http.get(url).timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // Send Manual Control Position Command to ESP32 via HTTP GET
  Future<bool> sendManualPositions(String ip, double servoX, double servoY) async {
    try {
      final url = Uri.parse('http://$ip/api/manual?servoX=$servoX&servoY=$servoY');
      final response = await http.get(url).timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // Start or Stop Tracking system on ESP32
  Future<bool> toggleTracking(String ip, bool start) async {
    try {
      final status = start ? 'start' : 'stop';
      final url = Uri.parse('http://$ip/api/track?status=$status');
      final response = await http.get(url).timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // Connect to WebSocket on ESP32
  Stream<dynamic> connectWebSocket(String ip, String port) {
    disconnectWebSocket();
    final wsUrl = Uri.parse('ws://$ip:$port/ws');
    _channel = WebSocketChannel.connect(wsUrl);
    return _channel!.stream;
  }

  // Disconnect WebSocket
  void disconnectWebSocket() {
    _channel?.sink.close();
    _channel = null;
  }
}
