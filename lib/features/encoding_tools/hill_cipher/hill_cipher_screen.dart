import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class HillCipherKey {
  const HillCipherKey({required this.size, required this.values});

  final int size;
  final List<int> values;
}

int _normalizeMod26(int value) => ((value % 26) + 26) % 26;

int _modInverse26(int value) {
  final normalized = _normalizeMod26(value);
  for (var candidate = 1; candidate < 26; candidate++) {
    if ((normalized * candidate) % 26 == 1) return candidate;
  }
  throw ArgumentError('Hill cipher key matrix is not invertible modulo 26.');
}

int _determinant(List<int> matrix, int size) {
  if (size == 2) {
    return matrix[0] * matrix[3] - matrix[1] * matrix[2];
  }
  return matrix[0] * (matrix[4] * matrix[8] - matrix[5] * matrix[7]) -
      matrix[1] * (matrix[3] * matrix[8] - matrix[5] * matrix[6]) +
      matrix[2] * (matrix[3] * matrix[7] - matrix[4] * matrix[6]);
}

List<int> _inverseMatrix(HillCipherKey key) {
  final matrix = key.values;
  final determinant = _normalizeMod26(_determinant(matrix, key.size));
  final inverseDet = _modInverse26(determinant);
  if (key.size == 2) {
    return [
      _normalizeMod26(matrix[3] * inverseDet),
      _normalizeMod26(-matrix[1] * inverseDet),
      _normalizeMod26(-matrix[2] * inverseDet),
      _normalizeMod26(matrix[0] * inverseDet),
    ];
  }
  final cofactors = List<int>.filled(9, 0);
  for (var row = 0; row < 3; row++) {
    for (var column = 0; column < 3; column++) {
      final minor = <int>[];
      for (var r = 0; r < 3; r++) {
        if (r == row) continue;
        for (var c = 0; c < 3; c++) {
          if (c == column) continue;
          minor.add(matrix[r * 3 + c]);
        }
      }
      final minorDet = minor[0] * minor[3] - minor[1] * minor[2];
      final sign = (row + column).isEven ? 1 : -1;
      cofactors[row * 3 + column] = sign * minorDet;
    }
  }
  final adjugate = <int>[];
  for (var row = 0; row < 3; row++) {
    for (var column = 0; column < 3; column++) {
      adjugate.add(cofactors[column * 3 + row]);
    }
  }
  return [for (final value in adjugate) _normalizeMod26(value * inverseDet)];
}

/// Parses a 2x2 (4 values) or 3x3 (9 values) Hill cipher key matrix.
HillCipherKey parseHillKey(String input) {
  final tokens = input
      .trim()
      .split(RegExp(r'[\s,;]+'))
      .where((token) => token.isNotEmpty)
      .toList();
  if (tokens.isEmpty) {
    throw const FormatException(
      'Enter 4 values for a 2x2 key or 9 values for a 3x3 key.',
    );
  }
  final values = <int>[];
  for (final token in tokens) {
    final value = int.tryParse(token);
    if (value == null) {
      throw FormatException('Invalid integer in Hill key: "$token".');
    }
    values.add(_normalizeMod26(value));
  }
  if (values.length != 4 && values.length != 9) {
    throw const FormatException(
      'Hill key must contain 4 values (2x2) or 9 values (3x3).',
    );
  }
  final size = values.length == 4 ? 2 : 3;
  final determinant = _normalizeMod26(_determinant(values, size));
  if (determinant.isEven || determinant == 13) {
    throw ArgumentError('Hill cipher key matrix is not invertible modulo 26.');
  }
  return HillCipherKey(size: size, values: values);
}

String _hillLetters(String input) {
  return input.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
}

List<int> _applyMatrix(List<int> matrix, List<int> vector, int size) {
  final result = <int>[];
  for (var row = 0; row < size; row++) {
    var sum = 0;
    for (var column = 0; column < size; column++) {
      sum += matrix[row * size + column] * vector[column];
    }
    result.add(_normalizeMod26(sum));
  }
  return result;
}

String _hillEncryptLetters(List<int> letters, List<int> matrix, int size) {
  final buffer = StringBuffer();
  for (var offset = 0; offset < letters.length; offset += size) {
    final vector = letters.sublist(offset, offset + size);
    for (final value in _applyMatrix(matrix, vector, size)) {
      buffer.writeCharCode(65 + value);
    }
  }
  return buffer.toString();
}

/// Encrypts letters with the Hill cipher, padding with X when needed.
String hillEncrypt(String plaintext, HillCipherKey key) {
  var letters = [
    for (final code in _hillLetters(plaintext).codeUnits) code - 65,
  ];
  if (letters.isEmpty) return '';
  final padding = (key.size - letters.length % key.size) % key.size;
  if (padding > 0) {
    letters = [...letters, ...List<int>.filled(padding, 23)];
  }
  return _hillEncryptLetters(letters, key.values, key.size);
}

/// Decrypts Hill cipher letters, optionally removing trailing X padding.
String hillDecrypt(
  String ciphertext,
  HillCipherKey key, {
  bool stripPadding = true,
}) {
  final letters = [
    for (final code in _hillLetters(ciphertext).codeUnits) code - 65,
  ];
  if (letters.isEmpty) return '';
  if (letters.length % key.size != 0) {
    throw FormatException(
      'Ciphertext length must be a multiple of the key size '
      '(${key.size} letters per block).',
    );
  }
  final inverse = _inverseMatrix(key);
  var result = _hillEncryptLetters(letters, inverse, key.size);
  if (stripPadding) {
    while (result.endsWith('X')) {
      result = result.substring(0, result.length - 1);
    }
  }
  return result;
}

class HillCipherScreen extends StatefulWidget {
  const HillCipherScreen({super.key});

  @override
  State<HillCipherScreen> createState() => _HillCipherScreenState();
}

class _HillCipherScreenState extends State<HillCipherScreen> {
  final _inputController = TextEditingController(text: 'HELP');
  final _keyController = TextEditingController(text: '3, 3, 2, 5');
  String _mode = 'encrypt';
  bool _stripPadding = true;

  @override
  void dispose() {
    _inputController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      final key = parseHillKey(_keyController.text);
      output = _mode == 'encrypt'
          ? hillEncrypt(_inputController.text, key)
          : hillDecrypt(
              _inputController.text,
              key,
              stripPadding: _stripPadding,
            );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Hill Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt or decrypt uppercase text with a 2x2 or 3x3 Hill cipher '
            'matrix. Letters only; encryption pads with X.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'encrypt', label: Text('Encrypt')),
              ButtonSegment(value: 'decrypt', label: Text('Decrypt')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) =>
                setState(() => _mode = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == 'encrypt' ? 'Plaintext' : 'Ciphertext',
              helperText:
                  'Letters A-Z are processed; other characters ignored.',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _keyController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Key matrix',
              helperText:
                  '4 values for 2x2 (e.g. 3,3,2,5) or 9 values for 3x3.',
              border: OutlineInputBorder(),
            ),
          ),
          if (_mode == 'decrypt')
            CheckboxListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Strip trailing X padding'),
              value: _stripPadding,
              onChanged: (value) =>
                  setState(() => _stripPadding = value ?? true),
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
                          'Cipher output',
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
                    maxLines: 10,
                    hint: 'Hill cipher output will appear here',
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
