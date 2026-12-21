import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const cssLengthUnits = ['px', 'rem', 'em', '%', 'pt', 'pc', 'in', 'cm', 'mm'];

class CssLengthResult {
  const CssLengthResult({
    required this.sourceValue,
    required this.sourceUnit,
    required this.rootFontSize,
    required this.parentFontSize,
    required double px,
  }) : _px = px;

  final double sourceValue;
  final String sourceUnit;
  final double rootFontSize;
  final double parentFontSize;
  final double _px;

  double get px => _px;
  double get rem => _px / rootFontSize;
  double get em => _px / parentFontSize;
  double get percent => _px / parentFontSize * 100;
  double get pt => _px * 72 / 96;
  double get pc => _px / 16;
  double get inches => _px / 96;
  double get cm => _px * 2.54 / 96;
  double get mm => _px * 25.4 / 96;

  double valueIn(String unit) => switch (unit) {
    'px' => px,
    'rem' => rem,
    'em' => em,
    '%' => percent,
    'pt' => pt,
    'pc' => pc,
    'in' => inches,
    'cm' => cm,
    'mm' => mm,
    _ => throw ArgumentError('Unknown CSS unit: $unit'),
  };

  String formattedValueIn(String unit) =>
      '${formatCssNumber(valueIn(unit))}$unit';

  String get report => [
    '${formatCssNumber(sourceValue)}$sourceUnit =',
    for (final unit in cssLengthUnits) '$unit: ${formattedValueIn(unit)}',
  ].join('\n');
}

String formatCssNumber(double value) {
  if (!value.isFinite) return 'NaN';
  final rounded = (value * 10000).round() / 10000;
  if (rounded == 0) return '0';
  if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
  var text = rounded.toStringAsFixed(4);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  text = text.replaceFirst(RegExp(r'\.$'), '');
  return text;
}

double _toPx(
  double value,
  String unit, {
  required double rootFontSize,
  required double parentFontSize,
}) => switch (unit) {
  'px' => value,
  'rem' => value * rootFontSize,
  'em' => value * parentFontSize,
  '%' => value / 100 * parentFontSize,
  'pt' => value * 96 / 72,
  'pc' => value * 16,
  'in' => value * 96,
  'cm' => value * 96 / 2.54,
  'mm' => value * 96 / 25.4,
  _ => throw ArgumentError('Unknown CSS unit: $unit'),
};

CssLengthResult convertCssLength(
  double value, {
  required String unit,
  double rootFontSize = 16,
  double parentFontSize = 16,
}) {
  if (!value.isFinite) {
    throw ArgumentError('CSS length value must be a finite number.');
  }
  if (!cssLengthUnits.contains(unit)) {
    throw ArgumentError('Unknown CSS unit: $unit');
  }
  if (!rootFontSize.isFinite || rootFontSize <= 0) {
    throw ArgumentError('Root font size must be greater than 0.');
  }
  if (!parentFontSize.isFinite || parentFontSize <= 0) {
    throw ArgumentError('Parent font size must be greater than 0.');
  }
  final px = _toPx(
    value,
    unit,
    rootFontSize: rootFontSize,
    parentFontSize: parentFontSize,
  );
  return CssLengthResult(
    sourceValue: value,
    sourceUnit: unit,
    rootFontSize: rootFontSize,
    parentFontSize: parentFontSize,
    px: px,
  );
}

class CssUnitConverterScreen extends StatefulWidget {
  const CssUnitConverterScreen({super.key});

  @override
  State<CssUnitConverterScreen> createState() => _CssUnitConverterScreenState();
}

class _CssUnitConverterScreenState extends State<CssUnitConverterScreen> {
  final _valueController = TextEditingController(text: '16');
  final _rootController = TextEditingController(text: '16');
  final _parentController = TextEditingController(text: '16');
  String _sourceUnit = 'px';

  @override
  void dispose() {
    _valueController.dispose();
    _rootController.dispose();
    _parentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    CssLengthResult? result;
    var error = '';
    final valueText = _valueController.text.trim();
    final rootText = _rootController.text.trim();
    final parentText = _parentController.text.trim();
    if (valueText.isNotEmpty && rootText.isNotEmpty && parentText.isNotEmpty) {
      final value = double.tryParse(valueText);
      final root = double.tryParse(rootText);
      final parent = double.tryParse(parentText);
      if (value == null) {
        error = 'Enter a valid number for the value.';
      } else if (root == null) {
        error = 'Enter a valid number for the root font size.';
      } else if (parent == null) {
        error = 'Enter a valid number for the parent font size.';
      } else {
        try {
          result = convertCssLength(
            value,
            unit: _sourceUnit,
            rootFontSize: root,
            parentFontSize: parent,
          );
        } on ArgumentError catch (exception) {
          error = '${exception.message}';
        }
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('CSS Unit Converter'),
        actions: [
          if (result != null)
            CopyButton(text: result.report, label: 'Conversions'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert CSS lengths between px, rem, em, %, pt, pc, in, cm, and '
            'mm. rem uses the root font size; em and % use the parent font size.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Value',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _sourceUnit,
            decoration: const InputDecoration(
              labelText: 'Source unit',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final unit in cssLengthUnits)
                DropdownMenuItem(value: unit, child: Text(unit)),
            ],
            onChanged: (value) {
              setState(() => _sourceUnit = value ?? 'px');
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _rootController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Root font size (px)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _parentController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Parent font size (px)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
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
                  children: [
                    for (final unit in cssLengthUnits)
                      _CssUnitRow(
                        label: unit,
                        value: result.formattedValueIn(unit),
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

class _CssUnitRow extends StatelessWidget {
  const _CssUnitRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 70,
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
