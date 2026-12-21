import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class DataRateUnit {
  const DataRateUnit(this.id, this.name, this.symbol, this.bitsPerSecond);

  final String id;
  final String name;
  final String symbol;
  final double bitsPerSecond;

  String get label => '$name ($symbol)';
}

const dataRateUnits = <DataRateUnit>[
  DataRateUnit('bps', 'Bits per second', 'bit/s', 1),
  DataRateUnit('kbps', 'Kilobits per second', 'kbit/s', 1000),
  DataRateUnit('mbps', 'Megabits per second', 'Mbit/s', 1000000),
  DataRateUnit('gbps', 'Gigabits per second', 'Gbit/s', 1000000000),
  DataRateUnit('b-s', 'Bytes per second', 'B/s', 8),
  DataRateUnit('kb-s', 'Kilobytes per second', 'kB/s', 8000),
  DataRateUnit('mb-s', 'Megabytes per second', 'MB/s', 8000000),
  DataRateUnit('gb-s', 'Gigabytes per second', 'GB/s', 8000000000),
  DataRateUnit('kib-s', 'Kibibytes per second', 'KiB/s', 8192),
  DataRateUnit('mib-s', 'Mebibytes per second', 'MiB/s', 8388608),
  DataRateUnit('gib-s', 'Gibibytes per second', 'GiB/s', 8589934592),
];

DataRateUnit _findDataRateUnit(String id) {
  for (final unit in dataRateUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown data rate unit "$id".');
}

/// Converts a non-negative data transfer rate between decimal and binary units.
double convertDataRate({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError('Data rate must be a finite number of 0 or greater.');
  }
  final from = _findDataRateUnit(fromUnitId);
  final to = _findDataRateUnit(toUnitId);
  return value * from.bitsPerSecond / to.bitsPerSecond;
}

String formatDataRate(double value) {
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

class DataRateScreen extends StatefulWidget {
  const DataRateScreen({super.key});

  @override
  State<DataRateScreen> createState() => _DataRateScreenState();
}

class _DataRateScreenState extends State<DataRateScreen> {
  final _valueController = TextEditingController(text: '1');
  String _fromUnit = 'mb-s';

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
    final fromUnit = _findDataRateUnit(_fromUnit);
    final results = <DataRateUnit, double>{};
    if (isValid) {
      for (final unit in dataRateUnits) {
        results[unit] = convertDataRate(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in dataRateUnits)
              '${unit.name}: ${formatDataRate(results[unit]!)} ${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Data Rate Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert data transfer rates between decimal bits/bytes per second '
            'and binary KiB/MiB/GiB per second units.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Value',
              helperText: 'Enter a non-negative data rate value.',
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
            items: dataRateUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'mb-s'),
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
                            'Equivalent data rate',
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
                      '${formatDataRate(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in dataRateUnits)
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
                              '${formatDataRate(results[unit]!)} ${unit.symbol}',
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
                'Input: ${formatDataRate(parsed)} ${fromUnit.symbol}',
                '${dataRateUnits.length} units converted',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
