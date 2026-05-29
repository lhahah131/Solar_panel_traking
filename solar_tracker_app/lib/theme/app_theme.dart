import 'package:flutter/material.dart';

class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  final Color statusConnected;
  final Color statusConnecting;
  final Color statusDisconnected;
  final Color statusSimulating;
  final Color ldr1Color;
  final Color ldr2Color;
  final Color ldr3Color;
  final Color ldr4Color;
  final Color glassBorder;
  final Color glassFill;

  const AppThemeExtension({
    required this.statusConnected,
    required this.statusConnecting,
    required this.statusDisconnected,
    required this.statusSimulating,
    required this.ldr1Color,
    required this.ldr2Color,
    required this.ldr3Color,
    required this.ldr4Color,
    required this.glassBorder,
    required this.glassFill,
  });

  @override
  ThemeExtension<AppThemeExtension> copyWith({
    Color? statusConnected,
    Color? statusConnecting,
    Color? statusDisconnected,
    Color? statusSimulating,
    Color? ldr1Color,
    Color? ldr2Color,
    Color? ldr3Color,
    Color? ldr4Color,
    Color? glassBorder,
    Color? glassFill,
  }) {
    return AppThemeExtension(
      statusConnected: statusConnected ?? this.statusConnected,
      statusConnecting: statusConnecting ?? this.statusConnecting,
      statusDisconnected: statusDisconnected ?? this.statusDisconnected,
      statusSimulating: statusSimulating ?? this.statusSimulating,
      ldr1Color: ldr1Color ?? this.ldr1Color,
      ldr2Color: ldr2Color ?? this.ldr2Color,
      ldr3Color: ldr3Color ?? this.ldr3Color,
      ldr4Color: ldr4Color ?? this.ldr4Color,
      glassBorder: glassBorder ?? this.glassBorder,
      glassFill: glassFill ?? this.glassFill,
    );
  }

  @override
  ThemeExtension<AppThemeExtension> lerp(ThemeExtension<AppThemeExtension>? other, double t) {
    if (other is! AppThemeExtension) return this;
    return AppThemeExtension(
      statusConnected: Color.lerp(statusConnected, other.statusConnected, t)!,
      statusConnecting: Color.lerp(statusConnecting, other.statusConnecting, t)!,
      statusDisconnected: Color.lerp(statusDisconnected, other.statusDisconnected, t)!,
      statusSimulating: Color.lerp(statusSimulating, other.statusSimulating, t)!,
      ldr1Color: Color.lerp(ldr1Color, other.ldr1Color, t)!,
      ldr2Color: Color.lerp(ldr2Color, other.ldr2Color, t)!,
      ldr3Color: Color.lerp(ldr3Color, other.ldr3Color, t)!,
      ldr4Color: Color.lerp(ldr4Color, other.ldr4Color, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
    );
  }
}

class AppTheme {
  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: const Color(0xFFF8FAFC),
    colorScheme: const ColorScheme.light(
      primary: Color(0xFFD97706),
      secondary: Color(0xFF0891B2),
      tertiary: Color(0xFF16A34A),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF0F172A),
      onSurfaceVariant: Color(0xFF64748B),
    ),
    extensions: [
      AppThemeExtension(
        statusConnected: const Color(0xFF0891B2), // Cyan for light
        statusConnecting: const Color(0xFFD97706), // Orange
        statusDisconnected: const Color(0xFFEF4444), // Red
        statusSimulating: const Color(0xFF8B5CF6), // Purple
        ldr1Color: const Color(0xFFD97706),
        ldr2Color: const Color(0xFF0891B2),
        ldr3Color: const Color(0xFF16A34A),
        ldr4Color: const Color(0xFFEC4899),
        glassBorder: Colors.black.withOpacity(0.05),
        glassFill: Colors.white.withOpacity(0.7),
      ),
    ],
  );

  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF101827),
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFFF59E0B),
      secondary: Color(0xFF06B6D4),
      tertiary: Color(0xFF22C55E),
      surface: Color(0xFF1E293B),
      onSurface: Color(0xFFFFFFFF),
      onSurfaceVariant: Color(0xFFCBD5E1),
    ),
    extensions: [
      AppThemeExtension(
        statusConnected: const Color(0xFF06B6D4), // Cyan
        statusConnecting: const Color(0xFFF59E0B), // Orange
        statusDisconnected: const Color(0xFFEF4444), // Red
        statusSimulating: const Color(0xFF8B5CF6), // Purple
        ldr1Color: const Color(0xFFF59E0B),
        ldr2Color: const Color(0xFF06B6D4),
        ldr3Color: const Color(0xFF22C55E),
        ldr4Color: const Color(0xFFEC4899),
        glassBorder: Colors.white.withOpacity(0.08),
        glassFill: Colors.black.withOpacity(0.2),
      ),
    ],
  );
}
