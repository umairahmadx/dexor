import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int sm3DigestSize = 32;
const int sm3BlockSize = 64;
const int sm3MaxInputBytes = 1000000;

const List<int> _sm3Iv = [
  0x7380166F,
  0x4914B2B9,
  0x172442D7,
  0xDA8A0600,
  0xA96F30BC,
  0x163138AA,
  0xE38DEE4D,
  0xB0FB0E4E,
];

int _sm3Rotl(int value, int bits) {
  final shift = bits & 31;
  if (shift == 0) return value & 0xFFFFFFFF;
  return ((value << shift) | (value >>> (32 - shift))) & 0xFFFFFFFF;
}

int _sm3P0(int value) =>
    (value ^ _sm3Rotl(value, 9) ^ _sm3Rotl(value, 17)) & 0xFFFFFFFF;

int _sm3P1(int value) =>
    (value ^ _sm3Rotl(value, 15) ^ _sm3Rotl(value, 23)) & 0xFFFFFFFF;

int _sm3Ff(int x, int y, int z, int round) {
  if (round < 16) return (x ^ y ^ z) & 0xFFFFFFFF;
  return ((x & y) | (x & z) | (y & z)) & 0xFFFFFFFF;
}

int _sm3Gg(int x, int y, int z, int round) {
  if (round < 16) return (x ^ y ^ z) & 0xFFFFFFFF;
  return ((x & y) | ((~x & 0xFFFFFFFF) & z)) & 0xFFFFFFFF;
}

List<int> _sm3Pad(List<int> data) {
  final padded = List<int>.from(data);
  padded.add(0x80);
  while (padded.length % sm3BlockSize != 56) {
    padded.add(0);
  }
  final bitLength = data.length * 8;
  for (var shift = 56; shift >= 0; shift -= 8) {
    padded.add((bitLength >>> shift) & 0xFF);
  }
  return padded;
}

/// Computes the 32-byte SM3 digest (GB/T 32905) of [data].
List<int> sm3Digest(List<int> data) {
  if (data.length > sm3MaxInputBytes) {
    throw ArgumentError('SM3 input must be at most $sm3MaxInputBytes bytes.');
  }
  for (final byte in data) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('SM3 input bytes must be between 0 and 255.');
    }
  }
  final padded = _sm3Pad(data);
  final state = List<int>.from(_sm3Iv);
  final words = List<int>.filled(68, 0);
  for (var offset = 0; offset < padded.length; offset += sm3BlockSize) {
    for (var index = 0; index < 16; index++) {
      final base = offset + index * 4;
      words[index] =
          ((padded[base] << 24) |
              (padded[base + 1] << 16) |
              (padded[base + 2] << 8) |
              padded[base + 3]) &
          0xFFFFFFFF;
    }
    for (var index = 16; index < 68; index++) {
      final mixed =
          words[index - 16] ^ words[index - 9] ^ _sm3Rotl(words[index - 3], 15);
      words[index] =
          (_sm3P1(mixed) ^ _sm3Rotl(words[index - 13], 7) ^ words[index - 6]) &
          0xFFFFFFFF;
    }
    var a = state[0];
    var b = state[1];
    var c = state[2];
    var d = state[3];
    var e = state[4];
    var f = state[5];
    var g = state[6];
    var h = state[7];
    for (var round = 0; round < 64; round++) {
      final t = round < 16 ? 0x79CC4519 : 0x7A879D8A;
      final a12 = _sm3Rotl(a, 12);
      final ss1Input = (a12 + e + _sm3Rotl(t, round % 32)) & 0xFFFFFFFF;
      final ss1 = _sm3Rotl(ss1Input, 7);
      final ss2 = (ss1 ^ a12) & 0xFFFFFFFF;
      final w1 = (words[round] ^ words[round + 4]) & 0xFFFFFFFF;
      final tt1 = (_sm3Ff(a, b, c, round) + d + ss2 + w1) & 0xFFFFFFFF;
      final tt2 =
          (_sm3Gg(e, f, g, round) + h + ss1 + words[round]) & 0xFFFFFFFF;
      d = c;
      c = _sm3Rotl(b, 9);
      b = a;
      a = tt1;
      h = g;
      g = _sm3Rotl(f, 19);
      f = e;
      e = _sm3P0(tt2);
    }
    state[0] = (state[0] ^ a) & 0xFFFFFFFF;
    state[1] = (state[1] ^ b) & 0xFFFFFFFF;
    state[2] = (state[2] ^ c) & 0xFFFFFFFF;
    state[3] = (state[3] ^ d) & 0xFFFFFFFF;
    state[4] = (state[4] ^ e) & 0xFFFFFFFF;
    state[5] = (state[5] ^ f) & 0xFFFFFFFF;
    state[6] = (state[6] ^ g) & 0xFFFFFFFF;
    state[7] = (state[7] ^ h) & 0xFFFFFFFF;
  }
  final output = Uint8List(sm3DigestSize);
  for (var index = 0; index < 8; index++) {
    final word = state[index];
    output[index * 4] = (word >>> 24) & 0xFF;
    output[index * 4 + 1] = (word >>> 16) & 0xFF;
    output[index * 4 + 2] = (word >>> 8) & 0xFF;
    output[index * 4 + 3] = word & 0xFF;
  }
  return output;
}

