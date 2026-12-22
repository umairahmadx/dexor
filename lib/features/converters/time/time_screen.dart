import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class TimeConversionUnit {
  const TimeConversionUnit(this.id, this.name, this.symbol, this.seconds);

  final String id;
  final String name;
  final String symbol;
  final double seconds;

  String get label => '$name ($symbol)';
}

const timeConversionUnits = <TimeConversionUnit>[
  TimeConversionUnit('ns', 'Nanoseconds', 'ns', 1e-9),
  TimeConversionUnit('us', 'Microseconds', 'µs', 1e-6),
  TimeConversionUnit('ms', 'Milliseconds', 'ms', 1e-3),
  TimeConversionUnit('s', 'Seconds', 's', 1),
  TimeConversionUnit('min', 'Minutes', 'min', 60),
  TimeConversionUnit('hour', 'Hours', 'h', 3600),
  TimeConversionUnit('day', 'Days', 'day', 86400),
  TimeConversionUnit('week', 'Weeks', 'wk', 604800),
  TimeConversionUnit('month', 'Months', 'mo', 2629746),
  TimeConversionUnit('year', 'Years', 'yr', 31556952),
];

TimeConversionUnit _findTimeUnit(String id) {
  for (final unit in timeConversionUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown time unit "$id".');
}

/// Converts any finite duration between time units.
double convertTime({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite) {
    throw ArgumentError('Duration must be a finite number.');
  }
  final from = _findTimeUnit(fromUnitId);
  final to = _findTimeUnit(toUnitId);
  return value * from.seconds / to.seconds;
}

String formatTimeValue(double value) {
  if (!value.isFinite) return '';
  if (value == 0) return '0';
  final magnitude = value.abs();
  if (magnitude < 1e-6 || magnitude >= 1e12) {
    final parts = value.toStringAsExponential(6).split('e');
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
  var text = value.toStringAsFixed(6);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text == '-0' ? '0' : text;
}

class TimeScreen extends StatefulWidget {
  const TimeScreen({super.key});

  @override
  State<TimeScreen> createState() => _TimeScreenState();
}

class _TimeScreenState extends State<TimeScreen> {
  final _valueController = TextEditingController(text: '1');
  String _fromUnit = 'hour';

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
    final fromUnit = _findTimeUnit(_fromUnit);
    final results = <TimeConversionUnit, double>{};
    if (isValid) {
      for (final unit in timeConversionUnits) {
        results[unit] = convertTime(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in timeConversionUnits)
              '${unit.name}: ${formatTimeValue(results[unit]!)} ${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Time Unit Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert durations between nanoseconds, microseconds, milliseconds, '
            'seconds, minutes, hours, days, weeks, months, and years. Months '
            'and years use average Gregorian calendar lengths.',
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
              helperText: 'Enter a finite duration value (negative allowed).',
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
            items: timeConversionUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'hour'),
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
                            'Equivalent duration',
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
                      '${formatTimeValue(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in timeConversionUnits)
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
                              '${formatTimeValue(results[unit]!)} ${unit.symbol}',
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
                '${timeConversionUnits.length} units',
                'Average month and year',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
