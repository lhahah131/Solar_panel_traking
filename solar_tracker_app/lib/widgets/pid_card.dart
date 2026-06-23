import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sensor_provider.dart';
import '../utils/constants.dart';
import '../theme/app_theme.dart';

enum PidAxis { horizontal, vertical }

class PidCard extends StatefulWidget {
  final PidAxis axis;
  const PidCard({super.key, required this.axis});

  @override
  State<PidCard> createState() => _PidCardState();
}

class _PidCardState extends State<PidCard> {
  final TextEditingController _kpController = TextEditingController();
  final TextEditingController _kiController = TextEditingController();
  final TextEditingController _kdController = TextEditingController();

  bool _isSaving = false;
  String? _saveStatus; // 'success', 'fail', null

  @override
  void initState() {
    super.initState();
    // Initialize text controllers with current values from Provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<SensorProvider>(context, listen: false);
      _loadValues(provider);
    });
  }

  @override
  void dispose() {
    _kpController.dispose();
    _kiController.dispose();
    _kdController.dispose();
    super.dispose();
  }

  void _loadValues(SensorProvider provider) {
    final data = provider.currentData;
    if (widget.axis == PidAxis.horizontal) {
      _kpController.text = data.kpH.toString();
      _kiController.text = data.kiH.toString();
      _kdController.text = data.kdH.toString();
    } else {
      _kpController.text = data.kpV.toString();
      _kiController.text = data.kiV.toString();
      _kdController.text = data.kdV.toString();
    }
  }

  // Adjust values using +/- buttons
  void _adjustValue(TextEditingController controller, double change) {
    double currentVal = double.tryParse(controller.text) ?? 0.0;
    double newVal = (currentVal + change).clamp(0.0, 99.0);
    controller.text = double.parse(newVal.toStringAsFixed(2)).toString();
  }

  // Save values to ESP32 / Simulation
  Future<void> _saveConfig() async {
    final provider = Provider.of<SensorProvider>(context, listen: false);
    
    double? kp = double.tryParse(_kpController.text);
    double? ki = double.tryParse(_kiController.text);
    double? kd = double.tryParse(_kdController.text);

    if (kp == null || ki == null || kd == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nilai numerik PID yang valid.')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _saveStatus = null;
    });

    bool success;
    final axisStr = widget.axis == PidAxis.horizontal ? 'h' : 'v';
    // Allow saving locally when disconnected (just update the local state)
    if (provider.status == ConnectionStatus.disconnected) {
      // Save locally — no ESP32 connection needed
      success = await provider.updatePid(axisStr, kp, ki, kd);
      // updatePid returns false for disconnected, so we handle it here
      if (!success) {
        // Force local update even when disconnected
        provider.updatePidLocal(axisStr, kp, ki, kd);
        success = true;
      }
    } else {
      success = await provider.updatePid(axisStr, kp, ki, kd);
    }

    setState(() {
      _isSaving = false;
      _saveStatus = success ? 'success' : 'fail';
    });

    // Clear feedback state after a delay
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _saveStatus = null;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ext = Theme.of(context).extension<AppThemeExtension>()!;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppConstants.glassDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: ext.statusSimulating.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        widget.axis == PidAxis.horizontal
                            ? Icons.swap_horiz
                            : Icons.swap_vert,
                        color: ext.statusSimulating,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.axis == PidAxis.horizontal
                                ? 'PID Sumbu Horizontal (X)'
                                : 'PID Sumbu Vertikal (Y)',
                            style: TextStyle(
                              color: cs.onSurface,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Consumer<SensorProvider>(
                            builder: (context, provider, child) {
                              final data = provider.currentData;
                              final activeText = widget.axis == PidAxis.horizontal
                                  ? '[${data.kpH.toStringAsFixed(2)}, ${data.kiH.toStringAsFixed(2)}, ${data.kdH.toStringAsFixed(2)}]'
                                  : '[${data.kpV.toStringAsFixed(2)}, ${data.kiV.toStringAsFixed(2)}, ${data.kdV.toStringAsFixed(2)}]';
                              return Text(
                                'Aktif: $activeText',
                                style: TextStyle(
                                  color: cs.onSurfaceVariant.withOpacity(0.6),
                                  fontSize: 11,
                                  fontFamily: 'monospace',
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              // Sync / Reset button
              IconButton(
                icon: Icon(
                  Icons.sync,
                  size: 20,
                  color: cs.onSurfaceVariant.withOpacity(0.6),
                ),
                onPressed: () {
                  final provider = Provider.of<SensorProvider>(context, listen: false);
                  _loadValues(provider);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        widget.axis == PidAxis.horizontal
                            ? 'Sinkronisasi nilai PID Horizontal berhasil'
                            : 'Sinkronisasi nilai PID Vertikal berhasil',
                      ),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
                tooltip: 'Sinkronisasi dengan nilai aktif',
              ),
            ],
          ),
          const SizedBox(height: 20),

          // PID Control Matrix
          _buildPidInputRow('Kp (Proportional)', _kpController, 0.1),
          Divider(color: cs.onSurface.withOpacity(0.08), height: 16),
          _buildPidInputRow('Ki (Integral)', _kiController, 0.05),
          Divider(color: cs.onSurface.withOpacity(0.08), height: 16),
          _buildPidInputRow('Kd (Derivative)', _kdController, 0.1),
          const SizedBox(height: 24),

          // Save button with feedback state
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveConfig,
              style: ElevatedButton.styleFrom(
                backgroundColor: _getSaveButtonColor(),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
                shadowColor: _getSaveButtonColor().withOpacity(0.4),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_getSaveButtonIcon(), size: 18),
                        const SizedBox(width: 8),
                        Text(
                          _getSaveButtonText(),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // Row building widget for each parameter
  Widget _buildPidInputRow(String label, TextEditingController controller, double step) {
    final cs = Theme.of(context).colorScheme;
    final ext = Theme.of(context).extension<AppThemeExtension>()!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: cs.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Sesuaikan gain parameter',
                style: TextStyle(
                  color: cs.onSurface.withOpacity(0.25),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        
        // Counter controls
        Expanded(
          flex: 5,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Minus Button
              _buildAdjustButton(Icons.remove, () => _adjustValue(controller, -step)),
              
              // Value Box
              Container(
                width: 64,
                height: 38,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: cs.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    fillColor: isDark ? Colors.black.withOpacity(0.2) : cs.onSurface.withOpacity(0.04),
                    filled: true,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: cs.onSurface.withOpacity(0.1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: ext.statusSimulating),
                    ),
                  ),
                ),
              ),

              // Plus Button
              _buildAdjustButton(Icons.add, () => _adjustValue(controller, step)),
            ],
          ),
        ),
      ],
    );
  }

  // Plus/Minus square buttons
  Widget _buildAdjustButton(IconData icon, VoidCallback onPressed) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: cs.onSurface.withOpacity(0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.onSurface.withOpacity(0.08)),
      ),
      child: IconButton(
        icon: Icon(icon, size: 14),
        color: cs.onSurfaceVariant,
        padding: EdgeInsets.zero,
        onPressed: onPressed,
      ),
    );
  }

  // Get dynamic save button characteristics
  Color _getSaveButtonColor() {
    final ext = Theme.of(context).extension<AppThemeExtension>()!;
    final cs = Theme.of(context).colorScheme;
    if (_saveStatus == 'success') return ext.statusConnected;
    if (_saveStatus == 'fail') return ext.statusDisconnected;
    return cs.primary;
  }

  IconData _getSaveButtonIcon() {
    if (_saveStatus == 'success') return Icons.check_circle_outline;
    if (_saveStatus == 'fail') return Icons.error_outline;
    return Icons.save_outlined;
  }

  String _getSaveButtonText() {
    if (_saveStatus == 'success') return 'Berhasil Disimpan';
    if (_saveStatus == 'fail') return 'Gagal Menyimpan. Coba Lagi?';
    return widget.axis == PidAxis.horizontal
        ? 'Simpan PID Horizontal'
        : 'Simpan PID Vertikal';
  }
}
