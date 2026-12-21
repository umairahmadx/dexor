import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../color_converter/color_converter_screen.dart'
    show ColorValue, colorToHex, colorToHsl, colorToRgb, parseColorValue;

int _mixChannel(int first, int second, double weight) {
  final value = (first * (1 - weight) + second * weight).round();
  if (value < 0) return 0;
  if (value > 255) return 255;
  return value;
}

ColorValue _blendColors(ColorValue first, ColorValue second, double weight) {
  return ColorValue(
    _mixChannel(first.r, second.r, weight),
    _mixChannel(first.g, second.g, weight),
    _mixChannel(first.b, second.b, weight),
  );
}

class ColorMixResult {
  const ColorMixResult({
    required this.color,
    required this.hex,
    required this.rgb,
    required this.hsl,
    required this.tints,
    required this.shades,
  });

  final ColorValue color;
  final String hex;
  final String rgb;
  final String hsl;
  final List<ColorValue> tints;
  final List<ColorValue> shades;

  String get report => [
    'Mixed hex: $hex',
    'RGB: $rgb',
    'HSL: $hsl',
    'Tints: ${tints.map(colorToHex).join(', ')}',
    'Shades: ${shades.map(colorToHex).join(', ')}',
  ].join('\n');
}

/// Mixes two colors; [weight] is the fraction of [second] (0–1).
ColorMixResult mixColors(
  ColorValue first,
  ColorValue second, {
  double weight = 0.5,
}) {
  if (!weight.isFinite || weight < 0 || weight > 1) {
    throw ArgumentError('Mix weight must be between 0 and 1.');
  }
  final mixed = _blendColors(first, second, weight);
  const white = ColorValue(255, 255, 255);
  const black = ColorValue(0, 0, 0);
  const steps = [0.2, 0.4, 0.6, 0.8];
  final tints = [for (final step in steps) _blendColors(mixed, white, step)];
  final shades = [for (final step in steps) _blendColors(mixed, black, step)];
  return ColorMixResult(
    color: mixed,
    hex: colorToHex(mixed),
    rgb: colorToRgb(mixed),
    hsl: colorToHsl(mixed),
    tints: tints,
    shades: shades,
  );
}

class ColorMixerScreen extends StatefulWidget {
  const ColorMixerScreen({super.key});

  @override
  State<ColorMixerScreen> createState() => _ColorMixerScreenState();
}

class _ColorMixerScreenState extends State<ColorMixerScreen> {
  final _firstController = TextEditingController(text: '#FF5733');
  final _secondController = TextEditingController(text: '#33C3FF');
  final _weightController = TextEditingController(text: '50');

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ColorMixResult? result;
    var error = '';
    final firstText = _firstController.text.trim();
    final secondText = _secondController.text.trim();
    final weightText = _weightController.text.trim();
    if (firstText.isNotEmpty &&
        secondText.isNotEmpty &&
        weightText.isNotEmpty) {
      final weightPercent = double.tryParse(weightText);
      if (weightPercent == null ||
          !weightPercent.isFinite ||
          weightPercent < 0 ||
          weightPercent > 100) {
        error = 'Enter a mix weight between 0 and 100.';
      } else {
        try {
          final first = parseColorValue(firstText);
          final second = parseColorValue(secondText);
          result = mixColors(first, second, weight: weightPercent / 100);
        } on FormatException catch (exception) {
          error = exception.message;
        }
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Color Mixer'),
        actions: [
          if (result != null) CopyButton(text: result.report, label: 'Colors'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Blend two colors by weight and explore generated tints and shades '
            'in HEX, RGB, and HSL.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _firstController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'First color',
                    hintText: '#FF5733',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _secondController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Second color',
                    hintText: '#33C3FF',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _weightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Mix weight (%)',
              helperText: '0 = all first color, 100 = all second color.',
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
          if (result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 90,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(
                          255,
                          result.color.r,
                          result.color.g,
                          result.color.b,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ColorMixRow(label: 'Mixed hex', value: result.hex),
                    _ColorMixRow(label: 'RGB', value: result.rgb),
                    _ColorMixRow(label: 'HSL', value: result.hsl),
                    const SizedBox(height: 12),
                    _SwatchGroup(title: 'Tints', colors: result.tints),
                    const SizedBox(height: 12),
                    _SwatchGroup(title: 'Shades', colors: result.shades),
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

class _ColorMixRow extends StatelessWidget {
  const _ColorMixRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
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

class _SwatchGroup extends StatelessWidget {
  const _SwatchGroup({required this.title, required this.colors});

  final String title;
  final List<ColorValue> colors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleSmall),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final color in colors)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 52,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color.fromARGB(255, color.r, color.g, color.b),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: theme.dividerColor),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    colorToHex(color),
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
