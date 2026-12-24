import 'dart:math' as math;

import 'package:flutter/material.dart';

enum TemperatureScale { celsius, fahrenheit }

extension TemperatureScaleLabel on TemperatureScale {
  String get label => switch (this) {
    TemperatureScale.celsius => 'Celsius',
    TemperatureScale.fahrenheit => 'Fahrenheit',
  };

  String get symbol => this == TemperatureScale.celsius ? '°C' : '°F';
}

enum WindSpeedUnit { kilometersPerHour, milesPerHour, metersPerSecond }

extension WindSpeedUnitLabel on WindSpeedUnit {
  String get label => switch (this) {
    WindSpeedUnit.kilometersPerHour => 'km/h',
    WindSpeedUnit.milesPerHour => 'mph',
    WindSpeedUnit.metersPerSecond => 'm/s',
  };

  double get toKilometersPerHour => switch (this) {
    WindSpeedUnit.kilometersPerHour => 1.0,
    WindSpeedUnit.milesPerHour => 1.609344,
    WindSpeedUnit.metersPerSecond => 3.6,
  };
}

void _requireFinite(double value, String label) {
  if (!value.isFinite) {
    throw ArgumentError('$label must be a finite number.');
  }
}

double convertWeatherTemperature(
  double value, {
  required TemperatureScale from,
  required TemperatureScale to,
}) {
  _requireFinite(value, 'Temperature');
  if (from == to) return value;
  if (from == TemperatureScale.celsius) {
    return value * 9 / 5 + 32;
  }
  return (value - 32) * 5 / 9;
}

double convertWindSpeed(
  double value, {
  required WindSpeedUnit from,
  required WindSpeedUnit to,
}) {
  _requireFinite(value, 'Wind speed');
  if (value < 0) {
    throw ArgumentError('Wind speed must not be negative.');
  }
  if (from == to) return value;
  return value * from.toKilometersPerHour / to.toKilometersPerHour;
}

/// Computes the NWS wind chill in degrees Fahrenheit.
double windChillF(double temperatureF, double windMph) {
  _requireFinite(temperatureF, 'Temperature');
  _requireFinite(windMph, 'Wind speed');
  if (windMph < 0) {
    throw ArgumentError('Wind speed must not be negative.');
  }
  if (temperatureF > 50 || windMph < 3) return temperatureF;
  final windFactor = math.pow(windMph, 0.16).toDouble();
  return 35.74 +
      0.6215 * temperatureF -
      35.75 * windFactor +
      0.4275 * temperatureF * windFactor;
}

/// Computes the Environment Canada wind chill in degrees Celsius.
double windChillC(double temperatureC, double windKmh) {
  _requireFinite(temperatureC, 'Temperature');
  _requireFinite(windKmh, 'Wind speed');
  if (windKmh < 0) {
    throw ArgumentError('Wind speed must not be negative.');
  }
  if (temperatureC > 10 || windKmh < 4.8) return temperatureC;
  final windFactor = math.pow(windKmh, 0.16).toDouble();
  return 13.12 +
      0.6215 * temperatureC -
      11.37 * windFactor +
      0.3965 * temperatureC * windFactor;
}

/// Computes the NWS heat index in degrees Fahrenheit from temperature and RH%.
double heatIndexF(double temperatureF, double humidityPercent) {
  _requireFinite(temperatureF, 'Temperature');
  _requireFinite(humidityPercent, 'Relative humidity');
  if (humidityPercent < 0 || humidityPercent > 100) {
    throw ArgumentError('Relative humidity must be between 0 and 100%.');
  }
  if (temperatureF < 80) return temperatureF;
  final simple =
      0.5 *
      (temperatureF +
          61.0 +
          ((temperatureF - 68.0) * 1.2) +
          (humidityPercent * 0.094));
  if (simple <= 79) return simple;
  final t = temperatureF;
  final rh = humidityPercent;
  var index =
      -42.379 +
      2.04901523 * t +
      10.14333127 * rh -
      0.22475541 * t * rh -
      0.00683783 * t * t -
      0.05481717 * rh * rh +
      0.00122874 * t * t * rh +
      0.00085282 * t * rh * rh -
      0.00000199 * t * t * rh * rh;
  if (rh < 13 && t >= 80 && t <= 112) {
    index -= ((13 - rh) / 4) * math.sqrt((17 - (t - 95).abs()) / 17);
  }
  if (rh > 85 && t >= 80 && t <= 87) {
    index += ((rh - 85) / 10) * ((87 - t) / 5);
  }
  return index;
}

/// Computes the NWS heat index converted to degrees Celsius.
double heatIndexC(double temperatureC, double humidityPercent) {
  _requireFinite(temperatureC, 'Temperature');
  final fahrenheit = convertWeatherTemperature(
    temperatureC,
    from: TemperatureScale.celsius,
    to: TemperatureScale.fahrenheit,
  );
  final indexF = heatIndexF(fahrenheit, humidityPercent);
  return convertWeatherTemperature(
    indexF,
    from: TemperatureScale.fahrenheit,
    to: TemperatureScale.celsius,
  );
}

class WeatherComfortResult {
  const WeatherComfortResult({
    required this.windChill,
    required this.heatIndex,
    required this.scale,
    required this.windChillApplicable,
    required this.heatIndexApplicable,
  });

  final double windChill;
  final double heatIndex;
  final TemperatureScale scale;
  final bool windChillApplicable;
  final bool heatIndexApplicable;

