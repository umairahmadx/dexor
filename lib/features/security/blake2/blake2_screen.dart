import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const List<int> _blake2bIv = [
  0x6A09E667F3BCC908,
  0xBB67AE8584CAA73B,
  0x3C6EF372FE94F82B,
  0xA54FF53A5F1D36F1,
  0x510E527FADE682D1,
  0x9B05688C2B3E6C1F,
  0x1F83D9ABFB41BD6B,
  0x5BE0CD19137E2179,
];

const List<List<int>> _blake2bSigma = [
  [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  [14, 10, 4, 8, 9, 15, 13, 6, 1, 12, 0, 2, 11, 7, 5, 3],
  [11, 8, 12, 0, 5, 2, 15, 13, 10, 14, 3, 6, 7, 1, 9, 4],
  [7, 9, 3, 1, 13, 12, 11, 14, 2, 6, 5, 10, 4, 0, 15, 8],
  [9, 0, 5, 7, 2, 4, 10, 15, 14, 1, 11, 12, 6, 8, 3, 13],
  [2, 12, 6, 10, 0, 11, 8, 3, 4, 13, 7, 5, 15, 14, 1, 9],
  [12, 5, 1, 15, 14, 13, 4, 10, 0, 7, 6, 3, 9, 2, 8, 11],
  [13, 11, 7, 14, 12, 1, 3, 9, 5, 0, 15, 4, 8, 6, 2, 10],
  [6, 15, 14, 9, 11, 3, 0, 8, 12, 2, 13, 7, 1, 4, 10, 5],
  [10, 2, 8, 4, 7, 6, 1, 5, 15, 11, 9, 14, 3, 12, 13, 0],
  [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  [14, 10, 4, 8, 9, 15, 13, 6, 1, 12, 0, 2, 11, 7, 5, 3],
];

int _rotr64(int value, int shift) {
  return (value >>> shift) | (value << (64 - shift));
}

int _littleEndian64(Uint8List bytes, int offset) {
  var value = 0;
  for (var index = 0; index < 8; index++) {
    value |= bytes[offset + index] << (8 * index);
  }
  return value;
}

void _blake2bMix(
  List<int> v,
  List<int> m,
  List<int> sigma,
  int index,
  int a,
  int b,
  int c,
  int d,
) {
  v[a] = v[a] + v[b] + m[sigma[2 * index]];
  v[d] = _rotr64(v[d] ^ v[a], 32);
  v[c] = v[c] + v[d];
  v[b] = _rotr64(v[b] ^ v[c], 24);
  v[a] = v[a] + v[b] + m[sigma[2 * index + 1]];
  v[d] = _rotr64(v[d] ^ v[a], 16);
  v[c] = v[c] + v[d];
  v[b] = _rotr64(v[b] ^ v[c], 63);
}

void _blake2bCompress(List<int> h, Uint8List block, int counter, bool isLast) {
  final m = List<int>.generate(
    16,
    (index) => _littleEndian64(block, index * 8),
  );
  final v = List<int>.filled(16, 0);
  for (var index = 0; index < 8; index++) {
    v[index] = h[index];
    v[index + 8] = _blake2bIv[index];
  }
  v[12] ^= counter;
  if (isLast) v[14] ^= -1;
  for (var round = 0; round < 12; round++) {
    final sigma = _blake2bSigma[round];
    _blake2bMix(v, m, sigma, 0, 0, 4, 8, 12);
    _blake2bMix(v, m, sigma, 1, 1, 5, 9, 13);
    _blake2bMix(v, m, sigma, 2, 2, 6, 10, 14);
    _blake2bMix(v, m, sigma, 3, 3, 7, 11, 15);
    _blake2bMix(v, m, sigma, 4, 0, 5, 10, 15);
    _blake2bMix(v, m, sigma, 5, 1, 6, 11, 12);
    _blake2bMix(v, m, sigma, 6, 2, 7, 8, 13);
    _blake2bMix(v, m, sigma, 7, 3, 4, 9, 14);
  }
  for (var index = 0; index < 8; index++) {
    h[index] ^= v[index] ^ v[index + 8];
  }
}

/// Computes a BLAKE2b digest with optional digest length and key.
Uint8List blake2bBytes(
  List<int> bytes, {
  int digestLength = 64,
  List<int>? key,
}) {
  if (digestLength < 1 || digestLength > 64) {
    throw ArgumentError('BLAKE2b digest length must be between 1 and 64.');
  }
  if (bytes.length > 1000000) {
    throw ArgumentError('Hash input must be at most 1000000 bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Hash input bytes must be between 0 and 255.');
    }
  }
  final keyBytes = key ?? const <int>[];
  if (keyBytes.length > 64) {
    throw ArgumentError('BLAKE2b key must be at most 64 bytes.');
  }
  for (final byte in keyBytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('BLAKE2b key bytes must be between 0 and 255.');
    }
  }
  final h = <int>[
    0x6A09E667F3BCC908 ^ (0x01010000 ^ (keyBytes.length << 8) ^ digestLength),
    0xBB67AE8584CAA73B,
    0x3C6EF372FE94F82B,
    0xA54FF53A5F1D36F1,
    0x510E527FADE682D1,
    0x9B05688C2B3E6C1F,
    0x1F83D9ABFB41BD6B,
    0x5BE0CD19137E2179,
  ];
  final buffer = Uint8List(128);
  var bufferLength = 0;
  if (keyBytes.isNotEmpty) {
    buffer.setRange(0, keyBytes.length, keyBytes);
    bufferLength = 128;
  }
  var counter = 0;
  for (final byte in bytes) {
    if (bufferLength == 128) {
      counter += 128;
      _blake2bCompress(h, buffer, counter, false);
      bufferLength = 0;
    }
    buffer[bufferLength++] = byte;
  }
  counter += bufferLength;
  for (var index = bufferLength; index < 128; index++) {
    buffer[index] = 0;
  }
  _blake2bCompress(h, buffer, counter, true);
  final output = Uint8List(digestLength);
  for (var index = 0; index < digestLength; index++) {
    output[index] = (h[index ~/ 8] >>> ((index % 8) * 8)) & 0xFF;
  }
  return output;
}

