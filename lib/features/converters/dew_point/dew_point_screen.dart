import 'dart:math' as math;

import 'package:flutter/material.dart';

enum DewPointScale { celsius, fahrenheit }

extension DewPointScaleLabel on DewPointScale {
  String get label => this == DewPointScale.celsius ? 'Celsius' : 'Fahrenheit';
  String get symbol => this == DewPointScale.celsius ? '°C' : '°F';
}

const double _humidityA = 17.62;
const double _humidityB = 243.12;

void _validateDewTemperature(double tempC) {
  if (!tempC.isFinite) {
    throw ArgumentError('Temperature must be a finite number.');
  }
  if (tempC < -100 || tempC > 100) {
    throw ArgumentError('Temperature must be between -100 and 100 °C.');
  }
}

void _validateDewHumidity(double humidityPercent) {
  if (!humidityPercent.isFinite) {
    throw ArgumentError('Relative humidity must be a finite number.');
  }
  if (humidityPercent <= 0 || humidityPercent > 100) {
    throw ArgumentError(
      'Relative humidity must be greater than 0% and at most 100%.',
    );
  }
}

void _validateDewPressure(double pressureHpa) {
  if (!pressureHpa.isFinite) {
    throw ArgumentError('Atmospheric pressure must be a finite number.');
  }
  if (pressureHpa <= 0 || pressureHpa > 2000) {
    throw ArgumentError(
      'Atmospheric pressure must be greater than 0 and at most 2000 hPa.',
    );
  }
}

/// Saturation vapor pressure over liquid water using the Magnus formula.
double saturationVaporPressureHpa(double tempC) {
  _validateDewTemperature(tempC);
  return 6.112 * math.exp(_humidityA * tempC / (_humidityB + tempC));
}

/// Actual vapor pressure in hPa for a temperature and relative humidity.
double vaporPressureHpa(double tempC, double humidityPercent) {
  _validateDewTemperature(tempC);
  _validateDewHumidity(humidityPercent);
  return (humidityPercent / 100.0) * saturationVaporPressureHpa(tempC);
}

/// Dew point temperature in degrees Celsius.
double dewPointC(double tempC, double humidityPercent) {
  _validateDewTemperature(tempC);
  _validateDewHumidity(humidityPercent);
  final gamma =
      math.log(humidityPercent / 100.0) +
      _humidityA * tempC / (_humidityB + tempC);
  return _humidityB * gamma / (_humidityA - gamma);
}

/// Absolute humidity in grams per cubic metre.
double absoluteHumidityGm3(double tempC, double humidityPercent) {
  _validateDewTemperature(tempC);
  _validateDewHumidity(humidityPercent);
  final vapor = vaporPressureHpa(tempC, humidityPercent);
  return 216.7 * vapor / (tempC + 273.15);
}

/// Water vapor mixing ratio in grams per kilogram of dry air.
double mixingRatioGkg(
  double tempC,
  double humidityPercent, {
  double pressureHpa = 1013.25,
}) {
  _validateDewTemperature(tempC);
  _validateDewHumidity(humidityPercent);
  _validateDewPressure(pressureHpa);
  final vapor = vaporPressureHpa(tempC, humidityPercent);
  if (pressureHpa <= vapor) {
    throw ArgumentError('Atmospheric pressure must exceed vapor pressure.');
  }
  return 621.97 * vapor / (pressureHpa - vapor);
}

class HumidityMetrics {
  const HumidityMetrics({
    required this.temperatureC,
    required this.humidityPercent,
    required this.pressureHpa,
    required this.dewPointC,
    required this.vaporPressureHpa,
    required this.absoluteHumidityGm3,
    required this.mixingRatioGkg,
  });

  final double temperatureC;
  final double humidityPercent;
  final double pressureHpa;
  final double dewPointC;
  final double vaporPressureHpa;
  final double absoluteHumidityGm3;
  final double mixingRatioGkg;

  double get dewPointSpreadC => temperatureC - dewPointC;
}

