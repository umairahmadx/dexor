import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const List<int> _keccakRoundConstants = [
  0x0000000000000001,
  0x0000000000008082,
  0x800000000000808A,
  0x8000000080008000,
  0x000000000000808B,
  0x0000000080000001,
  0x8000000080008081,
  0x8000000000008009,
  0x000000000000008A,
  0x0000000000000088,
  0x0000000080008009,
  0x000000008000000A,
  0x000000008000808B,
  0x800000000000008B,
  0x8000000000008089,
  0x8000000000008003,
  0x8000000000008002,
  0x8000000000000080,
  0x000000000000800A,
  0x800000008000000A,
  0x8000000080008081,
  0x8000000000008080,
  0x0000000080000001,
  0x8000000080008008,
];

const List<int> _keccakRotationOffsets = [
  0,
  1,
  62,
  28,
  27,
  36,
  44,
  6,
  55,
  20,
  3,
  10,
  43,
  25,
  39,
  41,
  45,
  15,
  21,
  8,
  18,
  2,
  61,
  56,
  14,
];

int _rotl64(int value, int shift) {
  if (shift == 0) return value;
  return (value << shift) | (value >>> (64 - shift));
}

void _keccakF1600(List<int> state) {
  final c = List<int>.filled(5, 0);
  final d = List<int>.filled(5, 0);
  final b = List<int>.filled(25, 0);
  for (var round = 0; round < 24; round++) {
    for (var x = 0; x < 5; x++) {
      c[x] =
          state[x] ^
          state[x + 5] ^
          state[x + 10] ^
          state[x + 15] ^
          state[x + 20];
    }
    for (var x = 0; x < 5; x++) {
      d[x] = c[(x + 4) % 5] ^ _rotl64(c[(x + 1) % 5], 1);
    }
    for (var y = 0; y < 5; y++) {
      for (var x = 0; x < 5; x++) {
        state[x + 5 * y] ^= d[x];
      }
    }
    for (var y = 0; y < 5; y++) {
      for (var x = 0; x < 5; x++) {
        final index = x + 5 * y;
        final destinationY = (2 * x + 3 * y) % 5;
        b[y + 5 * destinationY] = _rotl64(
          state[index],
          _keccakRotationOffsets[index],
        );
      }
    }
    for (var y = 0; y < 5; y++) {
      for (var x = 0; x < 5; x++) {
        final index = x + 5 * y;
        state[index] =
            b[index] ^ ((~b[(x + 1) % 5 + 5 * y]) & b[(x + 2) % 5 + 5 * y]);
      }
    }
    state[0] ^= _keccakRoundConstants[round];
  }
}

class _Sha3Spec {
  const _Sha3Spec({
    required this.rateBytes,
    required this.outputBytes,
    required this.domainByte,
  });

  final int rateBytes;
  final int outputBytes;
  final int domainByte;
}

_Sha3Spec _sha3Spec(String variant) {
  var normalized = variant.trim().toLowerCase().replaceAll('_', '-');
  if (normalized.startsWith('sha-3-')) {
    normalized = 'sha3-${normalized.substring(6)}';
  }
  return switch (normalized) {
    'sha3-224' || 'sha3224' => const _Sha3Spec(
      rateBytes: 144,
      outputBytes: 28,
      domainByte: 0x06,
    ),
    'sha3-256' || 'sha3256' => const _Sha3Spec(
      rateBytes: 136,
      outputBytes: 32,
      domainByte: 0x06,
    ),
    'sha3-384' || 'sha3384' => const _Sha3Spec(
      rateBytes: 104,
      outputBytes: 48,
      domainByte: 0x06,
    ),
    'sha3-512' || 'sha3512' => const _Sha3Spec(
      rateBytes: 72,
      outputBytes: 64,
      domainByte: 0x06,
    ),
    'keccak-256' || 'keccak256' => const _Sha3Spec(
      rateBytes: 136,
      outputBytes: 32,
      domainByte: 0x01,
    ),
    'keccak-512' || 'keccak512' => const _Sha3Spec(
      rateBytes: 72,
      outputBytes: 64,
      domainByte: 0x01,
    ),
    _ => throw ArgumentError(
      'Unsupported hash variant "$variant". Use SHA3-224, SHA3-256, '
      'SHA3-384, SHA3-512, Keccak-256, or Keccak-512.',
    ),
  };
}

