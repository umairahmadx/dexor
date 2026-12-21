import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class AspectRatioValue {
  const AspectRatioValue({
    required this.width,
    required this.height,
    required this.decimal,
  });

  final double width;
  final double height;
  final double decimal;

  String get label =>
      '${formatAspectNumber(width)}:${formatAspectNumber(height)}';
}

int _gcd(int a, int b) {
  var first = a;
  var second = b;
  while (second != 0) {
    final remainder = first % second;
    first = second;
    second = remainder;
  }
  return first;
}

String formatAspectNumber(double value) {
  if (!value.isFinite) return 'NaN';
  final rounded = (value * 10000).round() / 10000;
  if (rounded == 0) return '0';
  if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
  var text = rounded.toStringAsFixed(4);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  text = text.replaceFirst(RegExp(r'\.$'), '');
  return text;
}

void _validatePositive(double value, String label) {
  if (!value.isFinite || value <= 0) {
    throw ArgumentError('$label must be greater than 0.');
  }
}

/// Simplifies a width and height into an aspect ratio.
AspectRatioValue normalizeAspectRatio(double width, double height) {
  _validatePositive(width, 'Width');
  _validatePositive(height, 'Height');
  final roundedWidth = width.roundToDouble();
  final roundedHeight = height.roundToDouble();
  if ((width - roundedWidth).abs() < 1e-6 &&
      (height - roundedHeight).abs() < 1e-6) {
    final wholeWidth = width.round();
    final wholeHeight = height.round();
    if (wholeWidth > 0 && wholeHeight > 0) {
      final divisor = _gcd(wholeWidth, wholeHeight);
      return AspectRatioValue(
        width: (wholeWidth ~/ divisor).toDouble(),
        height: (wholeHeight ~/ divisor).toDouble(),
        decimal: wholeWidth / wholeHeight,
      );
    }
  }
  final decimal = width / height;
  return AspectRatioValue(width: decimal, height: 1, decimal: decimal);
}

double aspectHeightForWidth(
  double width,
  double ratioWidth,
  double ratioHeight,
) {
  _validatePositive(width, 'Width');
  _validatePositive(ratioWidth, 'Ratio width');
  _validatePositive(ratioHeight, 'Ratio height');
  return width * ratioHeight / ratioWidth;
}

double aspectWidthForHeight(
  double height,
  double ratioWidth,
  double ratioHeight,
) {
  _validatePositive(height, 'Height');
  _validatePositive(ratioWidth, 'Ratio width');
  _validatePositive(ratioHeight, 'Ratio height');
  return height * ratioWidth / ratioHeight;
}

enum AspectRatioMode { fromDimensions, fromRatio }

const _aspectPresets = <(String, int, int)>[
  ('16:9', 16, 9),
  ('4:3', 4, 3),
  ('1:1', 1, 1),
  ('3:2', 3, 2),
  ('21:9', 21, 9),
  ('9:16', 9, 16),
  ('3:4', 3, 4),
];

class AspectRatioScreen extends StatefulWidget {
  const AspectRatioScreen({super.key});

  @override
  State<AspectRatioScreen> createState() => _AspectRatioScreenState();
}

class _AspectRatioScreenState extends State<AspectRatioScreen> {
  AspectRatioMode _mode = AspectRatioMode.fromDimensions;
  final _widthController = TextEditingController(text: '1920');
  final _heightController = TextEditingController(text: '1080');
  final _ratioWidthController = TextEditingController(text: '16');
  final _ratioHeightController = TextEditingController(text: '9');
  final _knownWidthController = TextEditingController(text: '1920');
  final _knownHeightController = TextEditingController(text: '1080');

