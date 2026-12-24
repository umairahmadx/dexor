import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class GearSpeedResult {
  const GearSpeedResult({
    required this.engineRpm,
    required this.wheelRpm,
    required this.speedMph,
    required this.speedKmh,
    required this.mphPer1000Rpm,
    required this.gearRatio,
    required this.finalDriveRatio,
    required this.tireDiameterInches,
  });

  final double engineRpm;
  final double wheelRpm;
  final double speedMph;
  final double speedKmh;
  final double mphPer1000Rpm;
  final double gearRatio;
  final double finalDriveRatio;
  final double tireDiameterInches;

  String get speedLabel =>
      '${speedMph.toStringAsFixed(2)} mph '
      '(${speedKmh.toStringAsFixed(2)} km/h)';
  String get engineRpmLabel => '${engineRpm.toStringAsFixed(2)} RPM';
  String get wheelRpmLabel => '${wheelRpm.toStringAsFixed(2)} RPM';
  String get mphPer1000Label => '${mphPer1000Rpm.toStringAsFixed(2)} mph';
}

void _validateGearValues({
  required double gearRatio,
  required double finalDriveRatio,
  required double tireDiameterInches,
}) {
  if (!gearRatio.isFinite || gearRatio <= 0) {
    throw ArgumentError('Gear ratio must be a positive finite number.');
  }
  if (!finalDriveRatio.isFinite || finalDriveRatio <= 0) {
    throw ArgumentError('Final drive ratio must be a positive finite number.');
  }
  if (!tireDiameterInches.isFinite || tireDiameterInches <= 0) {
    throw ArgumentError('Tire diameter must be a positive finite number.');
  }
}

/// Computes vehicle speed from engine RPM, gearing, and tire diameter.
GearSpeedResult gearSpeedFromRpm({
  required double engineRpm,
  required double gearRatio,
  required double finalDriveRatio,
  required double tireDiameterInches,
}) {
  if (!engineRpm.isFinite || engineRpm <= 0) {
    throw ArgumentError('Engine RPM must be a positive finite number.');
  }
  _validateGearValues(
    gearRatio: gearRatio,
    finalDriveRatio: finalDriveRatio,
    tireDiameterInches: tireDiameterInches,
  );
  final wheelRpm = engineRpm / (gearRatio * finalDriveRatio);
  final circumference = math.pi * tireDiameterInches;
  final speedMph = wheelRpm * circumference * 60 / 63360;
  final speedKmh = speedMph * 1.609344;
  return GearSpeedResult(
    engineRpm: engineRpm,
    wheelRpm: wheelRpm,
    speedMph: speedMph,
    speedKmh: speedKmh,
    mphPer1000Rpm: speedMph / engineRpm * 1000,
    gearRatio: gearRatio,
    finalDriveRatio: finalDriveRatio,
    tireDiameterInches: tireDiameterInches,
  );
}

/// Computes engine RPM from vehicle speed, gearing, and tire diameter.
GearSpeedResult gearSpeedFromSpeed({
  required double speedMph,
  required double gearRatio,
  required double finalDriveRatio,
  required double tireDiameterInches,
}) {
  if (!speedMph.isFinite || speedMph <= 0) {
    throw ArgumentError('Vehicle speed must be a positive finite number.');
  }
  _validateGearValues(
    gearRatio: gearRatio,
    finalDriveRatio: finalDriveRatio,
    tireDiameterInches: tireDiameterInches,
  );
  final wheelRpm = speedMph * 63360 / (math.pi * tireDiameterInches * 60);
  final engineRpm = wheelRpm * gearRatio * finalDriveRatio;
  return GearSpeedResult(
    engineRpm: engineRpm,
    wheelRpm: wheelRpm,
    speedMph: speedMph,
    speedKmh: speedMph * 1.609344,
    mphPer1000Rpm: speedMph / engineRpm * 1000,
    gearRatio: gearRatio,
    finalDriveRatio: finalDriveRatio,
    tireDiameterInches: tireDiameterInches,
  );
}

