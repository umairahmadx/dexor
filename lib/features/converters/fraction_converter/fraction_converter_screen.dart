import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

int _greatestCommonDivisor(int first, int second) {
  var a = first;
  var b = second;
  while (b != 0) {
    final remainder = a % b;
    a = b;
    b = remainder;
  }
  return a;
}

class FractionValue {
  const FractionValue(this.numerator, this.denominator);

  final int numerator;
  final int denominator;

  String get label =>
      denominator == 1 ? '$numerator' : '$numerator/$denominator';

  double get decimal => numerator / denominator;

  @override
  String toString() => label;
}

/// Simplifies a fraction and normalizes the sign onto the numerator.
FractionValue simplifyFraction(int numerator, int denominator) {
  if (denominator == 0) {
    throw const FormatException('Denominator cannot be zero.');
  }
  var n = numerator;
  var d = denominator;
  if (d < 0) {
    n = -n;
    d = -d;
  }
  final divisor = n == 0 ? d : _greatestCommonDivisor(n.abs(), d);
  return FractionValue(n ~/ divisor, d ~/ divisor);
}

/// Parses a fraction such as "3/4" or an integer such as "5".
FractionValue parseFraction(String input) {
  final text = input.trim();
  if (text.isEmpty) {
    throw const FormatException('Enter a fraction such as 3/4.');
  }
  final match = RegExp(r'^([+-]?\d+)(?:\s*/\s*([+-]?\d+))?$').firstMatch(text);
  if (match == null) {
    throw FormatException(
      'Invalid fraction "$input". Use numerator/denominator, e.g. 3/4.',
    );
  }
  final numerator = int.tryParse(match.group(1)!);
  final denominator = match.group(2) == null
      ? 1
      : int.tryParse(match.group(2)!);
  if (numerator == null || denominator == null) {
    throw FormatException('Fraction "$input" is out of range.');
  }
  if (denominator == 0) {
    throw const FormatException('Denominator cannot be zero.');
  }
  return simplifyFraction(numerator, denominator);
}

/// Converts a decimal to the closest simple fraction within [maxDenominator].
FractionValue decimalToFraction(double value, {int maxDenominator = 10000}) {
  if (!value.isFinite) {
    throw ArgumentError('Decimal must be a finite number.');
  }
  if (maxDenominator < 1 || maxDenominator > 1000000) {
    throw ArgumentError('Max denominator must be between 1 and 1,000,000.');
  }
  if (value == 0) return const FractionValue(0, 1);
  final sign = value < 0 ? -1 : 1;
  final absolute = value.abs();
  var h1 = 1;
  var h2 = 0;
  var k1 = 0;
  var k2 = 1;
  var b = absolute;
  for (var iteration = 0; iteration < 64; iteration++) {
    final a = b.floor();
    final h = a * h1 + h2;
    final k = a * k1 + k2;
    if (k > maxDenominator) break;
    h2 = h1;
    h1 = h;
    k2 = k1;
    k1 = k;
    final fractional = b - a;
    if (fractional.abs() < 1e-12) break;
    b = 1.0 / fractional;
    if (!b.isFinite) break;
  }
  return simplifyFraction(sign * h1, k1);
}

double fractionToDecimal(FractionValue fraction) {
  if (fraction.denominator == 0) {
    throw ArgumentError('Denominator cannot be zero.');
  }
  return fraction.numerator / fraction.denominator;
}

/// Formats a decimal without trailing zeros, rounding to [maxDecimals].
String formatFractionDecimal(double value, {int maxDecimals = 10}) {
  if (!value.isFinite) {
    throw ArgumentError('Decimal must be a finite number.');
  }
  if (maxDecimals < 0 || maxDecimals > 15) {
    throw ArgumentError('Max decimals must be between 0 and 15.');
  }
  if (value == 0) return '0';
  final text = value.toStringAsFixed(maxDecimals);
  if (!text.contains('.')) return text;
  return text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

class FractionConverterScreen extends StatefulWidget {
  const FractionConverterScreen({super.key});

  @override
  State<FractionConverterScreen> createState() =>
      _FractionConverterScreenState();
}

class _FractionConverterScreenState extends State<FractionConverterScreen> {
  final _decimalController = TextEditingController(text: '0.75');
  final _fractionController = TextEditingController(text: '3/4');
  final _maxDenominatorController = TextEditingController(text: '10000');
  String _mode = 'toFraction';

  @override
  void dispose() {
    _decimalController.dispose();
    _fractionController.dispose();
    _maxDenominatorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var detail = '';
    var error = '';
    try {
      if (_mode == 'toFraction') {
        final decimal = double.tryParse(_decimalController.text.trim());
        if (decimal == null) {
          throw const FormatException('Enter a decimal number such as 0.75.');
        }
        final maxDenominator = int.tryParse(
          _maxDenominatorController.text.trim(),
        );
        if (maxDenominator == null) {
          throw const FormatException(
            'Max denominator must be a whole number.',
          );
        }
        final fraction = decimalToFraction(
          decimal,
          maxDenominator: maxDenominator,
        );
        output = fraction.label;
        detail =
            '${fraction.numerator} ÷ ${fraction.denominator} = '
            '${formatFractionDecimal(fractionToDecimal(fraction))}';
      } else {
        final fraction = parseFraction(_fractionController.text);
        final decimal = fractionToDecimal(fraction);
        output = formatFractionDecimal(decimal);
        detail =
            '${fraction.numerator} ÷ ${fraction.denominator} · '
            'simplified ${fraction.label}';
      }
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Fraction Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert decimals into simplified fractions or fractions into '
            'decimal values with configurable denominator precision.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Conversion mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'toFraction',
                child: Text('Decimal → Fraction'),
              ),
              DropdownMenuItem(
                value: 'toDecimal',
                child: Text('Fraction → Decimal'),
              ),
            ],
            onChanged: (value) => setState(() => _mode = value ?? 'toFraction'),
          ),
          const SizedBox(height: 12),
          if (_mode == 'toFraction') ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _decimalController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontFamily: 'monospace'),
                    decoration: const InputDecoration(
                      labelText: 'Decimal',
                      hintText: '0.75',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _maxDenominatorController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontFamily: 'monospace'),
                    decoration: const InputDecoration(
                      labelText: 'Max denominator',
                      helperText: '1–1,000,000.',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ] else
            TextField(
              controller: _fractionController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Fraction',
                hintText: '3/4',
                helperText: 'Use numerator/denominator or a whole number.',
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
                          _mode == 'toFraction'
                              ? 'Converted fraction'
                              : 'Converted decimal',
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
          ToolStatusBar(
            info: [
              _mode == 'toFraction'
                  ? 'Decimal → Fraction'
                  : 'Fraction → Decimal',
              '${output.length} char(s)',
            ],
          ),
        ],
      ),
    );
  }
}
