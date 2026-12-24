import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int _xxteaDelta = 0x9E3779B9;
const int _uint32Mask = 0xFFFFFFFF;

List<int> _keyWordsFromText(String key) {
  final raw = utf8.encode(key);
  if (raw.isEmpty || raw.length > 16) {
    throw ArgumentError('XXTEA key must be 1 to 16 UTF-8 bytes.');
  }
  final keyBytes = List<int>.filled(16, 0);
  keyBytes.setRange(0, raw.length, raw);
  return _bytesToWords(keyBytes);
}

List<int> _bytesToWords(List<int> bytes) {
  final words = List<int>.filled(bytes.length ~/ 4, 0);
  for (var index = 0; index < words.length; index++) {
    final offset = index * 4;
    words[index] =
        (bytes[offset] |
            (bytes[offset + 1] << 8) |
            (bytes[offset + 2] << 16) |
            (bytes[offset + 3] << 24)) &
        _uint32Mask;
  }
  return words;
}

List<int> _wordsToBytes(List<int> words) {
  final bytes = List<int>.filled(words.length * 4, 0);
  for (var index = 0; index < words.length; index++) {
    final word = words[index] & _uint32Mask;
    final offset = index * 4;
    bytes[offset] = word & 0xFF;
    bytes[offset + 1] = (word >> 8) & 0xFF;
    bytes[offset + 2] = (word >> 16) & 0xFF;
    bytes[offset + 3] = (word >> 24) & 0xFF;
  }
  return bytes;
}

int _mx(int sum, int y, int z, int p, int e, List<int> key) {
  final left =
      (((z >> 5) ^ ((y << 2) & _uint32Mask)) +
          ((y >> 3) ^ ((z << 4) & _uint32Mask))) &
      _uint32Mask;
  final right = ((sum ^ y) + (key[(p & 3) ^ e] ^ z)) & _uint32Mask;
  return (left ^ right) & _uint32Mask;
}

/// Encrypts 32-bit little-endian words with XXTEA using four key words.
List<int> xxteaEncryptWords(List<int> words, List<int> keyWords) {
  if (words.length < 2) {
    throw ArgumentError('XXTEA requires at least two 32-bit words.');
  }
  if (keyWords.length != 4) {
    throw ArgumentError('XXTEA key must contain exactly four 32-bit words.');
  }
  final v = [for (final word in words) word & _uint32Mask];
  final k = [for (final word in keyWords) word & _uint32Mask];
  final n = v.length;
  var rounds = 6 + 52 ~/ n;
  var sum = 0;
  var z = v[n - 1];
  while (rounds > 0) {
    sum = (sum + _xxteaDelta) & _uint32Mask;
    final e = (sum >> 2) & 3;
    for (var p = 0; p < n - 1; p++) {
      final y = v[p + 1];
      z = (v[p] + _mx(sum, y, z, p, e, k)) & _uint32Mask;
      v[p] = z;
    }
    final y = v[0];
    z = (v[n - 1] + _mx(sum, y, z, n - 1, e, k)) & _uint32Mask;
    v[n - 1] = z;
    rounds--;
  }
  return v;
}

/// Decrypts 32-bit little-endian words with XXTEA using four key words.
List<int> xxteaDecryptWords(List<int> words, List<int> keyWords) {
  if (words.length < 2) {
    throw ArgumentError('XXTEA requires at least two 32-bit words.');
  }
  if (keyWords.length != 4) {
    throw ArgumentError('XXTEA key must contain exactly four 32-bit words.');
  }
  final v = [for (final word in words) word & _uint32Mask];
  final k = [for (final word in keyWords) word & _uint32Mask];
  final n = v.length;
  var rounds = 6 + 52 ~/ n;
  var sum = (rounds * _xxteaDelta) & _uint32Mask;
  var y = v[0];
  while (rounds > 0) {
    final e = (sum >> 2) & 3;
    for (var p = n - 1; p > 0; p--) {
      final z = v[p - 1];
      y = (v[p] - _mx(sum, y, z, p, e, k)) & _uint32Mask;
      v[p] = y;
    }
    final z = v[n - 1];
    y = (v[0] - _mx(sum, y, z, 0, e, k)) & _uint32Mask;
    v[0] = y;
    sum = (sum - _xxteaDelta) & _uint32Mask;
    rounds--;
  }
  return v;
}

