import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../color_converter/color_converter_screen.dart'
    show ColorValue, colorToHex, colorToHsl, colorToRgb, parseColorValue;

int _clampChannel(double value) {
  final rounded = value.round();
  if (rounded < 0) return 0;
  if (rounded > 255) return 255;
  return rounded;
}

/// Approximates the RGB color of a blackbody light source in Kelvin.
ColorValue colorFromKelvin(double kelvin) {
  if (!kelvin.isFinite || kelvin < 1000 || kelvin > 40000) {
    throw ArgumentError(
      'Color temperature must be between 1000 K and 40000 K.',
    );
  }
  final temp = kelvin / 100;
  double red;
  double green;
  double blue;
  if (temp <= 66) {
    red = 255;
    green = 99.4708025861 * math.log(temp) - 161.1195681661;
  } else {
    red = 329.698727446 * math.pow(temp - 60, -0.1332047592);
    green = 288.1221695283 * math.pow(temp - 60, -0.0755148492);
  }
  if (temp >= 66) {
    blue = 255;
  } else if (temp <= 19) {
    blue = 0;
  } else {
    blue = 138.5177312231 * math.log(temp - 10) - 305.0447927307;
  }
  return ColorValue(
    _clampChannel(red),
    _clampChannel(green),
    _clampChannel(blue),
  );
}

/// Finds the approximate Kelvin temperature that best matches [color].
int approximateKelvinFromColor(ColorValue color) {
  if (color.r < 0 ||
      color.r > 255 ||
      color.g < 0 ||
      color.g > 255 ||
      color.b < 0 ||
      color.b > 255) {
    throw ArgumentError('RGB channels must be between 0 and 255.');
  }
  int distance(ColorValue candidate) {
    final dr = candidate.r - color.r;
    final dg = candidate.g - color.g;
    final db = candidate.b - color.b;
    return dr * dr + dg * dg + db * db;
  }

  var bestKelvin = 6500;
  var bestDistance = distance(colorFromKelvin(6500));
  for (var kelvin = 1000; kelvin <= 40000; kelvin += 20) {
    final current = distance(colorFromKelvin(kelvin.toDouble()));
    if (current < bestDistance) {
      bestDistance = current;
      bestKelvin = kelvin;
    }
  }
  final start = math.max(1000, bestKelvin - 20);
  final end = math.min(40000, bestKelvin + 20);
  var sumKelvin = 0;
  var count = 0;
  for (var kelvin = start; kelvin <= end; kelvin++) {
    final current = distance(colorFromKelvin(kelvin.toDouble()));
    if (current < bestDistance) {
      bestDistance = current;
      sumKelvin = kelvin;
      count = 1;
    } else if (current == bestDistance) {
      sumKelvin += kelvin;
      count++;
    }
  }
  return count > 0 ? (sumKelvin / count).round() : bestKelvin;
}

enum ColorTemperatureMode { kelvinToColor, colorToKelvin }

const _temperaturePresets = [2700, 3000, 4000, 5500, 6500, 10000];

class ColorTemperatureScreen extends StatefulWidget {
  const ColorTemperatureScreen({super.key});

  @override
  State<ColorTemperatureScreen> createState() => _ColorTemperatureScreenState();
}

class _ColorTemperatureScreenState extends State<ColorTemperatureScreen> {
  final _kelvinController = TextEditingController(text: '6500');
  final _colorController = TextEditingController(text: '#FFFFFF');
  ColorTemperatureMode _mode = ColorTemperatureMode.kelvinToColor;

  @override
  void dispose() {
    _kelvinController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ColorValue? previewColor;
    final rows = <(String, String)>[];
    var error = '';
    if (_mode == ColorTemperatureMode.kelvinToColor) {
      final kelvinText = _kelvinController.text.trim();
      if (kelvinText.isNotEmpty) {
        final kelvin = double.tryParse(kelvinText);
        if (kelvin == null) {
          error = 'Enter a valid Kelvin temperature.';
        } else {
          try {
            final color = colorFromKelvin(kelvin);
            previewColor = color;
            rows.addAll([
              ('Kelvin', '${kelvin.round()} K'),
              ('HEX', colorToHex(color)),
              ('RGB', colorToRgb(color)),
              ('HSL', colorToHsl(color)),
            ]);
          } on ArgumentError catch (exception) {
            error = '${exception.message}';
          }
        }
      }
    } else {
      final colorText = _colorController.text.trim();
      if (colorText.isNotEmpty) {
        try {
          final color = parseColorValue(colorText);
          previewColor = color;
          final kelvin = approximateKelvinFromColor(color);
          final matched = colorFromKelvin(kelvin.toDouble());
          rows.addAll([
            ('Approximate Kelvin', '$kelvin K'),
            ('Matched HEX', colorToHex(matched)),
            ('Matched RGB', colorToRgb(matched)),
            ('Input HEX', colorToHex(color)),
          ]);
        } on FormatException catch (exception) {
          error = exception.message;
        } on ArgumentError catch (exception) {
          error = '${exception.message}';
        }
      }
    }
    final report = rows.map((row) => '${row.$1}: ${row.$2}').join('\n');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Color Temperature Converter'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Result'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert color temperatures in Kelvin to approximate RGB/HEX '
            'colors or estimate Kelvin from a color.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<ColorTemperatureMode>(
            initialValue: _mode,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: ColorTemperatureMode.kelvinToColor,
                child: Text('Kelvin to color'),
              ),
              DropdownMenuItem(
                value: ColorTemperatureMode.colorToKelvin,
                child: Text('Color to approximate Kelvin'),
              ),
            ],
            onChanged: (value) {
              setState(() {
                _mode = value ?? ColorTemperatureMode.kelvinToColor;
              });
            },
          ),
          const SizedBox(height: 10),
          Text('Presets', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final kelvin in _temperaturePresets)
                ActionChip(
                  label: Text('${kelvin}K'),
                  onPressed: () {
                    setState(() {
                      _mode = ColorTemperatureMode.kelvinToColor;
                      _kelvinController.text = '$kelvin';
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (_mode == ColorTemperatureMode.kelvinToColor)
            TextField(
              controller: _kelvinController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Kelvin',
                hintText: '1000–40000',
                border: OutlineInputBorder(),
              ),
            )
          else
            TextField(
              controller: _colorController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Color',
                hintText: '#FFFFFF, rgb(255, 255, 255), or hsl(...)',
                border: OutlineInputBorder(),
              ),
            ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          if (previewColor != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 80,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(
                          255,
                          previewColor.r,
                          previewColor.g,
                          previewColor.b,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final row in rows)
                      _TemperatureRow(label: row.$1, value: row.$2),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TemperatureRow extends StatelessWidget {
  const _TemperatureRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