/// Computes a SHA-3 or legacy Keccak digest for [bytes].
Uint8List sha3Bytes(List<int> bytes, {String variant = 'SHA3-256'}) {
  if (bytes.length > 1000000) {
    throw ArgumentError('Hash input must be at most 1000000 bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Hash input bytes must be between 0 and 255.');
    }
  }
  final spec = _sha3Spec(variant);
  final rate = spec.rateBytes;
  final paddedLength = ((bytes.length + 1 + rate - 1) ~/ rate) * rate;
  final padded = Uint8List(paddedLength);
  for (var index = 0; index < bytes.length; index++) {
    padded[index] = bytes[index];
  }
  padded[bytes.length] ^= spec.domainByte;
  padded[paddedLength - 1] ^= 0x80;
  final state = List<int>.filled(25, 0);
  for (var offset = 0; offset < padded.length; offset += rate) {
    for (var index = 0; index < rate; index++) {
      final lane = index ~/ 8;
      final shift = (index % 8) * 8;
      state[lane] ^= padded[offset + index] << shift;
    }
    _keccakF1600(state);
  }
  final output = Uint8List(spec.outputBytes);
  var produced = 0;
  while (produced < output.length) {
    final take = math.min(rate, output.length - produced);
    for (var index = 0; index < take; index++) {
      final lane = state[index ~/ 8];
      final shift = (index % 8) * 8;
      output[produced + index] = (lane >>> shift) & 0xFF;
    }
    produced += take;
    if (produced < output.length) _keccakF1600(state);
  }
  return output;
}

/// Computes a lowercase hexadecimal SHA-3 or Keccak digest for [bytes].
String sha3Hex(List<int> bytes, {String variant = 'SHA3-256'}) {
  return sha3Bytes(
    bytes,
    variant: variant,
  ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}

class Sha3Screen extends StatefulWidget {
  const Sha3Screen({super.key});

  @override
  State<Sha3Screen> createState() => _Sha3ScreenState();
}

class _Sha3ScreenState extends State<Sha3Screen> {
  final _controller = TextEditingController(text: 'hello world');
  String _variant = 'SHA3-256';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var digestHex = '';
    var digestBase64 = '';
    var digestBytes = 0;
    var inputBytes = 0;
    var error = '';
    try {
      final bytes = utf8.encode(_controller.text);
      inputBytes = bytes.length;
      final digest = sha3Bytes(bytes, variant: _variant);
      digestBytes = digest.length;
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
        'Algorithm: $_variant\nHex: $digestHex\n'
        'Base64: $digestBase64\nInput: $inputBytes bytes';
    return Scaffold(
      appBar: AppBar(title: const Text('SHA-3 / Keccak Hasher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Hash UTF-8 text with SHA3-224/256/384/512 or legacy Keccak-256/512 '
            'and copy the digest as hex or Base64.',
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
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _variant,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Hash algorithm',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'SHA3-256', child: Text('SHA3-256')),
              DropdownMenuItem(value: 'SHA3-512', child: Text('SHA3-512')),
              DropdownMenuItem(value: 'SHA3-224', child: Text('SHA3-224')),
              DropdownMenuItem(value: 'SHA3-384', child: Text('SHA3-384')),
              DropdownMenuItem(value: 'Keccak-256', child: Text('Keccak-256')),
              DropdownMenuItem(value: 'Keccak-512', child: Text('Keccak-512')),
            ],
            onChanged: (value) =>
                setState(() => _variant = value ?? 'SHA3-256'),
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
                          'Hash digest',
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
                    _detailRow(theme, 'Algorithm', _variant),
                    _detailRow(theme, 'Hex digest', digestHex),
                    _detailRow(theme, 'Base64', digestBase64),
                    _detailRow(theme, 'Digest bytes', '$digestBytes'),
                    _detailRow(theme, 'Input bytes', '$inputBytes'),
                  ] else
                    Text(
                      'Enter text to compute a digest.',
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
