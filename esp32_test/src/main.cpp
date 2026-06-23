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
bool servosAttached = false; // Track servo attachment state

// Servo positions (stored as float for smooth PID accumulation)
float servohori = 90.0;
float servovert = 45.0;

// LDR configuration
#define LDR_LT 34   // Top Left (LDR 1) — ADC1_CH6
#define LDR_RT 35   // Top Right (LDR 2) — ADC1_CH7
#define LDR_LD 32   // Bottom Left (LDR 3) — ADC1_CH4
#define LDR_RD 33   // Bottom Right (LDR 4) — ADC1_CH5

// PID Constants
float Kp_h = 1.0;
float Ki_h = 0.0;
float Kd_h = 0.0;

float Kp_v = 1.0;
float Ki_v = 0.0;
float Kd_v = 0.0;

enum TrackerMode { MODE_AUTO, MODE_MANUAL };
enum ManualDirection {
  DIR_STOP,
  DIR_LEFT,
  DIR_RIGHT,
  DIR_UP,
  DIR_DOWN,
  DIR_UP_LEFT,
  DIR_UP_RIGHT,
  DIR_DOWN_LEFT,
  DIR_DOWN_RIGHT
};

TrackerMode trackerMode = MODE_AUTO;
bool isTracking = true;
ManualDirection manualDir = DIR_STOP;

// PID state variables
float last_error_h = 0.0;
float integral_h = 0.0;
float last_error_v = 0.0;
float integral_v = 0.0;

unsigned long lastTime = 0;
unsigned long lastServoWriteTime = 0;

Preferences preferences;

// ==================================================
// SHARED SYSTEM STATE & MUTEX FOR DUAL-CORE
// ==================================================
struct SystemState {
  // Telemetry (written by Core 1, read by Core 0)
  int ldr_lt;
  int ldr_rt;
  int ldr_ld;
  int ldr_rd;
  float servohori;
  float servovert;
  float last_error_h;
  float last_error_v;

  // Control/Config (written by Core 0, read by Core 1)
  TrackerMode trackerMode;
  bool isTracking;
  ManualDirection manualDir;
  float Kp_h, Ki_h, Kd_h;
  float Kp_v, Ki_v, Kd_v;
};

SystemState sysState;
SemaphoreHandle_t stateMutex = NULL;

TaskHandle_t NetworkTaskHandle = NULL;

// ==================================================
// SERVO MANAGEMENT (Confined to Core 1)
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
// HTTP SERVER HANDLERS (Core 0 context)
// ==================================================

void handlePid() {
  String axis = "h";
  if (server.hasArg("axis")) axis = server.arg("axis");

  float kp = 0.0, ki = 0.0, kd = 0.0;
  bool updated = false;

  preferences.begin("solar", false);
  if (axis == "h") {
    if (server.hasArg("kp")) { kp = server.arg("kp").toFloat(); updated = true; }
    if (server.hasArg("ki")) { ki = server.arg("ki").toFloat(); updated = true; }
    if (server.hasArg("kd")) { kd = server.arg("kd").toFloat(); updated = true; }
    if (updated) {
      if (xSemaphoreTake(stateMutex, pdMS_TO_TICKS(10)) == pdTRUE) {
        if (server.hasArg("kp")) sysState.Kp_h = kp;
        if (server.hasArg("ki")) sysState.Ki_h = ki;
        if (server.hasArg("kd")) sysState.Kd_h = kd;
        xSemaphoreGive(stateMutex);
      }
      preferences.putFloat("kph", sysState.Kp_h);
      preferences.putFloat("kih", sysState.Ki_h);
      preferences.putFloat("kdh", sysState.Kd_h);
      Serial.printf("Horizontal PID Updated: Kp=%.2f, Ki=%.2f, Kd=%.2f\n", sysState.Kp_h, sysState.Ki_h, sysState.Kd_h);
    }
  } else if (axis == "v") {
    if (server.hasArg("kp")) { kp = server.arg("kp").toFloat(); updated = true; }
    if (server.hasArg("ki")) { ki = server.arg("ki").toFloat(); updated = true; }
    if (server.hasArg("kd")) { kd = server.arg("kd").toFloat(); updated = true; }
    if (updated) {
      if (xSemaphoreTake(stateMutex, pdMS_TO_TICKS(10)) == pdTRUE) {
        if (server.hasArg("kp")) sysState.Kp_v = kp;
        if (server.hasArg("ki")) sysState.Ki_v = ki;
        if (server.hasArg("kd")) sysState.Kd_v = kd;
        xSemaphoreGive(stateMutex);
      }
      preferences.putFloat("kpv", sysState.Kp_v);
      preferences.putFloat("kiv", sysState.Ki_v);
      preferences.putFloat("kdv", sysState.Kd_v);
      Serial.printf("Vertical PID Updated: Kp=%.2f, Ki=%.2f, Kd=%.2f\n", sysState.Kp_v, sysState.Ki_v, sysState.Kd_v);
    }
  }
  preferences.end();

  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "text/plain", "OK");
}

