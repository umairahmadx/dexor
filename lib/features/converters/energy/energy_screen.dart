import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class EnergyUnit {
  const EnergyUnit(this.id, this.name, this.symbol, this.joules);

  final String id;
  final String name;
  final String symbol;
  final double joules;

  String get label => '$name ($symbol)';
}

const energyConversionUnits = <EnergyUnit>[
  EnergyUnit('j', 'Joules', 'J', 1),
  EnergyUnit('kj', 'Kilojoules', 'kJ', 1000),
  EnergyUnit('mj', 'Megajoules', 'MJ', 1000000),
  EnergyUnit('cal', 'Calories', 'cal', 4.184),
  EnergyUnit('kcal', 'Kilocalories', 'kcal', 4184),
  EnergyUnit('wh', 'Watt-hours', 'Wh', 3600),
  EnergyUnit('kwh', 'Kilowatt-hours', 'kWh', 3600000),
  EnergyUnit('btu', 'British thermal units', 'BTU', 1055.05585262),
  EnergyUnit('ev', 'Electronvolts', 'eV', 1.602176634e-19),
  EnergyUnit('ftlb', 'Foot-pounds', 'ft·lb', 1.3558179483314004),
];

EnergyUnit _findEnergyUnit(String id) {
  for (final unit in energyConversionUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown energy unit "$id".');
}

/// Converts a non-negative energy value between SI, thermal, and electrical units.
double convertEnergy({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError('Energy must be a finite number of 0 or greater.');
  }
  final from = _findEnergyUnit(fromUnitId);
  final to = _findEnergyUnit(toUnitId);
  return value * from.joules / to.joules;
}

String formatEnergy(double value) {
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

class EnergyScreen extends StatefulWidget {
  const EnergyScreen({super.key});

  @override
  State<EnergyScreen> createState() => _EnergyScreenState();
}

class _EnergyScreenState extends State<EnergyScreen> {
  final _valueController = TextEditingController(text: '1');
  String _fromUnit = 'kwh';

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
    final fromUnit = _findEnergyUnit(_fromUnit);
    final results = <EnergyUnit, double>{};
    if (isValid) {
      for (final unit in energyConversionUnits) {
        results[unit] = convertEnergy(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in energyConversionUnits)
              '${unit.name}: ${formatEnergy(results[unit]!)} ${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Energy Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert energies between joules, calories, watt-hours, BTU, '
            'electronvolts, and foot-pounds.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Value',
              helperText: 'Enter a non-negative energy value.',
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
            items: energyConversionUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'kwh'),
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
                            'Equivalent energy',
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
                      '${formatEnergy(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in energyConversionUnits)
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
                              '${formatEnergy(results[unit]!)} ${unit.symbol}',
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
                '${energyConversionUnits.length} units',
                'SI, thermal, electrical',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
