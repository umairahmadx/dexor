import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _adfgxLabels = ['A', 'D', 'F', 'G', 'X'];
const _adfgxAlphabet = 'ABCDEFGHIKLMNOPQRSTUVWXYZ';

List<List<String>> _buildAdfgxSquare(String keyword) {
  if (keyword.length > 200) {
    throw ArgumentError('Square keyword must be at most 200 characters.');
  }
  final normalized = keyword.trim().toUpperCase();
  if (normalized.isNotEmpty && !RegExp(r'^[A-Z]+$').hasMatch(normalized)) {
    throw const FormatException(
      'Square keyword must contain letters A–Z only.',
    );
  }
  final letters = <String>[];
  final seen = <String>{};
  for (final rune in normalized.runes) {
    final char = String.fromCharCode(rune);
    final mapped = char == 'J' ? 'I' : char;
    if (seen.add(mapped)) letters.add(mapped);
  }
  for (final char in _adfgxAlphabet.split('')) {
    if (seen.add(char)) letters.add(char);
  }
  return [
    for (var row = 0; row < 5; row++) letters.sublist(row * 5, row * 5 + 5),
  ];
}

List<int> _sortedKeyOrder(String key) {
  final indices = List<int>.generate(key.length, (index) => index);
  indices.sort((a, b) {
    final comparison = key[a].compareTo(key[b]);
    return comparison != 0 ? comparison : a.compareTo(b);
  });
  return indices;
}

String _transpose(String stream, String key) {
  final columns = List.generate(key.length, (_) => StringBuffer());
  for (var index = 0; index < stream.length; index++) {
    columns[index % key.length].write(stream[index]);
  }
  final output = StringBuffer();
  for (final columnIndex in _sortedKeyOrder(key)) {
    output.write(columns[columnIndex]);
  }
  return output.toString();
}

String _untranspose(String ciphertext, String key) {
  final keyLength = key.length;
  final baseLength = ciphertext.length ~/ keyLength;
  final remainder = ciphertext.length % keyLength;
  final lengths = <int>[
    for (var column = 0; column < keyLength; column++)
      baseLength + (column < remainder ? 1 : 0),
  ];
  final columns = List.generate(keyLength, (_) => StringBuffer());
  var offset = 0;
  for (final columnIndex in _sortedKeyOrder(key)) {
    final length = lengths[columnIndex];
    columns[columnIndex].write(ciphertext.substring(offset, offset + length));
    offset += length;
  }
  final ordered = [for (final column in columns) column.toString()];
  final output = StringBuffer();
  final maxLength = lengths.fold<int>(
    0,
    (largest, value) => value > largest ? value : largest,
  );
  for (var row = 0; row < maxLength; row++) {
    for (var column = 0; column < keyLength; column++) {
      if (row < lengths[column]) output.write(ordered[column][row]);
    }
  }
  return output.toString();
}

String _validateAdfgxKey(String value, String label, {bool required = false}) {
  final trimmed = value.trim();
  if (required && trimmed.isEmpty) {
    throw ArgumentError('$label is required.');
  }
  if (trimmed.length > 200) {
    throw ArgumentError('$label must be at most 200 characters.');
  }
  if (trimmed.isNotEmpty && !RegExp(r'^[A-Za-z]+$').hasMatch(trimmed)) {
    throw FormatException('$label must contain letters A–Z only.');
  }
  return trimmed.toUpperCase();
}

/// Encrypts or decrypts text with the ADFGX fractionating cipher.
String transformAdfgx(
  String input, {
  String squareKeyword = '',
  String transpositionKey = 'KEY',
  bool decode = false,
}) {
  if (input.length > 100000) {
    throw ArgumentError('ADFGX input must be at most 100000 characters.');
  }
  final square = _buildAdfgxSquare(
    _validateAdfgxKey(squareKeyword, 'Square keyword'),
  );
  final key = _validateAdfgxKey(
    transpositionKey,
    'Transposition key',
    required: true,
  );
  final coordinateByLetter = <String, String>{};
  final letterByCoordinate = <String, String>{};
  for (var row = 0; row < 5; row++) {
    for (var column = 0; column < 5; column++) {
      final letter = square[row][column];
      final coordinate = '${_adfgxLabels[row]}${_adfgxLabels[column]}';
      coordinateByLetter[letter] = coordinate;
      letterByCoordinate[coordinate] = letter;
    }
  }
  if (!decode) {
    final stream = StringBuffer();
    for (final rune in input.toUpperCase().runes) {
      final char = String.fromCharCode(rune);
      if (char.codeUnitAt(0) < 65 || char.codeUnitAt(0) > 90) continue;
      final mapped = char == 'J' ? 'I' : char;
      stream.write(coordinateByLetter[mapped]!);
    }
    final plainCoordinates = stream.toString();
    if (plainCoordinates.isEmpty) return '';
    return _transpose(plainCoordinates, key);
  }
  final cleaned = input.toUpperCase().replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) return '';
  if (!RegExp(r'^[ADFGX]+$').hasMatch(cleaned)) {
    throw const FormatException(
      'ADFGX ciphertext may contain only A, D, F, G, X.',
    );
  }
  if (cleaned.length.isOdd) {
    throw const FormatException('ADFGX ciphertext must have an even length.');
  }
  final coordinates = _untranspose(cleaned, key);
  final output = StringBuffer();
  for (var index = 0; index < coordinates.length; index += 2) {
    final pair = coordinates.substring(index, index + 2);
    output.write(letterByCoordinate[pair]!);
  }
  return output.toString();
}

String encodeAdfgxText(
  String input, {
  String squareKeyword = '',
  String transpositionKey = 'KEY',
}) => transformAdfgx(
  input,
  squareKeyword: squareKeyword,
  transpositionKey: transpositionKey,
);

String decodeAdfgxText(
  String input, {
  String squareKeyword = '',
  String transpositionKey = 'KEY',
}) => transformAdfgx(
  input,
  squareKeyword: squareKeyword,
  transpositionKey: transpositionKey,
  decode: true,
);

class AdfgxScreen extends StatefulWidget {
  const AdfgxScreen({super.key});

  @override
  State<AdfgxScreen> createState() => _AdfgxScreenState();
}

class _AdfgxScreenState extends State<AdfgxScreen> {
  final _inputController = TextEditingController(text: 'HELLO');
  final _squareKeywordController = TextEditingController();
  final _transpositionController = TextEditingController(text: 'KEY');
  bool _encode = true;

  @override
  void dispose() {
    _inputController.dispose();
    _squareKeywordController.dispose();
    _transpositionController.dispose();
    super.dispose();
  }

  void _setMode(bool encode) {
    setState(() {
      _encode = encode;
      _inputController.text = encode ? 'HELLO' : 'FFADXFGAAF';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = transformAdfgx(
        _inputController.text,
        squareKeyword: _squareKeywordController.text,
        transpositionKey: _transpositionController.text,
        decode: !_encode,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('ADFGX Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt or decrypt text with the ADFGX fractionating cipher using '
            'a keyed 5x5 square and columnar transposition key.',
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
                child: TextField(
                  controller: _squareKeywordController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Square keyword',
                    helperText: 'Optional; letters only.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _transpositionController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Transposition key',
                    helperText: 'Required; letters only.',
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
                  ? 'Non-letters are ignored; J is mapped to I.'
                  : 'Uppercase letters A, D, F, G, and X only.',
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
                          _encode ? 'ADFGX output' : 'Decoded text',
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