void handleMode() {
  if (server.hasArg("val")) {
    String val = server.arg("val");
    TrackerMode mode = (val == "Auto") ? MODE_AUTO : MODE_MANUAL;

    if (xSemaphoreTake(stateMutex, pdMS_TO_TICKS(10)) == pdTRUE) {
      sysState.trackerMode = mode;
      xSemaphoreGive(stateMutex);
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
  bool updated = false;
  float targetX = -1.0;
  float targetY = -1.0;

  if (server.hasArg("servoX")) {
    targetX = server.arg("servoX").toFloat();
    updated = true;
  } else if (server.hasArg("x")) {
    targetX = server.arg("x").toFloat();
    updated = true;
  }

  if (server.hasArg("servoY")) {
    targetY = server.arg("servoY").toFloat();
    updated = true;
  } else if (server.hasArg("y")) {
    targetY = server.arg("y").toFloat();
    updated = true;
  }

  if (updated) {
    if (xSemaphoreTake(stateMutex, pdMS_TO_TICKS(10)) == pdTRUE) {
      if (targetX >= 0.0) sysState.servohori = constrain(targetX, 0.0, 180.0);
      if (targetY >= 0.0) sysState.servovert = constrain(targetY, 30.0, 130.0);
      sysState.manualDir = DIR_STOP; // clear directional step mode
      xSemaphoreGive(stateMutex);
    }
    Serial.printf("Manual Servo Set: X=%.2f, Y=%.2f\n", targetX, targetY);
  }

  if (server.hasArg("dir")) {
    String dir = server.arg("dir");
    ManualDirection d = DIR_STOP;
    if (dir == "left") d = DIR_LEFT;
    else if (dir == "right") d = DIR_RIGHT;
    else if (dir == "up") d = DIR_UP;
    else if (dir == "down") d = DIR_DOWN;
    else if (dir == "upleft" || dir == "up_left") d = DIR_UP_LEFT;
    else if (dir == "upright" || dir == "up_right") d = DIR_UP_RIGHT;
    else if (dir == "downleft" || dir == "down_left") d = DIR_DOWN_LEFT;
    else if (dir == "downright" || dir == "down_right") d = DIR_DOWN_RIGHT;
    else if (dir == "stop") d = DIR_STOP;

    if (xSemaphoreTake(stateMutex, pdMS_TO_TICKS(10)) == pdTRUE) {
      sysState.manualDir = d;
      xSemaphoreGive(stateMutex);
    }

    Serial.printf("Manual Command: %s\n", dir.c_str());
  }
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "text/plain", "OK");
}

void handleTrack() {
  if (server.hasArg("status")) {
    String status = server.arg("status");
    bool tracking = (status == "start");

    if (xSemaphoreTake(stateMutex, pdMS_TO_TICKS(10)) == pdTRUE) {
      sysState.isTracking = tracking;
      xSemaphoreGive(stateMutex);
    }

    Serial.printf("Tracking Toggled: %s\n", tracking ? "Started" : "Stopped");
  }
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "text/plain", "OK");
}

void handleNotFound() {
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(404, "text/plain", "Not Found");
}

// ==================================================
// WEBSOCKET SERVER HANDLER (Core 0 context)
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

// ==================================================
// TELEMETRY TRANSMISSION (Core 0 context)
// ==================================================

