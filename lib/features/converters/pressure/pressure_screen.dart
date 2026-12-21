import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class PressureUnit {
  const PressureUnit(this.id, this.name, this.symbol, this.pascals);

  final String id;
  final String name;
  final String symbol;
  final double pascals;

  String get label => '$name ($symbol)';
}

const pressureConversionUnits = <PressureUnit>[
  PressureUnit('pa', 'Pascals', 'Pa', 1),
  PressureUnit('kpa', 'Kilopascals', 'kPa', 1000),
  PressureUnit('mpa', 'Megapascals', 'MPa', 1000000),
  PressureUnit('bar', 'Bars', 'bar', 100000),
  PressureUnit('mbar', 'Millibars', 'mbar', 100),
  PressureUnit('atm', 'Atmospheres', 'atm', 101325),
  PressureUnit('psi', 'Pounds per square inch', 'psi', 6894.757293168),
  PressureUnit('torr', 'Torr', 'Torr', 133.32236842105263),
  PressureUnit('mmhg', 'Millimeters of mercury', 'mmHg', 133.322387415),
  PressureUnit('inhg', 'Inches of mercury', 'inHg', 3386.389),
];

PressureUnit _findPressureUnit(String id) {
  for (final unit in pressureConversionUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown pressure unit "$id".');
}

/// Converts a non-negative pressure between SI, metric, and imperial units.
double convertPressure({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError('Pressure must be a finite number of 0 or greater.');
  }
  final from = _findPressureUnit(fromUnitId);
  final to = _findPressureUnit(toUnitId);
  return value * from.pascals / to.pascals;
}

String formatPressure(double value) {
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

class PressureScreen extends StatefulWidget {
  const PressureScreen({super.key});

  @override
  State<PressureScreen> createState() => _PressureScreenState();
}

class _PressureScreenState extends State<PressureScreen> {
  final _valueController = TextEditingController(text: '1');
  String _fromUnit = 'atm';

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
    final fromUnit = _findPressureUnit(_fromUnit);
    final results = <PressureUnit, double>{};
    if (isValid) {
      for (final unit in pressureConversionUnits) {
        results[unit] = convertPressure(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in pressureConversionUnits)
              '${unit.name}: ${formatPressure(results[unit]!)} ${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Pressure Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert pressures between pascals, bars, atmospheres, psi, torr, '
            'and mercury columns.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Value',
              helperText: 'Enter a non-negative pressure value.',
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
            items: pressureConversionUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'atm'),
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
                            'Equivalent pressure',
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
                      '${formatPressure(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in pressureConversionUnits)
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
                              '${formatPressure(results[unit]!)} ${unit.symbol}',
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
                '${pressureConversionUnits.length} units',
                'SI, metric, and imperial',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
