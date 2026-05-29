import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sensor_provider.dart';
import '../utils/constants.dart';
import '../theme/app_theme.dart';

class LdrCard extends StatelessWidget {
  const LdrCard({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ext = Theme.of(context).extension<AppThemeExtension>()!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Consumer<SensorProvider>(
      builder: (context, provider, child) {
        final data = provider.currentData;
        final history = provider.history;

        // Build chart spots
        List<FlSpot> ldr1Spots = [];
        List<FlSpot> ldr2Spots = [];
        List<FlSpot> ldr3Spots = [];
        List<FlSpot> ldr4Spots = [];

        for (int i = 0; i < history.length; i++) {
          final h = history[i];
          final x = i.toDouble();
          ldr1Spots.add(FlSpot(x, h.ldr1.toDouble()));
          ldr2Spots.add(FlSpot(x, h.ldr2.toDouble()));
          ldr3Spots.add(FlSpot(x, h.ldr3.toDouble()));
          ldr4Spots.add(FlSpot(x, h.ldr4.toDouble()));
        }

        // If history is empty, add a default point
        if (history.isEmpty) {
          const zero = FlSpot(0, 0);
          ldr1Spots = [zero];
          ldr2Spots = [zero];
          ldr3Spots = [zero];
          ldr4Spots = [zero];
        }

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
                      Icons.light_mode_outlined,
                      color: cs.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'LDR Sensor Monitoring',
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

              // Physical LDR Grid Layout
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.4,
                children: [
                  _buildLdrGauge(context, 'LDR 1 - Top Left', data.ldr1, ext.ldr1Color),
                  _buildLdrGauge(context, 'LDR 2 - Top Right', data.ldr2, ext.ldr2Color),
                  _buildLdrGauge(context, 'LDR 3 - Bottom Left', data.ldr3, ext.ldr3Color),
                  _buildLdrGauge(context, 'LDR 4 - Bottom Right', data.ldr4, ext.ldr4Color),
                ],
              ),
              const SizedBox(height: 24),

              // Chart Title and Legend
              Text(
                'Light Intensity History',
                style: TextStyle(
                  color: cs.onSurfaceVariant,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              
              // Legend row
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    _buildLegendItem(context, 'LDR 1', ext.ldr1Color),
                    const SizedBox(width: 12),
                    _buildLegendItem(context, 'LDR 2', ext.ldr2Color),
                    const SizedBox(width: 12),
                    _buildLegendItem(context, 'LDR 3', ext.ldr3Color),
                    const SizedBox(width: 12),
                    _buildLegendItem(context, 'LDR 4', ext.ldr4Color),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Realtime graph
              SizedBox(
                height: 180,
                child: LineChart(
                  LineChartData(
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (touchedSpot) => cs.surface.withOpacity(0.9),
                        getTooltipItems: (List<LineBarSpot> touchedSpots) {
                          return touchedSpots.map((barSpot) {
                            return LineTooltipItem(
                              '${barSpot.bar.gradient?.colors.first.toString() == "Color(0xffff5400)" ? "LDR 1" : barSpot.bar.gradient?.colors.first.toString() == "Color(0xff3a86c8)" ? "LDR 2" : barSpot.bar.gradient?.colors.first.toString() == "Color(0xff38b000)" ? "LDR 3" : "LDR 4"}: ${barSpot.y.round()}',
                              TextStyle(color: cs.onSurface, fontWeight: FontWeight.bold, fontSize: 11),
                            );
                          }).toList();
                        },
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color: cs.onSurface.withOpacity(0.08),
                          strokeWidth: 1,
                        );
                      },
                    ),
                    titlesData: const FlTitlesData(
                      leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: false),
                    minX: 0,
                    maxX: max(29.0, history.length.toDouble() - 1),
                    minY: 0,
                    maxY: 4095,
                    lineBarsData: [
                      _buildLineBarData(ldr1Spots, ext.ldr1Color),
                      _buildLineBarData(ldr2Spots, ext.ldr2Color),
                      _buildLineBarData(ldr3Spots, ext.ldr3Color),
                      _buildLineBarData(ldr4Spots, ext.ldr4Color),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Visual widget for each LDR sensor value
  Widget _buildLdrGauge(BuildContext context, String label, int value, Color color) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double percent = (value / 4095.0).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withOpacity(0.2) : cs.onSurface.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.onSurface.withOpacity(0.08)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '$value',
                  style: TextStyle(
                    color: color,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        color: color.withOpacity(0.4),
                        blurRadius: 10,
                      )
                    ],
                  ),
                ),
                Text(
                  '/ 4095',
                  style: TextStyle(
                    color: cs.onSurface.withOpacity(0.25),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: CircularProgressIndicator(
                  value: percent,
                  strokeWidth: 4.5,
                  backgroundColor: cs.onSurface.withOpacity(0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              Icon(
                Icons.light_mode,
                size: 16,
                color: color.withOpacity(0.8),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper to build line charts
  LineChartBarData _buildLineBarData(List<FlSpot> spots, Color color) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      preventCurveOverShooting: true,
      gradient: LinearGradient(
        colors: [color, color.withOpacity(0.6)],
      ),
      barWidth: 2,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          colors: [color.withOpacity(0.1), color.withOpacity(0.0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }

  // Legend helper
  Widget _buildLegendItem(BuildContext context, String label, Color color) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 4,
                spreadRadius: 1,
              )
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: cs.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
