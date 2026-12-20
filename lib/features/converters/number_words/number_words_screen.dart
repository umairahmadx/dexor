import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _ones = <String>[
  'zero',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine',
  'ten',
  'eleven',
  'twelve',
  'thirteen',
  'fourteen',
  'fifteen',
  'sixteen',
  'seventeen',
  'eighteen',
  'nineteen',
];

const _tens = <String>[
  '',
  '',
  'twenty',
  'thirty',
  'forty',
  'fifty',
  'sixty',
  'seventy',
  'eighty',
  'ninety',
];

const _scales = <String>[
  '',
  'thousand',
  'million',
  'billion',
  'trillion',
  'quadrillion',
];

const _maxNumber = 999999999999999999;

String _underThousandToWords(int value) {
  if (value == 0) return '';
  if (value < 20) return _ones[value];
  if (value < 100) {
    final tens = value ~/ 10;
    final remainder = value % 10;
    return remainder == 0 ? _tens[tens] : '${_tens[tens]}-${_ones[remainder]}';
  }
  final hundreds = value ~/ 100;
  final remainder = value % 100;
  final hundredsWords = '${_ones[hundreds]} hundred';
  return remainder == 0
      ? hundredsWords
      : '$hundredsWords ${_underThousandToWords(remainder)}';
}

/// Converts an integer into English words (supports up to 999 quadrillion).
String numberToWords(int number) {
  if (number == 0) return 'zero';
  if (number < 0) return 'negative ${numberToWords(-number)}';
  if (number > _maxNumber) {
    throw RangeError.range(number, -_maxNumber, _maxNumber, 'number');
  }
  final groups = <int>[];
  var remaining = number;
  while (remaining > 0) {
    groups.add(remaining % 1000);
    remaining ~/= 1000;
  }
  final parts = <String>[];
  for (var index = groups.length - 1; index >= 0; index--) {
    final group = groups[index];
    if (group == 0) continue;
    final words = _underThousandToWords(group);
    parts.add(index == 0 ? words : '$words ${_scales[index]}');
  }
  return parts.join(' ');
}

class NumberWordsScreen extends StatefulWidget {
  const NumberWordsScreen({super.key});

  @override
  State<NumberWordsScreen> createState() => _NumberWordsScreenState();
}

class _NumberWordsScreenState extends State<NumberWordsScreen> {
  final _controller = TextEditingController(text: '12345');
  String _output = '';
  String _error = '';

  @override
  void initState() {
    super.initState();
    _convert();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _convert() {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    final clean = raw
        .replaceAll(',', '')
        .replaceAll('_', '')
        .replaceAll(' ', '');
    final parsed = int.tryParse(clean);
    if (parsed == null) {
      setState(() {
        _output = '';
        _error = 'Enter a whole number.';
      });
      return;
    }
    try {
      final words = numberToWords(parsed);
      setState(() {
        _output = words;
        _error = '';
      });
    } on RangeError {
      setState(() {
        _output = '';
        _error =
            'Number must be between -999,999,999,999,999,999 and 999,999,999,999,999,999.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Number to Words Converter'),
        actions: [
          if (_output.isNotEmpty)
            CopyButton(text: _output, label: 'Copy words'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _controller,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _convert(),
                    decoration: const InputDecoration(
                      labelText: 'Number',
                      hintText: '12345',
                      helperText:
                          'Whole numbers up to 18 digits. Commas are ignored.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.red,
                        ),
                      ),
                    ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Words',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            _output.isEmpty
                                ? 'Enter a number to convert.'
                                : _output,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              if (_error.isNotEmpty) 'Invalid number',
              if (_output.isNotEmpty) '${_output.split(' ').length} words',
              '${_controller.text.trim().length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
