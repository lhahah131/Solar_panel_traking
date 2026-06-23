import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sensor_provider.dart';
import '../utils/constants.dart';
import '../theme/app_theme.dart';

class ServoCard extends StatefulWidget {
  const ServoCard({super.key});

  @override
  State<ServoCard> createState() => _ServoCardState();
}

class _ServoCardState extends State<ServoCard> {
  late TextEditingController _horController;
  late TextEditingController _vertController;

  @override
  void initState() {
    super.initState();
    _horController = TextEditingController();
    _vertController = TextEditingController();
  }

  @override
  void dispose() {
    _horController.dispose();
    _vertController.dispose();
    super.dispose();
  }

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
                      errorValue: data.lastErrorX,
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
                      errorValue: data.lastErrorY,
                      icon: Icons.swap_vertical_circle_outlined,
                      gaugeColor: cs.secondary,
                      isVertical: true,
                    ),
                  ),
                ],
              ),
              if (data.mode == 'Manual') ...[
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  'Direct Position Control',
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Servo H (Horizontal) Slider
                Row(
                  children: [
                    SizedBox(
                      width: 90,
                      child: Text(
                        'Horizontal\n(${data.servoX.toStringAsFixed(0)}°)',
                        style: TextStyle(color: cs.onSurface, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderThemeData(
                          activeTrackColor: cs.primary,
                          thumbColor: cs.primary,
                          overlayColor: cs.primary.withOpacity(0.12),
                          valueIndicatorColor: cs.primary,
                        ),
                        child: Slider(
                          value: data.servoX.clamp(0.0, 180.0),
                          min: 0.0,
                          max: 180.0,
                          divisions: 180,
                          label: '${data.servoX.toStringAsFixed(0)}°',
                          onChanged: (val) {
                            provider.updateServoPositionLocal(val, data.servoY);
                          },
                          onChangeEnd: (val) {
                            provider.sendManualPositions(val, data.servoY);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                
                // Servo V (Vertical) Slider
                Row(
                  children: [
                    SizedBox(
                      width: 90,
                      child: Text(
                        'Vertical\n(${data.servoY.toStringAsFixed(0)}°)',
                        style: TextStyle(color: cs.onSurface, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderThemeData(
                          activeTrackColor: cs.secondary,
                          thumbColor: cs.secondary,
                          overlayColor: cs.secondary.withOpacity(0.12),
                          valueIndicatorColor: cs.secondary,
                        ),
                        child: Slider(
                          value: data.servoY.clamp(30.0, 130.0),
                          min: 30.0,
                          max: 130.0,
                          divisions: 100,
                          label: '${data.servoY.toStringAsFixed(0)}°',
                          onChanged: (val) {
                            provider.updateServoPositionLocal(data.servoX, val);
                          },
                          onChangeEnd: (val) {
                            provider.sendManualPositions(data.servoX, val);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  'Quick Preset Positions',
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                
                // Row of Preset Buttons
                LayoutBuilder(
                  builder: (context, constraints) {
                    double btnWidth = (constraints.maxWidth - 24) / 4;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildPresetButton(context, 'Tengah\n(90°, 45°)', 90, 45, btnWidth, provider),
                        _buildPresetButton(context, 'Pagi\n(15°, 45°)', 15, 45, btnWidth, provider),
                        _buildPresetButton(context, 'Siang\n(90°, 90°)', 90, 90, btnWidth, provider),
                        _buildPresetButton(context, 'Sore\n(165°, 45°)', 165, 45, btnWidth, provider),
                      ],
                    );
                  }
                ),
                
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  'Custom Simultaneous Angles',
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Form with text fields and APPLY button
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _horController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: TextStyle(color: cs.onSurface, fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'Horizontal (0-180°)',
                          labelStyle: TextStyle(color: cs.onSurfaceVariant.withOpacity(0.6), fontSize: 11),
                          hintText: 'e.g. 90',
                          hintStyle: TextStyle(color: cs.onSurface.withOpacity(0.2)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _vertController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: TextStyle(color: cs.onSurface, fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'Vertical (30-130°)',
                          labelStyle: TextStyle(color: cs.onSurfaceVariant.withOpacity(0.6), fontSize: 11),
                          hintText: 'e.g. 75',
                          hintStyle: TextStyle(color: cs.onSurface.withOpacity(0.2)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        final double? hor = double.tryParse(_horController.text);
                        final double? vert = double.tryParse(_vertController.text);
                        
                        if (hor != null && vert != null) {
                          if (hor >= 0 && hor <= 180 && vert >= 30 && vert <= 130) {
                            provider.sendManualPositions(hor, vert);
                            FocusScope.of(context).unfocus();
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Angles out of range (Hor: 0-180°, Vert: 30-130°)'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please enter valid numeric angles for both axes'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                      child: const Text('APPLY', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildPresetButton(
    BuildContext context,
    String label,
    double hor,
    double vert,
    double width,
    SensorProvider provider,
  ) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      width: width,
      height: 38,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          side: BorderSide(color: cs.onSurface.withOpacity(0.12)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          backgroundColor: isDark ? Colors.black.withOpacity(0.15) : cs.onSurface.withOpacity(0.02),
        ),
        onPressed: () {
          _horController.text = hor.toStringAsFixed(0);
          _vertController.text = vert.toStringAsFixed(0);
          provider.sendManualPositions(hor, vert);
        },
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: cs.onSurface,
            fontSize: 9,
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ),
      ),
    );
  }

  // Visual Gauge for Servo Position
  Widget _buildServoGauge(BuildContext context, {
    required String title,
    required double angle,
    required double errorValue,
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
          const SizedBox(height: 6),
          // PID Alignment Error Readout
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 11,
                color: errorValue.abs() > 0.05
                    ? Colors.redAccent
                    : cs.onSurfaceVariant.withOpacity(0.5),
              ),
              const SizedBox(width: 4),
              Text(
                'Err: ${errorValue >= 0 ? "+" : ""}${errorValue.toStringAsFixed(4)}',
                style: TextStyle(
                  color: errorValue.abs() > 0.05
                      ? Colors.redAccent
                      : cs.onSurfaceVariant.withOpacity(0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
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
