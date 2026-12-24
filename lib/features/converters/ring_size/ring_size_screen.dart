import 'dart:math' as math;

import 'package:flutter/material.dart';

const _ringUkLetters = <String>[
  'F',
  'G',
  'H',
  'I',
  'J',
  'K',
  'L',
  'M',
  'N',
  'O',
  'P',
  'Q',
  'R',
  'S',
  'T',
  'U',
  'V',
  'W',
  'X',
  'Y',
  'Z',
];

class _RingSizeRow {
  const _RingSizeRow({
    required this.us,
    required this.uk,
    required this.eu,
    required this.diameterMm,
    required this.circumferenceMm,
  });

  final double us;
  final String uk;
  final int eu;
  final double diameterMm;
  final double circumferenceMm;
}

final List<_RingSizeRow> _ringSizeRows = List<_RingSizeRow>.unmodifiable(
  List<_RingSizeRow>.generate(21, (index) {
    final us = 3.0 + index * 0.5;
    final diameter = 11.63 + 0.8128 * us;
    final circumference = math.pi * diameter;
    return _RingSizeRow(
      us: us,
      uk: _ringUkLetters[index],
      eu: circumference.round(),
      diameterMm: diameter,
      circumferenceMm: circumference,
    );
  }),
);

String normalizeRingSystem(String system) {
  final raw = system.trim().toLowerCase().replaceAll('-', '_');
  switch (raw) {
    case 'us':
    case 'usa':
      return 'us';
    case 'uk':
    case 'uk_au':
    case 'au':
      return 'uk';
    case 'eu':
    case 'eu_size':
      return 'eu';
    case 'diameter':
    case 'diameter_mm':
    case 'mm_diameter':
      return 'diameter_mm';
    case 'circumference':
    case 'circumference_mm':
    case 'mm_circumference':
      return 'circumference_mm';
    default:
      throw ArgumentError(
        'Size system must be us, uk, eu, diameter_mm, or circumference_mm.',
      );
  }
}

String formatRingSize(double value) {
  if ((value - value.roundToDouble()).abs() < 1e-9) {
    return value.round().toString();
  }
  return value.toStringAsFixed(1);
}

class RingSizeConversion {
  const RingSizeConversion({
    required this.inputSystem,
    required this.inputValue,
    required this.usSize,
    required this.ukSize,
    required this.euSize,
    required this.diameterMm,
    required this.circumferenceMm,
  });

  final String inputSystem;
  final String inputValue;
  final double usSize;
  final String ukSize;
  final int euSize;
  final double diameterMm;
  final double circumferenceMm;

  String get usLabel => formatRingSize(usSize);
  String get euLabel => euSize.toString();
  String get diameterLabel => '${diameterMm.toStringAsFixed(1)} mm';
  String get circumferenceLabel => '${circumferenceMm.toStringAsFixed(1)} mm';
}

RingSizeConversion _conversionFor(
  _RingSizeRow row, {
  required String system,
  required String input,
}) {
  return RingSizeConversion(
    inputSystem: system,
    inputValue: input,
    usSize: row.us,
    ukSize: row.uk,
    euSize: row.eu,
    diameterMm: row.diameterMm,
    circumferenceMm: row.circumferenceMm,
  );
}

_RingSizeRow _nearestRow(
  double value,
  double Function(_RingSizeRow row) selector,
) {
  var best = _ringSizeRows.first;
  var bestDistance = (selector(best) - value).abs();
  for (final row in _ringSizeRows.skip(1)) {
    final distance = (selector(row) - value).abs();
    if (distance < bestDistance) {
      best = row;
      bestDistance = distance;
    }
  }
  return best;
}

