import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class UnitDefinition {
  const UnitDefinition(this.id, this.name, this.symbol, [this.factor = 1]);

  final String id;
  final String name;
  final String symbol;
  final double factor;

  String get label => '$name ($symbol)';
}

enum UnitCategory {
  length,
  mass,
  temperature,
  area,
  volume,
  speed,
  time,
  data,
  pressure,
  energy,
  angle,
}

extension UnitCategoryX on UnitCategory {
  String get label => switch (this) {
    UnitCategory.length => 'Length',
    UnitCategory.mass => 'Mass',
    UnitCategory.temperature => 'Temperature',
    UnitCategory.area => 'Area',
    UnitCategory.volume => 'Volume',
    UnitCategory.speed => 'Speed',
    UnitCategory.time => 'Time',
    UnitCategory.data => 'Digital storage',
    UnitCategory.pressure => 'Pressure',
    UnitCategory.energy => 'Energy',
    UnitCategory.angle => 'Angle',
  };

  List<UnitDefinition> get units => switch (this) {
    UnitCategory.length => lengthUnits,
    UnitCategory.mass => massUnits,
    UnitCategory.temperature => temperatureUnits,
    UnitCategory.area => areaUnits,
    UnitCategory.volume => volumeUnits,
    UnitCategory.speed => speedUnits,
    UnitCategory.time => timeUnits,
    UnitCategory.data => dataUnits,
    UnitCategory.pressure => pressureUnits,
    UnitCategory.energy => energyUnits,
    UnitCategory.angle => angleUnits,
  };
}

const lengthUnits = <UnitDefinition>[
  UnitDefinition('meter', 'Meter', 'm'),
  UnitDefinition('kilometer', 'Kilometer', 'km', 1000),
  UnitDefinition('centimeter', 'Centimeter', 'cm', 0.01),
  UnitDefinition('millimeter', 'Millimeter', 'mm', 0.001),
  UnitDefinition('micrometer', 'Micrometer', 'µm', 0.000001),
  UnitDefinition('mile', 'Mile', 'mi', 1609.344),
  UnitDefinition('yard', 'Yard', 'yd', 0.9144),
  UnitDefinition('foot', 'Foot', 'ft', 0.3048),
  UnitDefinition('inch', 'Inch', 'in', 0.0254),
  UnitDefinition('nautical-mile', 'Nautical mile', 'nmi', 1852),
];

const massUnits = <UnitDefinition>[
  UnitDefinition('kilogram', 'Kilogram', 'kg'),
  UnitDefinition('gram', 'Gram', 'g', 0.001),
  UnitDefinition('milligram', 'Milligram', 'mg', 0.000001),
  UnitDefinition('microgram', 'Microgram', 'µg', 0.000000001),
  UnitDefinition('tonne', 'Metric ton', 't', 1000),
  UnitDefinition('pound', 'Pound', 'lb', 0.45359237),
  UnitDefinition('ounce', 'Ounce', 'oz', 0.028349523125),
  UnitDefinition('stone', 'Stone', 'st', 6.35029318),
  UnitDefinition('carat', 'Carat', 'ct', 0.0002),
];

const temperatureUnits = <UnitDefinition>[
  UnitDefinition('celsius', 'Celsius', '°C'),
  UnitDefinition('fahrenheit', 'Fahrenheit', '°F'),
  UnitDefinition('kelvin', 'Kelvin', 'K'),
  UnitDefinition('rankine', 'Rankine', '°R'),
];

const areaUnits = <UnitDefinition>[
  UnitDefinition('square-meter', 'Square meter', 'm²'),
  UnitDefinition('square-kilometer', 'Square kilometer', 'km²', 1000000),
  UnitDefinition('square-centimeter', 'Square centimeter', 'cm²', 0.0001),
  UnitDefinition('square-millimeter', 'Square millimeter', 'mm²', 0.000001),
  UnitDefinition('hectare', 'Hectare', 'ha', 10000),
  UnitDefinition('acre', 'Acre', 'ac', 4046.8564224),
  UnitDefinition('square-mile', 'Square mile', 'mi²', 2589988.110336),
  UnitDefinition('square-yard', 'Square yard', 'yd²', 0.83612736),
  UnitDefinition('square-foot', 'Square foot', 'ft²', 0.09290304),
  UnitDefinition('square-inch', 'Square inch', 'in²', 0.00064516),
];

const volumeUnits = <UnitDefinition>[
  UnitDefinition('liter', 'Liter', 'L'),
  UnitDefinition('milliliter', 'Milliliter', 'mL', 0.001),
  UnitDefinition('cubic-meter', 'Cubic meter', 'm³', 1000),
  UnitDefinition('cubic-centimeter', 'Cubic centimeter', 'cm³', 0.001),
  UnitDefinition('cubic-inch', 'Cubic inch', 'in³', 0.016387064),
  UnitDefinition('cubic-foot', 'Cubic foot', 'ft³', 28.316846592),
  UnitDefinition('us-gallon', 'US gallon', 'gal', 3.785411784),
  UnitDefinition('us-quart', 'US quart', 'qt', 0.946352946),
  UnitDefinition('us-pint', 'US pint', 'pt', 0.473176473),
  UnitDefinition('us-cup', 'US cup', 'cup', 0.2365882365),
  UnitDefinition('us-fluid-ounce', 'US fluid ounce', 'fl oz', 0.0295735295625),
  UnitDefinition('imperial-gallon', 'Imperial gallon', 'imp gal', 4.54609),
];

