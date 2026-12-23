import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _trifidAlphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ+';

List<String> _buildTrifidCube(String keyword) {
  final normalized = keyword.trim().toUpperCase();
  if (normalized.length > 200) {
    throw ArgumentError('Keyword must be at most 200 characters.');
  }
  for (final char in normalized.split('')) {
    if (!_trifidAlphabet.contains(char)) {
      throw FormatException('Keyword may contain letters A–Z and + only.');
    }
  }
  final seen = <String>{};
  final cube = <String>[];
  for (final char in normalized.split('')) {
    if (seen.add(char)) cube.add(char);
  }
  for (final char in _trifidAlphabet.split('')) {
    if (seen.add(char)) cube.add(char);
  }
  return cube;
}

String _validateTrifidKey(String key) {
  final normalized = key.trim().toUpperCase();
  if (normalized.length > 200) {
    throw ArgumentError('Keyword must be at most 200 characters.');
  }
  if (normalized.isNotEmpty && !RegExp(r'^[A-Z+]+$').hasMatch(normalized)) {
    throw const FormatException('Keyword may contain letters A–Z and + only.');
  }
  return normalized;
}

/// Encrypts or decrypts text with the Trifid cipher using a 3×3×3 cube.
String transformTrifid(
  String input, {
  String keyword = '',
  int period = 0,
  bool decode = false,
}) {
  if (input.length > 100000) {
    throw ArgumentError('Trifid input must be at most 100000 characters.');
  }
  if (period < 0 || period > 10000) {
    throw ArgumentError('Period must be between 0 and 10000.');
  }
  final cube = _buildTrifidCube(_validateTrifidKey(keyword));
  final indexByChar = <String, int>{
    for (var index = 0; index < cube.length; index++) cube[index]: index,
  };
  String charAt(int row, int column, int layer) =>
      cube[row * 9 + column * 3 + layer];
  String encodeBlock(List<String> letters) {
    final rows = <int>[];
    final columns = <int>[];
    final layers = <int>[];
    for (final letter in letters) {
      final index = indexByChar[letter]!;
      rows.add(index ~/ 9);
      columns.add((index % 9) ~/ 3);
      layers.add(index % 3);
    }
    final stream = [...rows, ...columns, ...layers];
    final output = StringBuffer();
    for (var index = 0; index < stream.length; index += 3) {
      output.write(charAt(stream[index], stream[index + 1], stream[index + 2]));
    }
    return output.toString();
  }

  String decodeBlock(List<String> letters) {
    final stream = <int>[];
    for (final letter in letters) {
      final index = indexByChar[letter]!;
      stream
        ..add(index ~/ 9)
        ..add((index % 9) ~/ 3)
        ..add(index % 3);
    }
    final length = letters.length;
    final output = StringBuffer();
    for (var index = 0; index < length; index++) {
      output.write(
        charAt(
          stream[index],
          stream[length + index],
          stream[2 * length + index],
        ),
      );
    }
    return output.toString();
  }

  List<String> letters;
  if (decode) {
    final cleaned = input.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (cleaned.isEmpty) return '';
    for (final char in cleaned.split('')) {
      if (!_trifidAlphabet.contains(char)) {
        throw const FormatException(
          'Trifid ciphertext may contain only A–Z and +.',
        );
      }
    }
    letters = cleaned.split('');
  } else {
    letters = <String>[];
    for (final rune in input.toUpperCase().runes) {
      final char = String.fromCharCode(rune);
      if (_trifidAlphabet.contains(char)) letters.add(char);
    }
    if (letters.isEmpty) return '';
  }
  final blockSize = period == 0 ? letters.length : period;
  final output = StringBuffer();
  for (var start = 0; start < letters.length; start += blockSize) {
    final end = start + blockSize > letters.length
        ? letters.length
        : start + blockSize;
    final block = letters.sublist(start, end);
    output.write(decode ? decodeBlock(block) : encodeBlock(block));
  }
  return output.toString();
}

String encodeTrifidText(String input, {String keyword = '', int period = 0}) =>
    transformTrifid(input, keyword: keyword, period: period);

String decodeTrifidText(String input, {String keyword = '', int period = 0}) =>
    transformTrifid(input, keyword: keyword, period: period, decode: true);

class TrifidCipherScreen extends StatefulWidget {
  const TrifidCipherScreen({super.key});

  @override
  State<TrifidCipherScreen> createState() => _TrifidCipherScreenState();
}

class _TrifidCipherScreenState extends State<TrifidCipherScreen> {
  final _inputController = TextEditingController(text: 'FLEE AT ONCE');
  final _keywordController = TextEditingController(text: 'FELIX');
  final _periodController = TextEditingController(text: '0');
  bool _encode = true;

  @override
  void dispose() {
    _inputController.dispose();
    _keywordController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    final period = int.tryParse(_periodController.text.trim());
    if (period == null) {
      error = 'Period must be a whole number.';
    } else {
      try {
        output = transformTrifid(
          _inputController.text,
          keyword: _keywordController.text,
          period: period,
          decode: !_encode,
        );
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Trifid Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt or decrypt text with the Trifid cipher using a keyed '
            '3×3×3 cube and optional block period.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Encode')),
              ButtonSegment(value: false, label: Text('Decode')),
            ],
            selected: {_encode},
            onSelectionChanged: (selection) =>
                setState(() => _encode = selection.first),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _keywordController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Keyword',
                    helperText: 'Letters A–Z and +',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 120,
                child: TextField(
                  controller: _periodController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Period',
                    helperText: '0 = all',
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
              helperText: _encode
                  ? 'Characters outside A–Z and + are ignored.'
                  : 'Ciphertext uses letters A–Z and +.',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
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
                          _encode ? 'Trifid output' : 'Decoded text',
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