/// Converts a ring size entered in the selected system to common systems.
RingSizeConversion convertRingSize(String input, {required String system}) {
  final normalizedSystem = normalizeRingSystem(system);
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Ring size is required.');
  }
  if (normalizedSystem == 'uk') {
    final letter = trimmed.toUpperCase();
    for (final row in _ringSizeRows) {
      if (row.uk == letter) {
        return _conversionFor(row, system: normalizedSystem, input: letter);
      }
    }
    throw const FormatException('Enter a UK ring size letter from F to Z.');
  }
  final value = double.tryParse(trimmed);
  if (value == null || !value.isFinite || value <= 0) {
    throw const FormatException('Ring size must be a positive number.');
  }
  switch (normalizedSystem) {
    case 'us':
      if (value < 3 || value > 13) {
        throw const FormatException('US ring size must be between 3 and 13.');
      }
      return _conversionFor(
        _nearestRow(value, (row) => row.us),
        system: normalizedSystem,
        input: trimmed,
      );
    case 'eu':
      if (value < 40 || value > 75) {
        throw const FormatException('EU ring size must be between 40 and 75.');
      }
      return _conversionFor(
        _nearestRow(value, (row) => row.eu.toDouble()),
        system: normalizedSystem,
        input: trimmed,
      );
    case 'diameter_mm':
      if (value < 12 || value > 24) {
        throw const FormatException(
          'Ring diameter must be between 12 and 24 mm.',
        );
      }
      return _conversionFor(
        _nearestRow(value, (row) => row.diameterMm),
        system: normalizedSystem,
        input: trimmed,
      );
    default:
      if (value < 40 || value > 75) {
        throw const FormatException(
          'Ring circumference must be between 40 and 75 mm.',
        );
      }
      return _conversionFor(
        _nearestRow(value, (row) => row.circumferenceMm),
        system: normalizedSystem,
        input: trimmed,
      );
  }
}

const _ringSystemLabels = <String, String>{
  'us': 'US',
  'uk': 'UK',
  'eu': 'EU',
  'diameter_mm': 'Diameter (mm)',
  'circumference_mm': 'Circumference (mm)',
};

class RingSizeConverterScreen extends StatefulWidget {
  const RingSizeConverterScreen({super.key});

  @override
  State<RingSizeConverterScreen> createState() =>
      _RingSizeConverterScreenState();
}

class _RingSizeConverterScreenState extends State<RingSizeConverterScreen> {
  final _valueController = TextEditingController(text: '6');
  String _system = 'us';

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  void _setSystem(String value) {
    setState(() {
      _system = value;
      final current = _valueController.text.trim();
      final numeric = double.tryParse(current);
      if (value == 'uk' && numeric != null) {
        _valueController.text = 'L';
      } else if (value != 'uk' && RegExp(r'^[A-Za-z]$').hasMatch(current)) {
        _valueController.text = '6';
      } else if (value == 'eu' &&
          numeric != null &&
          (numeric < 40 || numeric > 75)) {
        _valueController.text = '52';
      } else if (value == 'diameter_mm' &&
          numeric != null &&
          (numeric < 12 || numeric > 24)) {
        _valueController.text = '16.5';
      } else if (value == 'circumference_mm' &&
          numeric != null &&
          (numeric < 40 || numeric > 75)) {
        _valueController.text = '52';
      } else if (value == 'us' &&
          numeric != null &&
          (numeric < 3 || numeric > 13)) {
        _valueController.text = '6';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    RingSizeConversion? conversion;
    var error = '';
    try {
      conversion = convertRingSize(_valueController.text, system: _system);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Ring Size Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert approximate ring sizes between US, UK/AU, EU, inner '
            'diameter, and inner circumference measurements.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _system,
            decoration: const InputDecoration(
              labelText: 'Size system',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final entry in _ringSystemLabels.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (value) => _setSystem(value ?? 'us'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _valueController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _system == 'uk' ? 'Ring size letter' : 'Ring size',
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
                    'Ring size conversion',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (conversion != null) ...[
                    _RingSizeRowWidget(label: 'US', value: conversion.usLabel),
                    _RingSizeRowWidget(label: 'UK', value: conversion.ukSize),
                    _RingSizeRowWidget(label: 'EU', value: conversion.euLabel),
                    _RingSizeRowWidget(
                      label: 'Diameter',
                      value: conversion.diameterLabel,
                    ),
                    _RingSizeRowWidget(
                      label: 'Circumference',
                      value: conversion.circumferenceLabel,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Approximate sizes based on a standard inner diameter formula; '
            'fit can vary by brand and band width.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _RingSizeRowWidget extends StatelessWidget {
  const _RingSizeRowWidget({required this.label, required this.value});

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
