#include <Arduino.h>
#include <WiFi.h>
#include <WebServer.h>
#include <WebSocketsServer.h>
#include <ESP32Servo.h>
#include <Preferences.h>

// Wi-Fi Access Point Configuration
const char* ssid = "SolarTrackerAP";
const char* password = "12345678";

// Servers
WebServer server(80);
WebSocketsServer webSocket(81);

// Servo configuration
#define SERVO_H 26
#define SERVO_V 27

Servo horizontal;
Servo vertical;
bool servosAttached = false; // FIX #1: Track servo attachment state

// Servo positions (stored as float for smooth PID accumulation)
float servohori = 90.0;
float servovert = 90.0;

// LDR configuration
#define LDR_LT 34   // Top Left (LDR 1) — ADC1_CH6
#define LDR_RT 35   // Top Right (LDR 2) — ADC1_CH7
#define LDR_LD 32   // Bottom Left (LDR 3) — ADC1_CH4
#define LDR_RD 33   // Bottom Right (LDR 4) — ADC1_CH5

// PID Constants
float Kp = 1.0;
float Ki = 0.0;
float Kd = 0.0;

// FIX #5: Use enum instead of String for mode and direction
enum TrackerMode { MODE_AUTO, MODE_MANUAL };
enum ManualDirection { DIR_STOP, DIR_LEFT, DIR_RIGHT, DIR_UP, DIR_DOWN };

TrackerMode trackerMode = MODE_AUTO;
bool isTracking = true;
ManualDirection manualDir = DIR_STOP;

// PID state variables
float last_error_h = 0.0;
float integral_h = 0.0;
float last_error_v = 0.0;
float integral_v = 0.0;

unsigned long lastTime = 0;
unsigned long lastTelemetryTime = 0;

Preferences preferences;

// ==================================================
// SERVO MANAGEMENT (FIX #1: Lazy attach/detach)
// ==================================================

void attachServos() {
  if (!servosAttached) {
    horizontal.attach(SERVO_H);
    vertical.attach(SERVO_V);
    horizontal.write((int)servohori);
    vertical.write((int)servovert);
    servosAttached = true;
    Serial.println("Servos attached");
  }
}

void detachServos() {
  if (servosAttached) {
    horizontal.detach();
    vertical.detach();
    servosAttached = false;
    Serial.println("Servos detached");
  }
}

void writeServoH(int angle) {
  attachServos();
  horizontal.write(angle);
}

void writeServoV(int angle) {
  attachServos();
  vertical.write(angle);
}

// ==================================================
// HTTP SERVER HANDLERS
// ==================================================

void handlePid() {
  if (server.hasArg("kp")) Kp = server.arg("kp").toFloat();
  if (server.hasArg("ki")) Ki = server.arg("ki").toFloat();
  if (server.hasArg("kd")) Kd = server.arg("kd").toFloat();

  // Save to Preferences (Flash Memory)
  preferences.begin("solar", false);
  preferences.putFloat("kp", Kp);
  preferences.putFloat("ki", Ki);
  preferences.putFloat("kd", Kd);
  preferences.end();

  Serial.printf("PID Updated: Kp=%.2f, Ki=%.2f, Kd=%.2f\n", Kp, Ki, Kd);

  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "text/plain", "OK");
}

void handleMode() {
  if (server.hasArg("val")) {
    String val = server.arg("val");
    // FIX #5: Parse string to enum
    if (val == "Auto") {
      trackerMode = MODE_AUTO;
    } else {
      trackerMode = MODE_MANUAL;
    }

    preferences.begin("solar", false);
    preferences.putString("mode", val);
    preferences.end();

    Serial.printf("Mode Updated: %s\n", val.c_str());
  }
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "text/plain", "OK");
}

void handleManual() {
  if (server.hasArg("dir")) {
    String dir = server.arg("dir");
    // FIX #5: Parse string to enum
    if (dir == "left") manualDir = DIR_LEFT;
    else if (dir == "right") manualDir = DIR_RIGHT;
    else if (dir == "up") manualDir = DIR_UP;
    else if (dir == "down") manualDir = DIR_DOWN;
    else manualDir = DIR_STOP;

    Serial.printf("Manual Command: %s\n", dir.c_str());
  }
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "text/plain", "OK");
}

void handleTrack() {
  if (server.hasArg("status")) {
    String status = server.arg("status");
    isTracking = (status == "start");

    // FIX #1: Detach servos when tracking is stopped (reduces WiFi interference)
    if (!isTracking && trackerMode == MODE_AUTO) {
      detachServos();
    }

    Serial.printf("Tracking Toggled: %s\n", isTracking ? "Started" : "Stopped");
  }
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "text/plain", "OK");
}

