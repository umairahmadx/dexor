import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../color_converter/color_converter_screen.dart'
    show ColorValue, colorToHex, parseColorValue;

class ColorShade {
  const ColorShade(this.step, this.hex);

  final int step;
  final String hex;
}

const colorShadeSteps = <int>[50, 100, 200, 300, 400, 500, 600, 700, 800, 900];

const _tintWeights = <int, double>{
  50: 0.92,
  100: 0.82,
  200: 0.64,
  300: 0.46,
  400: 0.24,
};

const _shadeWeights = <int, double>{600: 0.14, 700: 0.28, 800: 0.42, 900: 0.56};

int _clampChannel(double value) {
  final rounded = value.round();
  if (rounded < 0) return 0;
  if (rounded > 255) return 255;
  return rounded;
}

/// Generates a 50–900 scale of tints and shades from a base color.
List<ColorShade> generateColorShades(String input) {
  final base = parseColorValue(input);
  final shades = <ColorShade>[];
  for (final step in colorShadeSteps) {
    int r;
    int g;
    int b;
    if (step == 500) {
      r = base.r;
      g = base.g;
      b = base.b;
    } else if (step < 500) {
      final weight = _tintWeights[step]!;
      r = _clampChannel(base.r * (1 - weight) + 255 * weight);
      g = _clampChannel(base.g * (1 - weight) + 255 * weight);
      b = _clampChannel(base.b * (1 - weight) + 255 * weight);
    } else {
      final weight = _shadeWeights[step]!;
      r = _clampChannel(base.r * (1 - weight));
      g = _clampChannel(base.g * (1 - weight));
      b = _clampChannel(base.b * (1 - weight));
    }
    shades.add(ColorShade(step, colorToHex(ColorValue(r, g, b))));
  }
  return shades;
}

Color _shadeSwatch(String hex) {
  final value = int.parse(hex.substring(1), radix: 16);
  return Color(0xFF000000 | value);
}

class ColorShadesScreen extends StatefulWidget {
  const ColorShadesScreen({super.key});

  @override
  State<ColorShadesScreen> createState() => _ColorShadesScreenState();
}

class _ColorShadesScreenState extends State<ColorShadesScreen> {
  final _colorController = TextEditingController(text: '#3366FF');

  @override
  void dispose() {
    _colorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    List<ColorShade>? shades;
    var error = '';
    try {
      shades = generateColorShades(_colorController.text);
    } on FormatException catch (exception) {
      error = exception.message;
    }
    final copyText = shades == null
        ? ''
        : shades.map((shade) => '${shade.step}: ${shade.hex}').join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Color Shades Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a 50–900 design-token scale of lighter tints and darker '
            'shades from any HEX, RGB, HSL, or HSV base color.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _colorController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Base color',
              helperText:
                  'HEX like #3366FF, rgb(51, 102, 255), or hsl(225, 100%, 60%).',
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
          if (shades != null) ...[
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
                            'Shades and tints',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: copyText, label: 'Palette'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final shade in shades)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 28,
                              decoration: BoxDecoration(
                                color: _shadeSwatch(shade.hex),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: theme.colorScheme.outlineVariant,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 38,
                              child: Text(
                                '${shade.step}',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            Expanded(
                              child: SelectableText(
                                shade.hex,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontFamily: 'monospace',
                                ),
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
              info: ['${shades.length} shades', 'Base ${shades[5].hex}'],
            ),
          ],
        ],
      ),
    );
  }
}