/// Computes a lowercase hexadecimal BLAKE2b digest.
String blake2bHex(List<int> bytes, {int digestLength = 64, List<int>? key}) {
  return blake2bBytes(
    bytes,
    digestLength: digestLength,
    key: key,
  ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}

class Blake2Screen extends StatefulWidget {
  const Blake2Screen({super.key});

  @override
  State<Blake2Screen> createState() => _Blake2ScreenState();
}

class _Blake2ScreenState extends State<Blake2Screen> {
  final _controller = TextEditingController(text: 'hello world');
  final _keyController = TextEditingController();
  final _lengthController = TextEditingController(text: '64');

  @override
  void dispose() {
    _controller.dispose();
    _keyController.dispose();
    _lengthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var digestHex = '';
    var digestBase64 = '';
    var digestBytes = 0;
    var inputBytes = 0;
    var keyed = false;
    var algorithm = '';
    var error = '';
    try {
      final length = int.tryParse(_lengthController.text.trim());
      if (length == null) {
        throw const FormatException('Digest length must be an integer.');
      }
      final input = utf8.encode(_controller.text);
      final key = utf8.encode(_keyController.text);
      inputBytes = input.length;
      keyed = key.isNotEmpty;
      final digest = blake2bBytes(input, digestLength: length, key: key);
      digestBytes = digest.length;
      algorithm = 'BLAKE2b (${digest.length * 8}-bit)';
      digestHex = digest
          .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
          .join();
      digestBase64 = base64Encode(digest);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report =
        'Algorithm: $algorithm\nHex: $digestHex\n'
        'Base64: $digestBase64\nKeyed: ${keyed ? 'Yes' : 'No'}\n'
        'Input: $inputBytes bytes';
    return Scaffold(
      appBar: AppBar(title: const Text('BLAKE2b Hasher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Hash UTF-8 text with BLAKE2b using a configurable digest length '
            'from 1 to 64 bytes and an optional key of up to 64 bytes.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Input text',
              helperText: 'UTF-8 encoded before hashing.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _keyController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Key (optional)',
              helperText: 'Up to 64 UTF-8 bytes for keyed hashing.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _lengthController,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Digest length (bytes)',
              helperText: '1–64 bytes; 64 is BLAKE2b-512.',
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
                          'BLAKE2b digest',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (digestHex.isNotEmpty) ...[
                    _detailRow(theme, 'Algorithm', algorithm),
                    _detailRow(theme, 'Hex digest', digestHex),
                    _detailRow(theme, 'Base64', digestBase64),
                    _detailRow(theme, 'Digest bytes', '$digestBytes'),
                    _detailRow(theme, 'Input bytes', '$inputBytes'),
                    _detailRow(theme, 'Keyed', keyed ? 'Yes' : 'No'),
                  ] else
                    Text(
                      'Enter valid BLAKE2b parameters to compute a digest.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
