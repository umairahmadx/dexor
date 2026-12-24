import 'dart:math' as math;

import 'package:flutter/material.dart';

enum ResistorColor {
  black('Black', 0, 0, null, null, 0xFF000000),
  brown('Brown', 1, 1, 1.0, 100, 0xFF8B4513),
  red('Red', 2, 2, 2.0, 50, 0xFFD32F2F),
  orange('Orange', 3, 3, null, 15, 0xFFFF9800),
  yellow('Yellow', 4, 4, null, 25, 0xFFFBC02D),
  green('Green', 5, 5, 0.5, 20, 0xFF388E3C),
  blue('Blue', 6, 6, 0.25, 10, 0xFF1976D2),
  violet('Violet', 7, 7, 0.1, 5, 0xFF7B1FA2),
  grey('Grey', 8, 8, 0.05, 1, 0xFF757575),
  white('White', 9, 9, null, null, 0xFFFFFFFF),
  gold('Gold', null, -1, 5.0, null, 0xFFD4AF37),
  silver('Silver', null, -2, 10.0, null, 0xFFC0C0C0);

  const ResistorColor(
    this.label,
    this.digit,
    this.multiplierExponent,
    this.tolerancePercent,
    this.temperatureCoefficientPpm,
    this.swatchValue,
  );

  final String label;
  final int? digit;
  final int? multiplierExponent;
  final double? tolerancePercent;
  final int? temperatureCoefficientPpm;
  final int swatchValue;
}

final List<ResistorColor> resistorDigitColors = [
  for (final color in ResistorColor.values)
    if (color.digit != null) color,
];

final List<ResistorColor> resistorMultiplierColors = [
  for (final color in ResistorColor.values)
    if (color.multiplierExponent != null) color,
];

final List<ResistorColor> resistorToleranceColors = [
  ResistorColor.brown,
  ResistorColor.red,
  ResistorColor.green,
  ResistorColor.blue,
  ResistorColor.violet,
  ResistorColor.grey,
  ResistorColor.gold,
  ResistorColor.silver,
];

final List<ResistorColor> resistorTemperatureColors = [
  for (final color in ResistorColor.values)
    if (color.temperatureCoefficientPpm != null) color,
];

class ResistorDecodeResult {
  const ResistorDecodeResult({
    required this.resistanceOhms,
    required this.tolerancePercent,
    required this.temperatureCoefficientPpm,
    required this.bands,
  });

  final double resistanceOhms;
  final double tolerancePercent;
  final int? temperatureCoefficientPpm;
  final List<ResistorColor> bands;

  double get minOhms => resistanceOhms * (1 - tolerancePercent / 100);
  double get maxOhms => resistanceOhms * (1 + tolerancePercent / 100);
  String get resistanceText => formatResistorResistance(resistanceOhms);
  String get toleranceLabel =>
      '±${formatResistorResistanceUnitless(tolerancePercent)}%';
  String get rangeLabel =>
      '${formatResistorResistance(minOhms)} – '
      '${formatResistorResistance(maxOhms)}';
  String get bandLabel => bands.map((band) => band.label).join(' · ');
  String get temperatureCoefficientLabel => temperatureCoefficientPpm == null
      ? ''
      : '$temperatureCoefficientPpm ppm/°C';
}

