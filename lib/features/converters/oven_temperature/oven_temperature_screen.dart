import 'package:flutter/material.dart';

/// One conventional UK gas mark and its conventional Celsius temperature.
class OvenGasMark {
  const OvenGasMark(this.label, this.mark, this.celsius);

  final String label;
  final double mark;
  final int celsius;

  double get fanCelsius => celsius - 20;
  double get fahrenheit => celsius * 9 / 5 + 32;
}

const List<OvenGasMark> ovenGasMarks = [
  OvenGasMark('1/4', 0.25, 110),
  OvenGasMark('1/2', 0.5, 120),
  OvenGasMark('1', 1, 140),
  OvenGasMark('2', 2, 150),
  OvenGasMark('3', 3, 170),
  OvenGasMark('4', 4, 180),
  OvenGasMark('5', 5, 190),
  OvenGasMark('6', 6, 200),
  OvenGasMark('7', 7, 220),
  OvenGasMark('8', 8, 230),
  OvenGasMark('9', 9, 240),
];

/// Formats oven temperatures as whole degrees or one decimal place.
String formatOvenTemperature(double value) {
  if (!value.isFinite) {
    throw ArgumentError('Temperature must be a finite number.');
  }
  final rounded = (value * 10).round() / 10;
  if ((rounded - rounded.roundToDouble()).abs() < 1e-9) {
    return rounded.round().toString();
  }
  return rounded.toStringAsFixed(1);
}

/// Normalizes an oven temperature scale name.
String normalizeOvenScale(String input) {
  final normalized = input.trim().toLowerCase().replaceAll(
    RegExp(r'[\s-]+'),
    '_',
  );
  switch (normalized) {
    case 'gas':
    case 'gasmark':
    case 'gas_mark':
      return 'gas';
    case 'celsius':
    case 'c':
    case 'centigrade':
    case 'degc':
    case '°c':
      return 'celsius';
    case 'fan':
    case 'fan_celsius':
    case 'fan_oven':
    case 'fancelsius':
    case 'fan_assisted':
      return 'fan';
    case 'fahrenheit':
    case 'f':
    case 'degf':
    case '°f':
      return 'fahrenheit';
    default:
      throw ArgumentError('Unknown oven temperature scale: $input');
  }
}

double _parseGasMark(String input) {
  final text = input.trim();
  if (text.isEmpty) {
    throw const FormatException('Gas mark input is required.');
  }
  double? value;
  final fraction = RegExp(r'^(\d+)\s*/\s*(\d+)$').firstMatch(text);
  if (fraction != null) {
    final numerator = int.parse(fraction.group(1)!);
    final denominator = int.parse(fraction.group(2)!);
    if (denominator == 0) {
      throw const FormatException('Gas mark denominator cannot be zero.');
    }
    value = numerator / denominator;
  } else {
    value = double.tryParse(text);
  }
  if (value == null || !value.isFinite) {
    throw const FormatException('Enter a valid gas mark.');
  }
  for (final entry in ovenGasMarks) {
    if ((entry.mark - value).abs() < 1e-9) return value;
  }
  throw const FormatException('Gas mark must be one of 1/4, 1/2, or 1-9.');
}

OvenGasMark _nearestGasMark(double celsius) {
  var best = ovenGasMarks.first;
  var bestDistance = (celsius - best.celsius).abs();
  for (final entry in ovenGasMarks.skip(1)) {
    final distance = (celsius - entry.celsius).abs();
    if (distance < bestDistance) {
      best = entry;
      bestDistance = distance;
    }
  }
  return best;
}

/// A converted oven temperature with conventional, fan, gas, and Fahrenheit.
class OvenTemperature {
  const OvenTemperature({required this.gasMark, required this.celsius});

  final OvenGasMark gasMark;
  final double celsius;

  double get fanCelsius => celsius - 20;
  double get fahrenheit => celsius * 9 / 5 + 32;

  String get celsiusLabel => '${formatOvenTemperature(celsius)}°C';
  String get fanLabel => '${formatOvenTemperature(fanCelsius)}°C fan';
  String get fahrenheitLabel => '${formatOvenTemperature(fahrenheit)}°F';
}

