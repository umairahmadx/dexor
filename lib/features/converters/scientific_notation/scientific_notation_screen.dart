import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class ScientificNotationResult {
  const ScientificNotationResult({
    required this.decimal,
    required this.scientific,
    required this.engineering,
    required this.eNotation,
    required this.mantissa,
    required this.exponent,
  });

  final String decimal;
  final String scientific;
  final String engineering;
  final String eNotation;
  final String mantissa;
  final int exponent;
}

/// Converts a decimal or scientific-notation number into common notation forms.
ScientificNotationResult convertScientificNotation(String input) {
  final compact = input.trim().replaceAll(RegExp(r'\s+'), '');
  if (compact.isEmpty) {
    throw const FormatException('Enter a number to convert.');
  }
  if (compact.length > 2000) {
    throw const FormatException('Input is too long (max 2000 characters).');
  }
  final match = RegExp(
    r'^([+-]?)(\d[\d,_]*(?:\.\d*)?|\.\d[\d,_]*)(?:[eE]([+-]?\d+)|[xX*×]10\^([+-]?\d+))?$',
  ).firstMatch(compact);
  if (match == null) {
    throw const FormatException(
      'Enter a valid decimal or scientific number, such as 1.23e4 or 1.23 × 10^4.',
    );
  }
  final negativeSign = match.group(1) == '-';
  final mantissaRaw = match.group(2)!;
  final exponentRaw = match.group(3) ?? match.group(4);
  var explicitExponent = 0;
  if (exponentRaw != null) {
    final parsed = int.tryParse(exponentRaw);
    if (parsed == null) {
      throw const FormatException('Exponent is not a valid integer.');
    }
    if (parsed.abs() > 1000) {
      throw const FormatException('Exponent must be between -1000 and 1000.');
    }
    explicitExponent = parsed;
  }
  final cleaned = mantissaRaw.replaceAll(',', '').replaceAll('_', '');
  final dot = cleaned.indexOf('.');
  final intPart = dot < 0 ? cleaned : cleaned.substring(0, dot);
  final fracPart = dot < 0 ? '' : cleaned.substring(dot + 1);
  final digits = '$intPart$fracPart';
  if (digits.isEmpty || !RegExp(r'^\d+$').hasMatch(digits)) {
    throw const FormatException('Enter a valid number.');
  }
  if (digits.length > 1000) {
    throw const FormatException('Number has too many digits (max 1000).');
  }
  if (RegExp(r'^0+$').hasMatch(digits)) {
    return const ScientificNotationResult(
      decimal: '0',
      scientific: '0 × 10^0',
      engineering: '0 × 10^0',
      eNotation: '0e0',
      mantissa: '0',
      exponent: 0,
    );
  }
  final withoutLeading = digits.replaceFirst(RegExp(r'^0+'), '');
  final trailingZeros =
      withoutLeading.length -
      withoutLeading.replaceFirst(RegExp(r'0+$'), '').length;
  final sig = withoutLeading.substring(
    0,
    withoutLeading.length - trailingZeros,
  );
  final sciExp =
      explicitExponent - fracPart.length + trailingZeros + sig.length - 1;
  final sign = negativeSign ? '-' : '';
  final mantissa = sig.length == 1 ? sig : '${sig[0]}.${sig.substring(1)}';
  final signedMantissa = '$sign$mantissa';
  final scientific = '$signedMantissa × 10^$sciExp';
  final eNotation = '${signedMantissa}e$sciExp';

  final engExp = ((sciExp / 3).floor()) * 3;
  final integerDigits = sciExp - engExp + 1;
  String coeff;
  if (sig.length <= integerDigits) {
    coeff = sig.padRight(integerDigits, '0');
  } else {
    coeff =
        '${sig.substring(0, integerDigits)}.${sig.substring(integerDigits)}';
  }
  final engineering = '$sign$coeff × 10^$engExp';

  final pointPos = sciExp + 1;
  String decimalBody;
  if (pointPos <= 0) {
    decimalBody = '0.${List.filled(-pointPos, '0').join()}$sig';
  } else if (pointPos >= sig.length) {
    decimalBody = '$sig${List.filled(pointPos - sig.length, '0').join()}';
  } else {
    decimalBody = '${sig.substring(0, pointPos)}.${sig.substring(pointPos)}';
  }
  return ScientificNotationResult(
    decimal: '$sign$decimalBody',
    scientific: scientific,
    engineering: engineering,
    eNotation: eNotation,
    mantissa: signedMantissa,
    exponent: sciExp,
  );
}

class ScientificNotationScreen extends StatefulWidget {
  const ScientificNotationScreen({super.key});

  @override
  State<ScientificNotationScreen> createState() =>
      _ScientificNotationScreenState();
}

class _ScientificNotationScreenState extends State<ScientificNotationScreen> {
  final _controller = TextEditingController();
  ScientificNotationResult? _result;
  String _error = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _convert(String value) {
    if (value.trim().isEmpty) {
      setState(() {
        _result = null;
        _error = '';
      });
      return;
    }
    try {
      final result = convertScientificNotation(value);
      setState(() {
        _result = result;
        _error = '';
      });
    } on FormatException catch (error) {
      setState(() {
        _result = null;
        _error = error.message;
      });
    }
  }

  String _report(ScientificNotationResult result) => [
    'Decimal: ${result.decimal}',
    'Scientific notation: ${result.scientific}',
    'Engineering notation: ${result.engineering}',
    'E-notation: ${result.eNotation}',
    'Mantissa: ${result.mantissa}',
    'Exponent: ${result.exponent}',
  ].join('\n');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scientific Notation Converter'),
        actions: [
          if (result != null)
            CopyButton(text: _report(result), label: 'Results'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert between decimal, scientific, engineering, and E-notation '
            'forms. Accepts digits, decimals, exponents, and × 10^n input.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: _convert,
            decoration: const InputDecoration(
              labelText: 'Number input',
              hintText: '1.23e4 or 0.00045 or 6.022 × 10^23',
              helperText: 'Use e/E or × 10^n for scientific input.',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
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
                    _NotationRow(label: 'Decimal', value: result.decimal),
                    _NotationRow(
                      label: 'Scientific notation',
                      value: result.scientific,
                    ),
                    _NotationRow(
                      label: 'Engineering notation',
                      value: result.engineering,
                    ),
                    _NotationRow(label: 'E-notation', value: result.eNotation),
                    _NotationRow(label: 'Mantissa', value: result.mantissa),
                    _NotationRow(
                      label: 'Exponent',
                      value: result.exponent.toString(),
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

class _NotationRow extends StatelessWidget {
  const _NotationRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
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
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
