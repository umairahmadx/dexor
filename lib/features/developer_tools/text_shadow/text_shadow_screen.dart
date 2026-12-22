import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class TextShadowSpec {
  const TextShadowSpec({
    this.offsetX = 0,
    this.offsetY = 2,
    this.blurRadius = 4,
    this.color = 'rgba(0, 0, 0, 0.35)',
  });

  final double offsetX;
  final double offsetY;
  final double blurRadius;
  final String color;
}

String _formatShadowLength(double value) {
  var text = value.toStringAsFixed(2);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  if (text == '-0') text = '0';
  return '${text}px';
}

/// Builds a CSS `text-shadow` value from a shadow specification.
String buildTextShadowCss(TextShadowSpec spec) {
  if (!spec.offsetX.isFinite ||
      !spec.offsetY.isFinite ||
      !spec.blurRadius.isFinite) {
    throw ArgumentError('Text shadow lengths must be finite numbers.');
  }
  if (spec.blurRadius < 0) {
    throw ArgumentError('Blur radius must not be negative.');
  }
  final color = spec.color.trim();
  if (color.isEmpty) {
    throw ArgumentError('Shadow color must not be empty.');
  }
  return [
    _formatShadowLength(spec.offsetX),
    _formatShadowLength(spec.offsetY),
    _formatShadowLength(spec.blurRadius),
    color,
  ].join(' ');
}

class TextShadowScreen extends StatefulWidget {
  const TextShadowScreen({super.key});

  @override
  State<TextShadowScreen> createState() => _TextShadowScreenState();
}

class _TextShadowScreenState extends State<TextShadowScreen> {
  final _colorController = TextEditingController(text: 'rgba(0, 0, 0, 0.35)');
  double _offsetX = 0;
  double _offsetY = 2;
  double _blurRadius = 4;

  @override
  void dispose() {
    _colorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var css = '';
    var error = '';
    try {
      css = buildTextShadowCss(
        TextShadowSpec(
          offsetX: _offsetX,
          offsetY: _offsetY,
          blurRadius: _blurRadius,
          color: _colorController.text,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSS Text Shadow Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Design a CSS text-shadow with live preview and copy-ready '
            'text-shadow CSS for headings and UI text.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Text(
            'Horizontal offset: ${_offsetX.round()} px',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _offsetX,
            min: -20,
            max: 20,
            divisions: 80,
            label: '${_offsetX.round()} px',
            onChanged: (value) => setState(() => _offsetX = value),
          ),
          Text(
            'Vertical offset: ${_offsetY.round()} px',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _offsetY,
            min: -20,
            max: 20,
            divisions: 80,
            label: '${_offsetY.round()} px',
            onChanged: (value) => setState(() => _offsetY = value),
          ),
          Text(
            'Blur radius: ${_blurRadius.round()} px',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _blurRadius,
            min: 0,
            max: 40,
            divisions: 80,
            label: '${_blurRadius.round()} px',
            onChanged: (value) => setState(() => _blurRadius = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _colorController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Shadow color',
              helperText: 'Any CSS color, e.g. rgba(0, 0, 0, 0.35) or #000.',
              border: OutlineInputBorder(),
            ),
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
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Preview', style: theme.textTheme.labelMedium),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      'Text Shadow',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        shadows: error.isEmpty
                            ? [
                                Shadow(
                                  color: Colors.black38,
                                  offset: Offset(_offsetX, _offsetY),
                                  blurRadius: _blurRadius,
                                ),
                              ]
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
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
                          'Text shadow CSS',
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
                    minLines: 2,
                    maxLines: 5,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(info: ['text-shadow', '${css.length} chars']),
        ],
      ),
    );
  }
}
