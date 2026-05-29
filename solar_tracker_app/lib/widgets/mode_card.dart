import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sensor_provider.dart';
import '../utils/constants.dart';
import '../theme/app_theme.dart';

class ModeCard extends StatelessWidget {
  const ModeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Consumer<SensorProvider>(
      builder: (context, provider, child) {
        final data = provider.currentData;
        final isManual = data.mode == 'Manual';

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: AppConstants.glassDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: cs.primary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.settings_suggest,
                      color: cs.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Control Mode & Steering',
                    style: TextStyle(
                      color: cs.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Mode Selection Slider Toggle
              Row(
                children: [
                  Expanded(
                    child: _buildModeTab(
                      context: context,
                      label: 'AUTOMATIC',
                      subLabel: 'PID tracking active',
                      icon: Icons.auto_mode,
                      isActive: !isManual,
                      activeColor: cs.primary,
                      onTap: () => provider.setMode('Auto'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildModeTab(
                      context: context,
                      label: 'MANUAL',
                      subLabel: 'Steer servos manually',
                      icon: Icons.touch_app_outlined,
                      isActive: isManual,
                      activeColor: cs.secondary,
                      onTap: () => provider.setMode('Manual'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Steering D-Pad Area
              Text(
                'Manual Servo Controls',
                style: TextStyle(
                  color: cs.onSurfaceVariant,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),

              // Directional D-Pad Layout
              Stack(
                alignment: Alignment.center,
                children: [
                  // D-Pad buttons
                  Column(
                    children: [
                      // Up Button
                      _buildDirectionalButton(context,
                        icon: Icons.keyboard_arrow_up,
                        onPressed: isManual ? () => provider.sendManualCommand('up') : null,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Left Button
                          _buildDirectionalButton(context,
                            icon: Icons.keyboard_arrow_left,
                            onPressed: isManual ? () => provider.sendManualCommand('left') : null,
                          ),
                          const SizedBox(width: 44), // Center offset spacing
                          // Right Button
                          _buildDirectionalButton(context,
                            icon: Icons.keyboard_arrow_right,
                            onPressed: isManual ? () => provider.sendManualCommand('right') : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Down Button
                      _buildDirectionalButton(context,
                        icon: Icons.keyboard_arrow_down,
                        onPressed: isManual ? () => provider.sendManualCommand('down') : null,
                      ),
                    ],
                  ),

                  // Center Node Indicator
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isManual ? cs.secondary.withOpacity(0.2) : cs.onSurface.withOpacity(0.04),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isManual ? cs.secondary.withOpacity(0.5) : cs.onSurface.withOpacity(0.1),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      Icons.circle,
                      size: 8,
                      color: isManual ? cs.secondary : cs.onSurface.withOpacity(0.2),
                    ),
                  ),

                  // Overlay Lock cover for Auto mode
                  if (!isManual)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.75),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: cs.onSurface.withOpacity(0.04)),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.lock_outline,
                                color: cs.onSurface.withOpacity(0.3),
                                size: 24,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'D-Pad Disabled in Auto Mode',
                                style: TextStyle(
                                  color: cs.onSurface.withOpacity(0.4),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Toggle MANUAL above to steer servos',
                                style: TextStyle(
                                  color: cs.onSurface.withOpacity(0.25),
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // Sliding mode selector button
  Widget _buildModeTab({
    required BuildContext context,
    required String label,
    required String subLabel,
    required IconData icon,
    required bool isActive,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: isActive
              ? activeColor.withOpacity(0.12)
              : (isDark ? Colors.black.withOpacity(0.25) : cs.onSurface.withOpacity(0.04)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? activeColor.withOpacity(0.4) : cs.onSurface.withOpacity(0.05),
            width: 1.5,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: activeColor.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isActive ? activeColor : cs.onSurfaceVariant.withOpacity(0.5),
              size: 24,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isActive ? cs.onSurface : cs.onSurface.withOpacity(0.5),
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subLabel,
              style: TextStyle(
                color: isActive ? activeColor.withOpacity(0.7) : cs.onSurface.withOpacity(0.25),
                fontSize: 8,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Circular D-Pad Button Helper
  Widget _buildDirectionalButton(BuildContext context, {
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    final cs = Theme.of(context).colorScheme;
    final bool isEnabled = onPressed != null;

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: isEnabled ? cs.secondary.withOpacity(0.08) : cs.onSurface.withOpacity(0.02),
        shape: BoxShape.circle,
        border: Border.all(
          color: isEnabled ? cs.secondary.withOpacity(0.3) : cs.onSurface.withOpacity(0.1),
        ),
        boxShadow: isEnabled
            ? [
                BoxShadow(
                  color: cs.secondary.withOpacity(0.05),
                  blurRadius: 4,
                  spreadRadius: 1,
                )
              ]
            : [],
      ),
      child: IconButton(
        icon: Icon(icon, size: 24),
        color: isEnabled ? cs.secondary : cs.onSurface.withOpacity(0.2),
        disabledColor: cs.onSurface.withOpacity(0.08),
        padding: EdgeInsets.zero,
        onPressed: onPressed,
      ),
    );
  }
}
