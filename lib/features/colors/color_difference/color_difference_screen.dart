import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../color_converter/color_converter_screen.dart'
    show ColorValue, colorToHex, parseColorValue;

class ColorLab {
  const ColorLab(this.l, this.a, this.b);

  final double l;
  final double a;
  final double b;
}

double _linearizeChannel(int channel) {
  final value = channel / 255.0;
  if (value <= 0.04045) return value / 12.92;
  return math.pow((value + 0.055) / 1.055, 2.4).toDouble();
}

double _labFunction(double value) {
  const epsilon = 216 / 24389;
  if (value > epsilon) return math.pow(value, 1 / 3).toDouble();
  return (24389 / 27 * value + 16) / 116;
}

/// Converts an sRGB color to CIE L*a*b* under D65 illumination.
ColorLab colorToLab(ColorValue color) {
  final red = _linearizeChannel(color.r);
  final green = _linearizeChannel(color.g);
  final blue = _linearizeChannel(color.b);
  final x = red * 0.4124564 + green * 0.3575761 + blue * 0.1804375;
  final y = red * 0.2126729 + green * 0.7151522 + blue * 0.0721750;
  final z = red * 0.0193339 + green * 0.1191920 + blue * 0.9503041;
  final fx = _labFunction(x / 0.95047);
  final fy = _labFunction(y / 1.00000);
  final fz = _labFunction(z / 1.08883);
  return ColorLab(116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
}

double deltaE76(ColorLab first, ColorLab second) {
  final dl = first.l - second.l;
  final da = first.a - second.a;
  final db = first.b - second.b;
  return math.sqrt(dl * dl + da * da + db * db);
}

double _huePrimeDegrees(double b, double aPrime) {
  if (aPrime == 0 && b == 0) return 0;
  final angle = math.atan2(b, aPrime) * 180 / math.pi;
  return (angle % 360 + 360) % 360;
}

double _radians(double degrees) => degrees * math.pi / 180;

/// Computes the CIEDE2000 color difference between two CIE L*a*b* colors.
double deltaE2000(ColorLab first, ColorLab second) {
  final c1 = math.sqrt(first.a * first.a + first.b * first.b);
  final c2 = math.sqrt(second.a * second.a + second.b * second.b);
  final cBar = (c1 + c2) / 2;
  final cBar7 = math.pow(cBar, 7).toDouble();
  final g = 0.5 * (1 - math.sqrt(cBar7 / (cBar7 + math.pow(25, 7))));
  final a1Prime = (1 + g) * first.a;
  final a2Prime = (1 + g) * second.a;
  final c1Prime = math.sqrt(a1Prime * a1Prime + first.b * first.b);
  final c2Prime = math.sqrt(a2Prime * a2Prime + second.b * second.b);
  final h1Prime = _huePrimeDegrees(first.b, a1Prime);
  final h2Prime = _huePrimeDegrees(second.b, a2Prime);
  final deltaLPrime = second.l - first.l;
  final deltaCPrime = c2Prime - c1Prime;
  var deltaHuePrime = 0.0;
  if (c1Prime * c2Prime != 0) {
    deltaHuePrime = h2Prime - h1Prime;
    if (deltaHuePrime > 180) {
      deltaHuePrime -= 360;
    } else if (deltaHuePrime < -180) {
      deltaHuePrime += 360;
    }
  }
  final deltaHPrime =
      2 * math.sqrt(c1Prime * c2Prime) * math.sin(_radians(deltaHuePrime / 2));
  final lBarPrime = (first.l + second.l) / 2;
  final cBarPrime = (c1Prime + c2Prime) / 2;
  double hBarPrime;
  if (c1Prime * c2Prime == 0) {
    hBarPrime = h1Prime + h2Prime;
  } else if ((h1Prime - h2Prime).abs() <= 180) {
    hBarPrime = (h1Prime + h2Prime) / 2;
  } else if (h1Prime + h2Prime < 360) {
    hBarPrime = (h1Prime + h2Prime + 360) / 2;
  } else {
    hBarPrime = (h1Prime + h2Prime - 360) / 2;
  }
  final t =
      1 -
      0.17 * math.cos(_radians(hBarPrime - 30)) +
      0.24 * math.cos(_radians(2 * hBarPrime)) +
      0.32 * math.cos(_radians(3 * hBarPrime + 6)) -
      0.20 * math.cos(_radians(4 * hBarPrime - 63));
  final deltaTheta =
      30 * math.exp(-math.pow((hBarPrime - 275) / 25, 2).toDouble());
  final cBarPrime7 = math.pow(cBarPrime, 7).toDouble();
  final rotationC = 2 * math.sqrt(cBarPrime7 / (cBarPrime7 + math.pow(25, 7)));
  final lPrimeMinus50 = lBarPrime - 50;
  final sL =
      1 +
      (0.015 * lPrimeMinus50 * lPrimeMinus50) /
          math.sqrt(20 + lPrimeMinus50 * lPrimeMinus50);
  final sC = 1 + 0.045 * cBarPrime;
  final sH = 1 + 0.015 * cBarPrime * t;
  final rotationT = -math.sin(_radians(2 * deltaTheta)) * rotationC;
  final termL = deltaLPrime / sL;
  final termC = deltaCPrime / sC;
  final termH = deltaHPrime / sH;
  final squared =
      termL * termL + termC * termC + termH * termH + rotationT * termC * termH;
  return squared <= 0 ? 0 : math.sqrt(squared);
}

String describeDeltaE(double deltaE) {
  if (deltaE <= 1) return 'Imperceptible difference';
  if (deltaE <= 2) return 'Very close colors';
  if (deltaE <= 10) return 'Noticeable difference';
  return 'Clearly different colors';
}

class ColorDifferenceScreen extends StatefulWidget {
  const ColorDifferenceScreen({super.key});

  @override
  State<ColorDifferenceScreen> createState() => _ColorDifferenceScreenState();
}

class _ColorDifferenceScreenState extends State<ColorDifferenceScreen> {
  final _firstController = TextEditingController(text: '#000000');
  final _secondController = TextEditingController(text: '#FFFFFF');

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ColorValue? first;
    ColorValue? second;
    ColorLab? firstLab;
    ColorLab? secondLab;
    double? de76;
    double? de2000;
    var error = '';
    try {
      first = parseColorValue(_firstController.text);
      second = parseColorValue(_secondController.text);
      firstLab = colorToLab(first);
      secondLab = colorToLab(second);
      de76 = deltaE76(firstLab, secondLab);
      de2000 = deltaE2000(firstLab, secondLab);
    } on FormatException catch (exception) {
      error = exception.message;
    }
    final report = first == null || second == null || de2000 == null
        ? ''
        : [
            'First: ${colorToHex(first)} '
                'L*=${firstLab!.l.toStringAsFixed(2)} '
                'a*=${firstLab.a.toStringAsFixed(2)} '
                'b*=${firstLab.b.toStringAsFixed(2)}',
            'Second: ${colorToHex(second)} '
                'L*=${secondLab!.l.toStringAsFixed(2)} '
                'a*=${secondLab.a.toStringAsFixed(2)} '
                'b*=${secondLab.b.toStringAsFixed(2)}',
            'Delta E (CIE76): ${de76!.toStringAsFixed(2)}',
            'Delta E (CIEDE2000): ${de2000.toStringAsFixed(2)}',
            describeDeltaE(de2000),
          ].join('\n');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Color Difference Calculator'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Result'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compare two colors using CIE76 and CIEDE2000 perceptual color '
            'difference formulas in CIE L*a*b* color space.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _firstController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'First color',
              hintText: '#000000, rgb(...), or hsl(...)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _secondController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Second color',
              hintText: '#FFFFFF, rgb(...), or hsl(...)',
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
          if (first != null && second != null && de2000 != null) ...[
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
                          child: _ColorSample(
                            label: colorToHex(first).toUpperCase(),
                            color: first,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ColorSample(
                            label: colorToHex(second).toUpperCase(),
                            color: second,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _DifferenceRow(
                      label: 'Delta E (CIE76)',
                      value: de76!.toStringAsFixed(2),
                    ),
                    _DifferenceRow(
                      label: 'Delta E (CIEDE2000)',
                      value: de2000.toStringAsFixed(2),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      describeDeltaE(de2000),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _DifferenceRow(
                      label: 'First Lab',
                      value:
                          '${firstLab!.l.toStringAsFixed(2)}, '
                          '${firstLab.a.toStringAsFixed(2)}, '
                          '${firstLab.b.toStringAsFixed(2)}',
                    ),
                    _DifferenceRow(
                      label: 'Second Lab',
                      value:
                          '${secondLab!.l.toStringAsFixed(2)}, '
                          '${secondLab.a.toStringAsFixed(2)}, '
                          '${secondLab.b.toStringAsFixed(2)}',
                    ),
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

class _ColorSample extends StatelessWidget {
  const _ColorSample({required this.label, required this.color});

  final String label;
  final ColorValue color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: Color.fromARGB(255, color.r, color.g, color.b),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.black12),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _DifferenceRow extends StatelessWidget {
  const _DifferenceRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
