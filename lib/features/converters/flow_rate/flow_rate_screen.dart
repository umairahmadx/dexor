import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class FlowConversionUnit {
  const FlowConversionUnit(
    this.id,
    this.name,
    this.symbol,
    this.cubicMetersPerSecond,
  );

  final String id;
  final String name;
  final String symbol;
  final double cubicMetersPerSecond;

  String get label => '$name ($symbol)';
}

const flowConversionUnits = <FlowConversionUnit>[
  FlowConversionUnit('m3s', 'Cubic meters/second', 'm³/s', 1),
  FlowConversionUnit('m3h', 'Cubic meters/hour', 'm³/h', 1 / 3600),
  FlowConversionUnit('ls', 'Liters/second', 'L/s', 0.001),
  FlowConversionUnit('lmin', 'Liters/minute', 'L/min', 1 / 60000),
  FlowConversionUnit('lh', 'Liters/hour', 'L/h', 1 / 3600000),
  FlowConversionUnit('cfs', 'Cubic feet/second', 'ft³/s', 0.028316846592),
  FlowConversionUnit('cfm', 'Cubic feet/minute', 'CFM', 0.028316846592 / 60),
  FlowConversionUnit('gpm', 'US gallons/minute', 'GPM', 0.003785411784 / 60),
  FlowConversionUnit('gph', 'US gallons/hour', 'GPH', 0.003785411784 / 3600),
];

FlowConversionUnit _findFlowUnit(String id) {
  for (final unit in flowConversionUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown flow unit "$id".');
}

/// Converts any finite flow rate between supported units.
double convertFlow({
  required double value,
  required String fromUnitId,
  required String toUnitId,
}) {
  if (!value.isFinite) {
    throw ArgumentError('Flow rate must be a finite number.');
  }
  final from = _findFlowUnit(fromUnitId);
  final to = _findFlowUnit(toUnitId);
  return value * from.cubicMetersPerSecond / to.cubicMetersPerSecond;
}

String formatFlowValue(double value) {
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

class FlowRateScreen extends StatefulWidget {
  const FlowRateScreen({super.key});

  @override
  State<FlowRateScreen> createState() => _FlowRateScreenState();
}

class _FlowRateScreenState extends State<FlowRateScreen> {
  final _valueController = TextEditingController(text: '1');
  String _fromUnit = 'lmin';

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
    final fromUnit = _findFlowUnit(_fromUnit);
    final results = <FlowConversionUnit, double>{};
    if (isValid) {
      for (final unit in flowConversionUnits) {
        results[unit] = convertFlow(
          value: parsed,
          fromUnitId: _fromUnit,
          toUnitId: unit.id,
        );
      }
    }
    final copyText = isValid
        ? [
            for (final unit in flowConversionUnits)
              '${unit.name}: ${formatFlowValue(results[unit]!)} ${unit.symbol}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Flow Rate Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert volumetric flow rates between cubic meters, liters, cubic '
            'feet, and US gallons per second, minute, or hour.',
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
              helperText: 'Enter a finite flow rate (negative allowed).',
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
            items: flowConversionUnits
                .map(
                  (unit) =>
                      DropdownMenuItem(value: unit.id, child: Text(unit.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => _fromUnit = value ?? 'lmin'),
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
                            'Equivalent flow rate',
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
                      '${formatFlowValue(parsed)} ${fromUnit.symbol} equals',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final unit in flowConversionUnits)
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
                              '${formatFlowValue(results[unit]!)} ${unit.symbol}',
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
                '${flowConversionUnits.length} units',
                'US gallons and cubic feet',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
