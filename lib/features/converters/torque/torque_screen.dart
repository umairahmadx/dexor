import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class TorqueUnit {
  const TorqueUnit(this.id, this.name, this.symbol, this.newtonMeterFactor);

  final String id;
  final String name;
  final String symbol;
  final double newtonMeterFactor;

  String get label => '$name ($symbol)';
}

const torqueUnits = <TorqueUnit>[
  TorqueUnit('nm', 'Newton-meter', 'N·m', 1),
  TorqueUnit('knm', 'Kilonewton-meter', 'kN·m', 1000),
  TorqueUnit('kgfm', 'Kilogram-force meter', 'kgf·m', 9.80665),
  TorqueUnit('lbf-ft', 'Pound-force foot', 'lbf·ft', 1.3558179483314004),
  TorqueUnit('lbf-in', 'Pound-force inch', 'lbf·in', 0.1129848290276167),
  TorqueUnit('dyn-cm', 'Dyne centimeter', 'dyn·cm', 0.0000001),
];

TorqueUnit _findTorqueUnit(String id) {
  for (final unit in torqueUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown torque unit "$id".');
}

/// Converts a non-negative torque value between metric and imperial units.
double convertTorque({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError('Torque must be a finite number of 0 or greater.');
  }
  final from = _findTorqueUnit(fromUnitId);
  final to = _findTorqueUnit(toUnitId);
  return value * from.newtonMeterFactor / to.newtonMeterFactor;
}

String formatTorque(double value) {
  if (!value.isFinite) return '';
  if (value.abs() < 1e-15) return '0';
  var text = value.toStringAsFixed(6);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text == '-0' ? '0' : text;
}

class TorqueScreen extends StatefulWidget {
  const TorqueScreen({super.key});

  @override
  State<TorqueScreen> createState() => _TorqueScreenState();
}

class _TorqueScreenState extends State<TorqueScreen> {
  final _valueController = TextEditingController(text: '1');
  String _fromUnit = 'nm';

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parsed = double.tryParse(_valueController.text.trim());
    final isValid = parsed != null && parsed.isFinite && parsed >= 0;
    final fromUnit = _findTorqueUnit(_fromUnit);
    final results = <TorqueUnit, double>{};
    if (isValid) {
      for (final unit in torqueUnits) {
        results[unit] = convertTorque(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in torqueUnits)
              '${unit.name}: ${formatTorque(results[unit]!)} ${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Torque Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert torque between newton-meters, kilonewton-meters, '
            'kilogram-force meters, pound-force feet/inches, and dyne centimeters.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Value',
              helperText: 'Enter a non-negative torque value.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _fromUnit,
            decoration: const InputDecoration(
              labelText: 'From unit',
              border: OutlineInputBorder(),
            ),
            items: torqueUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'nm'),
          ),
          if (!isValid) ...[
            const SizedBox(height: 12),
            Text(
              'Enter a finite number of 0 or greater.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (isValid) ...[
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
                            'Equivalent torque',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: copyText, label: 'Values'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${formatTorque(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in torqueUnits)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                unit.label,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            Text(
                              '${formatTorque(results[unit]!)} ${unit.symbol}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ToolStatusBar(
              info: [
                'Input: ${formatTorque(parsed)} ${fromUnit.symbol}',
                '${torqueUnits.length} units converted',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
