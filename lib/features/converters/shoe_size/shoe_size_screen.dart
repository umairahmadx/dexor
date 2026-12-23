import 'package:flutter/material.dart';

class _ShoeRow {
  const _ShoeRow({
    required this.eu,
    required this.usMen,
    required this.ukMen,
    required this.usWomen,
    required this.ukWomen,
    required this.footLengthCm,
  });

  final double eu;
  final double usMen;
  final double ukMen;
  final double usWomen;
  final double ukWomen;
  final double footLengthCm;
}

const _shoeRows = <_ShoeRow>[
  _ShoeRow(
    eu: 35,
    usMen: 5,
    ukMen: 4,
    usWomen: 5,
    ukWomen: 2.5,
    footLengthCm: 22.0,
  ),
  _ShoeRow(
    eu: 36,
    usMen: 5.5,
    ukMen: 4.5,
    usWomen: 5.5,
    ukWomen: 3,
    footLengthCm: 22.5,
  ),
  _ShoeRow(
    eu: 37,
    usMen: 6,
    ukMen: 5,
    usWomen: 6.5,
    ukWomen: 4,
    footLengthCm: 23.5,
  ),
  _ShoeRow(
    eu: 38,
    usMen: 6.5,
    ukMen: 5.5,
    usWomen: 7.5,
    ukWomen: 5,
    footLengthCm: 24.0,
  ),
  _ShoeRow(
    eu: 39,
    usMen: 7,
    ukMen: 6,
    usWomen: 8.5,
    ukWomen: 6,
    footLengthCm: 24.5,
  ),
  _ShoeRow(
    eu: 40,
    usMen: 7.5,
    ukMen: 6.5,
    usWomen: 9,
    ukWomen: 6.5,
    footLengthCm: 25.0,
  ),
  _ShoeRow(
    eu: 41,
    usMen: 8,
    ukMen: 7,
    usWomen: 10,
    ukWomen: 7.5,
    footLengthCm: 25.5,
  ),
  _ShoeRow(
    eu: 42,
    usMen: 8.5,
    ukMen: 7.5,
    usWomen: 10.5,
    ukWomen: 8,
    footLengthCm: 26.5,
  ),
  _ShoeRow(
    eu: 43,
    usMen: 9.5,
    ukMen: 8.5,
    usWomen: 11.5,
    ukWomen: 9,
    footLengthCm: 27.0,
  ),
  _ShoeRow(
    eu: 44,
    usMen: 10,
    ukMen: 9,
    usWomen: 12,
    ukWomen: 9.5,
    footLengthCm: 27.5,
  ),
  _ShoeRow(
    eu: 45,
    usMen: 11,
    ukMen: 10,
    usWomen: 13,
    ukWomen: 10.5,
    footLengthCm: 28.0,
  ),
  _ShoeRow(
    eu: 46,
    usMen: 12,
    ukMen: 11,
    usWomen: 14,
    ukWomen: 11.5,
    footLengthCm: 28.5,
  ),
  _ShoeRow(
    eu: 47,
    usMen: 12.5,
    ukMen: 11.5,
    usWomen: 15,
    ukWomen: 12.5,
    footLengthCm: 29.5,
  ),
  _ShoeRow(
    eu: 48,
    usMen: 13.5,
    ukMen: 12.5,
    usWomen: 16,
    ukWomen: 13.5,
    footLengthCm: 30.0,
  ),
];

class ShoeSizeConversion {
  const ShoeSizeConversion({
    required this.gender,
    required this.system,
    required this.inputValue,
    required this.eu,
    required this.us,
    required this.uk,
    required this.footLengthCm,
  });

  final String gender;
  final String system;
  final double inputValue;
  final double eu;
  final double us;
  final double uk;
  final double footLengthCm;

  String get euLabel => formatShoeSize(eu);
  String get usLabel => formatShoeSize(us);
  String get ukLabel => formatShoeSize(uk);
  String get footLengthLabel => '${footLengthCm.toStringAsFixed(1)} cm';
}

String formatShoeSize(double value) {
  if ((value - value.roundToDouble()).abs() < 1e-9) {
    return value.round().toString();
  }
  return value.toStringAsFixed(1);
}

