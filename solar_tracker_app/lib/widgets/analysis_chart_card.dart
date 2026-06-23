import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// A reusable card that wraps a single fl_chart LineChart for real-time PID data.
class AnalysisChartCard extends StatelessWidget {
  final String title;
  final String yLabel;
  final Color lineColor;
  final List<double> values;
  final double yMin;
  final double yMax;
  final String unit;

  const AnalysisChartCard({
    super.key,
    required this.title,
    required this.yLabel,
    required this.lineColor,
    required this.values,
    required this.yMin,
    required this.yMax,
    this.unit = '',
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final double current = values.isEmpty ? 0.0 : values.last;
    final double chartMin = values.isEmpty ? yMin : values.reduce(min);
    final double chartMax = values.isEmpty ? yMax : values.reduce(max);

    final List<FlSpot> spots = List.generate(
        values.length, (i) => FlSpot(i.toDouble(), values[i]));

    final double dataRange = (chartMax - chartMin).abs();
    final double padding = dataRange < 0.001 ? 0.5 : dataRange * 0.2;
    final double effectiveMin = (chartMin - padding).clamp(yMin - 1, yMax + 1);
    final double effectiveMax = (chartMax + padding).clamp(yMin - 1, yMax + 1);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : const Color(0xFF2563EB).withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : const Color(0xFF2563EB).withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.outfit(
                      color: cs.onSurface,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Live current value pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: lineColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_fmt(current)}$unit',
                    style: GoogleFonts.spaceGrotesk(
                      color: lineColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // Min / Max sub-row
            Row(
              children: [
                _statChip(context, 'MIN', chartMin, unit,
                    const Color(0xFF64748B)),
                const SizedBox(width: 8),
                _statChip(context, 'MAX', chartMax, unit, lineColor),
              ],
            ),
            const SizedBox(height: 12),

            // ── Chart ────────────────────────────────────────────────────────
            SizedBox(
              height: 160,
              child: values.isEmpty
                  ? Center(
                      child: Text(
                        'Waiting for data…',
                        style: TextStyle(
                          color:
                              cs.onSurfaceVariant.withValues(alpha: 0.4),
                          fontSize: 12,
                        ),
                      ),
                    )
                  : LineChart(
                      LineChartData(
                        minX: 0,
                        maxX: (values.length - 1).toDouble().clamp(1, 99),
                        minY: effectiveMin,
                        maxY: effectiveMax,
                        clipData: const FlClipData.all(),
                        lineTouchData: LineTouchData(
                          touchTooltipData: LineTouchTooltipData(
                            getTooltipItems: (touchedSpots) {
                              return touchedSpots.map((s) {
                                return LineTooltipItem(
                                  '${_fmt(s.y)}$unit',
                                  GoogleFonts.spaceGrotesk(
                                    color: lineColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                );
                              }).toList();
                            },
                          ),
                        ),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval:
                              (effectiveMax - effectiveMin).abs() / 4,
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : Colors.black.withValues(alpha: 0.04),
                            strokeWidth: 1,
                          ),
                        ),
                        borderData: FlBorderData(
                          show: true,
                          border: Border(
                            bottom: BorderSide(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.08),
                            ),
                            left: BorderSide(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.08),
                            ),
                          ),
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            axisNameWidget: Text(
                              'Sample  (0 → 100)',
                              style: TextStyle(
                                color: cs.onSurfaceVariant
                                    .withValues(alpha: 0.5),
                                fontSize: 9,
                              ),
                            ),
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 25,
                              getTitlesWidget: (value, meta) {
                                if (value % 25 != 0) {
                                  return const SizedBox.shrink();
                                }
                                return Text(
                                  value.toInt().toString(),
                                  style: TextStyle(
                                    color: cs.onSurfaceVariant
                                        .withValues(alpha: 0.5),
                                    fontSize: 9,
                                  ),
                                );
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            axisNameWidget: Text(
                              yLabel,
                              style: TextStyle(
                                color: cs.onSurfaceVariant
                                    .withValues(alpha: 0.5),
                                fontSize: 9,
                              ),
                            ),
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 44,
                              interval:
                                  (effectiveMax - effectiveMin).abs() / 4,
                              getTitlesWidget: (value, meta) {
                                return Text(
                                  _fmt(value),
                                  style: TextStyle(
                                    color: cs.onSurfaceVariant
                                        .withValues(alpha: 0.5),
                                    fontSize: 9,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: spots,
                            isCurved: true,
                            curveSmoothness: 0.3,
                            color: lineColor,
                            barWidth: 2,
                            isStrokeCapRound: true,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  lineColor.withValues(alpha: 0.18),
                                  lineColor.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      duration: const Duration(milliseconds: 150),
                      curve: Curves.easeOut,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statChip(BuildContext context, String label, double value,
      String unit, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label ',
          style: TextStyle(
            color: Theme.of(context)
                .colorScheme
                .onSurfaceVariant
                .withValues(alpha: 0.5),
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        Text(
          '${_fmt(value)}$unit',
          style: GoogleFonts.spaceGrotesk(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  String _fmt(double v) {
    if (v.abs() >= 100) return v.toStringAsFixed(1);
    if (v.abs() >= 10) return v.toStringAsFixed(2);
    return v
        .toStringAsFixed(4)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '.0');
  }
}
