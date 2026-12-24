import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Applies the symmetric RC4 stream cipher transform to [data] using [key].
List<int> rc4ApplyBytes(List<int> data, List<int> key) {
  if (key.isEmpty || key.length > 256) {
    throw ArgumentError('RC4 key must be 1 to 256 bytes.');
  }
  final state = List<int>.generate(256, (index) => index);
  var j = 0;
  for (var i = 0; i < 256; i++) {
    j = (j + state[i] + key[i % key.length]) & 0xFF;
    final swap = state[i];
    state[i] = state[j];
    state[j] = swap;
  }
  var i = 0;
  j = 0;
  final output = List<int>.filled(data.length, 0);
  for (var offset = 0; offset < data.length; offset++) {
    i = (i + 1) & 0xFF;
    j = (j + state[i]) & 0xFF;
    final swap = state[i];
    state[i] = state[j];
    state[j] = swap;
    final keyByte = state[(state[i] + state[j]) & 0xFF];
    output[offset] = data[offset] ^ keyByte;
  }
  return output;
}

/// Parses whitespace-separated or contiguous hexadecimal bytes.
List<int> parseRc4HexInput(String input) {
  final cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) return const [];
  if (cleaned.length.isOdd) {
    throw const FormatException(
      'Hex input must contain an even number of digits.',
    );
  }
  if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException(
      'Hex input contains non-hexadecimal characters.',
    );
  }
  final bytes = List<int>.filled(cleaned.length ~/ 2, 0);
  for (var index = 0; index < bytes.length; index++) {
    bytes[index] = int.parse(
      cleaned.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
  }
  return bytes;
}

String _rc4Hex(List<int> bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    buffer.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

/// Encrypts UTF-8 [plaintext] with RC4 and returns lowercase hex ciphertext.
String rc4EncryptText(String plaintext, String key) {
  if (plaintext.length > 500000) {
    throw ArgumentError('Plaintext must be at most 500000 characters.');
  }
  final output = rc4ApplyBytes(utf8.encode(plaintext), utf8.encode(key));
  return _rc4Hex(output);
}

/// Decrypts hex [cipherHex] with RC4 and decodes the result as UTF-8 text.
String rc4DecryptHex(String cipherHex, String key) {
  if (cipherHex.length > 1000000) {
    throw ArgumentError('Hex input must be at most 1000000 characters.');
  }
  final bytes = parseRc4HexInput(cipherHex);
  final output = rc4ApplyBytes(bytes, utf8.encode(key));
  try {
    return utf8.decode(output);
  } on FormatException {
    throw const FormatException('Decrypted bytes are not valid UTF-8 text.');
  }
}

class Rc4CipherScreen extends StatefulWidget {
  const Rc4CipherScreen({super.key});

  @override
  State<Rc4CipherScreen> createState() => _Rc4CipherScreenState();
}

class _Rc4CipherScreenState extends State<Rc4CipherScreen> {
  final _inputController = TextEditingController(text: 'Plaintext');
  final _keyController = TextEditingController(text: 'Key');
  String _mode = 'encrypt';

  @override
  void dispose() {
    _inputController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  String _compute() {
    final input = _inputController.text;
    if (input.isEmpty) return '';
    return _mode == 'encrypt'
        ? rc4EncryptText(input, _keyController.text)
        : rc4DecryptHex(input, _keyController.text);
  }

  void _switchMode(String mode) {
    if (mode == _mode) return;
    String? previousOutput;
    try {
      previousOutput = _compute();
    } catch (_) {
      previousOutput = null;
    }
    setState(() {
      _mode = mode;
      if (previousOutput != null && previousOutput.isNotEmpty) {
        _inputController.text = previousOutput;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = _compute();
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('RC4 Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt text to hexadecimal ciphertext or decrypt hex back to '
            'text with the symmetric RC4 stream cipher.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'encrypt', label: Text('Text → Hex')),
              ButtonSegment(value: 'decrypt', label: Text('Hex → Text')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) => _switchMode(selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == 'encrypt'
                  ? 'Plaintext input'
                  : 'Hex ciphertext',
              helperText: _mode == 'encrypt'
                  ? 'UTF-8 text to encrypt.'
                  : 'Contiguous or whitespace-separated hex bytes.',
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
              labelText: 'Key',
              helperText: 'UTF-8 text, 1 to 256 bytes.',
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
                    hint: 'RC4 output will appear here',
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
