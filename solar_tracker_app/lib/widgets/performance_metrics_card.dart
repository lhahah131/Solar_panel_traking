import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/sensor_provider.dart';

/// Displays the 6 transient control performance metrics in a responsive 2-column grid.
class PerformanceMetricsCard extends StatelessWidget {
  final PerformanceMetrics metrics;
  final String axisLabel;
  final Color accentColor;

  const PerformanceMetricsCard({
    super.key,
    required this.metrics,
    required this.axisLabel,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.15),
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ─────────────────────────────────────────────────────────
          Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Control Performance · $axisLabel',
                style: GoogleFonts.outfit(
                  color: cs.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.06),
          ),
          const SizedBox(height: 10),

          // ── 2-column metric grid ────────────────────────────────────────────
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _MetricTile(
                label: 'Rise Time',
                value: '${metrics.riseTime.toStringAsFixed(2)} s',
                icon: Icons.trending_up,
                color: const Color(0xFF2563EB),
              ),
              _MetricTile(
                label: 'Settling Time',
                value: '${metrics.settlingTime.toStringAsFixed(2)} s',
                icon: Icons.check_circle_outline,
                color: const Color(0xFF16A34A),
              ),
              _MetricTile(
                label: 'Overshoot',
                value: '${metrics.overshoot.toStringAsFixed(2)} %',
                icon: Icons.keyboard_double_arrow_up,
                color: const Color(0xFFD97706),
              ),
              _MetricTile(
                label: 'Steady State Error',
                value: metrics.steadyStateError.toStringAsFixed(4),
                icon: Icons.horizontal_rule,
                color: const Color(0xFF6366F1),
              ),
              _MetricTile(
                label: 'Max Error',
                value: metrics.maxError.toStringAsFixed(4),
                icon: Icons.arrow_upward,
                color: const Color(0xFFEF4444),
              ),
              _MetricTile(
                label: 'Min Error',
                value: metrics.minError.toStringAsFixed(4),
                icon: Icons.arrow_downward,
                color: const Color(0xFF06B6D4),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final width = (MediaQuery.of(context).size.width - 80) / 2;

    return Container(
      width: width.clamp(130.0, 200.0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.spaceGrotesk(
                    color: cs.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
