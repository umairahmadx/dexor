import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _nihilistAlphabet = 'ABCDEFGHIKLMNOPQRSTUVWXYZ';

List<List<String>> _buildNihilistSquare(String keyword) {
  final normalized = keyword.trim().toUpperCase();
  if (normalized.length > 200) {
    throw ArgumentError('Polybius keyword must be at most 200 characters.');
  }
  final letters = <String>[];
  final seen = <String>{};
  for (final char in normalized.split('')) {
    if (!RegExp(r'^[A-Z]$').hasMatch(char)) {
      throw const FormatException(
        'Polybius keyword may contain letters A–Z only.',
      );
    }
    final mapped = char == 'J' ? 'I' : char;
    if (seen.add(mapped)) letters.add(mapped);
  }
  for (final char in _nihilistAlphabet.split('')) {
    if (seen.add(char)) letters.add(char);
  }
  return [
    for (var row = 0; row < 5; row++) letters.sublist(row * 5, row * 5 + 5),
  ];
}

String _validateAdditiveKey(String key) {
  final normalized = key.trim().toUpperCase();
  if (normalized.isEmpty) {
    throw ArgumentError('Additive key is required.');
  }
  if (normalized.length > 200) {
    throw ArgumentError('Additive key must be at most 200 characters.');
  }
  if (!RegExp(r'^[A-Z]+$').hasMatch(normalized)) {
    throw const FormatException('Additive key may contain letters A–Z only.');
  }
  return normalized;
}

Map<String, int> _buildCoordinateMap(List<List<String>> square) {
  final map = <String, int>{};
  for (var row = 0; row < 5; row++) {
    for (var column = 0; column < 5; column++) {
      map[square[row][column]] = (row + 1) * 10 + (column + 1);
    }
  }
  return map;
}

/// Encrypts or decrypts text with the Nihilist substitution cipher.
String transformNihilist(
  String input, {
  String polybiusKeyword = '',
  String additiveKey = 'KEY',
  bool decode = false,
}) {
  if (input.length > 100000) {
    throw ArgumentError('Nihilist input must be at most 100000 characters.');
  }
  final square = _buildNihilistSquare(polybiusKeyword);
  final coordinates = _buildCoordinateMap(square);
  final key = _validateAdditiveKey(additiveKey);
  final keyNumbers = <int>[
    for (final char in key.split('')) coordinates[char == 'J' ? 'I' : char]!,
  ];
  if (decode) {
    final tokens = input.trim().split(RegExp(r'\s+'));
    if (tokens.isEmpty || (tokens.length == 1 && tokens.first.isEmpty)) {
      return '';
    }
    final output = StringBuffer();
    for (var index = 0; index < tokens.length; index++) {
      final token = tokens[index];
      if (!RegExp(r'^\d{2,3}$').hasMatch(token)) {
        throw FormatException('Invalid Nihilist ciphertext token "$token".');
      }
      final value = int.parse(token);
      final plainValue = value - keyNumbers[index % keyNumbers.length];
      if (plainValue < 11 || plainValue > 55) {
        throw FormatException(
          'Ciphertext token "$token" does not decrypt to a valid Polybius coordinate.',
        );
      }
      final row = plainValue ~/ 10;
      final column = plainValue % 10;
      if (row < 1 || row > 5 || column < 1 || column > 5) {
        throw FormatException(
          'Ciphertext token "$token" decrypts to an invalid coordinate.',
        );
      }
      output.write(square[row - 1][column - 1]);
    }
    return output.toString();
  }
  final numbers = <String>[];
  var keyIndex = 0;
  for (final rune in input.toUpperCase().runes) {
    final char = String.fromCharCode(rune);
    if (!RegExp(r'^[A-Z]$').hasMatch(char)) continue;
    final mapped = char == 'J' ? 'I' : char;
    final plainValue = coordinates[mapped]!;
    final encrypted = plainValue + keyNumbers[keyIndex % keyNumbers.length];
    numbers.add(encrypted.toString());
    keyIndex++;
  }
  return numbers.join(' ');
}

String encodeNihilist(
  String input, {
  String polybiusKeyword = '',
  String additiveKey = 'KEY',
}) => transformNihilist(
  input,
  polybiusKeyword: polybiusKeyword,
  additiveKey: additiveKey,
);

String decodeNihilist(
  String input, {
  String polybiusKeyword = '',
  String additiveKey = 'KEY',
}) => transformNihilist(
  input,
  polybiusKeyword: polybiusKeyword,
  additiveKey: additiveKey,
  decode: true,
);

class NihilistCipherScreen extends StatefulWidget {
  const NihilistCipherScreen({super.key});

  @override
  State<NihilistCipherScreen> createState() => _NihilistCipherScreenState();
}

class _NihilistCipherScreenState extends State<NihilistCipherScreen> {
  final _inputController = TextEditingController(text: 'HELLO');
  final _keywordController = TextEditingController();
  final _additiveController = TextEditingController(text: 'KEY');
  bool _encode = true;

  @override
  void dispose() {
    _inputController.dispose();
    _keywordController.dispose();
    _additiveController.dispose();
    super.dispose();
  }

  void _setMode(bool encode) {
    setState(() {
      _encode = encode;
      _inputController.text = encode ? 'HELLO' : '48 30 85 56 49';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = transformNihilist(
        _inputController.text,
        polybiusKeyword: _keywordController.text,
        additiveKey: _additiveController.text,
        decode: !_encode,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Nihilist Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt or decrypt text with the Nihilist cipher, combining a '
            'keyed Polybius square with additive key coordinates.',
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
                  controller: _keywordController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Polybius keyword',
                    helperText: 'Optional; letters A–Z.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _additiveController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Additive key',
                    helperText: 'Required; letters A–Z.',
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
                  : 'Space-separated numeric coordinates.',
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
                          _encode ? 'Nihilist output' : 'Decoded text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(fontFamily: 'monospace'),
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
