import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int _chachaMask = 0xFFFFFFFF;

int _rotl32(int value, int shift) {
  return ((value << shift) | (value >> (32 - shift))) & _chachaMask;
}

int _littleEndian32(List<int> bytes, int offset) {
  return bytes[offset] |
      (bytes[offset + 1] << 8) |
      (bytes[offset + 2] << 16) |
      (bytes[offset + 3] << 24);
}

void _quarterRound(List<int> state, int a, int b, int c, int d) {
  state[a] = (state[a] + state[b]) & _chachaMask;
  state[d] ^= state[a];
  state[d] = _rotl32(state[d], 16);
  state[c] = (state[c] + state[d]) & _chachaMask;
  state[b] ^= state[c];
  state[b] = _rotl32(state[b], 12);
  state[a] = (state[a] + state[b]) & _chachaMask;
  state[d] ^= state[a];
  state[d] = _rotl32(state[d], 8);
  state[c] = (state[c] + state[d]) & _chachaMask;
  state[b] ^= state[c];
  state[b] = _rotl32(state[b], 7);
}

void _validateChaCha20(List<int> key, List<int> nonce, int counter) {
  if (key.length != 32) {
    throw ArgumentError('ChaCha20 key must be exactly 32 bytes.');
  }
  if (nonce.length != 12) {
    throw ArgumentError('ChaCha20 nonce must be exactly 12 bytes.');
  }
  for (final byte in key) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('ChaCha20 key bytes must be between 0 and 255.');
    }
  }
  for (final byte in nonce) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('ChaCha20 nonce bytes must be between 0 and 255.');
    }
  }
  if (counter < 0 || counter > 0xFFFFFFFF) {
    throw ArgumentError('ChaCha20 counter must fit in 32 bits.');
  }
}

List<int> _chacha20BlockValidated(List<int> key, List<int> nonce, int counter) {
  final initial = <int>[
    0x61707865,
    0x3320646E,
    0x79622D32,
    0x6B206574,
    _littleEndian32(key, 0),
    _littleEndian32(key, 4),
    _littleEndian32(key, 8),
    _littleEndian32(key, 12),
    _littleEndian32(key, 16),
    _littleEndian32(key, 20),
    _littleEndian32(key, 24),
    _littleEndian32(key, 28),
    counter & _chachaMask,
    _littleEndian32(nonce, 0),
    _littleEndian32(nonce, 4),
    _littleEndian32(nonce, 8),
  ];
  final working = List<int>.from(initial);
  for (var round = 0; round < 10; round++) {
    _quarterRound(working, 0, 4, 8, 12);
    _quarterRound(working, 1, 5, 9, 13);
    _quarterRound(working, 2, 6, 10, 14);
    _quarterRound(working, 3, 7, 11, 15);
    _quarterRound(working, 0, 5, 10, 15);
    _quarterRound(working, 1, 6, 11, 12);
    _quarterRound(working, 2, 7, 8, 13);
    _quarterRound(working, 3, 4, 9, 14);
  }
  final output = List<int>.filled(64, 0);
  for (var index = 0; index < 16; index++) {
    final word = (working[index] + initial[index]) & _chachaMask;
    output[index * 4] = word & 0xFF;
    output[index * 4 + 1] = (word >> 8) & 0xFF;
    output[index * 4 + 2] = (word >> 16) & 0xFF;
    output[index * 4 + 3] = (word >> 24) & 0xFF;
  }
  return output;
}

/// Generates one 64-byte ChaCha20 keystream block.
List<int> chacha20Block({
  required List<int> key,
  required List<int> nonce,
  int counter = 0,
}) {
  _validateChaCha20(key, nonce, counter);
  return _chacha20BlockValidated(key, nonce, counter);
}

/// XORs [input] with ChaCha20 keystream (encrypt and decrypt are identical).
List<int> chacha20Xor({
  required List<int> key,
  required List<int> nonce,
  required List<int> input,
  int counter = 0,
}) {
  _validateChaCha20(key, nonce, counter);
  if (input.length > 1000000) {
    throw ArgumentError('ChaCha20 input must be at most 1000000 bytes.');
  }
  for (final byte in input) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('ChaCha20 input bytes must be between 0 and 255.');
    }
  }
  if (input.isEmpty) return const [];
  final blocks = (input.length + 63) ~/ 64;
  if (counter > 0xFFFFFFFF - (blocks - 1)) {
    throw ArgumentError('ChaCha20 counter would overflow 32 bits.');
  }
  final output = List<int>.filled(input.length, 0);
  for (var blockIndex = 0; blockIndex < blocks; blockIndex++) {
    final block = _chacha20BlockValidated(key, nonce, counter + blockIndex);
    final offset = blockIndex * 64;
    final chunk = math.min(64, input.length - offset);
    for (var index = 0; index < chunk; index++) {
      output[offset + index] = input[offset + index] ^ block[index];
    }
  }
  return output;
}

