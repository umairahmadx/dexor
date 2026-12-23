import 'dart:math' as math;

import 'package:flutter/material.dart';

class TireSizeInfo {
  const TireSizeInfo({
    required this.widthMm,
    required this.aspectRatio,
    required this.rimInches,
    required this.sidewallHeightMm,
    required this.overallDiameterMm,
    required this.circumferenceMm,
    required this.revolutionsPerMile,
    required this.revolutionsPerKilometer,
  });

  final int widthMm;
  final int aspectRatio;
  final double rimInches;
  final double sidewallHeightMm;
  final double overallDiameterMm;
  final double circumferenceMm;
  final double revolutionsPerMile;
  final double revolutionsPerKilometer;

  double get overallDiameterInches => overallDiameterMm / 25.4;
  String get label {
    final rimText = rimInches == rimInches.roundToDouble()
        ? rimInches.round().toString()
        : rimInches.toStringAsFixed(1);
    return '$widthMm/${aspectRatio}R$rimText';
  }
}

class TireComparison {
  const TireComparison({
    required this.original,
    required this.alternative,
    required this.diameterDifferenceMm,
    required this.diameterDifferencePercent,
    required this.circumferenceDifferenceMm,
    required this.speedometerErrorPercent,
    required this.revolutionDifferencePerMile,
    required this.isWithinRecommendedFit,
  });

  final TireSizeInfo original;
  final TireSizeInfo alternative;
  final double diameterDifferenceMm;
  final double diameterDifferencePercent;
  final double circumferenceDifferenceMm;
  final double speedometerErrorPercent;
  final double revolutionDifferencePerMile;
  final bool isWithinRecommendedFit;
}

/// Parses a tire size code such as 205/55R16 or P225/45ZR17 91V.
TireSizeInfo parseTireSize(String input) {
  final trimmed = input.trim().toUpperCase();
  if (trimmed.isEmpty) {
    throw const FormatException('Tire size is required.');
  }
  if (trimmed.length > 40) {
    throw ArgumentError('Tire size input must be at most 40 characters.');
  }
  final match = RegExp(
    r'^(?:P|LT)?\s*(\d{2,3})\s*/\s*(\d{2,3})\s*(?:ZR|R|D|B)?\s*(\d{2}(?:\.\d)?)(?:\s+\d{2,3}\s*[A-Z]{0,2})?$',
  ).firstMatch(trimmed);
  if (match == null) {
    throw const FormatException(
      'Invalid tire size. Use width/aspectRrim, e.g. 205/55R16.',
    );
  }
  final width = int.parse(match.group(1)!);
  final aspect = int.parse(match.group(2)!);
  final rim = double.parse(match.group(3)!);
  if (width < 80 || width > 400) {
    throw const FormatException('Tire width must be between 80 and 400 mm.');
  }
  if (aspect < 20 || aspect > 100) {
    throw const FormatException('Aspect ratio must be between 20 and 100.');
  }
  if (rim < 8 || rim > 30) {
    throw const FormatException(
      'Rim diameter must be between 8 and 30 inches.',
    );
  }
  final sidewall = width * aspect / 100.0;
  final rimMm = rim * 25.4;
  final diameter = rimMm + 2 * sidewall;
  final circumference = math.pi * diameter;
  return TireSizeInfo(
    widthMm: width,
    aspectRatio: aspect,
    rimInches: rim,
    sidewallHeightMm: sidewall,
    overallDiameterMm: diameter,
    circumferenceMm: circumference,
    revolutionsPerMile: 1609344 / circumference,
    revolutionsPerKilometer: 1000000 / circumference,
  );
}

/// Compares two tire sizes for fitment and speedometer error.
TireComparison compareTireSizes(String originalInput, String alternativeInput) {
  final original = parseTireSize(originalInput);
  final alternative = parseTireSize(alternativeInput);
  final diameterDifference =
      alternative.overallDiameterMm - original.overallDiameterMm;
  final diameterPercent =
      diameterDifference / original.overallDiameterMm * 100.0;
  return TireComparison(
    original: original,
    alternative: alternative,
    diameterDifferenceMm: diameterDifference,
    diameterDifferencePercent: diameterPercent,
    circumferenceDifferenceMm:
        alternative.circumferenceMm - original.circumferenceMm,
    speedometerErrorPercent:
        (alternative.overallDiameterMm / original.overallDiameterMm - 1) *
        100.0,
    revolutionDifferencePerMile:
        alternative.revolutionsPerMile - original.revolutionsPerMile,
    isWithinRecommendedFit: diameterPercent.abs() <= 3.0,
  );
}

String _fmt(double value, {int decimals = 1}) =>
    value.toStringAsFixed(decimals);

class TireSizeCalculatorScreen extends StatefulWidget {
  const TireSizeCalculatorScreen({super.key});

  @override
  State<TireSizeCalculatorScreen> createState() =>
      _TireSizeCalculatorScreenState();
}

class _TireSizeCalculatorScreenState extends State<TireSizeCalculatorScreen> {
  final _originalController = TextEditingController(text: '205/55R16');
  final _alternativeController = TextEditingController(text: '225/45R17');

  @override
  void dispose() {
    _originalController.dispose();
    _alternativeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    TireComparison? comparison;
    var error = '';
    try {
      comparison = compareTireSizes(
        _originalController.text,
        _alternativeController.text,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final info = comparison?.original;
    return Scaffold(
      appBar: AppBar(title: const Text('Tire Size Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Decode metric tire sizes into dimensions and compare two sizes '
            'for overall diameter, speedometer error, and fitment.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _originalController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Original tire size',
                    hintText: '205/55R16',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _alternativeController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Alternative tire size',
                    hintText: '225/45R17',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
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
                    'Tire dimensions',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (info != null) ...[
                    Text(info.label, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text('Width: ${info.widthMm} mm'),
                    Text('Aspect ratio: ${info.aspectRatio}%'),
                    Text('Sidewall height: ${_fmt(info.sidewallHeightMm)} mm'),
                    Text(
                      'Overall diameter: ${_fmt(info.overallDiameterMm)} mm '
                      '(${_fmt(info.overallDiameterInches, decimals: 2)} in)',
                    ),
                    Text('Circumference: ${_fmt(info.circumferenceMm)} mm'),
                    Text(
                      'Revolutions: ${_fmt(info.revolutionsPerMile)} / mile, '
                      '${_fmt(info.revolutionsPerKilometer)} / km',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Size comparison',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (comparison != null) ...[
                    Text(
                      '${comparison.original.label} → ${comparison.alternative.label}',
                    ),
                    Text(
                      'Diameter change: '
                      '${comparison.diameterDifferenceMm >= 0 ? '+' : ''}'
                      '${_fmt(comparison.diameterDifferenceMm)} mm '
                      '(${comparison.diameterDifferencePercent >= 0 ? '+' : ''}'
                      '${_fmt(comparison.diameterDifferencePercent, decimals: 2)}%)',
                    ),
                    Text(
                      'Speedometer error at 100 km/h: '
                      '${comparison.speedometerErrorPercent >= 0 ? '+' : ''}'
                      '${_fmt(comparison.speedometerErrorPercent, decimals: 2)}%',
                    ),
                    Text(
                      'Revolutions per mile change: '
                      '${_fmt(comparison.revolutionDifferencePerMile)}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      comparison.isWithinRecommendedFit
                          ? 'Within the common ±3% diameter fit guideline.'
                          : 'Outside the common ±3% diameter fit guideline.',
                      style: theme.textTheme.bodySmall,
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
