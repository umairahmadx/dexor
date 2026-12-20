import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class ColorValue {
  const ColorValue(this.r, this.g, this.b);

  final int r;
  final int g;
  final int b;
}

int _clampChannel(int value) => value < 0 ? 0 : (value > 255 ? 255 : value);

int _channel(double value) => _clampChannel((value * 255).round());

/// Parses HEX, RGB/RGBA, HSL/HSLA, or HSV/HSVA color text.
ColorValue parseColorValue(String input) {
  final cleaned = input.trim();
  if (cleaned.isEmpty) {
    throw const FormatException('Enter a color value.');
  }
  final hexMatch = RegExp(
    r'^#?([0-9a-fA-F]{3}|[0-9a-fA-F]{4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$',
  ).firstMatch(cleaned);
  if (hexMatch != null) {
    final hex = hexMatch.group(1)!;
    if (hex.length == 3 || hex.length == 4) {
      final r = int.parse(hex[0] * 2, radix: 16);
      final g = int.parse(hex[1] * 2, radix: 16);
      final b = int.parse(hex[2] * 2, radix: 16);
      return ColorValue(r, g, b);
    }
    return ColorValue(
      int.parse(hex.substring(0, 2), radix: 16),
      int.parse(hex.substring(2, 4), radix: 16),
      int.parse(hex.substring(4, 6), radix: 16),
    );
  }
  final functionMatch = RegExp(
    r'^(rgb|rgba|hsl|hsla|hsv|hsva)\s*\((.*)\)$',
    caseSensitive: false,
  ).firstMatch(cleaned);
  if (functionMatch == null) {
    throw const FormatException(
      'Invalid color. Use #RRGGBB, rgb(), hsl(), or hsv().',
    );
  }
  final functionName = functionMatch.group(1)!.toLowerCase();
  final parts = functionMatch
      .group(2)!
      .split(RegExp(r'[,\s]+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.length < 3 || parts.length > 4) {
    throw FormatException('$functionName() expects 3 or 4 values.');
  }
  double parsePart(String part) {
    final numeric = part.endsWith('%')
        ? part.substring(0, part.length - 1)
        : part;
    final value = double.tryParse(numeric);
    if (value == null || !value.isFinite) {
      throw FormatException('Invalid color value "$part".');
    }
    return value;
  }

  if (parts.length == 4) {
    final alpha = parsePart(parts[3]);
    if (alpha < 0 || alpha > 1) {
      throw const FormatException('Alpha must be between 0 and 1.');
    }
  }
  if (functionName == 'rgb' || functionName == 'rgba') {
    final values = parts.take(3).map(parsePart).toList();
    for (final value in values) {
      if (value < 0 || value > 255) {
        throw const FormatException('RGB channels must be between 0 and 255.');
      }
    }
    return ColorValue(
      _clampChannel(values[0].round()),
      _clampChannel(values[1].round()),
      _clampChannel(values[2].round()),
    );
  }
  final hue = parsePart(parts[0]);
  final second = parsePart(parts[1]);
  final third = parsePart(parts[2]);
  if (second < 0 || second > 100 || third < 0 || third > 100) {
    throw const FormatException(
      'Saturation and lightness/value must be between 0 and 100.',
    );
  }
  if (functionName == 'hsl' || functionName == 'hsla') {
    return _colorFromHsl(hue, second / 100, third / 100);
  }
  return _colorFromHsv(hue, second / 100, third / 100);
}

ColorValue _colorFromHsl(double hue, double saturation, double lightness) {
  final h = ((hue % 360) + 360) % 360;
  final c = (1 - (2 * lightness - 1).abs()) * saturation;
  final x = c * (1 - ((h / 60) % 2 - 1).abs());
  final m = lightness - c / 2;
  double r;
  double g;
  double b;
  if (h < 60) {
    r = c;
    g = x;
    b = 0;
  } else if (h < 120) {
    r = x;
    g = c;
    b = 0;
  } else if (h < 180) {
    r = 0;
    g = c;
    b = x;
  } else if (h < 240) {
    r = 0;
    g = x;
    b = c;
  } else if (h < 300) {
    r = x;
    g = 0;
    b = c;
  } else {
    r = c;
    g = 0;
    b = x;
  }
  return ColorValue(_channel(r + m), _channel(g + m), _channel(b + m));
}

ColorValue _colorFromHsv(double hue, double saturation, double value) {
  final h = ((hue % 360) + 360) % 360;
  final c = value * saturation;
  final x = c * (1 - ((h / 60) % 2 - 1).abs());
  final m = value - c;
  double r;
  double g;
  double b;
  if (h < 60) {
    r = c;
    g = x;
    b = 0;
  } else if (h < 120) {
    r = x;
    g = c;
    b = 0;
  } else if (h < 180) {
    r = 0;
    g = c;
    b = x;
  } else if (h < 240) {
    r = 0;
    g = x;
    b = c;
  } else if (h < 300) {
    r = x;
    g = 0;
    b = c;
  } else {
    r = c;
    g = 0;
    b = x;
  }
  return ColorValue(_channel(r + m), _channel(g + m), _channel(b + m));
}

({double hue, double saturation, double lightness}) colorHsl(ColorValue color) {
  final r = color.r / 255;
  final g = color.g / 255;
  final b = color.b / 255;
  final maxChannel = math.max(r, math.max(g, b));
  final minChannel = math.min(r, math.min(g, b));
  final delta = maxChannel - minChannel;
  final lightness = (maxChannel + minChannel) / 2;
  var hue = 0.0;
  var saturation = 0.0;
  if (delta > 0) {
    saturation = delta / (1 - (2 * lightness - 1).abs());
    if (maxChannel == r) {
      hue = 60 * (((g - b) / delta) % 6);
    } else if (maxChannel == g) {
      hue = 60 * (((b - r) / delta) + 2);
    } else {
      hue = 60 * (((r - g) / delta) + 4);
    }
    if (hue < 0) hue += 360;
  }
  return (hue: hue, saturation: saturation * 100, lightness: lightness * 100);
}

({double hue, double saturation, double value}) colorHsv(ColorValue color) {
  final r = color.r / 255;
  final g = color.g / 255;
  final b = color.b / 255;
  final maxChannel = math.max(r, math.max(g, b));
  final minChannel = math.min(r, math.min(g, b));
  final delta = maxChannel - minChannel;
  var hue = 0.0;
  if (delta > 0) {
    if (maxChannel == r) {
      hue = 60 * (((g - b) / delta) % 6);
    } else if (maxChannel == g) {
      hue = 60 * (((b - r) / delta) + 2);
    } else {
      hue = 60 * (((r - g) / delta) + 4);
    }
    if (hue < 0) hue += 360;
  }
  final saturation = maxChannel == 0 ? 0.0 : (delta / maxChannel) * 100;
  return (hue: hue, saturation: saturation, value: maxChannel * 100);
}

({double cyan, double magenta, double yellow, double black}) colorCmyk(
  ColorValue color,
) {
  final r = color.r / 255;
  final g = color.g / 255;
  final b = color.b / 255;
  final black = 1 - math.max(r, math.max(g, b));
  if (black >= 1) return (cyan: 0, magenta: 0, yellow: 0, black: 100);
  final denominator = 1 - black;
  return (
    cyan: ((1 - r - black) / denominator) * 100,
    magenta: ((1 - g - black) / denominator) * 100,
    yellow: ((1 - b - black) / denominator) * 100,
    black: black * 100,
  );
}

String colorToHex(ColorValue color) =>
    '#${color.r.toRadixString(16).padLeft(2, '0')}${color.g.toRadixString(16).padLeft(2, '0')}${color.b.toRadixString(16).padLeft(2, '0')}'
        .toUpperCase();

String colorToRgb(ColorValue color) =>
    'rgb(${color.r}, ${color.g}, ${color.b})';

String colorToHsl(ColorValue color) {
  final hsl = colorHsl(color);
  return 'hsl(${hsl.hue.round()}, ${hsl.saturation.round()}%, ${hsl.lightness.round()}%)';
}

String colorToHsv(ColorValue color) {
  final hsv = colorHsv(color);
  return 'hsv(${hsv.hue.round()}, ${hsv.saturation.round()}%, ${hsv.value.round()}%)';
}

String colorToCmyk(ColorValue color) {
  final cmyk = colorCmyk(color);
  return 'cmyk(${cmyk.cyan.round()}%, ${cmyk.magenta.round()}%, ${cmyk.yellow.round()}%, ${cmyk.black.round()}%)';
}

class ColorConverterScreen extends StatefulWidget {
  const ColorConverterScreen({super.key});

  @override
  State<ColorConverterScreen> createState() => _ColorConverterScreenState();
}

class _ColorConverterScreenState extends State<ColorConverterScreen> {
  final _controller = TextEditingController();
  ColorValue? _parsed;
  String _error = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _parse(String value) {
    if (value.trim().isEmpty) {
      setState(() {
        _parsed = null;
        _error = '';
      });
      return;
    }
    try {
      final parsed = parseColorValue(value);
      setState(() {
        _parsed = parsed;
        _error = '';
      });
    } on FormatException catch (error) {
      setState(() {
        _parsed = null;
        _error = error.message;
      });
    }
  }

  String _report(ColorValue color) => [
    '${colorToHex(color)}\n',
    'RGB: ${colorToRgb(color)}\n',
    'HSL: ${colorToHsl(color)}\n',
    'HSV: ${colorToHsv(color)}\n',
    'CMYK: ${colorToCmyk(color)}',
  ].join();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _parsed;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Color Converter'),
        actions: [
          if (color != null) CopyButton(text: _report(color), label: 'Color'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert between HEX, RGB, HSL, HSV, and CMYK color formats.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: _parse,
            decoration: const InputDecoration(
              labelText: 'Color input',
              hintText: '#3B82F6, rgb(59, 130, 246), hsl(217, 91%, 60%)',
              helperText: 'HEX, RGB/RGBA, HSL/HSLA, or HSV/HSVA',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          if (color != null) ...[
            const SizedBox(height: 16),
            Container(
              height: 96,
              decoration: BoxDecoration(
                color: Color.fromARGB(255, color.r, color.g, color.b),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.dividerColor),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _FormatRow(label: 'HEX', value: colorToHex(color)),
                    _FormatRow(label: 'RGB', value: colorToRgb(color)),
                    _FormatRow(label: 'HSL', value: colorToHsl(color)),
                    _FormatRow(label: 'HSV', value: colorToHsv(color)),
                    _FormatRow(label: 'CMYK', value: colorToCmyk(color)),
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

class _FormatRow extends StatelessWidget {
  const _FormatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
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