String formatGearSpeedReport(GearSpeedResult result) {
  return [
    'Vehicle speed: ${result.speedLabel}',
    'Engine speed: ${result.engineRpmLabel}',
    'Wheel speed: ${result.wheelRpmLabel}',
    'Miles per 1000 RPM: ${result.mphPer1000Label}',
    'Gear ratio: ${result.gearRatio}',
    'Final drive ratio: ${result.finalDriveRatio}',
    'Tire diameter: ${result.tireDiameterInches} in',
  ].join('\n');
}

class GearSpeedCalculatorScreen extends StatefulWidget {
  const GearSpeedCalculatorScreen({super.key});

  @override
  State<GearSpeedCalculatorScreen> createState() =>
      _GearSpeedCalculatorScreenState();
}

class _GearSpeedCalculatorScreenState extends State<GearSpeedCalculatorScreen> {
  final _primaryController = TextEditingController(text: '3000');
  final _gearController = TextEditingController(text: '1.0');
  final _finalDriveController = TextEditingController(text: '4.10');
  final _tireController = TextEditingController(text: '26.0');
  String _mode = 'rpm';

  @override
  void dispose() {
    _primaryController.dispose();
    _gearController.dispose();
    _finalDriveController.dispose();
    _tireController.dispose();
    super.dispose();
  }

  void _switchMode(String mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      _primaryController.text = mode == 'rpm' ? '3000' : '60';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    GearSpeedResult? result;
    var error = '';
    final primaryText = _primaryController.text.trim();
    final gearText = _gearController.text.trim();
    final finalDriveText = _finalDriveController.text.trim();
    final tireText = _tireController.text.trim();
    if (primaryText.isNotEmpty &&
        gearText.isNotEmpty &&
        finalDriveText.isNotEmpty &&
        tireText.isNotEmpty) {
      try {
        final primary = double.tryParse(primaryText);
        final gear = double.tryParse(gearText);
        final finalDrive = double.tryParse(finalDriveText);
        final tire = double.tryParse(tireText);
        if (primary == null ||
            gear == null ||
            finalDrive == null ||
            tire == null) {
          throw const FormatException('Enter valid numeric values.');
        }
        result = _mode == 'rpm'
            ? gearSpeedFromRpm(
                engineRpm: primary,
                gearRatio: gear,
                finalDriveRatio: finalDrive,
                tireDiameterInches: tire,
              )
            : gearSpeedFromSpeed(
                speedMph: primary,
                gearRatio: gear,
                finalDriveRatio: finalDrive,
                tireDiameterInches: tire,
              );
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final info = result;
    return Scaffold(
      appBar: AppBar(title: const Text('Gear Ratio & Speed Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Estimate vehicle speed from engine RPM or engine RPM from speed '
            'using transmission gear ratio, final drive ratio, and tire size.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'rpm', label: Text('RPM → Speed')),
              ButtonSegment(value: 'speed', label: Text('Speed → RPM')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) => _switchMode(selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _primaryController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == 'rpm' ? 'Engine RPM' : 'Vehicle speed (mph)',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _gearController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Gear ratio',
              helperText: 'Transmission gear ratio, e.g. 1.0, 0.8, or 2.5.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _finalDriveController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Final drive ratio',
              helperText: 'Rear axle / differential ratio, e.g. 4.10.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _tireController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Tire diameter (in)',
              helperText: 'Overall tire diameter in inches, e.g. 26.0.',
              border: OutlineInputBorder(),
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Gear & speed results',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(
                        text: info == null ? '' : formatGearSpeedReport(info),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (info != null) ...[
                    _detailRow(theme, 'Vehicle speed', info.speedLabel),
                    _detailRow(theme, 'Engine speed', info.engineRpmLabel),
                    _detailRow(theme, 'Wheel speed', info.wheelRpmLabel),
                    _detailRow(
                      theme,
                      'Miles per 1000 RPM',
                      info.mphPer1000Label,
                    ),
                    _detailRow(
                      theme,
                      'Gear ratio',
                      info.gearRatio.toStringAsFixed(2),
                    ),
                    _detailRow(
                      theme,
                      'Final drive ratio',
                      info.finalDriveRatio.toStringAsFixed(2),
                    ),
                    _detailRow(
                      theme,
                      'Tire diameter',
                      '${info.tireDiameterInches.toStringAsFixed(1)} in',
                    ),
                  ] else
                    Text(
                      'Enter gearing and tire values to calculate.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 155,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