  String get windChillLabel => formatWeatherTemperature(windChill, scale);
  String get heatIndexLabel => formatWeatherTemperature(heatIndex, scale);
}

String formatWeatherTemperature(double value, TemperatureScale scale) {
  _requireFinite(value, 'Temperature');
  final normalized = value == 0 ? 0.0 : value;
  return '${normalized.toStringAsFixed(1)}${scale.symbol}';
}

WeatherComfortResult weatherComfort({
  required double temperature,
  required TemperatureScale scale,
  required double windSpeed,
  required WindSpeedUnit windUnit,
  required double humidityPercent,
}) {
  _requireFinite(temperature, 'Temperature');
  _requireFinite(windSpeed, 'Wind speed');
  _requireFinite(humidityPercent, 'Relative humidity');
  if (windSpeed < 0) {
    throw ArgumentError('Wind speed must not be negative.');
  }
  if (humidityPercent < 0 || humidityPercent > 100) {
    throw ArgumentError('Relative humidity must be between 0 and 100%.');
  }
  final temperatureC = convertWeatherTemperature(
    temperature,
    from: scale,
    to: TemperatureScale.celsius,
  );
  final temperatureF = convertWeatherTemperature(
    temperature,
    from: scale,
    to: TemperatureScale.fahrenheit,
  );
  final windKmh = convertWindSpeed(
    windSpeed,
    from: windUnit,
    to: WindSpeedUnit.kilometersPerHour,
  );
  final windMph = convertWindSpeed(
    windSpeed,
    from: windUnit,
    to: WindSpeedUnit.milesPerHour,
  );
  final windChillApplicable = temperatureC <= 10 && windKmh >= 4.8;
  final heatIndexApplicable = temperatureF >= 80;
  final windChill = scale == TemperatureScale.celsius
      ? windChillC(temperatureC, windKmh)
      : windChillF(temperatureF, windMph);
  final heatIndex = scale == TemperatureScale.celsius
      ? heatIndexC(temperatureC, humidityPercent)
      : heatIndexF(temperatureF, humidityPercent);
  return WeatherComfortResult(
    windChill: windChill,
    heatIndex: heatIndex,
    scale: scale,
    windChillApplicable: windChillApplicable,
    heatIndexApplicable: heatIndexApplicable,
  );
}

class WeatherComfortScreen extends StatefulWidget {
  const WeatherComfortScreen({super.key});

  @override
  State<WeatherComfortScreen> createState() => _WeatherComfortScreenState();
}

class _WeatherComfortScreenState extends State<WeatherComfortScreen> {
  final _temperatureController = TextEditingController(text: '10');
  final _windController = TextEditingController(text: '20');
  final _humidityController = TextEditingController(text: '60');
  TemperatureScale _scale = TemperatureScale.celsius;
  WindSpeedUnit _windUnit = WindSpeedUnit.kilometersPerHour;

  @override
  void dispose() {
    _temperatureController.dispose();
    _windController.dispose();
    _humidityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    WeatherComfortResult? result;
    var error = '';
    final temperature = double.tryParse(_temperatureController.text.trim());
    final windSpeed = double.tryParse(_windController.text.trim());
    final humidity = double.tryParse(_humidityController.text.trim());
    if (temperature == null) {
      error = 'Temperature must be a number.';
    } else if (windSpeed == null) {
      error = 'Wind speed must be a number.';
    } else if (humidity == null) {
      error = 'Relative humidity must be a number.';
    } else {
      try {
        result = weatherComfort(
          temperature: temperature,
          scale: _scale,
          windSpeed: windSpeed,
          windUnit: _windUnit,
          humidityPercent: humidity,
        );
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Wind Chill & Heat Index Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Calculate wind chill and heat index from temperature, wind speed, '
            'and relative humidity using the NWS and Environment Canada '
            'formulas. Values are shown in your selected temperature scale.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _temperatureController,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Temperature',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<TemperatureScale>(
                  initialValue: _scale,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Temperature unit',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final scale in TemperatureScale.values)
                      DropdownMenuItem(value: scale, child: Text(scale.label)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _scale = value);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _windController,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Wind speed',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<WindSpeedUnit>(
                  initialValue: _windUnit,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Wind speed unit',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final unit in WindSpeedUnit.values)
                      DropdownMenuItem(value: unit, child: Text(unit.label)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _windUnit = value);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _humidityController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Relative humidity (%)',
              helperText: 'Enter a percentage from 0 to 100.',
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
                    'Comfort indices',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (result == null)
                    Text(
                      'Enter valid weather values to calculate comfort indices.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    _resultRow(theme, 'Wind chill', result.windChillLabel),
                    const SizedBox(height: 6),
                    Text(
                      result.windChillApplicable
                          ? 'Wind chill applies at ≤ 10 °C (50 °F) with wind '
                                '≥ 4.8 km/h (3 mph).'
                          : 'Wind chill is reported only at ≤ 10 °C (50 °F) '
                                'and wind ≥ 4.8 km/h (3 mph); showing air '
                                'temperature.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Divider(height: 24),
                    _resultRow(theme, 'Heat index', result.heatIndexLabel),
                    const SizedBox(height: 6),
                    Text(
                      result.heatIndexApplicable
                          ? 'Heat index uses the NWS Rothfusz regression with '
                                'low/high humidity adjustments.'
                          : 'Heat index is reported only at ≥ 80 °F '
                                '(26.7 °C); showing air temperature.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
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

  Widget _resultRow(ThemeData theme, String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontFamily: 'monospace',
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