/// Parses hex bytes separated by whitespace, colons, hyphens, or commas.
List<int> parseChaCha20Hex(String input, {String label = 'Hex input'}) {
  if (input.length > 2000000) {
    throw ArgumentError('$label must be at most 2000000 characters.');
  }
  var cleaned = input.replaceAll(RegExp(r'[\s,:-]+'), '');
  if (cleaned.startsWith('0x') || cleaned.startsWith('0X')) {
    cleaned = cleaned.substring(2);
  }
  if (cleaned.isEmpty) return const [];
  if (cleaned.length.isOdd || !RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw FormatException(
      '$label must contain complete hexadecimal byte pairs.',
    );
  }
  return <int>[
    for (var index = 0; index < cleaned.length; index += 2)
      int.parse(cleaned.substring(index, index + 2), radix: 16),
  ];
}

String _formatChaCha20Hex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

class ChaCha20Screen extends StatefulWidget {
  const ChaCha20Screen({super.key});

  @override
  State<ChaCha20Screen> createState() => _ChaCha20ScreenState();
}

class _ChaCha20ScreenState extends State<ChaCha20Screen> {
  final _inputController = TextEditingController(text: 'Hello, ChaCha20!');
  final _keyController = TextEditingController(
    text:
        '000102030405060708090a0b0c0d0e0f'
        '101112131415161718191a1b1c1d1e1f',
  );
  final _nonceController = TextEditingController(
    text: '000000000000004a00000000',
  );
  final _counterController = TextEditingController(text: '1');
  bool _encrypt = true;

  @override
  void dispose() {
    _inputController.dispose();
    _keyController.dispose();
    _nonceController.dispose();
    _counterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    try {
      final key = parseChaCha20Hex(_keyController.text, label: 'Key');
      if (key.length != 32) {
        throw const FormatException(
          'Key must be exactly 32 bytes (64 hex characters).',
        );
      }
      final nonce = parseChaCha20Hex(_nonceController.text, label: 'Nonce');
      if (nonce.length != 12) {
        throw const FormatException(
          'Nonce must be exactly 12 bytes (24 hex characters).',
        );
      }
      final counter = int.tryParse(_counterController.text.trim());
      if (counter == null) {
        throw const FormatException('Counter must be an integer.');
      }
      if (_encrypt) {
        final bytes = utf8.encode(_inputController.text);
        final encrypted = chacha20Xor(
          key: key,
          nonce: nonce,
          counter: counter,
          input: bytes,
        );
        output = _formatChaCha20Hex(encrypted);
        details = '${bytes.length} byte(s) -> ${encrypted.length} byte(s)';
      } else {
        final encrypted = parseChaCha20Hex(
          _inputController.text,
          label: 'Ciphertext',
        );
        final decrypted = chacha20Xor(
          key: key,
          nonce: nonce,
          counter: counter,
          input: encrypted,
        );
        output = utf8.decode(decrypted, allowMalformed: true);
        details = '${encrypted.length} byte(s) -> ${decrypted.length} byte(s)';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report =
        'Mode: ${_encrypt ? 'Encrypt' : 'Decrypt'}\n'
        'Output: $output\nDetails: $details';
    return Scaffold(
      appBar: AppBar(title: const Text('ChaCha20 Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt plaintext to hexadecimal ciphertext or decrypt hex back '
            'to text with the ChaCha20 stream cipher using a 32-byte key, '
            '12-byte nonce, and 32-bit counter.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Encrypt')),
              ButtonSegment(value: false, label: Text('Decrypt')),
            ],
            selected: {_encrypt},
            onSelectionChanged: (selection) =>
                setState(() => _encrypt = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _keyController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Key (hex)',
              helperText: '32 bytes, e.g. 64 hex characters.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nonceController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Nonce (hex)',
              helperText: '12 bytes, e.g. 24 hex characters.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _counterController,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Counter',
              helperText: 'Initial 32-bit block counter.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _encrypt ? 'Plaintext' : 'Ciphertext (hex)',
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
                          _encrypt ? 'Ciphertext hex' : 'Decrypted text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(details, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