String formatResistorResistanceUnitless(double value) {
  if (!value.isFinite) {
    throw ArgumentError('Value must be a finite number.');
  }
  var text = value.toStringAsFixed(2);
  if (text.contains('.')) {
    text = text
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
  return text == '-0' ? '0' : text;
}

String formatResistorResistance(double ohms) {
  if (!ohms.isFinite || ohms < 0) {
    throw ArgumentError('Resistance must be a non-negative finite number.');
  }
  if (ohms == 0) return '0 Ω';
  const units = [(1e9, 'GΩ'), (1e6, 'MΩ'), (1e3, 'kΩ'), (1.0, 'Ω')];
  for (final (factor, symbol) in units) {
    if (ohms >= factor) {
      final scaled = ohms / factor;
      return '${formatResistorResistanceUnitless(scaled)} $symbol';
    }
  }
  return '${formatResistorResistanceUnitless(ohms)} Ω';
}

double _resistorPow10(int exponent) => math.pow(10, exponent).toDouble();

ResistorDecodeResult decodeResistorBands(List<ResistorColor> bands) {
  if (bands.length < 4 || bands.length > 6) {
    throw ArgumentError('Resistor band count must be 4, 5, or 6.');
  }
  final digitCount = bands.length >= 5 ? 3 : 2;
  var significand = 0;
  for (var index = 0; index < digitCount; index++) {
    final digit = bands[index].digit;
    if (digit == null) {
      throw FormatException(
        'Band ${index + 1} must be a digit color (black through white).',
      );
    }
    significand = significand * 10 + digit;
  }
  final multiplierBand = bands[digitCount];
  final exponent = multiplierBand.multiplierExponent;
  if (exponent == null) {
    throw FormatException('Band ${digitCount + 1} must be a multiplier color.');
  }
  final toleranceBand = bands[digitCount + 1];
  final tolerance = toleranceBand.tolerancePercent;
  if (tolerance == null) {
    throw FormatException('Band ${digitCount + 2} must be a tolerance color.');
  }
  int? temperature;
  if (bands.length == 6) {
    final tempBand = bands[5];
    temperature = tempBand.temperatureCoefficientPpm;
    if (temperature == null) {
      throw const FormatException(
        'Band 6 must be a temperature coefficient color.',
      );
    }
  }
  final resistance = significand * _resistorPow10(exponent);
  return ResistorDecodeResult(
    resistanceOhms: resistance == 0 ? 0.0 : resistance,
    tolerancePercent: tolerance,
    temperatureCoefficientPpm: temperature,
    bands: List<ResistorColor>.unmodifiable(bands),
  );
}

ResistorColor _digitColorFor(int digit) =>
    resistorDigitColors.firstWhere((color) => color.digit == digit);

ResistorColor? _multiplierColorFor(int exponent) {
  for (final color in resistorMultiplierColors) {
    if (color.multiplierExponent == exponent) return color;
  }
  return null;
}

ResistorColor? _toleranceColorFor(double tolerance) {
  for (final color in resistorToleranceColors) {
    final value = color.tolerancePercent;
    if (value != null && (value - tolerance).abs() < 1e-9) return color;
  }
  return null;
}

ResistorColor? _temperatureColorFor(int ppm) {
  for (final color in resistorTemperatureColors) {
    if (color.temperatureCoefficientPpm == ppm) return color;
  }
  return null;
}

List<ResistorColor> encodeResistorValue(
  double ohms, {
  int bandCount = 4,
  double tolerancePercent = 5,
  int temperatureCoefficientPpm = 100,
}) {
  if (bandCount < 4 || bandCount > 6) {
    throw ArgumentError('Resistor band count must be 4, 5, or 6.');
  }
  if (!ohms.isFinite || ohms <= 0) {
    throw ArgumentError('Resistance must be a finite number greater than 0.');
  }
  final toleranceColor = _toleranceColorFor(tolerancePercent);
  if (toleranceColor == null) {
    throw ArgumentError(
      'Unsupported tolerance value; use 0.05, 0.1, 0.25, 0.5, 1, 2, 5, or 10%.',
    );
  }
  ResistorColor? temperatureColor;
  if (bandCount == 6) {
    temperatureColor = _temperatureColorFor(temperatureCoefficientPpm);
    if (temperatureColor == null) {
      throw ArgumentError(
        'Unsupported temperature coefficient; use 1, 5, 10, 15, 20, 25, 50, or 100 ppm/°C.',
      );
    }
  }
  final digitCount = bandCount >= 5 ? 3 : 2;
  var exponent = (math.log(ohms) / math.ln10).floor() - (digitCount - 1);
  var coefficient = (ohms / _resistorPow10(exponent)).round();
  final maxCoefficient = (math.pow(10, digitCount)).toInt();
  final minCoefficient = (math.pow(10, digitCount - 1)).toInt();
  while (coefficient >= maxCoefficient) {
    coefficient = (coefficient / 10).round();
    exponent++;
  }
  while (coefficient < minCoefficient) {
    coefficient *= 10;
    exponent--;
  }
  final multiplierColor = _multiplierColorFor(exponent);
  if (multiplierColor == null) {
    throw FormatException(
      'Resistance is out of range for color-code multipliers.',
    );
  }
  final digits = coefficient.toString().padLeft(digitCount, '0').split('');
  final bands = <ResistorColor>[
    for (final digit in digits) _digitColorFor(int.parse(digit)),
    multiplierColor,
    toleranceColor,
    ?temperatureColor,
  ];
  return bands;
}

class ResistorColorScreen extends StatefulWidget {
  const ResistorColorScreen({super.key});

  @override
  State<ResistorColorScreen> createState() => _ResistorColorScreenState();
}

class _ResistorColorScreenState extends State<ResistorColorScreen> {
  final _ohmsController = TextEditingController(text: '1000');
  bool _decode = true;
  int _decodeBandCount = 4;
  List<ResistorColor> _decodeBands = [
    ResistorColor.brown,
    ResistorColor.black,
    ResistorColor.red,
    ResistorColor.gold,
  ];
  int _encodeBandCount = 4;
  double _encodeTolerance = 5.0;
  int _encodeTemperature = 100;

  @override
  void dispose() {
    _ohmsController.dispose();
    super.dispose();
  }

  void _setDecodeBandCount(int count) {
    _decodeBandCount = count;
    _decodeBands = switch (count) {
      5 => [
        ResistorColor.brown,
        ResistorColor.black,
        ResistorColor.black,
        ResistorColor.brown,
        ResistorColor.brown,
      ],
      6 => [
        ResistorColor.brown,
        ResistorColor.black,
        ResistorColor.black,
        ResistorColor.red,
        ResistorColor.brown,
        ResistorColor.red,
      ],
      _ => [
        ResistorColor.brown,
        ResistorColor.black,
        ResistorColor.red,
        ResistorColor.gold,
      ],
    };
  }

  ResistorDecodeResult? _decodeResult;
  List<ResistorColor>? _encodedBands;
  String _error = '';

  void _compute() {
    _decodeResult = null;
    _encodedBands = null;
    _error = '';
    try {
      if (_decode) {
        _decodeResult = decodeResistorBands(_decodeBands);
      } else {
        final ohms = double.tryParse(_ohmsController.text.trim());
        if (ohms == null) {
          _error = 'Resistance must be a number.';
          return;
        }
        final bands = encodeResistorValue(
          ohms,
          bandCount: _encodeBandCount,
          tolerancePercent: _encodeTolerance,
          temperatureCoefficientPpm: _encodeTemperature,
        );
        _encodedBands = bands;
        _decodeResult = decodeResistorBands(bands);
      }
    } on FormatException catch (caught) {
      _error = caught.message;
    } on ArgumentError catch (caught) {
      _error = '${caught.message}';
    }
  }

  List<ResistorColor> _choicesForBand(int index) {
    final digitCount = _decodeBandCount >= 5 ? 3 : 2;
    if (index < digitCount) return resistorDigitColors;
    if (index == digitCount) return resistorMultiplierColors;
    if (index == digitCount + 1) return resistorToleranceColors;
    return resistorTemperatureColors;
  }

  String _bandTitle(int index) {
    final digitCount = _decodeBandCount >= 5 ? 3 : 2;
    if (index < digitCount) return 'Band ${index + 1}';
    if (index == digitCount) return 'Band ${index + 1} (multiplier)';
    if (index == digitCount + 1) return 'Band ${index + 1} (tolerance)';
    return 'Band ${index + 1} (temp coeff)';
  }

  @override
  Widget build(BuildContext context) {
    _compute();
    final theme = Theme.of(context);
    final result = _decodeResult;
    final bands = _decode ? _decodeBands : (_encodedBands ?? const []);
    return Scaffold(
      appBar: AppBar(title: const Text('Resistor Color Code Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Decode 4, 5, and 6-band resistor color codes to resistance, '
            'tolerance, range, and temperature coefficient, or find the color '
            'bands for a resistance value.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Bands → Value')),
              ButtonSegment(value: false, label: Text('Value → Bands')),
            ],
            selected: {_decode},
            onSelectionChanged: (selection) =>
                setState(() => _decode = selection.first),
          ),
          const SizedBox(height: 16),
          if (_decode) ...[
            DropdownButtonFormField<int>(
              initialValue: _decodeBandCount,
              decoration: const InputDecoration(
                labelText: 'Band count',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 4, child: Text('4 bands')),
                DropdownMenuItem(value: 5, child: Text('5 bands')),
                DropdownMenuItem(value: 6, child: Text('6 bands')),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _setDecodeBandCount(value));
              },
            ),
            const SizedBox(height: 12),
            for (var index = 0; index < _decodeBandCount; index++) ...[
              DropdownButtonFormField<ResistorColor>(
                key: ValueKey('band-$index-$_decodeBandCount'),
                initialValue: _decodeBands[index],
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: _bandTitle(index),
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final color in _choicesForBand(index))
                    DropdownMenuItem(value: color, child: Text(color.label)),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _decodeBands[index] = value);
                },
              ),
              const SizedBox(height: 12),
            ],
          ] else ...[
            TextField(
              controller: _ohmsController,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Resistance (Ω)',
                helperText: 'Enter a resistance in ohms, e.g. 1000 or 4700.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _encodeBandCount,
                    decoration: const InputDecoration(
                      labelText: 'Band count',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 4, child: Text('4 bands')),
                      DropdownMenuItem(value: 5, child: Text('5 bands')),
                      DropdownMenuItem(value: 6, child: Text('6 bands')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _encodeBandCount = value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<double>(
                    initialValue: _encodeTolerance,
                    decoration: const InputDecoration(
                      labelText: 'Tolerance',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final value in [
                        0.05,
                        0.1,
                        0.25,
                        0.5,
                        1.0,
                        2.0,
                        5.0,
                        10.0,
                      ])
                        DropdownMenuItem(
                          value: value,
                          child: Text(
                            '±${formatResistorResistanceUnitless(value)}%',
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _encodeTolerance = value);
                      }
                    },
                  ),
                ),
              ],
            ),
            if (_encodeBandCount == 6) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _encodeTemperature,
                decoration: const InputDecoration(
                  labelText: 'Temp coefficient (ppm/°C)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final value in [1, 5, 10, 15, 20, 25, 50, 100])
                    DropdownMenuItem(value: value, child: Text('$value')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _encodeTemperature = value);
                },
              ),
            ],
          ],
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 8),
          if (bands.isNotEmpty) _buildBandPreview(theme, bands),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Resistor value',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (result == null)
                    Text(
                      'Select valid resistor bands to see the value.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    _resultRow(theme, 'Resistance', result.resistanceText),
                    _resultRow(theme, 'Tolerance', result.toleranceLabel),
                    _resultRow(theme, 'Range', result.rangeLabel),
                    _resultRow(theme, 'Bands', result.bandLabel),
                    if (result.temperatureCoefficientPpm != null)
                      _resultRow(
                        theme,
                        'Temp coefficient',
                        result.temperatureCoefficientLabel,
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBandPreview(ThemeData theme, List<ResistorColor> bands) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var index = 0; index < bands.length; index++)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Color(bands[index].swatchValue),
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.colorScheme.outline),
                ),
              ),
              const SizedBox(height: 4),
              Text(bands[index].label, style: theme.textTheme.labelSmall),
            ],
          ),
      ],
    );
  }

  Widget _resultRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
