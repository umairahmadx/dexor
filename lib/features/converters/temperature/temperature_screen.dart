import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class TemperatureUnit {
  const TemperatureUnit(this.id, this.name, this.symbol);

  final String id;
  final String name;
  final String symbol;

  String get label => '$name ($symbol)';
}

const temperatureConversionUnits = <TemperatureUnit>[
  TemperatureUnit('c', 'Celsius', '°C'),
  TemperatureUnit('f', 'Fahrenheit', '°F'),
  TemperatureUnit('k', 'Kelvin', 'K'),
  TemperatureUnit('r', 'Rankine', '°R'),
];

TemperatureUnit _findTemperatureUnit(String id) {
  for (final unit in temperatureConversionUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown temperature unit "$id".');
}

double _toCelsius(String id, double value) {
  switch (id) {
    case 'c':
      return value;
    case 'f':
      return (value - 32) * 5 / 9;
    case 'k':
      return value - 273.15;
    default:
      return (value - 491.67) * 5 / 9;
  }
}

double _fromCelsius(String id, double value) {
  switch (id) {
    case 'c':
      return value;
    case 'f':
      return value * 9 / 5 + 32;
    case 'k':
      return value + 273.15;
    default:
      return (value + 273.15) * 9 / 5;
  }
}

/// Converts any finite temperature between Celsius, Fahrenheit, Kelvin, and Rankine.
double convertTemperature({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite) {
    throw ArgumentError('Temperature must be a finite number.');
  }
  _findTemperatureUnit(fromUnitId);
  _findTemperatureUnit(toUnitId);
  final celsius = _toCelsius(fromUnitId, value);
  return _fromCelsius(toUnitId, celsius);
}

String formatTemperature(double value) {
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

class TemperatureScreen extends StatefulWidget {
  const TemperatureScreen({super.key});

  @override
  State<TemperatureScreen> createState() => _TemperatureScreenState();
}

class _TemperatureScreenState extends State<TemperatureScreen> {
  final _valueController = TextEditingController(text: '0');
  String _fromUnit = 'c';

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parsed = double.tryParse(_valueController.text.trim());
    final isValid = parsed != null && parsed.isFinite;
    final fromUnit = _findTemperatureUnit(_fromUnit);
    final results = <TemperatureUnit, double>{};
    if (isValid) {
      for (final unit in temperatureConversionUnits) {
        results[unit] = convertTemperature(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in temperatureConversionUnits)
              '${unit.name}: ${formatTemperature(results[unit]!)} ${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Temperature Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert temperatures between Celsius, Fahrenheit, Kelvin, and '
            'Rankine scales.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Value',
              helperText:
                  'Enter a finite temperature value (negative allowed).',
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
            items: temperatureConversionUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'c'),
          ),
          if (!isValid) ...[
            const SizedBox(height: 12),
            Text(
              'Enter a finite number.',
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
                            'Equivalent temperature',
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
                      '${formatTemperature(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in temperatureConversionUnits)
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
                              '${formatTemperature(results[unit]!)} ${unit.symbol}',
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
                '${temperatureConversionUnits.length} scales',
                'C · F · K · R',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
