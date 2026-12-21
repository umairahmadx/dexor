import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class PowerUnit {
  const PowerUnit(this.id, this.name, this.symbol, this.wattFactor);

  final String id;
  final String name;
  final String symbol;
  final double wattFactor;

  String get label => '$name ($symbol)';
}

const powerUnits = <PowerUnit>[
  PowerUnit('w', 'Watt', 'W', 1),
  PowerUnit('kw', 'Kilowatt', 'kW', 1000),
  PowerUnit('mw', 'Megawatt', 'MW', 1000000),
  PowerUnit('gw', 'Gigawatt', 'GW', 1000000000),
  PowerUnit('hp', 'Mechanical horsepower', 'hp', 745.6998715822702),
  PowerUnit('ps', 'Metric horsepower', 'PS', 735.49875),
  PowerUnit('btu-h', 'BTU per hour', 'BTU/h', 0.2930710701722222),
  PowerUnit('ft-lb-s', 'Foot-pound per second', 'ft·lb/s', 1.3558179483314004),
];

PowerUnit _findPowerUnit(String id) {
  for (final unit in powerUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown power unit "$id".');
}

/// Converts a non-negative power value between common metric and imperial units.
double convertPower({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError('Power must be a finite number of 0 or greater.');
  }
  final from = _findPowerUnit(fromUnitId);
  final to = _findPowerUnit(toUnitId);
  return value * from.wattFactor / to.wattFactor;
}

String formatPower(double value) {
  if (!value.isFinite) return '';
  if (value.abs() < 1e-12) return '0';
  var text = value.toStringAsFixed(4);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text == '-0' ? '0' : text;
}

class PowerScreen extends StatefulWidget {
  const PowerScreen({super.key});

  @override
  State<PowerScreen> createState() => _PowerScreenState();
}

class _PowerScreenState extends State<PowerScreen> {
  final _valueController = TextEditingController(text: '1');
  String _fromUnit = 'kw';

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
    final fromUnit = _findPowerUnit(_fromUnit);
    final results = <PowerUnit, double>{};
    if (isValid) {
      for (final unit in powerUnits) {
        results[unit] = convertPower(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in powerUnits)
              '${unit.name}: ${formatPower(results[unit]!)} ${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Power Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert power between watts, kilowatts, megawatts, gigawatts, '
            'mechanical and metric horsepower, BTU/h, and ft·lb/s.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Value',
              helperText: 'Enter a non-negative power value.',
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
            items: powerUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'kw'),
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
                            'Equivalent power',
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
                      '${formatPower(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in powerUnits)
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
                              '${formatPower(results[unit]!)} ${unit.symbol}',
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
                'Input: ${formatPower(parsed)} ${fromUnit.symbol}',
                '${powerUnits.length} units converted',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