void handleNotFound() {
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(404, "text/plain", "Not Found");
}

// ==================================================
// WEBSOCKET SERVER HANDLER
// ==================================================

void webSocketEvent(uint8_t num, WStype_t type, uint8_t * payload, size_t length) {
  switch(type) {
    case WStype_DISCONNECTED:
      Serial.printf("[%u] Client Disconnected\n", num);
      break;
    case WStype_CONNECTED: {
      IPAddress ip = webSocket.remoteIP(num);
      Serial.printf("[%u] Client Connected from %s\n", num, ip.toString().c_str());
      break;
    }
    case WStype_TEXT:
      Serial.printf("[%u] Received Text: %s\n", num, payload);
      break;
    default:
      break;
  }
}

// FIX #4: Use stack-allocated char buffer instead of JsonDocument + String
void sendTelemetry() {
  int lt = analogRead(LDR_LT);
  int rt = analogRead(LDR_RT);
  yield(); // FIX #7: Give WiFi stack time between ADC reads
  int ld = analogRead(LDR_LD);
  int rd = analogRead(LDR_RD);

  // Calculate light intensity based on LDR readings (0 = bright, 4095 = dark)
  float avgLdr = (lt + rt + ld + rd) / 4.0;
  float intensity = 1.0 - (avgLdr / 4095.0);
  if (intensity < 0.0) intensity = 0.0;
  if (intensity > 1.0) intensity = 1.0;

  // Calculate voltage dynamically based on light intensity
  float voltage = intensity * 18.0; // Max 18V under full light
  
  // Base current from light intensity + motor load if servos are moving
  float motorLoad = (trackerMode == MODE_AUTO && isTracking) ? 0.2 : 0.0;
  if (manualDir != DIR_STOP && trackerMode == MODE_MANUAL) motorLoad = 0.4;
  
  float current = (intensity * 1.2) + motorLoad; // Max 1.2A + motor load
  float power = voltage * current;

  // Mode string for JSON
  const char* modeStr = (trackerMode == MODE_AUTO) ? "Auto" : "Manual";

  // FIX #4: Stack-allocated buffer — no heap fragmentation
  char buffer[300];
  snprintf(buffer, sizeof(buffer),
    "{\"ldr1\":%d,\"ldr2\":%d,\"ldr3\":%d,\"ldr4\":%d,"
    "\"servoX\":%d,\"servoY\":%d,"
    "\"kp\":%.2f,\"ki\":%.2f,\"kd\":%.2f,"
    "\"mode\":\"%s\","
    "\"voltage\":%.2f,\"current\":%.2f,\"power\":%.2f}",
    lt, rt, ld, rd,
    (int)servohori, (int)servovert,
    Kp, Ki, Kd,
    modeStr,
    voltage, current, power);

  webSocket.broadcastTXT(buffer);
}

// ==================================================
// ARDUINO SETUP & LOOP
// ==================================================

void setup() {
  Serial.begin(115200);

  // FIX #9: Seed random number generator
  randomSeed(analogRead(0));

  // Load configuration from Flash memory
  preferences.begin("solar", true);
  Kp = preferences.getFloat("kp", 1.0);
  Ki = preferences.getFloat("ki", 0.0);
  Kd = preferences.getFloat("kd", 0.0);
  String savedMode = preferences.getString("mode", "Auto");
  trackerMode = (savedMode == "Auto") ? MODE_AUTO : MODE_MANUAL;
  preferences.end();

  // FIX #2 + #3: Initialize WiFi FIRST, before servos
  IPAddress local_IP(192, 168, 4, 1);
  IPAddress gateway(192, 168, 4, 1);
  IPAddress subnet(255, 255, 255, 0);

  WiFi.mode(WIFI_AP);              // FIX #2: Force AP-only mode (no background STA scanning)
  WiFi.softAPConfig(local_IP, gateway, subnet);
  WiFi.softAP(ssid, password);
  delay(100); // Let AP stabilize

  Serial.println("\n==========================================");
  Serial.println("         Solar Tracker AP Started         ");
  Serial.println("==========================================");
  Serial.print("SSID      : "); Serial.println(ssid);
  Serial.print("IP Address: "); Serial.println(WiFi.softAPIP());
  Serial.print("Free Heap : "); Serial.print(ESP.getFreeHeap()); Serial.println(" bytes");
  Serial.println("==========================================");

  // Configure HTTP APIs
  server.on("/api/pid", handlePid);
  server.on("/api/mode", handleMode);
  server.on("/api/manual", handleManual);
  server.on("/api/track", handleTrack);
  server.onNotFound(handleNotFound);
  server.begin();
  Serial.println("HTTP server started on port 80");

  // Configure WebSockets
  webSocket.begin();
  webSocket.onEvent(webSocketEvent);
  Serial.println("WebSocket server started on port 81");

  // FIX #3: Attach servos AFTER WiFi is fully initialized
  // Only attach if tracking is active
  if (isTracking && trackerMode == MODE_AUTO) {
    attachServos();
  }

  lastTime = millis();
}

