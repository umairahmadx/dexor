import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class FuelEconomyUnit {
  const FuelEconomyUnit(this.id, this.name, this.symbol);

  final String id;
  final String name;
  final String symbol;

  String get label => '$name ($symbol)';
}

const fuelEconomyUnits = <FuelEconomyUnit>[
  FuelEconomyUnit('l-100km', 'Liters per 100 km', 'L/100 km'),
  FuelEconomyUnit('km-l', 'Kilometers per liter', 'km/L'),
  FuelEconomyUnit('mpg-us', 'Miles per US gallon', 'mpg (US)'),
  FuelEconomyUnit('mpg-uk', 'Miles per imperial gallon', 'mpg (UK)'),
  FuelEconomyUnit('mi-l', 'Miles per liter', 'mi/L'),
];

const double _kilometersPerMile = 1.609344;
const double _litersPerUsGallon = 3.785411784;
const double _litersPerImperialGallon = 4.54609;

FuelEconomyUnit _findFuelUnit(String id) {
  for (final unit in fuelEconomyUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown fuel economy unit "$id".');
}

double _toKilometersPerLiter(double value, String unitId) {
  switch (unitId) {
    case 'l-100km':
      return 100 / value;
    case 'km-l':
      return value;
    case 'mpg-us':
      return value * _kilometersPerMile / _litersPerUsGallon;
    case 'mpg-uk':
      return value * _kilometersPerMile / _litersPerImperialGallon;
    case 'mi-l':
      return value * _kilometersPerMile;
  }
  throw ArgumentError('Unknown fuel economy unit "$unitId".');
}

double _fromKilometersPerLiter(double value, String unitId) {
  switch (unitId) {
    case 'l-100km':
      return 100 / value;
    case 'km-l':
      return value;
    case 'mpg-us':
      return value * _litersPerUsGallon / _kilometersPerMile;
    case 'mpg-uk':
      return value * _litersPerImperialGallon / _kilometersPerMile;
    case 'mi-l':
      return value / _kilometersPerMile;
  }
  throw ArgumentError('Unknown fuel economy unit "$unitId".');
}

/// Converts a fuel economy value between metric and imperial units.
double convertFuelEconomy({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite || value <= 0) {
    throw ArgumentError('Fuel economy must be a finite number above 0.');
  }
  _findFuelUnit(fromUnitId);
  _findFuelUnit(toUnitId);
  final kmPerLiter = _toKilometersPerLiter(value, fromUnitId);
  return _fromKilometersPerLiter(kmPerLiter, toUnitId);
}

String formatFuelEconomy(double value) {
  if (!value.isFinite) return '';
  if (value.abs() < 1e-9) return '0';
  var text = value.toStringAsFixed(3);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text == '-0' ? '0' : text;
}

class FuelEconomyScreen extends StatefulWidget {
  const FuelEconomyScreen({super.key});

  @override
  State<FuelEconomyScreen> createState() => _FuelEconomyScreenState();
}

class _FuelEconomyScreenState extends State<FuelEconomyScreen> {
  final _valueController = TextEditingController(text: '5');
  String _fromUnit = 'l-100km';

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parsed = double.tryParse(_valueController.text.trim());
    final isValid = parsed != null && parsed.isFinite && parsed > 0;
    final fromUnit = _findFuelUnit(_fromUnit);
    final results = <FuelEconomyUnit, double>{};
    if (isValid) {
      for (final unit in fuelEconomyUnits) {
        results[unit] = convertFuelEconomy(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? fuelEconomyUnits
              .map(
                (unit) =>
                    '${unit.name}: ${formatFuelEconomy(results[unit]!)} ${unit.symbol}',
              )
              .join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Fuel Economy Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert fuel consumption and efficiency between L/100 km, km/L, '
            'US and UK miles per gallon, and miles per liter.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Value',
              helperText: 'Enter a positive fuel economy value.',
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
            items: fuelEconomyUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _fromUnit = value ?? 'l-100km'),
          ),
          if (!isValid) ...[
            const SizedBox(height: 12),
            Text(
              'Enter a finite number greater than 0.',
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
                            'Equivalent fuel economy',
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
                      '${formatFuelEconomy(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in fuelEconomyUnits)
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
                              '${formatFuelEconomy(results[unit]!)} ${unit.symbol}',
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
                'Input: ${formatFuelEconomy(parsed)} ${fromUnit.symbol}',
                '${fuelEconomyUnits.length} units converted',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
