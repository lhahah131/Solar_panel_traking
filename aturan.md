# Solar Tracker System with Flutter + ESP32

## Project Description
Solar Tracker System adalah aplikasi monitoring dan kontrol panel surya berbasis Flutter yang terhubung dengan ESP32.

Sistem menggunakan 4 sensor LDR untuk mendeteksi intensitas cahaya matahari dan menggerakkan panel secara otomatis menggunakan motor servo dengan algoritma PID agar panel selalu menghadap sumber cahaya dengan sudut optimal.

Aplikasi Flutter digunakan sebagai dashboard monitoring dan kontrol realtime.

---

## Main Features

### Sensor Monitoring
- Menampilkan nilai LDR1
- Menampilkan nilai LDR2
- Menampilkan nilai LDR3
- Menampilkan nilai LDR4
- Menampilkan grafik realtime intensitas cahaya

### Solar Panel Position
- Menampilkan posisi Servo X
- Menampilkan posisi Servo Y
- Menampilkan status tracking

### PID Configuration
- Mengubah nilai Kp
- Mengubah nilai Ki
- Mengubah nilai Kd
- Menyimpan konfigurasi PID

### Control Mode
- Auto mode
- Manual mode

### Manual Control
- Servo atas
- Servo bawah
- Servo kiri
- Servo kanan

### System Control
- Start tracking
- Stop tracking

### Additional Monitoring
- Voltage monitoring
- Current monitoring
- Power monitoring
- Efficiency percentage

---

## Technology Stack

Frontend:
- Flutter
- Provider
- fl_chart
- HTTP/WebSocket

Microcontroller:
- ESP32

Sensors:
- 4x LDR Sensor

Actuator:
- Servo Motor X
- Servo Motor Y

Control Method:
- PID Control

---

## Folder Structure

lib/
│
├── screens/
│      dashboard_screen.dart
│
├── widgets/
│      ldr_card.dart
│      servo_card.dart
│      pid_card.dart
│      mode_card.dart
│
├── services/
│      esp_service.dart
│
├── models/
│      sensor_model.dart
│
├── providers/
│      sensor_provider.dart
│
└── utils/
       constants.dart

---

## ESP32 Data Format

Example JSON:

```json
{
   "ldr1":745,
   "ldr2":690,
   "ldr3":720,
   "ldr4":680,

   "servoX":60,
   "servoY":45,

   "kp":1.5,
   "ki":0.3,
   "kd":0.7,

   "mode":"Auto",

   "voltage":12.5,
   "current":1.4,
   "power":17.5
}
```

---

## UI Layout

Header:
- Solar Tracker System
- Connection status

Section 1:
- LDR Monitoring
- Realtime graph

Section 2:
- Servo Position

Section 3:
- PID Configuration

Section 4:
- Mode Selection

Section 5:
- Manual Control Buttons

Section 6:
- Start/Stop System

---

## Objective

Meningkatkan efisiensi penyerapan energi panel surya menggunakan sistem pelacakan otomatis berbasis sensor cahaya dan kontrol PID.