void loop() {
  // Handle server communication
  server.handleClient();
  webSocket.loop();
  yield(); // FIX #7: Give WiFi task CPU time after network processing

  unsigned long currentTime = millis();
  float dt = (currentTime - lastTime) / 1000.0;

  // Protect against timer rollover or large pauses
  if (dt < 0.01 || dt > 1.0) {
    dt = 0.05;
  }
  lastTime = currentTime;

  // FIX #6: Read analog values with yield between pairs
  int lt = analogRead(LDR_LT);
  int rt = analogRead(LDR_RT);
  yield();  // FIX #7: Yield between ADC read pairs
  int ld = analogRead(LDR_LD);
  int rd = analogRead(LDR_RD);

  int avt = (lt + rt) / 2;
  int avd = (ld + rd) / 2;
  int avl = (lt + ld) / 2;
  int avr = (rt + rd) / 2;

  int tol = 150;

  // FIX #5: Enum comparisons instead of String comparisons
  if (trackerMode == MODE_AUTO) {
    if (isTracking) {
      // PID Solar Tracking Logic
      float error_h = (avl - avr) / 4095.0;
      float error_v = (avt - avd) / 4095.0;

      // Horizontal control
      if (abs(avl - avr) > tol) {
        integral_h += error_h * dt;
        integral_h = constrain(integral_h, -5.0, 5.0);
        float derivative_h = (error_h - last_error_h) / dt;
        float output_h = Kp * error_h + Ki * integral_h + Kd * derivative_h;

        servohori += output_h * 5.0;
        servohori = constrain(servohori, 0.0, 180.0);
        writeServoH((int)servohori); // FIX #1: Lazy attach

        last_error_h = error_h;
      } else {
        integral_h = 0.0;
        last_error_h = 0.0;
      }

      // Vertical control
      if (abs(avt - avd) > tol) {
        integral_v += error_v * dt;
        integral_v = constrain(integral_v, -5.0, 5.0);
        float derivative_v = (error_v - last_error_v) / dt;
        float output_v = Kp * error_v + Ki * integral_v + Kd * derivative_v;

        servovert -= output_v * 5.0;
        servovert = constrain(servovert, 0.0, 180.0);
        writeServoV((int)servovert); // FIX #1: Lazy attach

        last_error_v = error_v;
      } else {
        integral_v = 0.0;
        last_error_v = 0.0;
      }
    }
  }
  else if (trackerMode == MODE_MANUAL) { // FIX #5: Enum comparison
    if (manualDir != DIR_STOP) {
      float manual_step = 2.0;
      if (manualDir == DIR_LEFT) {
        servohori = constrain(servohori - manual_step, 0.0, 180.0);
        writeServoH((int)servohori);
      }
      else if (manualDir == DIR_RIGHT) {
        servohori = constrain(servohori + manual_step, 0.0, 180.0);
        writeServoH((int)servohori);
      }
      else if (manualDir == DIR_UP) {
        servovert = constrain(servovert + manual_step, 0.0, 180.0);
        writeServoV((int)servovert);
      }
      else if (manualDir == DIR_DOWN) {
        servovert = constrain(servovert - manual_step, 0.0, 180.0);
        writeServoV((int)servovert);
      }
    }
  }

  // Telemetry broadcast at 4Hz (every 250ms)
  if (currentTime - lastTelemetryTime >= 250) {
    lastTelemetryTime = currentTime;
    sendTelemetry();
  }

  // Debug system info every 5 seconds
  static unsigned long lastDebug = 0;
  if (millis() - lastDebug > 5000) {
    lastDebug = millis();
    Serial.println("===== SYSTEM INFO =====");
    Serial.print("Free Heap: ");
    Serial.println(ESP.getFreeHeap());
    Serial.print("Min Free Heap: ");
    Serial.println(ESP.getMinFreeHeap());
    Serial.print("Connected Clients: ");
    Serial.println(WiFi.softAPgetStationNum());
    Serial.println("=======================");
  }

  delay(50); // Loop speed control (~20Hz frequency)
}