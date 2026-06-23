import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/sensor_provider.dart';
import '../widgets/analysis_chart_card.dart';
import '../widgets/performance_metrics_card.dart';

// ──────────────────────────────────────────────────────────────────────────────
// PID Analysis Dashboard Screen
// ──────────────────────────────────────────────────────────────────────────────
class PidAnalysisScreen extends StatefulWidget {
  const PidAnalysisScreen({super.key});

  @override
  State<PidAnalysisScreen> createState() => _PidAnalysisScreenState();
}

class _PidAnalysisScreenState extends State<PidAnalysisScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ── Export CSV ───────────────────────────────────────────────────────────────
  Future<void> _exportCsv(BuildContext context) async {
    final provider = Provider.of<SensorProvider>(context, listen: false);
    if (provider.logEntries.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No recorded data to export.')),
      );
      return;
    }

    setState(() => _isExporting = true);
    try {
      final csv = provider.buildCsv();
      final dir = await getTemporaryDirectory();
      final timestamp =
          DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19);
      final file = File('${dir.path}/solar_pid_$timestamp.csv');
      await file.writeAsString(csv);

      if (!context.mounted) return;
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'text/csv')],
        subject: 'Solar Tracker PID Log – $timestamp',
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFF),
      appBar: _buildAppBar(context, cs, isDark),
      body: Column(
        children: [
          // ── Tab Bar ────────────────────────────────────────────────────────
          Container(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: const Color(0xFF2563EB),
              unselectedLabelColor: cs.onSurfaceVariant.withValues(alpha: 0.5),
              indicatorColor: const Color(0xFF2563EB),
              indicatorWeight: 2.5,
              labelStyle: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
              tabs: const [
                Tab(text: 'ERROR ANALYSIS'),
                Tab(text: 'SERVO ANALYSIS'),
              ],
            ),
          ),

          // ── Body ──────────────────────────────────────────────────────────
          Expanded(
            child: Consumer<SensorProvider>(
              builder: (context, provider, _) {
                final history = provider.history;

                // Extract time-series data
                final errorH = history.map((s) => s.lastErrorX).toList();
                final errorV = history.map((s) => s.lastErrorY).toList();
                final servoH = history.map((s) => s.servoX).toList();
                final servoV = history.map((s) => s.servoY).toList();

                return TabBarView(
                  controller: _tabController,
                  children: [
                    // ── Tab 1: Error Analysis ──────────────────────────────
                    _ErrorAnalysisTab(
                      errorH: errorH,
                      errorV: errorV,
                      metricsH: provider.metricsH,
                      metricsV: provider.metricsV,
                      currentErrorX: provider.currentData.lastErrorX,
                      currentErrorY: provider.currentData.lastErrorY,
                    ),

                    // ── Tab 2: Servo Analysis ──────────────────────────────
                    _ServoAnalysisTab(
                      servoH: servoH,
                      servoV: servoV,
                      metricsH: provider.metricsH,
                      metricsV: provider.metricsV,
                    ),
                  ],
                );
              },
            ),
          ),

          // ── Bottom Recording Controls ──────────────────────────────────────
          _buildRecordingBar(context, cs, isDark),
        ],
      ),
    );
  }

  // ── AppBar ───────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(
      BuildContext context, ColorScheme cs, bool isDark) {
    return AppBar(
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_new,
            color: cs.onSurface, size: 18),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PID ANALYSIS',
            style: GoogleFonts.outfit(
              color: cs.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          Text(
            'Real-time Control System Dashboard',
            style: GoogleFonts.outfit(
              color: const Color(0xFF2563EB),
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
      actions: [
        // Sample count badge
        Consumer<SensorProvider>(
          builder: (context, provider, _) {
            final count = provider.history.length;
            return Container(
              margin: const EdgeInsets.only(right: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$count / 100',
                style: GoogleFonts.spaceGrotesk(
                  color: const Color(0xFF2563EB),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            );
          },
        ),
        // Clear history button
        Consumer<SensorProvider>(
          builder: (context, provider, _) => IconButton(
            icon: Icon(Icons.restart_alt, color: cs.onSurfaceVariant, size: 20),
            tooltip: 'Clear Chart History',
            onPressed: () {
              provider.clearHistory();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Chart history cleared.'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(
          height: 1,
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
    );
  }

  // ── Recording Status Bar ──────────────────────────────────────────────────────
  Widget _buildRecordingBar(
      BuildContext context, ColorScheme cs, bool isDark) {
    return Consumer<SensorProvider>(
      builder: (context, provider, _) {
        final isRecording = provider.isRecording;
        final count = provider.logEntries.length;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            border: Border(
              top: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.06),
              ),
            ),
          ),
          child: Row(
            children: [
              // Recording status dot
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isRecording
                      ? const Color(0xFFEF4444)
                      : cs.onSurfaceVariant.withValues(alpha: 0.3),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isRecording
                    ? 'REC  ·  $count rows'
                    : count > 0
                        ? '$count rows saved'
                        : 'Not recording',
                style: GoogleFonts.spaceGrotesk(
                  color: isRecording
                      ? const Color(0xFFEF4444)
                      : cs.onSurfaceVariant.withValues(alpha: 0.5),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),

              // Start / Stop button
              _BarButton(
                label: isRecording ? 'STOP' : 'START REC',
                icon: isRecording ? Icons.stop : Icons.fiber_manual_record,
                color: isRecording
                    ? const Color(0xFFEF4444)
                    : const Color(0xFF2563EB),
                onTap: () {
                  if (isRecording) {
                    provider.stopRecording();
                  } else {
                    provider.startRecording();
                  }
                },
              ),
              const SizedBox(width: 8),

              // Export CSV button
              _BarButton(
                label: _isExporting ? '…' : 'EXPORT CSV',
                icon: Icons.download_outlined,
                color: const Color(0xFF16A34A),
                onTap: _isExporting ? null : () => _exportCsv(context),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// Error Analysis Tab (Tab 1)
// ──────────────────────────────────────────────────────────────────────────────
class _ErrorAnalysisTab extends StatelessWidget {
  final List<double> errorH;
  final List<double> errorV;
  final PerformanceMetrics metricsH;
  final PerformanceMetrics metricsV;
  final double currentErrorX;
  final double currentErrorY;

  const _ErrorAnalysisTab({
    required this.errorH,
    required this.errorV,
    required this.metricsH,
    required this.metricsV,
    required this.currentErrorX,
    required this.currentErrorY,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── PID Reference Target Card ────────────────────────────────────
          PidReferenceTargetCard(
            currentErrorX: currentErrorX,
            currentErrorY: currentErrorY,
          ),
          const SizedBox(height: 16),

          // ── Section Label ────────────────────────────────────────────────
          _SectionHeader(title: 'Error Signal vs Time', icon: Icons.show_chart),
          const SizedBox(height: 12),

          // ── Chart 1: Error Horizontal ────────────────────────────────────
          AnalysisChartCard(
            title: 'Error Horizontal (errX)',
            yLabel: 'Error',
            unit: '',
            lineColor: const Color(0xFF2563EB),
            values: errorH,
            yMin: -1.0,
            yMax: 1.0,
          ),
          const SizedBox(height: 14),

          // ── Chart 2: Error Vertical ──────────────────────────────────────
          AnalysisChartCard(
            title: 'Error Vertical (errY)',
            yLabel: 'Error',
            unit: '',
            lineColor: const Color(0xFFD97706),
            values: errorV,
            yMin: -1.0,
            yMax: 1.0,
          ),
          const SizedBox(height: 20),

          // ── Metrics ──────────────────────────────────────────────────────
          _SectionHeader(title: 'Control Performance', icon: Icons.analytics_outlined),
          const SizedBox(height: 12),
          PerformanceMetricsCard(
            metrics: metricsH,
            axisLabel: 'Horizontal',
            accentColor: const Color(0xFF2563EB),
          ),
          const SizedBox(height: 12),
          PerformanceMetricsCard(
            metrics: metricsV,
            axisLabel: 'Vertical',
            accentColor: const Color(0xFFD97706),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// Servo Analysis Tab (Tab 2)
// ──────────────────────────────────────────────────────────────────────────────
class _ServoAnalysisTab extends StatelessWidget {
  final List<double> servoH;
  final List<double> servoV;
  final PerformanceMetrics metricsH;
  final PerformanceMetrics metricsV;

  const _ServoAnalysisTab({
    required this.servoH,
    required this.servoV,
    required this.metricsH,
    required this.metricsV,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Section Label ────────────────────────────────────────────────
          _SectionHeader(
              title: 'Servo Position vs Time', icon: Icons.rotate_90_degrees_ccw),
          const SizedBox(height: 12),

          // ── Chart 3: Servo Horizontal ────────────────────────────────────
          AnalysisChartCard(
            title: 'Servo Horizontal Position (servoX)',
            yLabel: 'Angle',
            unit: '°',
            lineColor: const Color(0xFF6366F1),
            values: servoH,
            yMin: 0.0,
            yMax: 360.0,
          ),
          const SizedBox(height: 14),

          // ── Chart 4: Servo Vertical ──────────────────────────────────────
          AnalysisChartCard(
            title: 'Servo Vertical Position (servoY)',
            yLabel: 'Angle',
            unit: '°',
            lineColor: const Color(0xFF16A34A),
            values: servoV,
            yMin: 30.0,
            yMax: 130.0,
          ),
          const SizedBox(height: 20),

          // ── Servo Stats ────────────────────────────────────────────────
          _SectionHeader(
              title: 'Servo Control Performance', icon: Icons.analytics_outlined),
          const SizedBox(height: 12),
          PerformanceMetricsCard(
            metrics: metricsH,
            axisLabel: 'Horizontal Servo',
            accentColor: const Color(0xFF6366F1),
          ),
          const SizedBox(height: 12),
          PerformanceMetricsCard(
            metrics: metricsV,
            axisLabel: 'Vertical Servo',
            accentColor: const Color(0xFF16A34A),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// Small Helpers
// ──────────────────────────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF2563EB), size: 16),
        const SizedBox(width: 8),
        Text(
          title.toUpperCase(),
          style: GoogleFonts.outfit(
            color: cs.onSurface,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }
}

class _BarButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _BarButton({
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onTap == null ? 0.4 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.outfit(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// PID Reference Target Card
// ──────────────────────────────────────────────────────────────────────────────
class PidReferenceTargetCard extends StatelessWidget {
  final double currentErrorX;
  final double currentErrorY;
  static const double threshold = 0.04;

  const PidReferenceTargetCard({
    super.key,
    required this.currentErrorX,
    required this.currentErrorY,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const accentColor = Color(0xFF2563EB); // Dark Blue

    final bool isTargetReached = currentErrorX.abs() < threshold && currentErrorY.abs() < threshold;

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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 380;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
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
                        'PID Reference Target',
                        style: GoogleFonts.outfit(
                          color: cs.onSurface,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  // Target Status Indicator
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: (isTargetReached ? const Color(0xFF16A34A) : const Color(0xFFD97706)).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: (isTargetReached ? const Color(0xFF16A34A) : const Color(0xFFD97706)).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isTargetReached ? '🟢' : '🟡',
                          style: const TextStyle(fontSize: 10),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isTargetReached ? 'Target Reached' : 'Tracking...',
                          style: GoogleFonts.outfit(
                            color: isTargetReached ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.06),
              ),
              const SizedBox(height: 12),
              
              // Setpoint and Current Error Display
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildReferenceSection(context, cs, accentColor),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: _buildCurrentSection(context, cs),
                    ),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildReferenceSection(context, cs, accentColor),
                    const SizedBox(height: 16),
                    _buildCurrentSection(context, cs),
                  ],
                ),
                
              const SizedBox(height: 16),
              // Small explanation text
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black.withValues(alpha: 0.15) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04),
                  ),
                ),
                child: Text(
                  'The PID controller minimizes the difference between left-right and top-bottom LDR readings. The desired target is Error = 0, which means the solar panel is aligned with the strongest light source.',
                  style: GoogleFonts.outfit(
                    color: cs.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          );
        }
      ),
    );
  }

  Widget _buildReferenceSection(BuildContext context, ColorScheme cs, Color accentColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'REFERENCE TARGET',
          style: GoogleFonts.outfit(
            color: cs.onSurfaceVariant.withValues(alpha: 0.6),
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        _buildValueRow('Horizontal Setpoint', '0.000', context),
        const SizedBox(height: 6),
        _buildValueRow('Vertical Setpoint', '0.000', context),
        const SizedBox(height: 6),
        _buildValueRow('Target Condition X', 'Error X = 0', context, valueColor: accentColor),
        const SizedBox(height: 6),
        _buildValueRow('Target Condition Y', 'Error Y = 0', context, valueColor: accentColor),
      ],
    );
  }

  Widget _buildCurrentSection(BuildContext context, ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CURRENT ERROR SIGNAL',
          style: GoogleFonts.outfit(
            color: cs.onSurfaceVariant.withValues(alpha: 0.6),
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        _buildValueRow(
          'Current Error X',
          currentErrorX.toStringAsFixed(3),
          context,
          valueColor: currentErrorX.abs() < threshold ? const Color(0xFF16A34A) : null,
        ),
        const SizedBox(height: 6),
        _buildValueRow(
          'Current Error Y',
          currentErrorY.toStringAsFixed(3),
          context,
          valueColor: currentErrorY.abs() < threshold ? const Color(0xFF16A34A) : null,
        ),
      ],
    );
  }

  Widget _buildValueRow(String label, String value, BuildContext context, {Color? valueColor}) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(
            color: cs.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.spaceGrotesk(
            color: valueColor ?? cs.onSurface,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