const speedUnits = <UnitDefinition>[
  UnitDefinition('meter-per-second', 'Meter/second', 'm/s'),
  UnitDefinition(
    'kilometer-per-hour',
    'Kilometer/hour',
    'km/h',
    0.2777777777777778,
  ),
  UnitDefinition('mile-per-hour', 'Mile/hour', 'mph', 0.44704),
  UnitDefinition('knot', 'Knot', 'kn', 0.5144444444444445),
  UnitDefinition('foot-per-second', 'Foot/second', 'ft/s', 0.3048),
];

const timeUnits = <UnitDefinition>[
  UnitDefinition('second', 'Second', 's'),
  UnitDefinition('millisecond', 'Millisecond', 'ms', 0.001),
  UnitDefinition('microsecond', 'Microsecond', 'µs', 0.000001),
  UnitDefinition('nanosecond', 'Nanosecond', 'ns', 0.000000001),
  UnitDefinition('minute', 'Minute', 'min', 60),
  UnitDefinition('hour', 'Hour', 'h', 3600),
  UnitDefinition('day', 'Day', 'd', 86400),
  UnitDefinition('week', 'Week', 'wk', 604800),
  UnitDefinition('year', 'Year (365.25 days)', 'yr', 31557600),
];

const dataUnits = <UnitDefinition>[
  UnitDefinition('byte', 'Byte', 'B'),
  UnitDefinition('kilobyte', 'Kilobyte', 'kB', 1000),
  UnitDefinition('megabyte', 'Megabyte', 'MB', 1000000),
  UnitDefinition('gigabyte', 'Gigabyte', 'GB', 1000000000),
  UnitDefinition('terabyte', 'Terabyte', 'TB', 1000000000000),
  UnitDefinition('petabyte', 'Petabyte', 'PB', 1000000000000000),
  UnitDefinition('kibibyte', 'Kibibyte', 'KiB', 1024),
  UnitDefinition('mebibyte', 'Mebibyte', 'MiB', 1048576),
  UnitDefinition('gibibyte', 'Gibibyte', 'GiB', 1073741824),
  UnitDefinition('tebibyte', 'Tebibyte', 'TiB', 1099511627776),
];

const pressureUnits = <UnitDefinition>[
  UnitDefinition('pascal', 'Pascal', 'Pa'),
  UnitDefinition('kilopascal', 'Kilopascal', 'kPa', 1000),
  UnitDefinition('megapascal', 'Megapascal', 'MPa', 1000000),
  UnitDefinition('bar', 'Bar', 'bar', 100000),
  UnitDefinition('psi', 'Pound/square inch', 'psi', 6894.757293168),
  UnitDefinition('atmosphere', 'Atmosphere', 'atm', 101325),
  UnitDefinition('torr', 'Torr', 'Torr', 133.322368421),
  UnitDefinition('mmhg', 'Millimeter of mercury', 'mmHg', 133.322387415),
];

const energyUnits = <UnitDefinition>[
  UnitDefinition('joule', 'Joule', 'J'),
  UnitDefinition('kilojoule', 'Kilojoule', 'kJ', 1000),
  UnitDefinition('calorie', 'Calorie', 'cal', 4.184),
  UnitDefinition('kilocalorie', 'Kilocalorie', 'kcal', 4184),
  UnitDefinition('watt-hour', 'Watt-hour', 'Wh', 3600),
  UnitDefinition('kilowatt-hour', 'Kilowatt-hour', 'kWh', 3600000),
  UnitDefinition('electronvolt', 'Electronvolt', 'eV', 1.602176634e-19),
  UnitDefinition('btu', 'British thermal unit', 'BTU', 1055.05585262),
];

const angleUnits = <UnitDefinition>[
  UnitDefinition('radian', 'Radian', 'rad'),
  UnitDefinition('degree', 'Degree', '°', 0.017453292519943295),
  UnitDefinition('gradian', 'Gradian', 'grad', 0.015707963267948967),
  UnitDefinition('turn', 'Turn', 'turn', 6.283185307179586),
];

double _toBase(UnitCategory category, UnitDefinition unit, double value) {
  if (category == UnitCategory.temperature) {
    return switch (unit.id) {
      'celsius' => value + 273.15,
      'fahrenheit' => (value - 32) * 5 / 9 + 273.15,
      'kelvin' => value,
      'rankine' => value * 5 / 9,
      _ => throw ArgumentError('Unknown temperature unit "${unit.id}".'),
    };
  }
  return value * unit.factor;
}

