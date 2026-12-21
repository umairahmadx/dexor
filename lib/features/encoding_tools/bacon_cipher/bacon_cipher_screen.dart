import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum BaconAlphabet { classic24, full26 }

extension BaconAlphabetInfo on BaconAlphabet {
  String get label => switch (this) {
    BaconAlphabet.classic24 => '24-letter (I/J, U/V)',
    BaconAlphabet.full26 => '26-letter',
  };
}

const String _classicAlphabet = 'ABCDEFGHIKLMNOPQRSTUWXYZ';

int _baconIndex(String letter, BaconAlphabet alphabet) {
  final upper = letter.toUpperCase();
  if (alphabet == BaconAlphabet.classic24) {
    final mapped = switch (upper) {
      'J' => 'I',
      'V' => 'U',
      _ => upper,
    };
    return _classicAlphabet.indexOf(mapped);
  }
  final code = upper.codeUnitAt(0);
  if (code < 65 || code > 90) return -1;
  return code - 65;
}

String _baconCode(int index) {
  final buffer = StringBuffer();
  for (var bit = 4; bit >= 0; bit--) {
    buffer.write((index & (1 << bit)) != 0 ? 'b' : 'a');
  }
  return buffer.toString();
}

/// Encodes letters into 5-bit A/B Bacon cipher groups.
String encodeBacon(
  String input, {
  BaconAlphabet alphabet = BaconAlphabet.classic24,
  String separator = ' ',
}) {
  final codes = <String>[];
  for (final rune in input.runes) {
    final letter = String.fromCharCode(rune);
    final index = _baconIndex(letter, alphabet);
    if (index >= 0) codes.add(_baconCode(index));
  }
  return codes.join(separator);
}

/// Decodes 5-bit A/B Bacon cipher groups back into uppercase letters.
String decodeBacon(
  String input, {
  BaconAlphabet alphabet = BaconAlphabet.classic24,
}) {
  final output = StringBuffer();
  var value = 0;
  var bitCount = 0;
  final alphabetSize = alphabet == BaconAlphabet.classic24 ? 24 : 26;
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    if (char.trim().isEmpty) continue;
    final lower = char.toLowerCase();
    if (lower != 'a' && lower != 'b') {
      throw const FormatException(
        'Bacon cipher input must contain only A and B letters.',
      );
    }
    value = (value << 1) | (lower == 'b' ? 1 : 0);
    bitCount++;
    if (bitCount == 5) {
      if (value >= alphabetSize) {
        throw FormatException('Invalid Bacon code "${_baconCode(value)}".');
      }
      output.write(
        alphabet == BaconAlphabet.classic24
            ? _classicAlphabet[value]
            : String.fromCharCode(65 + value),
      );
      value = 0;
      bitCount = 0;
    }
  }
  if (bitCount != 0) {
    throw const FormatException(
      'Bacon cipher input length must be a multiple of 5.',
    );
  }
  return output.toString();
}

class BaconCipherScreen extends StatefulWidget {
  const BaconCipherScreen({super.key});

  @override
  State<BaconCipherScreen> createState() => _BaconCipherScreenState();
}

class _BaconCipherScreenState extends State<BaconCipherScreen> {
  final _inputController = TextEditingController();
  bool _encode = true;
  BaconAlphabet _alphabet = BaconAlphabet.classic24;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text;
    var output = '';
    var error = '';
    if (input.trim().isNotEmpty) {
      try {
        output = _encode
            ? encodeBacon(input, alphabet: _alphabet)
            : decodeBacon(input, alphabet: _alphabet);
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Bacon Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode letters as five-bit A/B groups or decode Bacon cipher text '
            'using the classic 24-letter or extended 26-letter alphabet.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<bool>(
            isExpanded: true,
            initialValue: _encode,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: true, child: Text('Encode')),
              DropdownMenuItem(value: false, child: Text('Decode')),
            ],
            onChanged: (value) => setState(() => _encode = value ?? true),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<BaconAlphabet>(
            isExpanded: true,
            initialValue: _alphabet,
            decoration: const InputDecoration(
              labelText: 'Alphabet',
              border: OutlineInputBorder(),
            ),
            items: BaconAlphabet.values
                .map(
                  (alphabet) => DropdownMenuItem(
                    value: alphabet,
                    child: Text(alphabet.label),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _alphabet = value ?? BaconAlphabet.classic24),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: 'Text input',
              hintText: _encode
                  ? 'Type letters to encode…'
                  : 'Paste A/B groups to decode…',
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
                          'Result',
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
                    minLines: 3,
                    maxLines: 8,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Invalid input'
                  : '${_encode ? 'Encoded' : 'Decoded'} · ${output.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
