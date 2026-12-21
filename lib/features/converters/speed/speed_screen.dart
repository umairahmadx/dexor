import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SpeedUnit {
  const SpeedUnit(this.id, this.name, this.symbol, this.metersPerSecond);

  final String id;
  final String name;
  final String symbol;
  final double metersPerSecond;

  String get label => '$name ($symbol)';
}

const speedConversionUnits = <SpeedUnit>[
  SpeedUnit('mps', 'Meters per second', 'm/s', 1),
  SpeedUnit('kmh', 'Kilometers per hour', 'km/h', 0.2777777777777778),
  SpeedUnit('mph', 'Miles per hour', 'mph', 0.44704),
  SpeedUnit('fts', 'Feet per second', 'ft/s', 0.3048),
  SpeedUnit('knots', 'Knots', 'kn', 0.5144444444444445),
  SpeedUnit('mach', 'Mach (sea level)', 'Ma', 340.29),
];

SpeedUnit _findSpeedUnit(String id) {
  for (final unit in speedConversionUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown speed unit "$id".');
}

/// Converts a non-negative speed between metric, imperial, and nautical units.
double convertSpeed({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError('Speed must be a finite number of 0 or greater.');
  }
  final from = _findSpeedUnit(fromUnitId);
  final to = _findSpeedUnit(toUnitId);
  return value * from.metersPerSecond / to.metersPerSecond;
}

String formatSpeed(double value) {
  if (!value.isFinite) return '';
  if (value == 0) return '0';
  final magnitude = value.abs();
  if (magnitude < 1e-4 || magnitude >= 1e12) {
    final parts = value.toStringAsExponential(4).split('e');
    var mantissa = parts[0];
    if (mantissa.contains('.')) {
      while (mantissa.endsWith('0')) {
        mantissa = mantissa.substring(0, mantissa.length - 1);
      }
      if (mantissa.endsWith('.')) {
        mantissa = mantissa.substring(0, mantissa.length - 1);
      }
    }
    return '${mantissa}e${parts[1]}';
  }
  var text = value.toStringAsFixed(4);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text == '-0' ? '0' : text;
}

class SpeedScreen extends StatefulWidget {
  const SpeedScreen({super.key});

  @override
  State<SpeedScreen> createState() => _SpeedScreenState();
}

class _SpeedScreenState extends State<SpeedScreen> {
  final _valueController = TextEditingController(text: '100');
  String _fromUnit = 'kmh';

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
    final fromUnit = _findSpeedUnit(_fromUnit);
    final results = <SpeedUnit, double>{};
    if (isValid) {
      for (final unit in speedConversionUnits) {
        results[unit] = convertSpeed(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in speedConversionUnits)
              '${unit.name}: ${formatSpeed(results[unit]!)} ${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Speed Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert speeds between meters per second, kilometers per hour, '
            'miles per hour, feet per second, knots, and Mach.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Value',
              helperText: 'Enter a non-negative speed value.',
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
            items: speedConversionUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'kmh'),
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
                            'Equivalent speed',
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
                      '${formatSpeed(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in speedConversionUnits)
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
                              '${formatSpeed(results[unit]!)} ${unit.symbol}',
                              style: theme.textTheme.bodyMedium,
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
                '${speedConversionUnits.length} units',
                'Metric, imperial, nautical',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
