import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class FrequencyUnit {
  const FrequencyUnit(this.id, this.name, this.symbol, this.hertzFactor);

  final String id;
  final String name;
  final String symbol;
  final double hertzFactor;

  String get label => '$name ($symbol)';
}

const frequencyUnits = <FrequencyUnit>[
  FrequencyUnit('hz', 'Hertz', 'Hz', 1),
  FrequencyUnit('khz', 'Kilohertz', 'kHz', 1000),
  FrequencyUnit('mhz', 'Megahertz', 'MHz', 1000000),
  FrequencyUnit('ghz', 'Gigahertz', 'GHz', 1000000000),
  FrequencyUnit('rpm', 'Revolutions per minute', 'rpm', 1 / 60),
];

FrequencyUnit _findFrequencyUnit(String id) {
  for (final unit in frequencyUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown frequency unit "$id".');
}

/// Converts a non-negative frequency between Hz, kHz, MHz, GHz, and rpm.
double convertFrequency({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError('Frequency must be a finite number of 0 or greater.');
  }
  final from = _findFrequencyUnit(fromUnitId);
  final to = _findFrequencyUnit(toUnitId);
  return value * from.hertzFactor / to.hertzFactor;
}

String formatFrequency(double value) {
  if (!value.isFinite) return '';
  if (value.abs() < 1e-12) return '0';
  var text = value.toStringAsFixed(4);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text == '-0' ? '0' : text;
}

/// Formats the period (1 / frequency) using s, ms, µs, or ns.
String formatFrequencyPeriod(double hertz) {
  if (!hertz.isFinite || hertz <= 0) return '—';
  final seconds = 1.0 / hertz;
  if (seconds >= 1) return '${formatFrequency(seconds)} s';
  if (seconds >= 1e-3) return '${formatFrequency(seconds * 1e3)} ms';
  if (seconds >= 1e-6) return '${formatFrequency(seconds * 1e6)} µs';
  return '${formatFrequency(seconds * 1e9)} ns';
}

class FrequencyScreen extends StatefulWidget {
  const FrequencyScreen({super.key});

  @override
  State<FrequencyScreen> createState() => _FrequencyScreenState();
}

class _FrequencyScreenState extends State<FrequencyScreen> {
  final _valueController = TextEditingController(text: '1000');
  String _fromUnit = 'hz';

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
    final fromUnit = _findFrequencyUnit(_fromUnit);
    final results = <FrequencyUnit, double>{};
    if (isValid) {
      for (final unit in frequencyUnits) {
        results[unit] = convertFrequency(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final hertz = isValid
        ? convertFrequency(value: parsed, fromUnitId: _fromUnit, toUnitId: 'hz')
        : 0.0;
    final period = formatFrequencyPeriod(hertz);
    final copyText = isValid
        ? [
            for (final unit in frequencyUnits)
              '${unit.name}: ${formatFrequency(results[unit]!)} ${unit.symbol}',
            'Period: $period',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Frequency Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert frequencies between hertz, kilohertz, megahertz, '
            'gigahertz, and revolutions per minute, with the equivalent period.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Value',
              helperText: 'Enter a non-negative frequency value.',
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
            items: frequencyUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'hz'),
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
                            'Equivalent frequency',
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
                      '${formatFrequency(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in frequencyUnits)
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
                              '${formatFrequency(results[unit]!)} ${unit.symbol}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Period',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          period,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ToolStatusBar(
              info: [
                'Input: ${formatFrequency(parsed)} ${fromUnit.symbol}',
                'Period: $period',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
