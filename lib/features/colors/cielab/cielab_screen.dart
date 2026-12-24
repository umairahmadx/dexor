import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../color_converter/color_converter_screen.dart'
    show ColorValue, colorToHex, colorToRgb, parseColorValue;

class CieXyz {
  const CieXyz(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  String get label =>
      'X ${x.toStringAsFixed(3)}  Y ${y.toStringAsFixed(3)}  '
      'Z ${z.toStringAsFixed(3)}';
}

class CieLab {
  const CieLab(this.l, this.a, this.b);

  final double l;
  final double a;
  final double b;

  String get label =>
      'L ${l.toStringAsFixed(3)}  a ${a.toStringAsFixed(3)}  '
      'b ${b.toStringAsFixed(3)}';

  String get css =>
      'lab(${l.toStringAsFixed(2)}% ${a.toStringAsFixed(2)} '
      '${b.toStringAsFixed(2)})';
}

double _srgbToLinear(int channel) {
  final value = channel / 255.0;
  if (value <= 0.04045) return value / 12.92;
  return math.pow((value + 0.055) / 1.055, 2.4).toDouble();
}

int _linearToSrgb(double value) {
  final clamped = value.clamp(0.0, 1.0);
  final encoded = clamped <= 0.0031308
      ? 12.92 * clamped
      : 1.055 * math.pow(clamped, 1 / 2.4) - 0.055;
  return (encoded * 255).round().clamp(0, 255).toInt();
}

void _validateCieLab(CieLab lab) {
  if (!lab.l.isFinite || lab.l < 0 || lab.l > 100) {
    throw ArgumentError('Lab lightness L must be between 0 and 100.');
  }
  if (!lab.a.isFinite || !lab.b.isFinite) {
    throw ArgumentError('Lab a and b values must be finite numbers.');
  }
}

void _validateCieXyz(CieXyz xyz) {
  if (!xyz.x.isFinite || !xyz.y.isFinite || !xyz.z.isFinite) {
    throw ArgumentError('XYZ values must be finite numbers.');
  }
}

double _labF(double value) {
  const delta = 6 / 29;
  if (value > delta * delta * delta) {
    return math.pow(value, 1 / 3).toDouble();
  }
  return value / (3 * delta * delta) + 4 / 29;
}

double _labFInverse(double value) {
  const delta = 6 / 29;
  if (value > delta) return value * value * value;
  return 3 * delta * delta * (value - 4 / 29);
}

/// Converts an sRGB color to CIE XYZ using the D65 illuminant (0–100 scale).
CieXyz rgbToCieXyz(int r, int g, int b) {
  for (final channel in [r, g, b]) {
    if (channel < 0 || channel > 255) {
      throw ArgumentError('RGB channels must be between 0 and 255.');
    }
  }
  final linearR = _srgbToLinear(r);
  final linearG = _srgbToLinear(g);
  final linearB = _srgbToLinear(b);
  final x =
      (0.4124564 * linearR + 0.3575761 * linearG + 0.1804375 * linearB) * 100;
  final y =
      (0.2126729 * linearR + 0.7151522 * linearG + 0.0721750 * linearB) * 100;
  final z =
      (0.0193339 * linearR + 0.1191920 * linearG + 0.9503041 * linearB) * 100;
  return CieXyz(x, y, z);
}

/// Converts CIE XYZ (D65, 0–100 scale) to sRGB with channel clipping.
ColorValue cieXyzToRgb(CieXyz xyz) {
  _validateCieXyz(xyz);
  final x = xyz.x / 100;
  final y = xyz.y / 100;
  final z = xyz.z / 100;
  final linearR = 3.2404542 * x - 1.5371385 * y - 0.4985314 * z;
  final linearG = -0.9692660 * x + 1.8760108 * y + 0.0415560 * z;
  final linearB = 0.0556434 * x - 0.2040259 * y + 1.0572252 * z;
  return ColorValue(
    _linearToSrgb(linearR),
    _linearToSrgb(linearG),
    _linearToSrgb(linearB),
  );
}

/// Converts CIE XYZ (D65, 0–100 scale) to CIE L*a*b*.
CieLab cieXyzToCielab(CieXyz xyz) {
  _validateCieXyz(xyz);
  final fx = _labF(xyz.x / 95.047);
  final fy = _labF(xyz.y / 100);
  final fz = _labF(xyz.z / 108.883);
  final lightness = (116 * fy - 16).clamp(0.0, 100.0).toDouble();
  return CieLab(lightness, 500 * (fx - fy), 200 * (fy - fz));
}

/// Converts CIE L*a*b* (D65) to CIE XYZ on a 0–100 scale.
CieXyz cielabToCieXyz(CieLab lab) {
  _validateCieLab(lab);
  final fy = (lab.l + 16) / 116;
  final fx = fy + lab.a / 500;
  final fz = fy - lab.b / 200;
  return CieXyz(
    95.047 * _labFInverse(fx),
    100 * _labFInverse(fy),
    108.883 * _labFInverse(fz),
  );
}

/// Converts sRGB channels to CIE L*a*b* using the D65 illuminant.
CieLab rgbToCielab(int r, int g, int b) => cieXyzToCielab(rgbToCieXyz(r, g, b));

/// Converts CIE L*a*b* (D65) to sRGB with channel clipping.
ColorValue cielabToRgb(CieLab lab) => cieXyzToRgb(cielabToCieXyz(lab));

/// Parses three whitespace- or comma-separated CIE L*a*b* values.
CieLab parseCieLabValues(String input) {
  final parts = input
      .trim()
      .split(RegExp(r'[\s,]+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.length != 3) {
    throw const FormatException('Enter Lab values as L a b.');
  }
  final l = double.tryParse(parts[0]);
  final a = double.tryParse(parts[1]);
  final b = double.tryParse(parts[2]);
  if (l == null || a == null || b == null) {
    throw const FormatException('Enter numeric Lab values as L a b.');
  }
  final lab = CieLab(l, a, b);
  _validateCieLab(lab);
  return lab;
}

/// Parses three whitespace- or comma-separated CIE XYZ values.
CieXyz parseCieXyzValues(String input) {
  final parts = input
      .trim()
      .split(RegExp(r'[\s,]+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.length != 3) {
    throw const FormatException('Enter XYZ values as X Y Z.');
  }
  final x = double.tryParse(parts[0]);
  final y = double.tryParse(parts[1]);
  final z = double.tryParse(parts[2]);
  if (x == null || y == null || z == null) {
    throw const FormatException('Enter numeric XYZ values as X Y Z.');
  }
  final xyz = CieXyz(x, y, z);
  _validateCieXyz(xyz);
  return xyz;
}

class CielabColorConverterScreen extends StatefulWidget {
  const CielabColorConverterScreen({super.key});

  @override
  State<CielabColorConverterScreen> createState() =>
      _CielabColorConverterScreenState();
}

class _CielabColorConverterScreenState
    extends State<CielabColorConverterScreen> {
  final _controller = TextEditingController(text: '#3366FF');
  String _mode = 'rgb';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _switchMode(String mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      _controller.text = switch (mode) {
        'rgb' => '#3366FF',
        'lab' => '53.24 80.09 67.20',
        _ => '41.246 21.267 1.933',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <List<String>>[];
    ColorValue? swatch;
    var error = '';
    try {
      final input = _controller.text.trim();
      if (input.isNotEmpty) {
        if (_mode == 'rgb') {
          final color = parseColorValue(input);
          final xyz = rgbToCieXyz(color.r, color.g, color.b);
          final lab = cieXyzToCielab(xyz);
          swatch = color;
          rows.addAll([
            ['HEX', colorToHex(color)],
            ['RGB', colorToRgb(color)],
            ['XYZ', xyz.label],
            ['Lab', lab.label],
            ['CSS lab()', lab.css],
          ]);
        } else if (_mode == 'lab') {
          final lab = parseCieLabValues(input);
          final xyz = cielabToCieXyz(lab);
          final rgb = cieXyzToRgb(xyz);
          swatch = rgb;
          rows.addAll([
            ['HEX', colorToHex(rgb)],
            ['RGB', colorToRgb(rgb)],
            ['XYZ', xyz.label],
            ['Lab', lab.label],
            ['CSS lab()', lab.css],
          ]);
        } else {
          final xyz = parseCieXyzValues(input);
          final rgb = cieXyzToRgb(xyz);
          final lab = cieXyzToCielab(xyz);
          swatch = rgb;
          rows.addAll([
            ['HEX', colorToHex(rgb)],
            ['RGB', colorToRgb(rgb)],
            ['XYZ', xyz.label],
            ['Lab', lab.label],
            ['CSS lab()', lab.css],
          ]);
        }
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = rows.map((row) => '${row[0]}: ${row[1]}').join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('sRGB ↔ CIELAB Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert between sRGB HEX/RGB colors and CIE L*a*b* or CIE XYZ '
            'values using the D65 illuminant.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'rgb', label: Text('RGB → Lab')),
              ButtonSegment(value: 'lab', label: Text('Lab → RGB')),
              ButtonSegment(value: 'xyz', label: Text('XYZ → RGB')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) => _switchMode(selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: switch (_mode) {
                'rgb' => 'sRGB color',
                'lab' => 'Lab values (L a b)',
                _ => 'XYZ values (X Y Z)',
              },
              helperText: switch (_mode) {
                'rgb' => 'HEX, rgb(), hsl(), or hsv() color values.',
                'lab' => 'CIE L*a*b* (D65), e.g. 53.24 80.09 67.20',
                _ => 'CIE XYZ 0–100 scale, e.g. 41.246 21.267 1.933',
              },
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
                          'CIELAB / XYZ results',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (swatch != null) ...[
                    Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(
                          255,
                          swatch.r,
                          swatch.g,
                          swatch.b,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final row in rows) _detailRow(theme, row[0], row[1]),
                  ] else
                    Text(
                      'Enter a color or coordinate values to convert.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