double _fromBase(UnitCategory category, UnitDefinition unit, double value) {
  if (category == UnitCategory.temperature) {
    return switch (unit.id) {
      'celsius' => value - 273.15,
      'fahrenheit' => (value - 273.15) * 9 / 5 + 32,
      'kelvin' => value,
      'rankine' => value * 9 / 5,
      _ => throw ArgumentError('Unknown temperature unit "${unit.id}".'),
    };
  }
  return value / unit.factor;
}

/// Converts a numeric value between two units in the same category.
double convertUnit(
  double value, {
  required UnitCategory category,
  required String fromId,
  required String toId,
}) {
  if (value.isNaN || value.isInfinite) {
    throw ArgumentError('Value must be a finite number.');
  }
  final units = category.units;
  UnitDefinition? from;
  UnitDefinition? to;
  for (final unit in units) {
    if (unit.id == fromId) from = unit;
    if (unit.id == toId) to = unit;
  }
  if (from == null) {
    throw ArgumentError('Unknown unit "$fromId" for ${category.label}.');
  }
  if (to == null) {
    throw ArgumentError('Unknown unit "$toId" for ${category.label}.');
  }
  if (fromId == toId) return value;
  return _fromBase(category, to, _toBase(category, from, value));
}

/// Formats a conversion result without trailing floating-point noise.
String formatConversionNumber(double value, {int maxDecimals = 10}) {
  if (!value.isFinite) return value.toString();
  if (value == 0) return '0';
  if (value.abs() >= 1e12 || value.abs() < 1e-9) {
    return value
        .toStringAsExponential(6)
        .replaceFirst(RegExp(r'\.?0+e'), 'e')
        .replaceFirst('e+', 'e');
  }
  var text = value.toStringAsFixed(maxDecimals);
  if (text.contains('.')) {
    text = text
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
  return text == '-0' ? '0' : text;
}

class UnitConverterScreen extends StatefulWidget {
  const UnitConverterScreen({super.key});

  @override
  State<UnitConverterScreen> createState() => _UnitConverterScreenState();
}

class _UnitConverterScreenState extends State<UnitConverterScreen> {
  final _valueController = TextEditingController(text: '1');
  UnitCategory _category = UnitCategory.length;
  late String _fromId;
  late String _toId;

  @override
  void initState() {
    super.initState();
    _fromId = _category.units[0].id;
    _toId = _category.units[1].id;
  }

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  UnitDefinition? _unitById(UnitCategory category, String id) {
    for (final unit in category.units) {
      if (unit.id == id) return unit;
    }
    return null;
  }

  void _swapUnits() {
    setState(() {
      final previous = _fromId;
      _fromId = _toId;
      _toId = previous;
    });
  }

  void _changeCategory(UnitCategory? category) {
    if (category == null) return;
    setState(() {
      _category = category;
      _fromId = category.units[0].id;
      _toId = category.units[1].id;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final from = _unitById(_category, _fromId) ?? _category.units[0];
    final to = _unitById(_category, _toId) ?? _category.units[1];
    final rawValue = _valueController.text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(rawValue);
    double? result;
    if (rawValue.isNotEmpty && parsed != null && parsed.isFinite) {
      result = convertUnit(
        parsed,
        category: _category,
        fromId: from.id,
        toId: to.id,
      );
    }
    final formatted = result == null ? '' : formatConversionNumber(result);
    final copyText = result == null ? '' : '$formatted ${to.symbol}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Unit Converter'),
        actions: [
          IconButton(
            tooltip: 'Swap units',
            onPressed: _swapUnits,
            icon: const Icon(Icons.swap_vert),
          ),
          if (copyText.isNotEmpty) CopyButton(text: copyText, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<UnitCategory>(
                    initialValue: _category,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final category in UnitCategory.values)
                        DropdownMenuItem(
                          value: category,
                          child: Text(category.label),
                        ),
                    ],
                    onChanged: _changeCategory,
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
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: ValueKey('from-${_category.name}-$_fromId'),
                    initialValue: _fromId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'From',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final unit in _category.units)
                        DropdownMenuItem(
                          value: unit.id,
                          child: Text(unit.label),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _fromId = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: ValueKey('to-${_category.name}-$_toId'),
                    initialValue: _toId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'To',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final unit in _category.units)
                        DropdownMenuItem(
                          value: unit.id,
                          child: Text(unit.label),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _toId = value);
                    },
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Result',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (result != null) ...[
                            SelectableText(
                              '$formatted ${to.symbol}',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$rawValue ${from.symbol} = $formatted ${to.symbol}',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ] else if (rawValue.isEmpty)
                            Text(
                              'Enter a value to convert.',
                              style: theme.textTheme.bodyMedium,
                            )
                          else
                            Text(
                              'Enter a valid number.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.red,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              _category.label,
              '${_category.units.length} units',
              if (formatted.isNotEmpty) formatted,
            ],
          ),
        ],
      ),
    );
  }
}