/// Converts an adult shoe size to EU, US, UK, and foot length.
ShoeSizeConversion convertShoeSize(
  double value, {
  required String system,
  required String gender,
}) {
  if (!value.isFinite || value <= 0) {
    throw ArgumentError('Shoe size must be a positive finite number.');
  }
  final normalizedSystem = system.trim().toLowerCase();
  final normalizedGender = gender.trim().toLowerCase();
  if (normalizedSystem != 'eu' &&
      normalizedSystem != 'us' &&
      normalizedSystem != 'uk' &&
      normalizedSystem != 'cm') {
    throw ArgumentError('Size system must be eu, us, uk, or cm.');
  }
  if (normalizedGender != 'men' && normalizedGender != 'women') {
    throw ArgumentError('Gender must be men or women.');
  }
  final isMen = normalizedGender == 'men';
  double valueFor(_ShoeRow row) {
    switch (normalizedSystem) {
      case 'eu':
        return row.eu;
      case 'us':
        return isMen ? row.usMen : row.usWomen;
      case 'uk':
        return isMen ? row.ukMen : row.ukWomen;
      default:
        return row.footLengthCm;
    }
  }

  final values = [for (final row in _shoeRows) valueFor(row)];
  final minValue = values.reduce((a, b) => a < b ? a : b);
  final maxValue = values.reduce((a, b) => a > b ? a : b);
  final tolerance = normalizedSystem == 'cm' ? 1.0 : 0.75;
  if (value < minValue - tolerance || value > maxValue + tolerance) {
    throw ArgumentError(
      'Size $value is outside the supported $normalizedGender '
      '${normalizedSystem.toUpperCase()} range '
      '(${formatShoeSize(minValue)}–${formatShoeSize(maxValue)}).',
    );
  }
  var bestRow = _shoeRows.first;
  var bestDifference = double.infinity;
  for (final row in _shoeRows) {
    final difference = (valueFor(row) - value).abs();
    if (difference < bestDifference) {
      bestDifference = difference;
      bestRow = row;
    }
  }
  return ShoeSizeConversion(
    gender: normalizedGender,
    system: normalizedSystem,
    inputValue: value,
    eu: bestRow.eu,
    us: isMen ? bestRow.usMen : bestRow.usWomen,
    uk: isMen ? bestRow.ukMen : bestRow.ukWomen,
    footLengthCm: bestRow.footLengthCm,
  );
}

class ShoeSizeConverterScreen extends StatefulWidget {
  const ShoeSizeConverterScreen({super.key});

  @override
  State<ShoeSizeConverterScreen> createState() =>
      _ShoeSizeConverterScreenState();
}

class _ShoeSizeConverterScreenState extends State<ShoeSizeConverterScreen> {
  final _controller = TextEditingController(text: '42');
  String _system = 'eu';
  String _gender = 'men';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _inputLabel {
    switch (_system) {
      case 'eu':
        return 'EU size';
      case 'us':
        return 'US size';
      case 'uk':
        return 'UK size';
      default:
        return 'Foot length (cm)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ShoeSizeConversion? conversion;
    var error = '';
    final value = double.tryParse(_controller.text.trim().replaceAll(',', '.'));
    if (value == null) {
      error = 'Enter a numeric shoe size.';
    } else {
      try {
        conversion = convertShoeSize(value, system: _system, gender: _gender);
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Shoe Size Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert adult shoe sizes between EU, US, UK, and foot length in '
            'centimetres using approximate standard size charts.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'men', label: Text('Men')),
              ButtonSegment(value: 'women', label: Text('Women')),
            ],
            selected: {_gender},
            onSelectionChanged: (selection) =>
                setState(() => _gender = selection.first),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _system,
            decoration: const InputDecoration(
              labelText: 'Size system',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'eu', child: Text('EU')),
              DropdownMenuItem(value: 'us', child: Text('US')),
              DropdownMenuItem(value: 'uk', child: Text('UK')),
              DropdownMenuItem(value: 'cm', child: Text('Foot length (cm)')),
            ],
            onChanged: (value) => setState(() => _system = value ?? 'eu'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: _inputLabel,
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
                    'Shoe size conversion',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (conversion != null) ...[
                    Text(
                      'EU ${conversion.euLabel}  /  '
                      'US ${conversion.usLabel}  /  '
                      'UK ${conversion.ukLabel}',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text('Foot length: ${conversion.footLengthLabel}'),
                    const SizedBox(height: 4),
                    Text(
                      'Approximate conversion based on standard adult size charts.',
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
