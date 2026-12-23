import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _bifidKeywordLetters(String keyword) {
  if (keyword.length > 200) {
    throw ArgumentError('Keyword must be at most 200 characters.');
  }
  final normalized = keyword.toUpperCase();
  final buffer = StringBuffer();
  final seen = <String>{};
  for (final rune in normalized.runes) {
    final char = String.fromCharCode(rune);
    if (char.codeUnitAt(0) < 65 || char.codeUnitAt(0) > 90) {
      if (char.trim().isEmpty) continue;
      throw const FormatException('Keyword may contain letters A–Z only.');
    }
    final mapped = char == 'J' ? 'I' : char;
    if (seen.add(mapped)) buffer.write(mapped);
  }
  return buffer.toString();
}

List<String> _bifidSquare(String keyword) {
  final letters = _bifidKeywordLetters(keyword);
  final square = <String>[];
  final seen = <String>{};
  for (final char in letters.split('')) {
    if (seen.add(char)) square.add(char);
  }
  for (var code = 65; code <= 90; code++) {
    final char = String.fromCharCode(code);
    if (char == 'J') continue;
    if (seen.add(char)) square.add(char);
  }
  return square;
}

String _transformBifid(
  String input, {
  required String keyword,
  required int period,
  required bool decode,
}) {
  if (input.length > 100000) {
    throw ArgumentError('Bifid input must be at most 100000 characters.');
  }
  if (period < 1 || period > 100) {
    throw ArgumentError('Period must be between 1 and 100.');
  }
  final square = _bifidSquare(keyword);
  final coords = <String, (int, int)>{};
  for (var index = 0; index < square.length; index++) {
    coords[square[index]] = (index ~/ 5 + 1, index % 5 + 1);
  }
  String letterAt(int row, int col) => square[(row - 1) * 5 + (col - 1)];
  final output = StringBuffer();
  final block = <String>[];

  void flush() {
    if (block.isEmpty) return;
    final lower = block.first == block.first.toLowerCase();
    if (!decode) {
      final rows = <int>[];
      final cols = <int>[];
      for (final char in block) {
        final upper = char.toUpperCase() == 'J' ? 'I' : char.toUpperCase();
        final pair = coords[upper]!;
        rows.add(pair.$1);
        cols.add(pair.$2);
      }
      final digits = <int>[...rows, ...cols];
      final buffer = StringBuffer();
      for (var i = 0; i < digits.length; i += 2) {
        buffer.write(letterAt(digits[i], digits[i + 1]));
      }
      final text = buffer.toString();
      output.write(lower ? text.toLowerCase() : text);
    } else {
      final flattened = <int>[];
      for (final char in block) {
        final upper = char.toUpperCase() == 'J' ? 'I' : char.toUpperCase();
        final pair = coords[upper]!;
        flattened.add(pair.$1);
        flattened.add(pair.$2);
      }
      final count = block.length;
      final buffer = StringBuffer();
      for (var i = 0; i < count; i++) {
        buffer.write(letterAt(flattened[i], flattened[count + i]));
      }
      final text = buffer.toString();
      output.write(lower ? text.toLowerCase() : text);
    }
    block.clear();
  }

  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    final isLetter =
        (char.codeUnitAt(0) >= 65 && char.codeUnitAt(0) <= 90) ||
        (char.codeUnitAt(0) >= 97 && char.codeUnitAt(0) <= 122);
    if (isLetter) {
      block.add(char);
      if (block.length == period) flush();
    } else {
      flush();
      output.write(char);
    }
  }
  flush();
  return output.toString();
}

/// Encrypts text with the Bifid cipher using a 5x5 Polybius square.
String encodeBifidText(String input, {String keyword = '', int period = 5}) =>
    _transformBifid(input, keyword: keyword, period: period, decode: false);

/// Decrypts Bifid ciphertext back to plaintext.
String decodeBifidText(String input, {String keyword = '', int period = 5}) =>
    _transformBifid(input, keyword: keyword, period: period, decode: true);

class BifidScreen extends StatefulWidget {
  const BifidScreen({super.key});

  @override
  State<BifidScreen> createState() => _BifidScreenState();
}

class _BifidScreenState extends State<BifidScreen> {
  final _inputController = TextEditingController(text: 'HELLO WORLD');
  final _keywordController = TextEditingController();
  final _periodController = TextEditingController(text: '5');
  bool _encode = true;

  @override
  void dispose() {
    _inputController.dispose();
    _keywordController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  void _setMode(bool encode) {
    setState(() {
      _encode = encode;
      _inputController.text = encode ? 'HELLO WORLD' : 'FNNVD XSBRD';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final period = int.tryParse(_periodController.text.trim());
    String? output;
    String? error;
    if (period == null) {
      error = 'Period must be a whole number.';
    } else {
      try {
        output = _encode
            ? encodeBifidText(
                _inputController.text,
                keyword: _keywordController.text,
                period: period,
              )
            : decodeBifidText(
                _inputController.text,
                keyword: _keywordController.text,
                period: period,
              );
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Bifid Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt or decrypt text with the Bifid fractionating cipher using '
            'a 5x5 Polybius square (I/J share a cell) and a configurable period.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Encode')),
              ButtonSegment(value: false, label: Text('Decode')),
            ],
            selected: {_encode},
            onSelectionChanged: (selection) => _setMode(selection.first),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _keywordController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Keyword (optional)',
                    helperText: 'Builds a keyed square; letters only.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _periodController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Period',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _encode ? 'Text input' : 'Ciphertext input',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          if (error != null) ...[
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
                          _encode ? 'Bifid output' : 'Decoded text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output ?? '',
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 4,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
