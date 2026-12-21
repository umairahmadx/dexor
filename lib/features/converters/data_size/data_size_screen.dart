import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class DataSizeUnit {
  const DataSizeUnit(this.id, this.name, this.symbol, this.bytes);

  final String id;
  final String name;
  final String symbol;
  final double bytes;

  String get label => '$name ($symbol)';
}

const dataSizeUnits = <DataSizeUnit>[
  DataSizeUnit('bit', 'Bits', 'bit', 0.125),
  DataSizeUnit('byte', 'Bytes', 'B', 1),
  DataSizeUnit('kb', 'Kilobytes', 'kB', 1000),
  DataSizeUnit('mb', 'Megabytes', 'MB', 1000000),
  DataSizeUnit('gb', 'Gigabytes', 'GB', 1000000000),
  DataSizeUnit('tb', 'Terabytes', 'TB', 1000000000000),
  DataSizeUnit('pb', 'Petabytes', 'PB', 1000000000000000),
  DataSizeUnit('kib', 'Kibibytes', 'KiB', 1024),
  DataSizeUnit('mib', 'Mebibytes', 'MiB', 1048576),
  DataSizeUnit('gib', 'Gibibytes', 'GiB', 1073741824),
  DataSizeUnit('tib', 'Tebibytes', 'TiB', 1099511627776),
  DataSizeUnit('pib', 'Pebibytes', 'PiB', 1125899906842624),
];

DataSizeUnit _findDataSizeUnit(String id) {
  for (final unit in dataSizeUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown data size unit "$id".');
}

/// Converts a non-negative data size between decimal and binary units.
double convertDataSize({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError('Data size must be a finite number of 0 or greater.');
  }
  final from = _findDataSizeUnit(fromUnitId);
  final to = _findDataSizeUnit(toUnitId);
  return value * from.bytes / to.bytes;
}

String formatDataSize(double value) {
  if (!value.isFinite) return '';
  if (value == 0) return '0';
  final magnitude = value.abs();
  if (magnitude < 1e-4 || magnitude >= 1e21) {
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

class DataSizeScreen extends StatefulWidget {
  const DataSizeScreen({super.key});

  @override
  State<DataSizeScreen> createState() => _DataSizeScreenState();
}

class _DataSizeScreenState extends State<DataSizeScreen> {
  final _valueController = TextEditingController(text: '1');
  String _fromUnit = 'mb';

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
    final fromUnit = _findDataSizeUnit(_fromUnit);
    final results = <DataSizeUnit, double>{};
    if (isValid) {
      for (final unit in dataSizeUnits) {
        results[unit] = convertDataSize(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in dataSizeUnits)
              '${unit.name}: ${formatDataSize(results[unit]!)} ${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Data Size Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert data storage sizes between decimal kilobytes and binary '
            'kibibytes, from bits up to petabytes.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Value',
              helperText: 'Enter a non-negative data size value.',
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
            items: dataSizeUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'mb'),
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
                            'Equivalent data size',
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
                      '${formatDataSize(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in dataSizeUnits)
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
                              '${formatDataSize(results[unit]!)} ${unit.symbol}',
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
                '${dataSizeUnits.length} units',
                'Decimal (1000) and binary (1024)',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
