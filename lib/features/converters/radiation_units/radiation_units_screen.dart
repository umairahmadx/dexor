import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum RadiationQuantity { radioactivity, absorbedDose, equivalentDose, exposure }

extension RadiationQuantityLabel on RadiationQuantity {
  String get label {
    switch (this) {
      case RadiationQuantity.radioactivity:
        return 'Radioactivity';
      case RadiationQuantity.absorbedDose:
        return 'Absorbed dose';
      case RadiationQuantity.equivalentDose:
        return 'Equivalent dose';
      case RadiationQuantity.exposure:
        return 'Exposure';
    }
  }
}

enum RadiationUnit {
  becquerel(
    quantity: RadiationQuantity.radioactivity,
    symbol: 'Bq',
    name: 'Becquerel',
    factor: 1.0,
  ),
  kilobecquerel(
    quantity: RadiationQuantity.radioactivity,
    symbol: 'kBq',
    name: 'Kilobecquerel',
    factor: 1e3,
  ),
  megabecquerel(
    quantity: RadiationQuantity.radioactivity,
    symbol: 'MBq',
    name: 'Megabecquerel',
    factor: 1e6,
  ),
  gigabecquerel(
    quantity: RadiationQuantity.radioactivity,
    symbol: 'GBq',
    name: 'Gigabecquerel',
    factor: 1e9,
  ),
  curie(
    quantity: RadiationQuantity.radioactivity,
    symbol: 'Ci',
    name: 'Curie',
    factor: 3.7e10,
  ),
  millicurie(
    quantity: RadiationQuantity.radioactivity,
    symbol: 'mCi',
    name: 'Millicurie',
    factor: 3.7e7,
  ),
  microcurie(
    quantity: RadiationQuantity.radioactivity,
    symbol: 'µCi',
    name: 'Microcurie',
    factor: 3.7e4,
  ),
  nanocurie(
    quantity: RadiationQuantity.radioactivity,
    symbol: 'nCi',
    name: 'Nanocurie',
    factor: 37.0,
  ),
  gray(
    quantity: RadiationQuantity.absorbedDose,
    symbol: 'Gy',
    name: 'Gray',
    factor: 1.0,
  ),
  milligray(
    quantity: RadiationQuantity.absorbedDose,
    symbol: 'mGy',
    name: 'Milligray',
    factor: 1e-3,
  ),
  microgray(
    quantity: RadiationQuantity.absorbedDose,
    symbol: 'µGy',
    name: 'Microgray',
    factor: 1e-6,
  ),
  rad(
    quantity: RadiationQuantity.absorbedDose,
    symbol: 'rad',
    name: 'Rad',
    factor: 0.01,
  ),
  millirad(
    quantity: RadiationQuantity.absorbedDose,
    symbol: 'mrad',
    name: 'Millirad',
    factor: 1e-5,
  ),
  kilorad(
    quantity: RadiationQuantity.absorbedDose,
    symbol: 'krad',
    name: 'Kilorad',
    factor: 10.0,
  ),
  sievert(
    quantity: RadiationQuantity.equivalentDose,
    symbol: 'Sv',
    name: 'Sievert',
    factor: 1.0,
  ),
  millisievert(
    quantity: RadiationQuantity.equivalentDose,
    symbol: 'mSv',
    name: 'Millisievert',
    factor: 1e-3,
  ),
  microsievert(
    quantity: RadiationQuantity.equivalentDose,
    symbol: 'µSv',
    name: 'Microsievert',
    factor: 1e-6,
  ),
  rem(
    quantity: RadiationQuantity.equivalentDose,
    symbol: 'rem',
    name: 'Rem',
    factor: 0.01,
  ),
  millirem(
    quantity: RadiationQuantity.equivalentDose,
    symbol: 'mrem',
    name: 'Millirem',
    factor: 1e-5,
  ),
  microrem(
    quantity: RadiationQuantity.equivalentDose,
    symbol: 'µrem',
    name: 'Microrem',
    factor: 1e-8,
  ),
  coulombPerKilogram(
    quantity: RadiationQuantity.exposure,
    symbol: 'C/kg',
    name: 'Coulomb per kilogram',
    factor: 1.0,
  ),
  roentgen(
    quantity: RadiationQuantity.exposure,
    symbol: 'R',
    name: 'Roentgen',
    factor: 2.58e-4,
  ),
  milliroentgen(
    quantity: RadiationQuantity.exposure,
    symbol: 'mR',
    name: 'Milliroentgen',
    factor: 2.58e-7,
  ),
  microroentgen(
    quantity: RadiationQuantity.exposure,
    symbol: 'µR',
    name: 'Microroentgen',
    factor: 2.58e-10,
  );

  const RadiationUnit({
    required this.quantity,
    required this.symbol,
    required this.name,
    required this.factor,
  });

