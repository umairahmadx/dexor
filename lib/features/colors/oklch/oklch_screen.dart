import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../color_converter/color_converter_screen.dart'
    show ColorValue, colorToHex, colorToHsl, colorToRgb, parseColorValue;

class OklchColor {
  const OklchColor({required this.l, required this.c, required this.h});

  final double l;
  final double c;
  final double h;

  String get css =>
      'oklch(${(l * 100).toStringAsFixed(2)}% ${c.toStringAsFixed(4)} '
      '${h.toStringAsFixed(2)})';
}

double _linearize(int channel) {
  final value = channel / 255.0;
  if (value <= 0.04045) return value / 12.92;
  return math.pow((value + 0.055) / 1.055, 2.4).toDouble();
}

int _delinearize(double value) {
  final clamped = value.clamp(0.0, 1.0);
  final encoded = clamped <= 0.0031308
      ? 12.92 * clamped
      : 1.055 * math.pow(clamped, 1 / 2.4) - 0.055;
  return (encoded * 255).round().clamp(0, 255).toInt();
}

void _validateOklch(double l, double c, double h) {
  if (!l.isFinite || l < 0 || l > 1) {
    throw ArgumentError('Lightness must be between 0 and 1.');
  }
  if (!c.isFinite || c < 0) {
    throw ArgumentError('Chroma must be zero or greater.');
  }
  if (!h.isFinite) {
    throw ArgumentError('Hue must be a finite number of degrees.');
  }
}

/// Converts an sRGB color to OKLCH (lightness, chroma, hue).
OklchColor rgbToOklch(int r, int g, int b) {
  for (final channel in [r, g, b]) {
    if (channel < 0 || channel > 255) {
      throw ArgumentError('RGB channels must be between 0 and 255.');
    }
  }
  final linearR = _linearize(r);
  final linearG = _linearize(g);
  final linearB = _linearize(b);
  final l =
      0.4122214708 * linearR + 0.5363325363 * linearG + 0.0514459929 * linearB;
  final m =
      0.2119034982 * linearR + 0.6806995451 * linearG + 0.1073969566 * linearB;
  final s =
      0.0883024619 * linearR + 0.2817188376 * linearG + 0.6299787005 * linearB;
  final lRoot = math.pow(l, 1 / 3).toDouble();
  final mRoot = math.pow(m, 1 / 3).toDouble();
  final sRoot = math.pow(s, 1 / 3).toDouble();
  final lightness =
      0.2104542553 * lRoot + 0.7936177850 * mRoot - 0.0040720468 * sRoot;
  final a = 1.9779984951 * lRoot - 2.4285922050 * mRoot + 0.4505937099 * sRoot;
  final bValue =
      0.0259040371 * lRoot + 0.7827717662 * mRoot - 0.8086757660 * sRoot;
  final chroma = math.sqrt(a * a + bValue * bValue);
  var hue = math.atan2(bValue, a) * 180 / math.pi;
  if (hue < 0) hue += 360;
  if (chroma < 1e-6) hue = 0;
  return OklchColor(l: lightness, c: chroma, h: hue);
}

/// Converts OKLCH values to an sRGB color, clipping out-of-gamut channels.
ColorValue oklchToRgb(double l, double c, double h) {
  _validateOklch(l, c, h);
  final hueRadians = h * math.pi / 180;
  final a = c * math.cos(hueRadians);
  final b = c * math.sin(hueRadians);
  final lRoot = l + 0.3963377774 * a + 0.2158037573 * b;
  final mRoot = l - 0.1055613458 * a - 0.0638541728 * b;
  final sRoot = l - 0.0894841775 * a - 1.2914855480 * b;
  final lCube = lRoot * lRoot * lRoot;
  final mCube = mRoot * mRoot * mRoot;
  final sCube = sRoot * sRoot * sRoot;
  final linearR =
      4.0767416621 * lCube - 3.3077115913 * mCube + 0.2309699292 * sCube;
  final linearG =
      -1.2684380046 * lCube + 2.6097574011 * mCube - 0.3413193965 * sCube;
  final linearB =
      -0.0041960863 * lCube - 0.7034186147 * mCube + 1.7076147010 * sCube;
  return ColorValue(
    _delinearize(linearR),
    _delinearize(linearG),
    _delinearize(linearB),
  );
}

/// Parses three whitespace- or comma-separated OKLCH values (L C H).
OklchColor parseOklchValues(String input) {
  final parts = input
      .trim()
      .split(RegExp(r'[\s,]+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.length != 3) {
    throw const FormatException('Enter OKLCH values as L C H.');
  }
  final l = double.tryParse(parts[0]);
  final c = double.tryParse(parts[1]);
  final h = double.tryParse(parts[2]);
  if (l == null || c == null || h == null) {
    throw const FormatException('Enter numeric OKLCH values as L C H.');
  }
  _validateOklch(l, c, h);
  return OklchColor(l: l, c: c, h: h);
}

class OklchScreen extends StatefulWidget {
  const OklchScreen({super.key});

  @override
  State<OklchScreen> createState() => _OklchScreenState();
}

class _OklchScreenState extends State<OklchScreen> {
  final _inputController = TextEditingController(text: '#3366FF');
  String _mode = 'rgb-oklch';

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <List<String>>[];
    var error = '';
    try {
      if (_mode == 'rgb-oklch') {
        final color = parseColorValue(_inputController.text);
        final oklch = rgbToOklch(color.r, color.g, color.b);
        final a = oklch.c * math.cos(oklch.h * math.pi / 180);
        final b = oklch.c * math.sin(oklch.h * math.pi / 180);
        rows.addAll([
          ['OKLCH', oklch.css],
          [
            'OKLab',
            'L ${oklch.l.toStringAsFixed(4)} a ${a.toStringAsFixed(4)} '
                'b ${b.toStringAsFixed(4)}',
          ],
          ['Hex', colorToHex(color)],
          ['RGB', colorToRgb(color)],
        ]);
      } else {
        final oklch = parseOklchValues(_inputController.text);
        final rgb = oklchToRgb(oklch.l, oklch.c, oklch.h);
        rows.addAll([
          ['Hex', colorToHex(rgb)],
          ['RGB', colorToRgb(rgb)],
          ['HSL', colorToHsl(rgb)],
        ]);
      }
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final copyText = rows.map((row) => '${row[0]}: ${row[1]}').join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('OKLCH Color Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert sRGB colors to OKLCH/OKLab perceptual color values and '
            'convert OKLCH values back to HEX, RGB, and HSL.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'rgb-oklch',
                child: Text('Color → OKLCH'),
              ),
              DropdownMenuItem(
                value: 'oklch-rgb',
                child: Text('OKLCH → Color'),
              ),
            ],
            onChanged: (value) => setState(() {
              _mode = value ?? 'rgb-oklch';
              _inputController.text = _mode == 'rgb-oklch'
                  ? '#3366FF'
                  : '0.572594 0.233752 265.2836';
            }),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Input',
              helperText: _mode == 'rgb-oklch'
                  ? 'HEX, rgb(), hsl(), or hsv() color.'
                  : 'L (0–1), C (0+), H (degrees), e.g. 0.627955 0.257683 29.23.',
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Result',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: copyText),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (rows.isEmpty)
                    Text('—', style: theme.textTheme.bodyMedium)
                  else
                    for (final row in rows)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(row[0], style: theme.textTheme.labelMedium),
                            SelectableText(
                              row[1],
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _mode == 'rgb-oklch' ? 'sRGB → OKLCH' : 'OKLCH → sRGB',
              '${rows.length} values',
            ],
          ),
        ],
      ),
    );
  }
}
