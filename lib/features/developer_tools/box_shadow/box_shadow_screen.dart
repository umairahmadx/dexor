import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class BoxShadowSpec {
  const BoxShadowSpec({
    this.offsetX = 0,
    this.offsetY = 4,
    this.blurRadius = 12,
    this.spreadRadius = 0,
    this.color = 'rgba(0, 0, 0, 0.25)',
    this.inset = false,
  });

  final double offsetX;
  final double offsetY;
  final double blurRadius;
  final double spreadRadius;
  final String color;
  final bool inset;
}

String _formatLength(double value) {
  var text = value.toStringAsFixed(2);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  if (text == '-0') text = '0';
  return '${text}px';
}

/// Builds a CSS `box-shadow` value from a shadow specification.
String buildBoxShadowCss(BoxShadowSpec spec) {
  if (!spec.offsetX.isFinite ||
      !spec.offsetY.isFinite ||
      !spec.blurRadius.isFinite ||
      !spec.spreadRadius.isFinite) {
    throw ArgumentError('Shadow lengths must be finite numbers.');
  }
  if (spec.blurRadius < 0) {
    throw ArgumentError('Blur radius must not be negative.');
  }
  final color = spec.color.trim();
  if (color.isEmpty) {
    throw ArgumentError('Shadow color must not be empty.');
  }
  final parts = <String>[
    if (spec.inset) 'inset',
    _formatLength(spec.offsetX),
    _formatLength(spec.offsetY),
    _formatLength(spec.blurRadius),
    _formatLength(spec.spreadRadius),
    color,
  ];
  return parts.join(' ');
}

class BoxShadowScreen extends StatefulWidget {
  const BoxShadowScreen({super.key});

  @override
  State<BoxShadowScreen> createState() => _BoxShadowScreenState();
}

class _BoxShadowScreenState extends State<BoxShadowScreen> {
  final _colorController = TextEditingController(text: 'rgba(0, 0, 0, 0.25)');
  double _offsetX = 0;
  double _offsetY = 4;
  double _blurRadius = 12;
  double _spreadRadius = 0;
  bool _inset = false;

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
      css = buildBoxShadowCss(
        BoxShadowSpec(
          offsetX: _offsetX,
          offsetY: _offsetY,
          blurRadius: _blurRadius,
          spreadRadius: _spreadRadius,
          color: _colorController.text,
          inset: _inset,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSS Box Shadow Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Design a CSS box-shadow with live preview and copy-ready '
            'box-shadow CSS including inset and spread controls.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Text(
            'Horizontal offset: ${_offsetX.round()} px',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _offsetX,
            min: -50,
            max: 50,
            divisions: 100,
            label: '${_offsetX.round()} px',
            onChanged: (value) => setState(() => _offsetX = value),
          ),
          Text(
            'Vertical offset: ${_offsetY.round()} px',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _offsetY,
            min: -50,
            max: 50,
            divisions: 100,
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
            max: 100,
            divisions: 100,
            label: '${_blurRadius.round()} px',
            onChanged: (value) => setState(() => _blurRadius = value),
          ),
          Text(
            'Spread radius: ${_spreadRadius.round()} px',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _spreadRadius,
            min: -50,
            max: 50,
            divisions: 100,
            label: '${_spreadRadius.round()} px',
            onChanged: (value) => setState(() => _spreadRadius = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _colorController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Shadow color',
              helperText: 'Any CSS color, e.g. #000000 or rgba(0, 0, 0, 0.3).',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Inset shadow'),
            value: _inset,
            onChanged: (value) => setState(() => _inset = value),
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
                    child: Container(
                      width: 140,
                      height: 90,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: error.isEmpty
                            ? [
                                BoxShadow(
                                  color: Colors.black26,
                                  offset: Offset(_offsetX, _offsetY),
                                  blurRadius: _blurRadius,
                                  spreadRadius: _spreadRadius,
                                ),
                              ]
                            : null,
                      ),
                      child: const Text('Preview'),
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
                          'CSS box-shadow',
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
          ToolStatusBar(
            info: [
              _inset ? 'Inset shadow' : 'Outset shadow',
              'box-shadow: $css;',
            ],
          ),
        ],
      ),
    );
  }
}
