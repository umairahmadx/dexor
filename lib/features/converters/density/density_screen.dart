import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class DensityConversionUnit {
  const DensityConversionUnit(
    this.id,
    this.name,
    this.symbol,
    this.kgPerCubicMeter,
  );

  final String id;
  final String name;
  final String symbol;
  final double kgPerCubicMeter;

  String get label => '$name ($symbol)';
}

const densityConversionUnits = <DensityConversionUnit>[
  DensityConversionUnit('kgm3', 'Kilograms/cubic meter', 'kg/m³', 1),
  DensityConversionUnit('gcm3', 'Grams/cubic centimeter', 'g/cm³', 1000),
  DensityConversionUnit('gl', 'Grams/liter', 'g/L', 1),
  DensityConversionUnit('kgl', 'Kilograms/liter', 'kg/L', 1000),
  DensityConversionUnit(
    'lbft3',
    'Pounds/cubic foot',
    'lb/ft³',
    16.01846337396014,
  ),
  DensityConversionUnit(
    'lbin3',
    'Pounds/cubic inch',
    'lb/in³',
    27679.90471020312,
  ),
];

DensityConversionUnit _findDensityUnit(String id) {
  for (final unit in densityConversionUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown density unit "$id".');
}

/// Converts any finite density value between supported units.
double convertDensity({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite) {
    throw ArgumentError('Density must be a finite number.');
  }
  final from = _findDensityUnit(fromUnitId);
  final to = _findDensityUnit(toUnitId);
  return value * from.kgPerCubicMeter / to.kgPerCubicMeter;
}

String formatDensityValue(double value) {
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

class DensityScreen extends StatefulWidget {
  const DensityScreen({super.key});

  @override
  State<DensityScreen> createState() => _DensityScreenState();
}

class _DensityScreenState extends State<DensityScreen> {
  final _valueController = TextEditingController(text: '1');
  String _fromUnit = 'gcm3';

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
    final fromUnit = _findDensityUnit(_fromUnit);
    final results = <DensityConversionUnit, double>{};
    if (isValid) {
      for (final unit in densityConversionUnits) {
        results[unit] = convertDensity(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in densityConversionUnits)
              '${unit.name}: ${formatDensityValue(results[unit]!)} '
                  '${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Density Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert density and mass concentration between kg/m³, g/cm³, '
            'g/L, kg/L, pounds per cubic foot, and pounds per cubic inch.',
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
              helperText: 'Enter a finite density value (negative allowed).',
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
            items: densityConversionUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'gcm3'),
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
                            'Equivalent density',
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
                      '${formatDensityValue(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in densityConversionUnits)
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
                              '${formatDensityValue(results[unit]!)} '
                              '${unit.symbol}',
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
                '${densityConversionUnits.length} units',
                'Metric and imperial',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