/// Parses whitespace-separated or contiguous hexadecimal bytes.
List<int> parseXxteaHex(String input) {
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

String _toHex(List<int> bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    buffer.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

/// Encrypts UTF-8 bytes with XXTEA and PKCS#7 padding to an 8-byte boundary.
List<int> xxteaEncryptBytes(List<int> data, String key) {
  if (data.length > 1000000) {
    throw ArgumentError('Plaintext must be at most 1000000 bytes.');
  }
  final keyWords = _keyWordsFromText(key);
  final pad = 8 - (data.length % 8);
  final padded = List<int>.of(data)..addAll(List<int>.filled(pad, pad));
  final words = _bytesToWords(padded);
  return _wordsToBytes(xxteaEncryptWords(words, keyWords));
}

/// Decrypts XXTEA ciphertext bytes and removes validated PKCS#7 padding.
List<int> xxteaDecryptBytes(List<int> data, String key) {
  if (data.isEmpty || data.length % 8 != 0) {
    throw const FormatException(
      'XXTEA ciphertext must be a non-empty multiple of 8 bytes.',
    );
  }
  final keyWords = _keyWordsFromText(key);
  final decrypted = _wordsToBytes(
    xxteaDecryptWords(_bytesToWords(data), keyWords),
  );
  final pad = decrypted.last;
  if (pad < 1 || pad > 8 || pad > decrypted.length) {
    throw const FormatException('Invalid XXTEA padding.');
  }
  for (var index = decrypted.length - pad; index < decrypted.length; index++) {
    if (decrypted[index] != pad) {
      throw const FormatException('Invalid XXTEA padding.');
    }
  }
  return decrypted.sublist(0, decrypted.length - pad);
}

/// Encrypts UTF-8 text with XXTEA and returns lowercase hex ciphertext.
String xxteaEncryptText(String plaintext, String key) {
  if (plaintext.length > 500000) {
    throw ArgumentError('Plaintext must be at most 500000 characters.');
  }
  final bytes = xxteaEncryptBytes(utf8.encode(plaintext), key);
  return _toHex(bytes);
}

/// Decrypts hex XXTEA ciphertext and decodes the result as UTF-8 text.
String xxteaDecryptHex(String cipherHex, String key) {
  if (cipherHex.length > 1000000) {
    throw ArgumentError('Hex input must be at most 1000000 characters.');
  }
  final bytes = parseXxteaHex(cipherHex);
  final output = xxteaDecryptBytes(bytes, key);
  try {
    return utf8.decode(output);
  } on FormatException {
    throw const FormatException('Decrypted bytes are not valid UTF-8 text.');
  }
}

class XxteaCipherScreen extends StatefulWidget {
  const XxteaCipherScreen({super.key});

  @override
  State<XxteaCipherScreen> createState() => _XxteaCipherScreenState();
}

class _XxteaCipherScreenState extends State<XxteaCipherScreen> {
  final _inputController = TextEditingController(text: 'Hello, World!');
  final _keyController = TextEditingController(text: '0123456789ABCDEF');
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
        ? xxteaEncryptText(input, _keyController.text)
        : xxteaDecryptHex(input, _keyController.text);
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
      appBar: AppBar(title: const Text('XXTEA Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt UTF-8 text to hexadecimal ciphertext or decrypt hex back '
            'to text with the XXTEA block cipher and a 128-bit key.',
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
              helperText:
                  'UTF-8 text, 1 to 16 bytes; shorter keys are zero-padded.',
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
                    hint: 'XXTEA output will appear here',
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