/// Computes HMAC-SM3 with [key] over [data].
List<int> hmacSm3(List<int> key, List<int> data) {
  if (key.length > sm3MaxInputBytes) {
    throw ArgumentError(
      'HMAC-SM3 key must be at most $sm3MaxInputBytes bytes.',
    );
  }
  for (final byte in key) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('HMAC-SM3 key bytes must be between 0 and 255.');
    }
  }
  var normalizedKey = List<int>.from(key);
  if (normalizedKey.length > sm3BlockSize) {
    normalizedKey = sm3Digest(normalizedKey);
  }
  normalizedKey = [
    ...normalizedKey,
    ...List<int>.filled(sm3BlockSize - normalizedKey.length, 0),
  ];
  final innerPad = normalizedKey.map((byte) => byte ^ 0x36).toList();
  final outerPad = normalizedKey.map((byte) => byte ^ 0x5C).toList();
  final innerHash = sm3Digest([...innerPad, ...data]);
  return sm3Digest([...outerPad, ...innerHash]);
}

/// Formats bytes as lowercase hexadecimal text.
String formatSm3Hex(List<int> bytes) =>
    bytes.map((byte) => (byte & 0xFF).toRadixString(16).padLeft(2, '0')).join();

/// Parses hexadecimal bytes, accepting whitespace, colons, and an optional 0x prefix.
List<int> parseSm3Hex(String input, String label) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('0x')) {
    text = text.substring(2);
  }
  text = text.replaceAll(RegExp(r'[\s:_-]'), '');
  if (text.isEmpty) {
    throw FormatException('$label is required.');
  }
  if (text.length.isOdd) {
    throw FormatException('$label must contain an even number of hex digits.');
  }
  if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(text)) {
    throw FormatException('$label is not valid hexadecimal.');
  }
  final bytes = Uint8List(text.length ~/ 2);
  for (var index = 0; index < bytes.length; index++) {
    bytes[index] = int.parse(
      text.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
  }
  return bytes;
}

/// Hashes UTF-8 text and returns the SM3 digest as lowercase hex.
String sm3TextHex(String text) => formatSm3Hex(sm3Digest(utf8.encode(text)));

/// Computes HMAC-SM3 for UTF-8 text and key, returning lowercase hex.
String hmacSm3TextHex(String key, String text) =>
    formatSm3Hex(hmacSm3(utf8.encode(key), utf8.encode(text)));

class Sm3HashScreen extends StatefulWidget {
  const Sm3HashScreen({super.key});

  @override
  State<Sm3HashScreen> createState() => _Sm3HashScreenState();
}

class _Sm3HashScreenState extends State<Sm3HashScreen> {
  final _inputController = TextEditingController(text: 'abc');
  final _keyController = TextEditingController();
  var _hexInput = false;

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
    var inputSize = 0;
    var keySize = 0;
    try {
      if (_inputController.text.length > 500000) {
        throw ArgumentError('Input must be at most 500000 characters.');
      }
      final bytes = _hexInput
          ? parseSm3Hex(_inputController.text, 'Hex input')
          : utf8.encode(_inputController.text);
      inputSize = bytes.length;
      final keyText = _keyController.text;
      if (keyText.isEmpty) {
        output = formatSm3Hex(sm3Digest(bytes));
      } else {
        final keyBytes = utf8.encode(keyText);
        keySize = keyBytes.length;
        output = formatSm3Hex(hmacSm3(keyBytes, bytes));
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final hmacMode = _keyController.text.isNotEmpty;
    final details = error.isEmpty
        ? '${hmacMode ? 'HMAC-SM3' : 'SM3'} · input $inputSize byte(s)'
              '${hmacMode ? ' · key $keySize byte(s)' : ''} · '
              'digest $sm3DigestSize bytes'
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('SM3 Hash')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Hash text or hex bytes with SM3 (GB/T 32905), or compute '
            'HMAC-SM3 with an optional UTF-8 key. Output is 256-bit lowercase '
            'hexadecimal.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(value: false, label: Text('UTF-8 text')),
              ButtonSegment<bool>(value: true, label: Text('Hex bytes')),
            ],
            selected: {_hexInput},
            onSelectionChanged: (selection) {
              setState(() => _hexInput = selection.first);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 3,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: _hexInput ? 'Hex input' : 'Text input',
              helperText: _hexInput
                  ? 'Hexadecimal bytes; spaces and colons are ignored.'
                  : 'UTF-8 text to hash.',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _keyController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'HMAC key (optional)',
              helperText: 'Leave empty for plain SM3; UTF-8 key for HMAC-SM3.',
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
          if (error.isEmpty)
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
                            'SM3 output',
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
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(details, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