  final RadiationQuantity quantity;
  final String symbol;
  final String name;

  /// Size of one unit expressed in the base unit of its quantity.
  final double factor;

  String get displayLabel => '$name ($symbol)';
}

List<RadiationUnit> radiationUnitsFor(RadiationQuantity quantity) => [
  for (final unit in RadiationUnit.values)
    if (unit.quantity == quantity) unit,
];

double convertRadiation(
  double value, {
  required RadiationUnit from,
  required RadiationUnit to,
}) {
  if (!value.isFinite) {
    throw ArgumentError('Radiation value must be a finite number.');
  }
  if (from.quantity != to.quantity) {
    throw ArgumentError(
      'Cannot convert ${from.quantity.label} to ${to.quantity.label}.',
    );
  }
  final result = value * from.factor / to.factor;
  if (!result.isFinite) {
    throw ArgumentError('Converted radiation value is out of range.');
  }
  return result == 0 ? 0.0 : result;
}

String _trimRadiationExponential(String input) {
  final eIndex = input.indexOf(RegExp(r'[eE]'));
  if (eIndex < 0) return input;
  var mantissa = input.substring(0, eIndex);
  if (mantissa.contains('.')) {
    mantissa = mantissa
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
  final exponent = input.substring(eIndex + 1);
  final sign = exponent.startsWith('-') ? '-' : '+';
  var digits = exponent
      .replaceFirst(RegExp(r'^[+-]'), '')
      .replaceFirst(RegExp(r'^0+'), '');
  if (digits.isEmpty) digits = '0';
  return '${mantissa}e$sign$digits';
}

/// Formats a radiation value with up to eight significant digits.
String formatRadiationValue(double value) {
  if (!value.isFinite) {
    throw ArgumentError('Radiation value must be a finite number.');
  }
  if (value == 0) return '0';
  final absolute = value.abs();
  if (absolute >= 1e8 || absolute < 1e-5) {
    return _trimRadiationExponential(value.toStringAsExponential(6));
  }
  var text = value.toStringAsPrecision(8);
  if (text.contains(RegExp(r'[eE]'))) {
    return _trimRadiationExponential(text);
  }
  if (text.contains('.')) {
    text = text
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
  return text == '-0' ? '0' : text;
}

class RadiationConversion {
  const RadiationConversion({required this.unit, required this.value});

  final RadiationUnit unit;
  final double value;

  String get formattedValue => formatRadiationValue(value);

  String get displayText => '$formattedValue ${unit.symbol}';
}

List<RadiationConversion> radiationConvertAll(
  double value,
  RadiationUnit from,
) => [
  for (final unit in radiationUnitsFor(from.quantity))
    RadiationConversion(
      unit: unit,
      value: convertRadiation(value, from: from, to: unit),
    ),
];

class RadiationConverterScreen extends StatefulWidget {
  const RadiationConverterScreen({super.key});

  @override
  State<RadiationConverterScreen> createState() =>
      _RadiationConverterScreenState();
}

class _RadiationConverterScreenState extends State<RadiationConverterScreen> {
  final _valueController = TextEditingController(text: '1');
  RadiationQuantity _quantity = RadiationQuantity.radioactivity;
  RadiationUnit _fromUnit = RadiationUnit.becquerel;

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quantityUnits = radiationUnitsFor(_quantity);
    final selectedFrom = quantityUnits.contains(_fromUnit)
        ? _fromUnit
        : quantityUnits.first;
    var conversions = const <RadiationConversion>[];
    var error = '';
    final parsed = double.tryParse(_valueController.text.trim());
    if (parsed == null) {
      error = 'Enter a valid number.';
    } else {
      try {
        conversions = radiationConvertAll(parsed, selectedFrom);
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final report = conversions
        .map(
          (conversion) =>
              '${conversion.unit.displayLabel}: '
              '${conversion.displayText}',
        )
        .join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Radiation Unit Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert radioactivity (Bq, Ci), absorbed dose (Gy, rad), '
            'equivalent dose (Sv, rem), and exposure (C/kg, R) units offline.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<RadiationQuantity>(
            initialValue: _quantity,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Quantity',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final quantity in RadiationQuantity.values)
                DropdownMenuItem(value: quantity, child: Text(quantity.label)),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _quantity = value;
                _fromUnit = radiationUnitsFor(value).first;
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _valueController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Value',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<RadiationUnit>(
            initialValue: selectedFrom,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'From unit',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final unit in quantityUnits)
                DropdownMenuItem(value: unit, child: Text(unit.displayLabel)),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _fromUnit = value;
              });
            },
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Conversion results',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final conversion in conversions)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              conversion.unit.displayLabel,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Text(
                            conversion.displayText,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
