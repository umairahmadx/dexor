import 'package:flutter/material.dart';

import '../roman_numerals/roman_numerals_screen.dart'
    show intToRoman, romanToInt;

class RomanCalculationResult {
  const RomanCalculationResult({required this.value, this.roman});

  final int value;
  final String? roman;

  bool get representable => roman != null;
}

List<String> _tokenizeRomanExpression(String input) {
  final normalized = input
      .replaceAll('×', '*')
      .replaceAll('÷', '/')
      .replaceAll('−', '-');
  final tokens = <String>[];
  var index = 0;
  while (index < normalized.length) {
    final char = normalized[index];
    if (RegExp(r'\s').hasMatch(char)) {
      index++;
      continue;
    }
    if ('()+-*/'.contains(char)) {
      tokens.add(char);
      index++;
      continue;
    }
    if (RegExp(r'[0-9]').hasMatch(char)) {
      final start = index;
      while (index < normalized.length &&
          RegExp(r'[0-9]').hasMatch(normalized[index])) {
        index++;
      }
      tokens.add(normalized.substring(start, index));
      continue;
    }
    if (RegExp(r'[IVXLCDMivxlcdm]').hasMatch(char)) {
      final start = index;
      while (index < normalized.length &&
          RegExp(r'[IVXLCDMivxlcdm]').hasMatch(normalized[index])) {
        index++;
      }
      tokens.add(normalized.substring(start, index));
      continue;
    }
    throw FormatException('Unexpected character "$char".');
  }
  return tokens;
}

class _RomanExpressionParser {
  _RomanExpressionParser(this.tokens);

  final List<String> tokens;
  int _position = 0;

  int parse() {
    if (tokens.isEmpty) {
      throw const FormatException('Enter a Roman numeral expression.');
    }
    final value = _parseExpression();
    if (_position < tokens.length) {
      throw FormatException('Unexpected token "${tokens[_position]}".');
    }
    return value;
  }

  bool _match(String token) {
    if (_position < tokens.length && tokens[_position] == token) {
      _position++;
      return true;
    }
    return false;
  }

  int _parseExpression() {
    var value = _parseTerm();
    while (true) {
      if (_match('+')) {
        value += _parseTerm();
      } else if (_match('-')) {
        value -= _parseTerm();
      } else {
        return value;
      }
    }
  }

  int _parseTerm() {
    var value = _parseFactor();
    while (true) {
      if (_match('*')) {
        value *= _parseFactor();
      } else if (_match('/')) {
        final divisor = _parseFactor();
        if (divisor == 0) {
          throw ArgumentError('Division by zero.');
        }
        value = value ~/ divisor;
      } else {
        return value;
      }
    }
  }

  int _parseFactor() {
    if (_match('+')) return _parseFactor();
    if (_match('-')) return -_parseFactor();
    if (_match('(')) {
      final value = _parseExpression();
      if (!_match(')')) {
        throw const FormatException('Missing closing parenthesis.');
      }
      return value;
    }
    if (_position >= tokens.length) {
      throw const FormatException('Expected a number or Roman numeral.');
    }
    final token = tokens[_position++];
    if (RegExp(r'^\d+$').hasMatch(token)) {
      return int.parse(token);
    }
    return romanToInt(token);
  }
}

/// Evaluates an arithmetic expression with Roman numeral and integer operands.
RomanCalculationResult calculateRomanExpression(String input) {
  if (input.length > 10000) {
    throw ArgumentError('Expression must be at most 10000 characters.');
  }
  if (input.trim().isEmpty) {
    throw const FormatException('Enter a Roman numeral expression.');
  }
  final parser = _RomanExpressionParser(_tokenizeRomanExpression(input));
  final value = parser.parse();
  final roman = value >= 1 && value <= 3999 ? intToRoman(value) : null;
  return RomanCalculationResult(value: value, roman: roman);
}

class RomanCalculatorScreen extends StatefulWidget {
  const RomanCalculatorScreen({super.key});

  @override
  State<RomanCalculatorScreen> createState() => _RomanCalculatorScreenState();
}

class _RomanCalculatorScreenState extends State<RomanCalculatorScreen> {
  final _controller = TextEditingController(text: 'XIV + IX');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    RomanCalculationResult? result;
    var error = '';
    try {
      result = calculateRomanExpression(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Roman Numeral Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Evaluate arithmetic with Roman numerals and integers using +, -, '
            '*, /, parentheses, and unary signs. Division truncates to integer.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Roman expression',
              helperText: 'Examples: XIV + IX, (X + V) * II, MMXXVI - I',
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
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Result',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (result == null)
                    Text(
                      'Enter an expression to calculate.',
                      style: theme.textTheme.bodySmall,
                    )
                  else ...[
                    SelectableText(
                      result.roman ??
                          'Not representable in standard Roman numerals',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      'Decimal: ${result.value}',
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