void sendTelemetry() {
  int lt = 0, rt = 0, ld = 0, rd = 0;
  float sh = 90.0, sv = 45.0;
  float kp_h = 1.0, ki_h = 0.0, kd_h = 0.0;
  float kp_v = 1.0, ki_v = 0.0, kd_v = 0.0;
  TrackerMode mode = MODE_AUTO;
  bool tracking = false;
  ManualDirection dir = DIR_STOP;
  float err_h = 0.0, err_v = 0.0;

  // Safely copy values from sysState
  if (xSemaphoreTake(stateMutex, pdMS_TO_TICKS(10)) == pdTRUE) {
    lt = sysState.ldr_lt;
    rt = sysState.ldr_rt;
    ld = sysState.ldr_ld;
    rd = sysState.ldr_rd;
    sh = sysState.servohori;
    sv = sysState.servovert;
    kp_h = sysState.Kp_h;
    ki_h = sysState.Ki_h;
    kd_h = sysState.Kd_h;
    kp_v = sysState.Kp_v;
    ki_v = sysState.Ki_v;
    kd_v = sysState.Kd_v;
    mode = sysState.trackerMode;
    tracking = sysState.isTracking;
    dir = sysState.manualDir;
    err_h = sysState.last_error_h;
    err_v = sysState.last_error_v;
    xSemaphoreGive(stateMutex);
  }

  // Calculate light intensity based on LDR readings (0 = bright, 4095 = dark)
  float avgLdr = (lt + rt + ld + rd) / 4.0;
  float intensity = 1.0 - (avgLdr / 4095.0);
  if (intensity < 0.0) intensity = 0.0;
  if (intensity > 1.0) intensity = 1.0;

  // Calculate voltage dynamically based on light intensity
  float voltage = intensity * 18.0; // Max 18V under full light
  
  // Base current from light intensity + motor load if servos are moving
  float motorLoad = (mode == MODE_AUTO && tracking) ? 0.2 : 0.0;
  if (dir != DIR_STOP && mode == MODE_MANUAL) motorLoad = 0.4;
  
  float current = (intensity * 1.2) + motorLoad; // Max 1.2A + motor load
  float power = voltage * current;

  // Mode string for JSON
  const char* modeStr = (mode == MODE_AUTO) ? "Auto" : "Manual";

  // Stack-allocated buffer — no heap fragmentation
  char buffer[400];
  snprintf(buffer, sizeof(buffer),
    "{\"ldr1\":%d,\"ldr2\":%d,\"ldr3\":%d,\"ldr4\":%d,"
    "\"servoX\":%d,\"servoY\":%d,"
    "\"kp_h\":%.2f,\"ki_h\":%.2f,\"kd_h\":%.2f,"
    "\"kp_v\":%.2f,\"ki_v\":%.2f,\"kd_v\":%.2f,"
    "\"mode\":\"%s\","
    "\"voltage\":%.2f,\"current\":%.2f,\"power\":%.2f,"
    "\"errX\":%.4f,\"errY\":%.4f}",
    lt, rt, ld, rd,
    (int)sh, (int)sv,
    kp_h, ki_h, kd_h,
    kp_v, ki_v, kd_v,
    modeStr,
    voltage, current, power,
    err_h, err_v);

  webSocket.broadcastTXT(buffer);
}

// ==================================================
// CORE 0 NETWORK TASK LOOP
// ==================================================

void networkTask(void *pvParameters) {
  Serial.print("Network Task started on Core ");
  Serial.println(xPortGetCoreID());

  unsigned long lastTelemetryTime = 0;
  unsigned long lastDebugTime = 0;

  for (;;) {
    server.handleClient();
    webSocket.loop();

    unsigned long currentTime = millis();

    // Telemetry broadcast at 4Hz (every 250ms)
    if (currentTime - lastTelemetryTime >= 250) {
      lastTelemetryTime = currentTime;
      sendTelemetry();
    }

    // System debug output every 5 seconds
    if (currentTime - lastDebugTime >= 5000) {
      lastDebugTime = currentTime;
      Serial.println("===== SYSTEM INFO =====");
      Serial.print("Core 0 Network Task Running\n");
      Serial.print("Free Heap: ");
      Serial.println(ESP.getFreeHeap());
      Serial.print("Min Free Heap: ");
      Serial.println(ESP.getMinFreeHeap());
      Serial.print("Connected Clients: ");
      Serial.println(WiFi.softAPgetStationNum());
      Serial.println("=======================");
    }

    vTaskDelay(pdMS_TO_TICKS(10)); // Yield 10ms to other Core 0 services (WiFi Stack)
  }
}

// ==================================================
// ARDUINO SETUP (Runs on Core 1)
// ==================================================