HumidityMetrics computeHumidityMetrics({
  required double temperatureC,
  required double humidityPercent,
  double pressureHpa = 1013.25,
}) {
  return HumidityMetrics(
    temperatureC: temperatureC,
    humidityPercent: humidityPercent,
    pressureHpa: pressureHpa,
    dewPointC: dewPointC(temperatureC, humidityPercent),
    vaporPressureHpa: vaporPressureHpa(temperatureC, humidityPercent),
    absoluteHumidityGm3: absoluteHumidityGm3(temperatureC, humidityPercent),
    mixingRatioGkg: mixingRatioGkg(
      temperatureC,
      humidityPercent,
      pressureHpa: pressureHpa,
    ),
  );
}

double _dewToCelsius(double value, DewPointScale scale) =>
    scale == DewPointScale.celsius ? value : (value - 32) * 5 / 9;

double _dewFromCelsius(double value, DewPointScale scale) =>
    scale == DewPointScale.celsius ? value : value * 9 / 5 + 32;

class DewPointScreen extends StatefulWidget {
  const DewPointScreen({super.key});

  @override
  State<DewPointScreen> createState() => _DewPointScreenState();
}

class _DewPointScreenState extends State<DewPointScreen> {
  final _temperatureController = TextEditingController(text: '20');
  final _humidityController = TextEditingController(text: '50');
  final _pressureController = TextEditingController(text: '1013.25');
  DewPointScale _scale = DewPointScale.celsius;

  @override
  void dispose() {
    _temperatureController.dispose();
    _humidityController.dispose();
    _pressureController.dispose();
    super.dispose();
  }

  String _formatTemperature(double valueC) {
    final display = _dewFromCelsius(valueC, _scale);
    final normalized = display == 0 ? 0.0 : display;
    return '${normalized.toStringAsFixed(2)}${_scale.symbol}';
  }

  String _formatSpread(double spreadC) {
    final display = _scale == DewPointScale.celsius ? spreadC : spreadC * 9 / 5;
    final normalized = display == 0 ? 0.0 : display;
    return '${normalized.toStringAsFixed(2)}${_scale.symbol}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    HumidityMetrics? result;
    var error = '';
    final temperature = double.tryParse(_temperatureController.text.trim());
    final humidity = double.tryParse(_humidityController.text.trim());
    final pressure = double.tryParse(_pressureController.text.trim());
    if (temperature == null) {
      error = 'Temperature must be a number.';
    } else if (humidity == null) {
      error = 'Relative humidity must be a number.';
    } else if (pressure == null) {
      error = 'Pressure must be a number.';
    } else {
      try {
        result = computeHumidityMetrics(
          temperatureC: _dewToCelsius(temperature, _scale),
          humidityPercent: humidity,
          pressureHpa: pressure,
        );
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Dew Point & Humidity Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Calculate dew point, vapor pressure, absolute humidity, and '
            'mixing ratio from temperature, relative humidity, and atmospheric '
            'pressure using the Magnus formula.',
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
                child: DropdownButtonFormField<DewPointScale>(
                  initialValue: _scale,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Temperature unit',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final scale in DewPointScale.values)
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
          TextField(
            controller: _humidityController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Relative humidity (%)',
              helperText: 'Enter a value greater than 0 and up to 100.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pressureController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Pressure (hPa)',
              helperText: 'Station or sea-level pressure, default 1013.25 hPa.',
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
                    'Humidity results',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (result == null)
                    Text(
                      'Enter valid temperature, humidity, and pressure values.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    _resultRow(
                      theme,
                      'Dew point',
                      _formatTemperature(result.dewPointC),
                    ),
                    _resultRow(
                      theme,
                      'Dew point spread',
                      _formatSpread(result.dewPointSpreadC),
                    ),
                    _resultRow(
                      theme,
                      'Vapor pressure',
                      '${result.vaporPressureHpa.toStringAsFixed(2)} hPa',
                    ),
                    _resultRow(
                      theme,
                      'Absolute humidity',
                      '${result.absoluteHumidityGm3.toStringAsFixed(2)} g/m³',
                    ),
                    _resultRow(
                      theme,
                      'Mixing ratio',
                      '${result.mixingRatioGkg.toStringAsFixed(2)} g/kg',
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