/// Converts an oven temperature from gas mark, Celsius, fan, or Fahrenheit.
OvenTemperature convertOvenTemperature(String input, {required String scale}) {
  final normalized = normalizeOvenScale(scale);
  if (normalized == 'gas') {
    final mark = _parseGasMark(input);
    final entry = ovenGasMarks.firstWhere(
      (candidate) => (candidate.mark - mark).abs() < 1e-9,
    );
    return OvenTemperature(gasMark: entry, celsius: entry.celsius.toDouble());
  }
  final text = input.trim().replaceAll('°', '');
  if (text.isEmpty) {
    throw const FormatException('Temperature input is required.');
  }
  final value = double.tryParse(text);
  if (value == null || !value.isFinite) {
    throw const FormatException('Enter a valid temperature.');
  }
  final double celsius;
  switch (normalized) {
    case 'celsius':
      if (value < 50 || value > 300) {
        throw const FormatException(
          'Celsius temperature must be between 50 and 300.',
        );
      }
      celsius = value;
    case 'fan':
      if (value < 30 || value > 280) {
        throw const FormatException(
          'Fan oven temperature must be between 30 and 280.',
        );
      }
      celsius = value + 20;
    case 'fahrenheit':
      if (value < 120 || value > 570) {
        throw const FormatException(
          'Fahrenheit temperature must be between 120 and 570.',
        );
      }
      celsius = (value - 32) * 5 / 9;
    default:
      throw ArgumentError('Unknown oven temperature scale: $scale');
  }
  return OvenTemperature(gasMark: _nearestGasMark(celsius), celsius: celsius);
}

class OvenTemperatureScreen extends StatefulWidget {
  const OvenTemperatureScreen({super.key});

  @override
  State<OvenTemperatureScreen> createState() => _OvenTemperatureScreenState();
}

class _OvenTemperatureScreenState extends State<OvenTemperatureScreen> {
  final _valueController = TextEditingController(text: '180');
  String _scale = 'gas';
  String _gasMark = '4';

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  void _setScale(String scale) {
    const defaults = {'celsius': '180', 'fan': '160', 'fahrenheit': '350'};
    setState(() {
      _scale = scale;
      if (scale != 'gas') {
        _valueController.text = defaults[scale] ?? '180';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    OvenTemperature? conversion;
    var error = '';
    try {
      conversion = _scale == 'gas'
          ? convertOvenTemperature(_gasMark, scale: 'gas')
          : convertOvenTemperature(_valueController.text, scale: _scale);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Oven Temperature Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert oven temperatures between gas mark, conventional '
            'Celsius, fan oven Celsius, and Fahrenheit settings.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _scale,
            decoration: const InputDecoration(
              labelText: 'Scale',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'gas', child: Text('Gas mark')),
              DropdownMenuItem(value: 'celsius', child: Text('Celsius (°C)')),
              DropdownMenuItem(value: 'fan', child: Text('Fan oven (°C)')),
              DropdownMenuItem(
                value: 'fahrenheit',
                child: Text('Fahrenheit (°F)'),
              ),
            ],
            onChanged: (value) {
              if (value != null) _setScale(value);
            },
          ),
          const SizedBox(height: 12),
          if (_scale == 'gas')
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _gasMark,
              decoration: const InputDecoration(
                labelText: 'Gas mark',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final entry in ovenGasMarks)
                  DropdownMenuItem(
                    value: entry.label,
                    child: Text(entry.label),
                  ),
              ],
              onChanged: (value) => setState(() => _gasMark = value ?? '4'),
            )
          else
            TextField(
              controller: _valueController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Temperature',
                border: OutlineInputBorder(),
              ),
            ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Oven temperature conversion',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (conversion != null) ...[
                    _OvenTemperatureRow(
                      label: 'Gas mark',
                      value: conversion.gasMark.label,
                    ),
                    _OvenTemperatureRow(
                      label: 'Conventional',
                      value: conversion.celsiusLabel,
                    ),
                    _OvenTemperatureRow(
                      label: 'Fan oven',
                      value: conversion.fanLabel,
                    ),
                    _OvenTemperatureRow(
                      label: 'Fahrenheit',
                      value: conversion.fahrenheitLabel,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Culinary conversions are approximate. Fan ovens typically run '
            'about 20°C lower than conventional ovens.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _OvenTemperatureRow extends StatelessWidget {
  const _OvenTemperatureRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 116,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}
