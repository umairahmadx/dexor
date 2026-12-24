import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _formatCssNumber(double value) {
  if (!value.isFinite) {
    throw ArgumentError('CSS numeric values must be finite.');
  }
  var adjusted = value;
  if (adjusted.abs() < 0.00005) adjusted = 0;
  var text = adjusted.toStringAsFixed(4);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  if (text == '-0') text = '0';
  return text;
}

class CssClampResult {
  const CssClampResult({
    required this.minSize,
    required this.maxSize,
    required this.minViewport,
    required this.maxViewport,
    required this.rootFontSize,
    required this.slope,
    required this.intercept,
  });

  final double minSize;
  final double maxSize;
  final double minViewport;
  final double maxViewport;
  final double rootFontSize;
  final double slope;
  final double intercept;

  double get slopeVw => slope * 100;
  double get interceptRem => intercept / rootFontSize;

  /// Preferred value using rem for the fixed term, suitable for fluid type.
  String get clampExpression =>
      'clamp(${_formatCssNumber(minSize)}px, '
      '${_formatCssNumber(interceptRem)}rem + '
      '${_formatCssNumber(slopeVw)}vw, '
      '${_formatCssNumber(maxSize)}px)';

  /// Preferred value with the fixed term expressed in pixels.
  String get pxClampExpression =>
      'clamp(${_formatCssNumber(minSize)}px, '
      '${_formatCssNumber(intercept)}px + '
      '${_formatCssNumber(slopeVw)}vw, '
      '${_formatCssNumber(maxSize)}px)';

  String get declaration => 'font-size: $clampExpression;';

  String get preferredTerm =>
      '${_formatCssNumber(interceptRem)}rem + ${_formatCssNumber(slopeVw)}vw';

  String get slopeLabel => '${_formatCssNumber(slopeVw)}vw per 100vw';

  double sizeAtViewport(double viewportWidth) {
    if (!viewportWidth.isFinite || viewportWidth < 0) {
      throw ArgumentError('Viewport width must be a non-negative number.');
    }
    final preferred = intercept + slope * viewportWidth;
    if (preferred < minSize) return minSize;
    if (preferred > maxSize) return maxSize;
    return preferred;
  }
}

/// Builds a fluid `clamp()` expression from size and viewport bounds.
CssClampResult generateCssClamp({
  required double minSize,
  required double maxSize,
  required double minViewport,
  required double maxViewport,
  double rootFontSize = 16,
}) {
  for (final entry in {
    'Minimum size': minSize,
    'Maximum size': maxSize,
    'Minimum viewport': minViewport,
    'Maximum viewport': maxViewport,
    'Root font size': rootFontSize,
  }.entries) {
    if (!entry.value.isFinite) {
      throw ArgumentError('${entry.key} must be a finite number.');
    }
  }
  if (minSize <= 0 || maxSize <= 0) {
    throw ArgumentError('Font sizes must be greater than zero.');
  }
  if (maxSize < minSize) {
    throw ArgumentError(
      'Maximum size must be greater than or equal to the minimum size.',
    );
  }
  if (minViewport <= 0) {
    throw ArgumentError('Minimum viewport width must be greater than zero.');
  }
  if (maxViewport <= minViewport) {
    throw ArgumentError(
      'Maximum viewport width must be greater than the minimum viewport '
      'width.',
    );
  }
  if (rootFontSize <= 0) {
    throw ArgumentError('Root font size must be greater than zero.');
  }
  final slope = (maxSize - minSize) / (maxViewport - minViewport);
  final intercept = minSize - slope * minViewport;
  return CssClampResult(
    minSize: minSize,
    maxSize: maxSize,
    minViewport: minViewport,
    maxViewport: maxViewport,
    rootFontSize: rootFontSize,
    slope: slope,
    intercept: intercept,
  );
}

class CssClampScreen extends StatefulWidget {
  const CssClampScreen({super.key});

  @override
  State<CssClampScreen> createState() => _CssClampScreenState();
}

class _CssClampScreenState extends State<CssClampScreen> {
  final _minSizeController = TextEditingController(text: '16');
  final _maxSizeController = TextEditingController(text: '32');
  final _minViewportController = TextEditingController(text: '400');
  final _maxViewportController = TextEditingController(text: '1200');
  final _rootFontController = TextEditingController(text: '16');

  @override
  void dispose() {
    _minSizeController.dispose();
    _maxSizeController.dispose();
    _minViewportController.dispose();
    _maxViewportController.dispose();
    _rootFontController.dispose();
    super.dispose();
  }

  double _readNumber(TextEditingController controller, String label) {
    final value = double.tryParse(controller.text.trim());
    if (value == null) {
      throw FormatException('$label must be a number.');
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    CssClampResult? result;
    var error = '';
    try {
      result = generateCssClamp(
        minSize: _readNumber(_minSizeController, 'Minimum size'),
        maxSize: _readNumber(_maxSizeController, 'Maximum size'),
        minViewport: _readNumber(_minViewportController, 'Minimum viewport'),
        maxViewport: _readNumber(_maxViewportController, 'Maximum viewport'),
        rootFontSize: _readNumber(_rootFontController, 'Root font size'),
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final info = result;
    final report = info == null
        ? ''
        : '${info.declaration}\n\n'
              '/* Preferred: ${info.preferredTerm}; '
              'px fallback: ${info.pxClampExpression} */';
    Widget numberField(
      TextEditingController controller,
      String label,
      String helper,
    ) {
      return TextField(
        controller: controller,
        onChanged: (_) => setState(() {}),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontFamily: 'monospace'),
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          border: const OutlineInputBorder(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('CSS Clamp Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate responsive CSS clamp() font-size rules that scale '
            'linearly between minimum and maximum sizes across a viewport '
            'range.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: numberField(
                  _minSizeController,
                  'Minimum size (px)',
                  'e.g. 16',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: numberField(
                  _maxSizeController,
                  'Maximum size (px)',
                  'e.g. 32',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: numberField(
                  _minViewportController,
                  'Minimum viewport (px)',
                  'e.g. 400',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: numberField(
                  _maxViewportController,
                  'Maximum viewport (px)',
                  'e.g. 1200',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          numberField(
            _rootFontController,
            'Root font size (px)',
            'Used to express the fixed term in rem.',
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
                          'Clamp output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (info != null) ...[
                    _detailRow(theme, 'CSS declaration', info.declaration),
                    _detailRow(theme, 'Clamp expression', info.clampExpression),
                    _detailRow(theme, 'Preferred term', info.preferredTerm),
                    _detailRow(theme, 'Px expression', info.pxClampExpression),
                    _detailRow(theme, 'Slope', info.slopeLabel),
                    _detailRow(
                      theme,
                      'At min viewport',
                      '${_formatCssNumber(info.sizeAtViewport(info.minViewport))}px',
                    ),
                    _detailRow(
                      theme,
                      'At max viewport',
                      '${_formatCssNumber(info.sizeAtViewport(info.maxViewport))}px',
                    ),
                  ] else
                    Text(
                      'Enter valid size and viewport values.',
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
            width: 130,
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