  @override
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    _ratioWidthController.dispose();
    _ratioHeightController.dispose();
    _knownWidthController.dispose();
    _knownHeightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    AspectRatioValue? ratio;
    double? sourceWidth;
    double? sourceHeight;
    double? computedHeight;
    double? computedWidth;
    var error = '';
    if (_mode == AspectRatioMode.fromDimensions) {
      final width = double.tryParse(_widthController.text.trim());
      final height = double.tryParse(_heightController.text.trim());
      if (width != null && height != null) {
        try {
          ratio = normalizeAspectRatio(width, height);
          sourceWidth = width;
          sourceHeight = height;
        } on ArgumentError catch (exception) {
          error = '${exception.message}';
        }
      } else if (_widthController.text.trim().isNotEmpty ||
          _heightController.text.trim().isNotEmpty) {
        error = 'Enter valid numeric width and height values.';
      }
    } else {
      final ratioWidth = double.tryParse(_ratioWidthController.text.trim());
      final ratioHeight = double.tryParse(_ratioHeightController.text.trim());
      if (ratioWidth != null && ratioHeight != null) {
        try {
          ratio = normalizeAspectRatio(ratioWidth, ratioHeight);
          final knownWidthText = _knownWidthController.text.trim();
          if (knownWidthText.isNotEmpty) {
            final knownWidth = double.tryParse(knownWidthText);
            if (knownWidth == null) {
              error = 'Enter a valid known width.';
            } else {
              computedHeight = aspectHeightForWidth(
                knownWidth,
                ratio.width,
                ratio.height,
              );
            }
          }
          final knownHeightText = _knownHeightController.text.trim();
          if (knownHeightText.isNotEmpty) {
            final knownHeight = double.tryParse(knownHeightText);
            if (knownHeight == null) {
              error = 'Enter a valid known height.';
            } else {
              computedWidth = aspectWidthForHeight(
                knownHeight,
                ratio.width,
                ratio.height,
              );
            }
          }
        } on ArgumentError catch (exception) {
          error = '${exception.message}';
        }
      } else {
        error = 'Enter valid numeric ratio width and height.';
      }
    }
    final reportLines = <String>[];
    if (ratio != null) {
      reportLines.add('Aspect ratio: ${ratio.label}');
      reportLines.add('Decimal ratio: ${formatAspectNumber(ratio.decimal)}');
      if (sourceWidth != null && sourceHeight != null) {
        reportLines.add(
          'Dimensions: ${formatAspectNumber(sourceWidth)} × '
          '${formatAspectNumber(sourceHeight)}',
        );
      }
      if (computedHeight != null) {
        reportLines.add(
          'Height for width: ${formatAspectNumber(computedHeight)}',
        );
      }
      if (computedWidth != null) {
        reportLines.add(
          'Width for height: ${formatAspectNumber(computedWidth)}',
        );
      }
    }
    final report = reportLines.join('\n');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aspect Ratio Calculator'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Ratio'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Simplify screen dimensions into an aspect ratio or calculate the '
            'missing width/height from a ratio.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<AspectRatioMode>(
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: AspectRatioMode.fromDimensions,
                child: Text('Find ratio from dimensions'),
              ),
              DropdownMenuItem(
                value: AspectRatioMode.fromRatio,
                child: Text('Calculate from ratio'),
              ),
            ],
            onChanged: (value) {
              setState(() => _mode = value ?? AspectRatioMode.fromDimensions);
            },
          ),
          const SizedBox(height: 12),
          Text('Presets', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final preset in _aspectPresets)
                ActionChip(
                  label: Text(preset.$1),
                  onPressed: () {
                    setState(() {
                      _mode = AspectRatioMode.fromRatio;
                      _ratioWidthController.text = '${preset.$2}';
                      _ratioHeightController.text = '${preset.$3}';
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (_mode == AspectRatioMode.fromDimensions)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _widthController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Width',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _heightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Height',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ratioWidthController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Ratio width',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _ratioHeightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Ratio height',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _knownWidthController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Known width',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _knownHeightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Known height',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          if (ratio != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    if (_mode == AspectRatioMode.fromDimensions) ...[
                      _AspectRow(label: 'Simplified ratio', value: ratio.label),
                      _AspectRow(
                        label: 'Decimal ratio',
                        value: formatAspectNumber(ratio.decimal),
                      ),
                      _AspectRow(
                        label: 'Resolution',
                        value:
                            '${formatAspectNumber(sourceWidth!)} × '
                            '${formatAspectNumber(sourceHeight!)}',
                      ),
                    ] else ...[
                      _AspectRow(label: 'Aspect ratio', value: ratio.label),
                      _AspectRow(
                        label: 'Decimal ratio',
                        value: formatAspectNumber(ratio.decimal),
                      ),
                      if (computedHeight != null)
                        _AspectRow(
                          label: 'Height for width',
                          value: formatAspectNumber(computedHeight),
                        ),
                      if (computedWidth != null)
                        _AspectRow(
                          label: 'Width for height',
                          value: formatAspectNumber(computedWidth),
                        ),
                    ],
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

class _AspectRow extends StatelessWidget {
  const _AspectRow({required this.label, required this.value});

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
            width: 135,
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