void setup() {
  Serial.begin(115200);

  // Seed random number generator
  randomSeed(analogRead(0));

  // Initialize mutex first
  stateMutex = xSemaphoreCreateMutex();
  if (stateMutex == NULL) {
    Serial.println("Error creating state mutex! Resetting...");
    ESP.restart();
  }

  // Load configuration from Flash memory
  preferences.begin("solar", true);
  Kp_h = preferences.getFloat("kph", preferences.getFloat("kp", 1.0));
  Ki_h = preferences.getFloat("kih", preferences.getFloat("ki", 0.0));
  Kd_h = preferences.getFloat("kdh", preferences.getFloat("kd", 0.0));

  Kp_v = preferences.getFloat("kpv", preferences.getFloat("kp", 1.0));
  Ki_v = preferences.getFloat("kiv", preferences.getFloat("ki", 0.0));
  Kd_v = preferences.getFloat("kdv", preferences.getFloat("kd", 0.0));

  String savedMode = preferences.getString("mode", "Auto");
  trackerMode = (savedMode == "Auto") ? MODE_AUTO : MODE_MANUAL;
  preferences.end();

  // Populate initial state structure
  sysState.ldr_lt = 0;
  sysState.ldr_rt = 0;
  sysState.ldr_ld = 0;
  sysState.ldr_rd = 0;
  sysState.servohori = servohori;
  sysState.servovert = servovert;
  sysState.last_error_h = 0.0;
  sysState.last_error_v = 0.0;
  
  sysState.trackerMode = trackerMode;
  sysState.isTracking = isTracking;
  sysState.manualDir = manualDir;
  sysState.Kp_h = Kp_h;
  sysState.Ki_h = Ki_h;
  sysState.Kd_h = Kd_h;
  sysState.Kp_v = Kp_v;
  sysState.Ki_v = Ki_v;
  sysState.Kd_v = Kd_v;

  // Initialize WiFi FIRST, before servos
  IPAddress local_IP(192, 168, 4, 1);
  IPAddress gateway(192, 168, 4, 1);
  IPAddress subnet(255, 255, 255, 0);

  WiFi.mode(WIFI_AP); // AP-only mode (no background STA scanning)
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

  // Attach servos if tracking is active
  if (isTracking && trackerMode == MODE_AUTO) {
    attachServos();
  }

  // Create Network Task on Core 0
  xTaskCreatePinnedToCore(
    networkTask,         /* Task function */
    "NetworkTask",       /* Name of task */
    8192,                /* Stack size in bytes */
    NULL,                /* Parameter passed */
    1,                   /* Priority */
    &NetworkTaskHandle,  /* Task handle */
    0                    /* Core 0 */
  );
  Serial.println("Network Task spawned on Core 0");

  lastTime = millis();
}

// ==================================================
// ARDUINO MAIN LOOP (Runs on Core 1)
// ==================================================

