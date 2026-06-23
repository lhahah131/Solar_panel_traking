import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/sensor_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';
import '../theme/app_theme.dart';
import '../widgets/ldr_card.dart';
import '../widgets/mode_card.dart';
import '../widgets/pid_card.dart';
import '../widgets/servo_card.dart';
import 'pid_analysis_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _ipController = TextEditingController();
  final TextEditingController _portController = TextEditingController();
  bool _isEditingSettings = false;

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<SensorProvider>(context, listen: false);
    _ipController.text = provider.espIp;
    _portController.text = provider.wsPort;
  }

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: cs.surface,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [Theme.of(context).scaffoldBackgroundColor, const Color(0xFF070911)]
                : [Theme.of(context).scaffoldBackgroundColor, cs.surface],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 1. Header Bar
              _buildHeaderBar(context),

              // 2. Main Scrollable Dashboard Content
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    bool isWide = constraints.maxWidth >= 720;
                    
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      child: Center(
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: isWide 
                            ? _buildWideLayout() 
                            : _buildNarrowLayout(),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 1. Header Bar implementation
  Widget _buildHeaderBar(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Consumer<SensorProvider>(
      builder: (context, provider, child) {
        Color statusColor;
        String statusLabel;
        IconData statusIcon;

        switch (provider.status) {
          case ConnectionStatus.connected:
            statusColor = Theme.of(context).extension<AppThemeExtension>()!.statusConnected;
            statusLabel = 'ONLINE';
            statusIcon = Icons.wifi;
            break;
          case ConnectionStatus.connecting:
            statusColor = Theme.of(context).extension<AppThemeExtension>()!.statusConnecting;
            statusLabel = 'CONNECTING';
            statusIcon = Icons.wifi_protected_setup;
            break;
          case ConnectionStatus.simulating:
            statusColor = Theme.of(context).extension<AppThemeExtension>()!.statusSimulating;
            statusLabel = 'SIMULATION';
            statusIcon = Icons.bolt_outlined;
            break;
          case ConnectionStatus.disconnected:
            statusColor = Theme.of(context).extension<AppThemeExtension>()!.statusDisconnected;
            statusLabel = 'OFFLINE';
            statusIcon = Icons.wifi_off_outlined;
            break;
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: cs.surface.withOpacity(isDark ? 0.4 : 0.95),
            border: Border(
              bottom: BorderSide(color: cs.onSurface.withOpacity(0.08), width: 1.0),
            ),
            boxShadow: isDark ? [] : [
              BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            children: [
              // Row 1: Title, Status and Simulation Toggle
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SOLAR TRACKER',
                          style: GoogleFonts.outfit(
                            color: cs.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'ESP32 Control Center',
                          style: GoogleFonts.outfit(
                            color: cs.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.0,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),

                  // Connection Badge & Settings & Simulation Toggles
                  Row(
                    children: [
                      // PID Analysis Navigation Button
                      GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PidAnalysisScreen(),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB).withOpacity(0.10),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFF2563EB).withOpacity(0.30),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.analytics_outlined,
                                size: 14,
                                color: Color(0xFF2563EB),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'PID',
                                style: TextStyle(
                                  color: const Color(0xFF2563EB),
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Simulation Toggle Button
                      GestureDetector(
                        onTap: () => provider.toggleSimulation(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: provider.status == ConnectionStatus.simulating
                                ? Theme.of(context).extension<AppThemeExtension>()!.statusSimulating.withOpacity(0.15)
                                : cs.onSurface.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: provider.status == ConnectionStatus.simulating
                                  ? Theme.of(context).extension<AppThemeExtension>()!.statusSimulating.withOpacity(0.4)
                                  : cs.onSurface.withOpacity(0.1),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.science_outlined,
                                size: 14,
                                color: provider.status == ConnectionStatus.simulating
                                    ? Theme.of(context).extension<AppThemeExtension>()!.statusSimulating
                                    : cs.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'SIMULASI',
                                style: TextStyle(
                                  color: provider.status == ConnectionStatus.simulating
                                      ? Theme.of(context).extension<AppThemeExtension>()!.statusSimulating
                                      : cs.onSurfaceVariant,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Status Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: statusColor.withOpacity(0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, color: statusColor, size: 12),
                            const SizedBox(width: 6),
                            Text(
                              statusLabel,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Theme Toggle Button
                      IconButton(
                        icon: Icon(
                          Provider.of<ThemeProvider>(context).isDarkMode ? Icons.light_mode : Icons.dark_mode,
                          color: cs.primary,
                          size: 20,
                        ),
                        onPressed: () {
                          Provider.of<ThemeProvider>(context, listen: false).toggleTheme();
                        },
                      ),
                      
                      // Config Settings Toggle Button
                      IconButton(
                        icon: Icon(
                          _isEditingSettings ? Icons.close : Icons.settings_outlined,
                          color: _isEditingSettings ? cs.primary : cs.onSurfaceVariant,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() {
                            _isEditingSettings = !_isEditingSettings;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),

              // Row 2: Connection settings panel (sliding visibility)
              if (_isEditingSettings) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black.withOpacity(0.3) : cs.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cs.onSurface.withOpacity(0.08)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ESP32 Connection Configuration',
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: TextField(
                              controller: _ipController,
                              style: TextStyle(color: cs.onSurface, fontSize: 13),
                              decoration: InputDecoration(
                                labelText: 'ESP32 IP Address',
                                labelStyle: TextStyle(color: cs.onSurfaceVariant.withOpacity(0.6), fontSize: 11),
                                hintText: 'IP Address ESP32',
                                hintStyle: TextStyle(color: cs.onSurface.withOpacity(0.2)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                isDense: true,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: _portController,
                              style: TextStyle(color: cs.onSurface, fontSize: 13),
                              decoration: InputDecoration(
                                labelText: 'WS Port',
                                labelStyle: TextStyle(color: cs.onSurfaceVariant.withOpacity(0.6), fontSize: 11),
                                hintText: 'Port Web Socket',
                                hintStyle: TextStyle(color: cs.onSurface.withOpacity(0.2)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                isDense: true,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () {
                              provider.disconnect();
                              setState(() {
                                _isEditingSettings = false;
                              });
                            },
                            child: Text('DISCONNECT', style: TextStyle(color: cs.onSurfaceVariant.withOpacity(0.5), fontSize: 11)),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: cs.primary,
                              foregroundColor: isDark ? Colors.black : Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              provider.updateConnectionSettings(
                                _ipController.text.trim(),
                                _portController.text.trim(),
                              );
                              provider.connect();
                              setState(() {
                                _isEditingSettings = false;
                              });
                            },
                            child: const Text('CONNECT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              // Show Connection Error Message if present
              if (provider.errorMessage.isNotEmpty && provider.status != ConnectionStatus.simulating) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).extension<AppThemeExtension>()!.statusDisconnected.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Theme.of(context).extension<AppThemeExtension>()!.statusDisconnected.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Theme.of(context).extension<AppThemeExtension>()!.statusDisconnected, size: 14),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          provider.errorMessage,
                          style: TextStyle(
                            color: Theme.of(context).extension<AppThemeExtension>()!.statusDisconnected,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ]
            ],
          ),
        );
      },
    );
  }

  // 2a. Layout for wide screens (Tablet/Landscape)
  Widget _buildWideLayout() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column (Metrics, Controls, LDR Monitoring)
        Expanded(
          flex: 6,
          child: Column(
            children: [
              _buildBatteryMonitoringSection(),
              const SizedBox(height: 16),
              _buildSystemControlCard(),
              const SizedBox(height: 16),
              const LdrCard(),
            ],
          ),
        ),
        const SizedBox(width: 16),
        // Right Column (Servos, Steering Modes, PID Tuning)
        Expanded(
          flex: 5,
          child: Column(
            children: [
              const ServoCard(),
              const SizedBox(height: 16),
              const ModeCard(),
              const SizedBox(height: 16),
              const PidCard(axis: PidAxis.horizontal),
              const SizedBox(height: 16),
              const PidCard(axis: PidAxis.vertical),
            ],
          ),
        ),
      ],
    );
  }

  // 2b. Layout for narrow screens (Mobile Portrait)
  Widget _buildNarrowLayout() {
    return Column(
      children: [
        _buildBatteryMonitoringSection(),
        const SizedBox(height: 16),
        _buildSystemControlCard(),
        const SizedBox(height: 16),
        const LdrCard(),
        const SizedBox(height: 16),
        const ServoCard(),
        const SizedBox(height: 16),
        const ModeCard(),
        const SizedBox(height: 16),
        const PidCard(axis: PidAxis.horizontal),
        const SizedBox(height: 16),
        const PidCard(axis: PidAxis.vertical),
      ],
    );
  }

  // 3. Battery Monitoring Section
  Widget _buildBatteryMonitoringSection() {
    final cs = Theme.of(context).colorScheme;

    return Consumer<SensorProvider>(
      builder: (context, provider, child) {
        final data = provider.currentData;
        
        // Mock calculations based on voltage
        double battVoltage = data.voltage;
        double loadVoltage = battVoltage > 0 ? (battVoltage * 0.96) : 0.0; 
        int battPercent = ((battVoltage - 10.0) / (13.6 - 10.0) * 100).clamp(0, 100).toInt();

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
                      color: cs.secondary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.battery_charging_full_outlined,
                      color: cs.secondary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Battery Monitoring',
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

              // Voltage Row
              Row(
                children: [
                  Expanded(
                    child: _buildBatteryStatCard(
                      'Battery Voltage',
                      '${battVoltage.toStringAsFixed(1)}V',
                      Icons.battery_std,
                      cs.secondary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildBatteryStatCard(
                      'Load Voltage',
                      '${loadVoltage.toStringAsFixed(1)}V',
                      Icons.electrical_services,
                      cs.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Battery Level
              Text(
                'Battery Level',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: battPercent / 100.0,
                        minHeight: 12,
                        backgroundColor: cs.onSurface.withOpacity(0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          battPercent > 20 ? cs.secondary : Theme.of(context).extension<AppThemeExtension>()!.statusDisconnected,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$battPercent%',
                    style: TextStyle(
                      color: cs.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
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

  // Mini metric display blocks for Battery
  Widget _buildBatteryStatCard(String label, String val, IconData icon, Color glowColor) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withOpacity(0.2) : cs.onSurface.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.onSurface.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: glowColor.withOpacity(0.7), size: 14),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            val,
            style: TextStyle(
              color: cs.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: glowColor.withOpacity(0.3), blurRadius: 6)],
            ),
          ),
        ],
      ),
    );
  }

  // 4. Start / Stop Tracking Control Card
  Widget _buildSystemControlCard() {
    final cs = Theme.of(context).colorScheme;

    return Consumer<SensorProvider>(
      builder: (context, provider, child) {
        final isTracking = provider.isTracking;
        final Color themeColor = isTracking ? Theme.of(context).extension<AppThemeExtension>()!.statusDisconnected : Theme.of(context).extension<AppThemeExtension>()!.statusConnected;
        final IconData icon = isTracking ? Icons.stop_circle_outlined : Icons.play_circle_outline;
        final String description = isTracking 
            ? 'PID automatic orientation calculations are running.' 
            : 'Sensing and motor calculations are frozen.';

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: AppConstants.glassDecoration(context),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTracking ? 'System: Active Tracking' : 'System: Inactive Tracking',
                      style: TextStyle(
                        color: isTracking ? Theme.of(context).extension<AppThemeExtension>()!.statusConnected : Theme.of(context).extension<AppThemeExtension>()!.statusDisconnected,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: TextStyle(color: cs.onSurfaceVariant.withOpacity(0.6), fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              
              // Action Trigger Button
              ElevatedButton(
                onPressed: () => provider.toggleTracking(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: themeColor.withOpacity(0.12),
                  foregroundColor: themeColor,
                  elevation: 0,
                  side: BorderSide(color: themeColor.withOpacity(0.4), width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      isTracking ? 'STOP' : 'START',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

}
