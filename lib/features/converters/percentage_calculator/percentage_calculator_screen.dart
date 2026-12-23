import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

double _requireFinite(double value, String label) {
  if (!value.isFinite) {
    throw ArgumentError('$label must be a finite number.');
  }
  return value;
}

double percentageOf(double percent, double value) {
  _requireFinite(percent, 'Percent');
  _requireFinite(value, 'Value');
  return percent / 100 * value;
}

double whatPercentOf(double part, double whole) {
  _requireFinite(part, 'Part');
  _requireFinite(whole, 'Whole');
  if (whole == 0) {
    throw ArgumentError('Whole cannot be zero.');
  }
  return part / whole * 100;
}

double percentageChange(double from, double to) {
  _requireFinite(from, 'From');
  _requireFinite(to, 'To');
  if (from == 0) {
    throw ArgumentError('Starting value cannot be zero.');
  }
  return (to - from) / from.abs() * 100;
}

double reversePercentage(double value, double percent) {
  _requireFinite(value, 'Value');
  _requireFinite(percent, 'Percent');
  if (percent == 0) {
    throw ArgumentError('Percent cannot be zero.');
  }
  return value / (percent / 100);
}

String formatPercentageNumber(double value, {int maxDecimals = 6}) {
  _requireFinite(value, 'Value');
  if (maxDecimals < 0 || maxDecimals > 12) {
    throw ArgumentError('Max decimals must be between 0 and 12.');
  }
  if (value == 0) return '0';
  final text = value.toStringAsFixed(maxDecimals);
  if (!text.contains('.')) return text;
  final trimmed = text
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return trimmed == '-0' ? '0' : trimmed;
}

class PercentageCalculatorScreen extends StatefulWidget {
  const PercentageCalculatorScreen({super.key});

  @override
  State<PercentageCalculatorScreen> createState() =>
      _PercentageCalculatorScreenState();
}

class _PercentageCalculatorScreenState
    extends State<PercentageCalculatorScreen> {
  final _firstController = TextEditingController(text: '15');
  final _secondController = TextEditingController(text: '200');
  String _mode = 'of';

  static const _defaults = <String, List<String>>{
    'of': ['15', '200'],
    'ratio': ['45', '200'],
    'change': ['80', '100'],
    'reverse': ['80', '25'],
  };

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    super.dispose();
  }

  void _changeMode(String mode) {
    final defaults = _defaults[mode] ?? _defaults['of']!;
    setState(() {
      _mode = mode;
      _firstController.text = defaults[0];
      _secondController.text = defaults[1];
    });
  }

  double _parseInput(String raw, String label) {
    final value = double.tryParse(raw.trim());
    if (value == null) {
      throw FormatException('$label must be a number.');
    }
    if (!value.isFinite) {
      throw FormatException('$label must be a finite number.');
    }
    return value;
  }

  String _modeLabel(String mode) {
    switch (mode) {
      case 'ratio':
        return 'X is what % of Y';
      case 'change':
        return 'Percent change';
      case 'reverse':
        return 'Reverse percentage';
      default:
        return 'X% of Y';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOf = _mode == 'of';
    final isRatio = _mode == 'ratio';
    final isChange = _mode == 'change';
    final isReverse = _mode == 'reverse';
    final firstLabel = isOf
        ? 'Percent (%)'
        : isRatio
        ? 'Part'
        : isChange
        ? 'From'
        : 'Value';
    final secondLabel = isOf
        ? 'Value'
        : isRatio
        ? 'Whole'
        : isChange
        ? 'To'
        : 'Percent (%)';
    var output = '';
    var detail = '';
    var error = '';
    try {
      final first = _parseInput(_firstController.text, firstLabel);
      final second = _parseInput(_secondController.text, secondLabel);
      if (isOf) {
        final result = percentageOf(first, second);
        output = formatPercentageNumber(result);
        detail =
            '${formatPercentageNumber(first)}% of '
            '${formatPercentageNumber(second)} = $output';
      } else if (isRatio) {
        final result = whatPercentOf(first, second);
        output = '${formatPercentageNumber(result)}%';
        detail =
            '${formatPercentageNumber(first)} is $output of '
            '${formatPercentageNumber(second)}';
      } else if (isChange) {
        final result = percentageChange(first, second);
        final formatted = formatPercentageNumber(result);
        final sign = result > 0 ? '+' : '';
        output = '$sign$formatted%';
        final direction = result > 0
            ? 'increase'
            : result < 0
            ? 'decrease'
            : 'change';
        detail =
            'From ${formatPercentageNumber(first)} to '
            '${formatPercentageNumber(second)}: $sign$formatted% $direction';
      } else if (isReverse) {
        final result = reversePercentage(first, second);
        output = formatPercentageNumber(result);
        detail =
            '${formatPercentageNumber(first)} is '
            '${formatPercentageNumber(second)}% of $output';
      }
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Percentage Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Calculate percentages, ratios, percent change, and reverse '
            'percentage values with automatic result formatting.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Calculation',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'of', child: Text('X% of Y')),
              DropdownMenuItem(value: 'ratio', child: Text('X is what % of Y')),
              DropdownMenuItem(value: 'change', child: Text('Percent change')),
              DropdownMenuItem(
                value: 'reverse',
                child: Text('Reverse percentage'),
              ),
            ],
            onChanged: (value) => _changeMode(value ?? 'of'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _firstController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: InputDecoration(
                    labelText: firstLabel,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _secondController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: InputDecoration(
                    labelText: secondLabel,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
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
                          'Percentage result',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 1,
                    maxLines: 3,
                  ),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(detail, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(info: [_modeLabel(_mode), '${output.length} char(s)']),
        ],
      ),
    );
  }
}