void loop() {
  TrackerMode mode = MODE_AUTO;
  bool tracking = false;
  ManualDirection dir = DIR_STOP;
  float kp_h = 1.0, ki_h = 0.0, kd_h = 0.0;
  float kp_v = 1.0, ki_v = 0.0, kd_v = 0.0;
  float local_servohori = 90.0;
  float local_servovert = 45.0;

  // 1. Read control parameters from shared state
  if (xSemaphoreTake(stateMutex, pdMS_TO_TICKS(10)) == pdTRUE) {
    mode = sysState.trackerMode;
    tracking = sysState.isTracking;
    dir = sysState.manualDir;
    kp_h = sysState.Kp_h;
    ki_h = sysState.Ki_h;
    kd_h = sysState.Kd_h;
    kp_v = sysState.Kp_v;
    ki_v = sysState.Ki_v;
    kd_v = sysState.Kd_v;
    local_servohori = sysState.servohori;
    local_servovert = sysState.servovert;
    xSemaphoreGive(stateMutex);
  }

  unsigned long currentTime = millis();
  float dt = (currentTime - lastTime) / 1000.0;

  // Protect against timer rollover or large pauses
  if (dt < 0.01 || dt > 1.0) {
    dt = 0.05;
  }
  lastTime = currentTime;

  // 2. Read analog sensors (LDRs)
  int lt = analogRead(LDR_LT);
  int rt = analogRead(LDR_RT);
  yield(); // Yield between ADC read pairs
  int ld = analogRead(LDR_LD);
  int rd = analogRead(LDR_RD);

  int avt = (lt + rt) / 2;
  int avd = (ld + rd) / 2;
  int avl = (lt + ld) / 2;
  int avr = (rt + rd) / 2;

  int tol = 150;

  float current_error_h = 0.0;
  float current_error_v = 0.0;

  // Check state transitions to lazy detach servos when appropriate (thread-safe on Core 1)
  static bool lastTrackingState = true;
  static TrackerMode lastModeState = MODE_AUTO;
  if ((mode == MODE_AUTO && !tracking && (lastTrackingState != tracking || lastModeState != mode)) ||
      (mode == MODE_MANUAL && lastModeState != mode)) {
    detachServos();
  }
  lastTrackingState = tracking;
  lastModeState = mode;

  // PID and Servo Control logic
  if (mode == MODE_AUTO) {
    if (tracking) {
      float error_h = (avl - avr) / 4095.0;
      float error_v = (avt - avd) / 4095.0;
      current_error_h = error_h;
      current_error_v = error_v;

      // Horizontal control
      if (abs(avl - avr) > tol) {
        integral_h += error_h * dt;
        integral_h = constrain(integral_h, -5.0, 5.0);
        float derivative_h = (error_h - last_error_h) / dt;
        float output_h = kp_h * error_h + ki_h * integral_h + kd_h * derivative_h;

        local_servohori += output_h * 5.0;
        local_servohori = constrain(local_servohori, 0.0, 180.0);
        writeServoH((int)local_servohori);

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
        float output_v = kp_v * error_v + ki_v * integral_v + kd_v * derivative_v;

        local_servovert -= output_v * 5.0;
        local_servovert = constrain(local_servovert, 30.0, 130.0);
        writeServoV((int)local_servovert);

        last_error_v = error_v;
      } else {
        integral_v = 0.0;
        last_error_v = 0.0;
      }
    }
  }
  else if (mode == MODE_MANUAL) {
    static float last_write_h = -1.0;
    static float last_write_v = -1.0;
    bool shouldWrite = false;

    if (dir != DIR_STOP) {
      float manual_step = 2.0;
      if (dir == DIR_LEFT) {
        local_servohori = constrain(local_servohori - manual_step, 0.0, 180.0);
      }
      else if (dir == DIR_RIGHT) {
        local_servohori = constrain(local_servohori + manual_step, 0.0, 180.0);
      }
      else if (dir == DIR_UP) {
        local_servovert = constrain(local_servovert + manual_step, 30.0, 130.0);
      }
      else if (dir == DIR_DOWN) {
        local_servovert = constrain(local_servovert - manual_step, 30.0, 130.0);
      }
      else if (dir == DIR_UP_LEFT) {
        local_servohori = constrain(local_servohori - manual_step, 0.0, 180.0);
        local_servovert = constrain(local_servovert + manual_step, 30.0, 130.0);
      }
      else if (dir == DIR_UP_RIGHT) {
        local_servohori = constrain(local_servohori + manual_step, 0.0, 180.0);
        local_servovert = constrain(local_servovert + manual_step, 30.0, 130.0);
      }
      else if (dir == DIR_DOWN_LEFT) {
        local_servohori = constrain(local_servohori - manual_step, 0.0, 180.0);
        local_servovert = constrain(local_servovert - manual_step, 30.0, 130.0);
      }
      else if (dir == DIR_DOWN_RIGHT) {
        local_servohori = constrain(local_servohori + manual_step, 0.0, 180.0);
        local_servovert = constrain(local_servovert - manual_step, 30.0, 130.0);
      }
      shouldWrite = true;
    }

    if (local_servohori != last_write_h || local_servovert != last_write_v) {
      shouldWrite = true;
    }

    if (shouldWrite) {
      writeServoH((int)local_servohori);
      writeServoV((int)local_servovert);
      last_write_h = local_servohori;
      last_write_v = local_servovert;
      lastServoWriteTime = millis();
    } else {
      if (millis() - lastServoWriteTime > 1500) {
        detachServos();
      }
    }
  }

  // 3. Write sensor and servo states back to shared structure
  if (xSemaphoreTake(stateMutex, pdMS_TO_TICKS(10)) == pdTRUE) {
    sysState.ldr_lt = lt;
    sysState.ldr_rt = rt;
    sysState.ldr_ld = ld;
    sysState.ldr_rd = rd;
    sysState.servohori = local_servohori;
    sysState.servovert = local_servovert;
    sysState.last_error_h = current_error_h;
    sysState.last_error_v = current_error_v;
    xSemaphoreGive(stateMutex);
  }

  // Sync actual global variables so the code logic behaves correctly
  servohori = local_servohori;
  servovert = local_servovert;

  delay(50); // Loop speed control (~20Hz frequency)
}