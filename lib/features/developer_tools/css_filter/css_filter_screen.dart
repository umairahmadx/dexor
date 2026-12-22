import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class FilterOptions {
  const FilterOptions({
    this.blur = 0,
    this.brightness = 100,
    this.contrast = 100,
    this.grayscale = 0,
    this.hueRotate = 0,
    this.invert = 0,
    this.opacity = 100,
    this.saturate = 100,
    this.sepia = 0,
  });

  final double blur;
  final double brightness;
  final double contrast;
  final double grayscale;
  final double hueRotate;
  final double invert;
  final double opacity;
  final double saturate;
  final double sepia;
}

String _formatFilterNumber(double value) {
  var text = value.toStringAsFixed(2);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  if (text == '-0') text = '0';
  return text;
}

void _validateFilterRange(
  String name,
  double value,
  double min,
  double max,
  String unit,
) {
  if (!value.isFinite || value < min || value > max) {
    throw ArgumentError(
      '$name must be between ${_formatFilterNumber(min)} and ${_formatFilterNumber(max)} $unit.',
    );
  }
}

/// Builds a reusable CSS filter rule from individual effect values.
String buildFilterCss(FilterOptions options) {
  _validateFilterRange('Blur', options.blur, 0, 50, 'pixels');
  _validateFilterRange('Brightness', options.brightness, 0, 200, 'percent');
  _validateFilterRange('Contrast', options.contrast, 0, 200, 'percent');
  _validateFilterRange('Grayscale', options.grayscale, 0, 100, 'percent');
  _validateFilterRange('Hue rotation', options.hueRotate, -360, 360, 'degrees');
  _validateFilterRange('Invert', options.invert, 0, 100, 'percent');
  _validateFilterRange('Opacity', options.opacity, 0, 100, 'percent');
  _validateFilterRange('Saturate', options.saturate, 0, 200, 'percent');
  _validateFilterRange('Sepia', options.sepia, 0, 100, 'percent');
  final functions = <String>[];
  if (options.blur > 0) {
    functions.add('blur(${_formatFilterNumber(options.blur)}px)');
  }
  if (options.brightness != 100) {
    functions.add('brightness(${_formatFilterNumber(options.brightness)}%)');
  }
  if (options.contrast != 100) {
    functions.add('contrast(${_formatFilterNumber(options.contrast)}%)');
  }
  if (options.grayscale > 0) {
    functions.add('grayscale(${_formatFilterNumber(options.grayscale)}%)');
  }
  if (options.hueRotate != 0) {
    functions.add('hue-rotate(${_formatFilterNumber(options.hueRotate)}deg)');
  }
  if (options.invert > 0) {
    functions.add('invert(${_formatFilterNumber(options.invert)}%)');
  }
  if (options.opacity != 100) {
    functions.add('opacity(${_formatFilterNumber(options.opacity)}%)');
  }
  if (options.saturate != 100) {
    functions.add('saturate(${_formatFilterNumber(options.saturate)}%)');
  }
  if (options.sepia > 0) {
    functions.add('sepia(${_formatFilterNumber(options.sepia)}%)');
  }
  final filter = functions.isEmpty ? 'none' : functions.join(' ');
  return '.filtered {\n  filter: $filter;\n}';
}

class CssFilterScreen extends StatefulWidget {
  const CssFilterScreen({super.key});

  @override
  State<CssFilterScreen> createState() => _CssFilterScreenState();
}

class _CssFilterScreenState extends State<CssFilterScreen> {
  double _blur = 0;
  double _brightness = 100;
  double _contrast = 100;
  double _grayscale = 0;
  double _hueRotate = 0;
  double _invert = 0;
  double _opacity = 100;
  double _saturate = 100;
  double _sepia = 0;

  void _reset() {
    setState(() {
      _blur = 0;
      _brightness = 100;
      _contrast = 100;
      _grayscale = 0;
      _hueRotate = 0;
      _invert = 0;
      _opacity = 100;
      _saturate = 100;
      _sepia = 0;
    });
  }

  Widget _slider({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          label: _formatFilterNumber(value),
          onChanged: onChanged,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var css = '';
    var error = '';
    try {
      css = buildFilterCss(
        FilterOptions(
          blur: _blur,
          brightness: _brightness,
          contrast: _contrast,
          grayscale: _grayscale,
          hueRotate: _hueRotate,
          invert: _invert,
          opacity: _opacity,
          saturate: _saturate,
          sepia: _sepia,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final activeCount = [
      _blur > 0,
      _brightness != 100,
      _contrast != 100,
      _grayscale > 0,
      _hueRotate != 0,
      _invert > 0,
      _opacity != 100,
      _saturate != 100,
      _sepia > 0,
    ].where((active) => active).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('CSS Filter Generator'),
        actions: [TextButton(onPressed: _reset, child: const Text('Reset'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compose copy-ready CSS filter rules with blur, color, brightness, '
            'hue rotation, and opacity controls.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          _slider(
            label: 'Blur: ${_formatFilterNumber(_blur)} px',
            value: _blur,
            min: 0,
            max: 50,
            divisions: 100,
            onChanged: (value) => setState(() => _blur = value),
          ),
          _slider(
            label: 'Brightness: ${_formatFilterNumber(_brightness)}%',
            value: _brightness,
            min: 0,
            max: 200,
            divisions: 40,
            onChanged: (value) => setState(() => _brightness = value),
          ),
          _slider(
            label: 'Contrast: ${_formatFilterNumber(_contrast)}%',
            value: _contrast,
            min: 0,
            max: 200,
            divisions: 40,
            onChanged: (value) => setState(() => _contrast = value),
          ),
          _slider(
            label: 'Grayscale: ${_formatFilterNumber(_grayscale)}%',
            value: _grayscale,
            min: 0,
            max: 100,
            divisions: 20,
            onChanged: (value) => setState(() => _grayscale = value),
          ),
          _slider(
            label: 'Hue rotate: ${_formatFilterNumber(_hueRotate)} deg',
            value: _hueRotate,
            min: -180,
            max: 180,
            divisions: 72,
            onChanged: (value) => setState(() => _hueRotate = value),
          ),
          _slider(
            label: 'Invert: ${_formatFilterNumber(_invert)}%',
            value: _invert,
            min: 0,
            max: 100,
            divisions: 20,
            onChanged: (value) => setState(() => _invert = value),
          ),
          _slider(
            label: 'Opacity: ${_formatFilterNumber(_opacity)}%',
            value: _opacity,
            min: 0,
            max: 100,
            divisions: 20,
            onChanged: (value) => setState(() => _opacity = value),
          ),
          _slider(
            label: 'Saturate: ${_formatFilterNumber(_saturate)}%',
            value: _saturate,
            min: 0,
            max: 200,
            divisions: 40,
            onChanged: (value) => setState(() => _saturate = value),
          ),
          _slider(
            label: 'Sepia: ${_formatFilterNumber(_sepia)}%',
            value: _sepia,
            min: 0,
            max: 100,
            divisions: 20,
            onChanged: (value) => setState(() => _sepia = value),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 8),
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
                          'Filter CSS',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: css),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: css,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 5,
                    maxLines: 10,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              activeCount == 0
                  ? 'No filters active'
                  : '$activeCount filter${activeCount == 1 ? '' : 's'}',
            ],
          ),
        ],
      ),
    );
  }
}
