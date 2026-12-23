import 'dart:math' as math;

import 'package:flutter/material.dart';

const _copperResistivity = 1.7241e-8;
const _minAwg = -3.0;
const _maxAwg = 40.0;

class AwgInfo {
  const AwgInfo({
    required this.awg,
    required this.gauge,
    required this.diameterMm,
    required this.diameterInches,
    required this.areaMm2,
    required this.circularMils,
    required this.copperOhmPerKm,
    required this.copperOhmPer1000Ft,
  });

  final double awg;
  final String gauge;
  final double diameterMm;
  final double diameterInches;
  final double areaMm2;
  final double circularMils;
  final double copperOhmPerKm;
  final double copperOhmPer1000Ft;
}

String formatAwgGauge(double awg) {
  final rounded = awg.roundToDouble();
  if ((awg - rounded).abs() < 1e-9) {
    final value = rounded.toInt();
    if (value == -3) return '4/0';
    if (value == -2) return '3/0';
    if (value == -1) return '2/0';
    return value.toString();
  }
  return awg.toStringAsFixed(2);
}

double awgDiameterMm(double awg) {
  if (!awg.isFinite || awg < _minAwg || awg > _maxAwg) {
    throw ArgumentError('AWG must be between 4/0 (-3) and 40.');
  }
  return 0.127 * math.pow(92, (36 - awg) / 39).toDouble();
}

double awgAreaMm2(double awg) {
  final diameter = awgDiameterMm(awg);
  return math.pi / 4 * diameter * diameter;
}

double areaToAwg(double areaMm2) {
  if (!areaMm2.isFinite || areaMm2 <= 0) {
    throw ArgumentError('Area must be a positive finite number.');
  }
  final diameter = math.sqrt(4 * areaMm2 / math.pi);
  final awg = 36 - 39 * math.log(diameter / 0.127) / math.log(92);
  if (awg < _minAwg || awg > _maxAwg) {
    throw ArgumentError(
      'Area corresponds to AWG outside the supported range (4/0 to 40).',
    );
  }
  return awg;
}

AwgInfo _buildAwgInfo(double awg, double diameterMm, double areaMm2) {
  final diameterInches = diameterMm / 25.4;
  final circularMils = diameterInches * 1000 * diameterInches * 1000;
  final ohmPerMeter = _copperResistivity / (areaMm2 * 1e-6);
  return AwgInfo(
    awg: awg,
    gauge: formatAwgGauge(awg),
    diameterMm: diameterMm,
    diameterInches: diameterInches,
    areaMm2: areaMm2,
    circularMils: circularMils,
    copperOhmPerKm: ohmPerMeter * 1000,
    copperOhmPer1000Ft: ohmPerMeter * 304.8,
  );
}

AwgInfo awgInfo(double awg) {
  final diameter = awgDiameterMm(awg);
  final area = math.pi / 4 * diameter * diameter;
  return _buildAwgInfo(awg, diameter, area);
}

AwgInfo awgInfoFromArea(double areaMm2) {
  final awg = areaToAwg(areaMm2);
  final diameter = math.sqrt(4 * areaMm2 / math.pi);
  return _buildAwgInfo(awg, diameter, areaMm2);
}

/// Parses AWG sizes such as 12, 0000, 4/0, 2/0, #10, or AWG 18.
double parseAwg(String input) {
  var trimmed = input.trim().toUpperCase();
  if (trimmed.length > 20) {
    throw ArgumentError('AWG input must be at most 20 characters.');
  }
  if (trimmed.startsWith('AWG')) {
    trimmed = trimmed.substring(3).trim();
  }
  if (trimmed.startsWith('#')) trimmed = trimmed.substring(1).trim();
  if (trimmed.isEmpty) {
    throw const FormatException('AWG size is required.');
  }
  final fraction = RegExp(r'^([1-4])/0$').firstMatch(trimmed);
  if (fraction != null) {
    final numerator = int.parse(fraction.group(1)!);
    return (1 - numerator).toDouble();
  }
  if (RegExp(r'^0+$').hasMatch(trimmed)) {
    if (trimmed.length > 4) {
      throw const FormatException('At most four zeroes (4/0) are supported.');
    }
    return (1 - trimmed.length).toDouble();
  }
  if (RegExp(r'^\d+(?:\.\d+)?$').hasMatch(trimmed)) {
    final value = double.parse(trimmed);
    if (value < 0 || value > _maxAwg) {
      throw const FormatException('Numeric AWG must be between 0 and 40.');
    }
    return value;
  }
  throw const FormatException(
    'Invalid AWG size. Use 0-40, 00/000/0000, or 1/0-4/0.',
  );
}

String _fmt(double value, {int decimals = 3}) =>
    value.toStringAsFixed(decimals);

class AwgWireGaugeScreen extends StatefulWidget {
  const AwgWireGaugeScreen({super.key});

  @override
  State<AwgWireGaugeScreen> createState() => _AwgWireGaugeScreenState();
}

class _AwgWireGaugeScreenState extends State<AwgWireGaugeScreen> {
  final _awgController = TextEditingController(text: '12');
  final _areaController = TextEditingController(text: '3.31');
  bool _awgToArea = true;

  @override
  void dispose() {
    _awgController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    AwgInfo? info;
    var error = '';
    if (_awgToArea) {
      try {
        info = awgInfo(parseAwg(_awgController.text));
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      final area = double.tryParse(
        _areaController.text.trim().replaceAll(',', ''),
      );
      if (area == null) {
        error = 'Enter a numeric area in mm².';
      } else {
        try {
          info = awgInfoFromArea(area);
        } on ArgumentError catch (caught) {
          error = '${caught.message}';
        }
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('AWG Wire Gauge Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert American Wire Gauge sizes to diameter, cross-sectional '
            'area, circular mils, and copper resistance, or find the nearest AWG.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('AWG → Area')),
              ButtonSegment(value: false, label: Text('Area → AWG')),
            ],
            selected: {_awgToArea},
            onSelectionChanged: (selection) =>
                setState(() => _awgToArea = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _awgToArea ? _awgController : _areaController,
            keyboardType: _awgToArea
                ? TextInputType.text
                : TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: _awgToArea ? 'AWG size' : 'Area (mm²)',
              helperText: _awgToArea
                  ? 'Examples: 12, 00, 4/0, #18'
                  : 'Cross-sectional area in square millimetres',
              border: const OutlineInputBorder(),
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
                    'Wire gauge details',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (info != null) ...[
                    Text(
                      _awgToArea
                          ? info.gauge
                          : formatAwgGauge(info.awg.roundToDouble()),
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    if (!_awgToArea)
                      Text(
                        'Nearest standard gauge (exact AWG: '
                        '${info.awg.toStringAsFixed(2)})',
                        style: theme.textTheme.bodySmall,
                      ),
                    Text(
                      'AWG: ${info.awg.toStringAsFixed(2)}'
                      '${_awgToArea ? '' : ' (nearest ${info.awg.round()})'}',
                    ),
                    Text(
                      'Diameter: ${_fmt(info.diameterMm, decimals: 4)} mm '
                      '(${_fmt(info.diameterInches, decimals: 5)} in)',
                    ),
                    Text('Area: ${_fmt(info.areaMm2, decimals: 4)} mm²'),
                    Text(
                      'Circular mils: ${_fmt(info.circularMils, decimals: 1)}',
                    ),
                    Text(
                      'Copper resistance: ${_fmt(info.copperOhmPerKm)} Ω/km, '
                      '${_fmt(info.copperOhmPer1000Ft)} Ω/1000 ft',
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
}
