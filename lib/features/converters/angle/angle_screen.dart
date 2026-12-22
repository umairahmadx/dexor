import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class AngleUnit {
  const AngleUnit(this.id, this.name, this.symbol, this.radians);

  final String id;
  final String name;
  final String symbol;
  final double radians;

  String get label => '$name ($symbol)';
}

const angleConversionUnits = <AngleUnit>[
  AngleUnit('rad', 'Radians', 'rad', 1),
  AngleUnit('deg', 'Degrees', 'deg', 0.017453292519943295),
  AngleUnit('grad', 'Gradians', 'grad', 0.015707963267948967),
  AngleUnit('turn', 'Turns', 'turn', 6.283185307179586),
  AngleUnit('arcmin', 'Arcminutes', 'arcmin', 0.0002908882086657216),
  AngleUnit('arcsec', 'Arcseconds', 'arcsec', 4.84813681109536e-6),
  AngleUnit('mrad', 'Milliradians', 'mrad', 0.001),
];

AngleUnit _findAngleUnit(String id) {
  for (final unit in angleConversionUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown angle unit "$id".');
}

/// Converts any finite angle between angular units.
double convertAngle({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite) {
    throw ArgumentError('Angle must be a finite number.');
  }
  final from = _findAngleUnit(fromUnitId);
  final to = _findAngleUnit(toUnitId);
  return value * from.radians / to.radians;
}

String formatAngle(double value) {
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

class AngleScreen extends StatefulWidget {
  const AngleScreen({super.key});

  @override
  State<AngleScreen> createState() => _AngleScreenState();
}

class _AngleScreenState extends State<AngleScreen> {
  final _valueController = TextEditingController(text: '180');
  String _fromUnit = 'deg';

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
    final fromUnit = _findAngleUnit(_fromUnit);
    final results = <AngleUnit, double>{};
    if (isValid) {
      for (final unit in angleConversionUnits) {
        results[unit] = convertAngle(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in angleConversionUnits)
              '${unit.name}: ${formatAngle(results[unit]!)} ${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Angle Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert angles between radians, degrees, gradians, turns, '
            'arcminutes, arcseconds, and milliradians.',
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
              helperText: 'Enter a finite angle value (negative allowed).',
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
            items: angleConversionUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'deg'),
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
                            'Equivalent angle',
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
                      '${formatAngle(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in angleConversionUnits)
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
                              '${formatAngle(results[unit]!)} ${unit.symbol}',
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
                '${angleConversionUnits.length} units',
                'Negative angles supported',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
