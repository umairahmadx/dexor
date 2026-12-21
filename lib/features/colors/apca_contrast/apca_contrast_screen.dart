import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../color_converter/color_converter_screen.dart'
    show ColorValue, colorToHex, parseColorValue;

void _validateColor(ColorValue color, String label) {
  for (final channel in [color.r, color.g, color.b]) {
    if (channel < 0 || channel > 255) {
      throw ArgumentError('$label channel values must be between 0 and 255.');
    }
  }
}

double _apcaChannel(int channel) => math.pow(channel / 255.0, 2.4).toDouble();

/// Computes APCA perceptual text luminance (Y) with soft black clamping.
double apcaLuminance(ColorValue color) {
  _validateColor(color, 'Color');
  final y =
      0.2126729 * _apcaChannel(color.r) +
      0.7151522 * _apcaChannel(color.g) +
      0.0721750 * _apcaChannel(color.b);
  if (y < 0.022) {
    return y + math.pow(0.022 - y, 1.414).toDouble();
  }
  return y;
}

/// Computes the signed APCA lightness contrast (Lc) for text on background.
///
/// Positive values indicate dark text on a light background; negative values
/// indicate light text on a dark background.
double apcaContrast(ColorValue text, ColorValue background) {
  final textY = apcaLuminance(text);
  final backgroundY = apcaLuminance(background);
  if ((backgroundY - textY).abs() < 0.0005) return 0;
  if (backgroundY > textY) {
    final sapc = (math.pow(backgroundY, 0.56) - math.pow(textY, 0.57)) * 1.14;
    if (sapc < 0.1) return 0;
    return (sapc - 0.027) * 100;
  }
  final sapc = (math.pow(backgroundY, 0.65) - math.pow(textY, 0.62)) * 1.14;
  if (sapc > -0.1) return 0;
  return (sapc + 0.027) * 100;
}

String describeApca(double lc) {
  final magnitude = lc.abs();
  if (magnitude < 15) return 'Insufficient for readable text';
  if (magnitude < 30) return 'Spot-readable / non-text elements';
  if (magnitude < 45) return 'Headline or large bold text';
  if (magnitude < 60) return 'Large text or bold body text';
  if (magnitude < 75) return 'Body text minimum';
  if (magnitude < 90) return 'Body text preferred';
  return 'Very high contrast';
}

class ApcaContrastScreen extends StatefulWidget {
  const ApcaContrastScreen({super.key});

  @override
  State<ApcaContrastScreen> createState() => _ApcaContrastScreenState();
}

class _ApcaContrastScreenState extends State<ApcaContrastScreen> {
  final _textController = TextEditingController(text: '#000000');
  final _backgroundController = TextEditingController(text: '#FFFFFF');

  @override
  void dispose() {
    _textController.dispose();
    _backgroundController.dispose();
    super.dispose();
  }

  void _swapColors() {
    final text = _textController.text;
    _textController.text = _backgroundController.text;
    _backgroundController.text = text;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ColorValue? text;
    ColorValue? background;
    double? lc;
    var error = '';
    try {
      text = parseColorValue(_textController.text);
      background = parseColorValue(_backgroundController.text);
      lc = apcaContrast(text, background);
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final polarity = text == null || background == null
        ? ''
        : apcaLuminance(background) > apcaLuminance(text)
        ? 'Dark text on light background'
        : apcaLuminance(text) > apcaLuminance(background)
        ? 'Light text on dark background'
        : 'Same or near-identical colors';
    final report = text == null || background == null || lc == null
        ? ''
        : [
            'Text: ${colorToHex(text).toUpperCase()}',
            'Background: ${colorToHex(background).toUpperCase()}',
            'APCA Lc: ${lc.toStringAsFixed(2)}',
            'Polarity: $polarity',
            'Usage: ${describeApca(lc)}',
          ].join('\n');
    return Scaffold(
      appBar: AppBar(
        title: const Text('APCA Contrast Calculator'),
        actions: [
          IconButton(
            tooltip: 'Swap text and background colors',
            onPressed: _swapColors,
            icon: const Icon(Icons.swap_vert),
          ),
          if (report.isNotEmpty) CopyButton(text: report, label: 'Result'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Evaluate perceptual text contrast with the APCA lightness contrast '
            '(Lc) model used by WCAG 3 drafts. Positive values mean dark text '
            'on a light background; negative values mean light on dark.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _textController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Text color',
              hintText: '#000000, rgb(...), or hsl(...)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _backgroundController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Background color',
              hintText: '#FFFFFF, rgb(...), or hsl(...)',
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
          if (text != null && background != null && lc != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: Color.fromARGB(
                          255,
                          background.r,
                          background.g,
                          background.b,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: Text(
                        'Sample text',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Color.fromARGB(255, text.r, text.g, text.b),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ApcaMetricRow(
                      label: 'APCA Lc',
                      value: lc.toStringAsFixed(2),
                    ),
                    _ApcaMetricRow(label: 'Polarity', value: polarity),
                    _ApcaMetricRow(
                      label: 'Usage guidance',
                      value: describeApca(lc),
                    ),
                    _ApcaMetricRow(
                      label: 'Text luminance',
                      value: apcaLuminance(text).toStringAsFixed(5),
                    ),
                    _ApcaMetricRow(
                      label: 'Background luminance',
                      value: apcaLuminance(background).toStringAsFixed(5),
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

class _ApcaMetricRow extends StatelessWidget {
  const _ApcaMetricRow({required this.label, required this.value});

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
            width: 150,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
