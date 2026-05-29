import 'package:flutter/material.dart';
import '../theme/app_theme.dart';


class AppConstants {
  // Connection Configuration
  static const String defaultEspIp = '192.168.4.1';
  static const String defaultHttpPort = '80';
  static const String defaultWsPort = '81';

  // Glassmorphic Decoration helper
  static BoxDecoration glassDecoration(BuildContext context, {
    double borderRadius = 16.0,
  }) {
    final theme = Theme.of(context);
    final ext = theme.extension<AppThemeExtension>();
    return BoxDecoration(
      color: ext?.glassFill ?? theme.colorScheme.surface.withOpacity(0.5),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: ext?.glassBorder ?? Colors.transparent, width: 1.0),
      boxShadow: [
        BoxShadow(
          color: theme.brightness == Brightness.dark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.05),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }
}
