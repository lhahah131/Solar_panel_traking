import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sensor_provider.dart';
import '../utils/constants.dart';
import '../theme/app_theme.dart';

class ServoCard extends StatelessWidget {
  const ServoCard({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Consumer<SensorProvider>(
      builder: (context, provider, child) {
        final data = provider.currentData;
        final isTracking = provider.isTracking;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: AppConstants.glassDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header & Tracking Status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: cs.secondary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.settings_input_hdmi,
                          color: cs.secondary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Servo Position',
                        style: TextStyle(
                          color: cs.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  
                  // Tracking Status Badge
                  _buildTrackingBadge(context, isTracking),
                ],
              ),
              const SizedBox(height: 24),

              // Servo X and Y Dial Gauges
              Row(
                children: [
                  Expanded(
                    child: _buildServoGauge(context, 
                      title: 'Servo X (Horizontal)',
                      angle: data.servoX,
                      icon: Icons.swap_horizontal_circle_outlined,
                      gaugeColor: cs.primary,
                      isVertical: false,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildServoGauge(context, 
                      title: 'Servo Y (Vertical)',
                      angle: data.servoY,
                      icon: Icons.swap_vertical_circle_outlined,
                      gaugeColor: cs.secondary,
                      isVertical: true,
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

  // Visual Gauge for Servo Position
  Widget _buildServoGauge(BuildContext context, {
    required String title,
    required double angle,
    required IconData icon,
    required Color gaugeColor,
    required bool isVertical,
  }) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double rad = (angle - 90.0) * (math.pi / 180.0);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withOpacity(0.2) : cs.onSurface.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.onSurface.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: cs.onSurfaceVariant),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Compass Dial Gauge
          Stack(
            alignment: Alignment.center,
            children: [
              // Outer Ring
              SizedBox(
                width: 90,
                height: 90,
                child: CircularProgressIndicator(
                  value: angle / 180.0,
                  strokeWidth: 4,
                  backgroundColor: cs.onSurface.withOpacity(0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(gaugeColor.withOpacity(0.3)),
                ),
              ),
              // Inner Gauge Face
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  color: cs.surface.withOpacity(isDark ? 0.5 : 0.8),
                  shape: BoxShape.circle,
                  border: Border.all(color: cs.onSurface.withOpacity(0.08)),
                ),
              ),
              // Rotating Needle
              Transform.rotate(
                angle: rad,
                child: Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 4,
                    height: 30,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [gaugeColor, Colors.transparent],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              // Needle Center
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: cs.onSurface,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: gaugeColor.withOpacity(0.8),
                      blurRadius: 6,
                    )
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Angle Text readout
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                angle.toStringAsFixed(1),
                style: TextStyle(
                  color: cs.onSurface,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 2),
              Text(
                '°',
                style: TextStyle(
                  color: gaugeColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Tracking Badge display
  Widget _buildTrackingBadge(BuildContext context, bool isTracking) {
    final ext = Theme.of(context).extension<AppThemeExtension>()!;
    Color color = isTracking ? ext.statusConnected : ext.statusDisconnected;
    String label = isTracking ? 'TRACKING' : 'PAUSED';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PulsingDot(color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

// Custom widget to animate a pulsing notification dot
class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: widget.color.withOpacity(_animation.value),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.color.withOpacity(0.5 * _animation.value),
                blurRadius: 6,
                spreadRadius: 2,
              )
            ],
          ),
        );
      },
    );
  }
}
