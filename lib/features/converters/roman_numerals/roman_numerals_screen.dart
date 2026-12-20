import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _romanValues = <int>[
  1000,
  900,
  500,
  400,
  100,
  90,
  50,
  40,
  10,
  9,
  5,
  4,
  1,
];
const _romanSymbols = <String>[
  'M',
  'CM',
  'D',
  'CD',
  'C',
  'XC',
  'L',
  'XL',
  'X',
  'IX',
  'V',
  'IV',
  'I',
];
const _romanDigits = <String, int>{
  'I': 1,
  'V': 5,
  'X': 10,
  'L': 50,
  'C': 100,
  'D': 500,
  'M': 1000,
};

/// Converts an integer from 1 to 3999 to canonical uppercase Roman numerals.
String intToRoman(int value) {
  if (value < 1 || value > 3999) {
    throw RangeError.range(value, 1, 3999, 'value');
  }
  var remaining = value;
  final buffer = StringBuffer();
  for (var index = 0; index < _romanValues.length; index++) {
    while (remaining >= _romanValues[index]) {
      buffer.write(_romanSymbols[index]);
      remaining -= _romanValues[index];
    }
  }
  return buffer.toString();
}

/// Parses a canonical Roman numeral (case-insensitive) into an integer.
int romanToInt(String input) {
  final raw = input.trim().toUpperCase();
  if (raw.isEmpty) {
    throw const FormatException('Enter a Roman numeral.');
  }
  if (!RegExp(r'^[IVXLCDM]+$').hasMatch(raw)) {
    throw const FormatException('Roman numerals use only I, V, X, L, C, D, M.');
  }
  if (raw.length > 15) {
    throw const FormatException('Roman numeral is too long.');
  }
  var total = 0;
  var previous = 0;
  for (var index = raw.length - 1; index >= 0; index--) {
    final value = _romanDigits[raw[index]]!;
    if (value < previous) {
      total -= value;
    } else {
      total += value;
      previous = value;
    }
  }
  if (total < 1 || total > 3999) {
    throw FormatException('Roman numeral "$raw" is out of range (1–3999).');
  }
  if (intToRoman(total) != raw) {
    throw FormatException('"$raw" is not a standard Roman numeral.');
  }
  return total;
}

class RomanNumeralsScreen extends StatefulWidget {
  const RomanNumeralsScreen({super.key});

  @override
  State<RomanNumeralsScreen> createState() => _RomanNumeralsScreenState();
}

class _RomanNumeralsScreenState extends State<RomanNumeralsScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _isToRoman = true;

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      if (_isToRoman) {
        final number = int.tryParse(_input.trim());
        if (number == null) {
          throw const FormatException('Enter a whole number from 1 to 3999.');
        }
        setState(() {
          _output = intToRoman(number);
          _error = '';
        });
      } else {
        setState(() {
          _output = romanToInt(_input).toString();
          _error = '';
        });
      }
    } catch (error) {
      setState(() {
        _output = '';
        _error = switch (error) {
          FormatException(:final message) => message,
          RangeError() => 'Number must be between 1 and 3999.',
          _ => 'Error: $error',
        };
      });
    }
  }

  void _swap() {
    setState(() {
      _isToRoman = !_isToRoman;
      if (_output.isNotEmpty && _error.isEmpty) {
        final previous = _input;
        _input = _output;
        _output = previous;
      } else {
        _output = '';
      }
      _error = '';
    });
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Roman Numeral Converter'),
        actions: [
          IconButton(
            tooltip: _isToRoman
                ? 'Switch to Roman to number'
                : 'Switch to number to Roman',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _isToRoman ? 'Number (1–3999)' : 'Roman numeral',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _input,
                        onChanged: (value) {
                          _input = value;
                          _convert();
                        },
                        hint: _isToRoman ? '2024' : 'MMXXIV',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _isToRoman ? 'Roman numeral' : 'Number',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: _isToRoman ? 'MMXXIV' : '2024',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              _isToRoman ? 'To Roman' : 'To number',
              if (_error.isNotEmpty) 'Invalid',
              '${_input.trim().length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
