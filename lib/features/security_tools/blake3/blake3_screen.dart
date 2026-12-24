import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int _blake3Mask = 0xFFFFFFFF;
const int _blake3ChunkStart = 1;
const int _blake3ChunkEnd = 2;
const int _blake3Parent = 4;
const int _blake3Root = 8;
const int _blake3KeyedHash = 16;
const int _blake3DeriveKeyContext = 32;
const int _blake3DeriveKeyMaterial = 64;
const int _blake3MaxInputBytes = 1000000;
const int _blake3MaxOutputBytes = 1024;

const List<int> _blake3Iv = [
  0x6A09E667,
  0xBB67AE85,
  0x3C6EF372,
  0xA54FF53A,
  0x510E527F,
  0x9B05688C,
  0x1F83D9AB,
  0x5BE0CD19,
];

const List<int> _blake3MessagePermutation = [
  2,
  6,
  3,
  10,
  7,
  0,
  4,
  13,
  1,
  11,
  12,
  5,
  9,
  14,
  15,
  8,
];

int _blake3RotateRight(int value, int shift) =>
    ((value >> shift) | (value << (32 - shift))) & _blake3Mask;

void _blake3Mix(List<int> state, int a, int b, int c, int d, int mx, int my) {
  state[a] = (state[a] + state[b] + mx) & _blake3Mask;
  state[d] = _blake3RotateRight(state[d] ^ state[a], 16);
  state[c] = (state[c] + state[d]) & _blake3Mask;
  state[b] = _blake3RotateRight(state[b] ^ state[c], 12);
  state[a] = (state[a] + state[b] + my) & _blake3Mask;
  state[d] = _blake3RotateRight(state[d] ^ state[a], 8);
  state[c] = (state[c] + state[d]) & _blake3Mask;
  state[b] = _blake3RotateRight(state[b] ^ state[c], 7);
}

List<int> _blake3Compress(
  List<int> chainingValue,
  List<int> blockWords,
  int counter,
  int blockLength,
  int flags,
) {
  final state = List<int>.filled(16, 0);
  for (var index = 0; index < 8; index++) {
    state[index] = chainingValue[index];
  }
  state[8] = _blake3Iv[0];
  state[9] = _blake3Iv[1];
  state[10] = _blake3Iv[2];
  state[11] = _blake3Iv[3];
  state[12] = counter & _blake3Mask;
  state[13] = (counter >> 32) & _blake3Mask;
  state[14] = blockLength & _blake3Mask;
  state[15] = flags & _blake3Mask;
  var message = List<int>.from(blockWords);
  for (var round = 0; round < 7; round++) {
    _blake3Mix(state, 0, 4, 8, 12, message[0], message[1]);
    _blake3Mix(state, 1, 5, 9, 13, message[2], message[3]);
    _blake3Mix(state, 2, 6, 10, 14, message[4], message[5]);
    _blake3Mix(state, 3, 7, 11, 15, message[6], message[7]);
    _blake3Mix(state, 0, 5, 10, 15, message[8], message[9]);
    _blake3Mix(state, 1, 6, 11, 12, message[10], message[11]);
    _blake3Mix(state, 2, 7, 8, 13, message[12], message[13]);
    _blake3Mix(state, 3, 4, 9, 14, message[14], message[15]);
    if (round < 6) {
      final permuted = List<int>.filled(16, 0);
      for (var index = 0; index < 16; index++) {
        permuted[index] = message[_blake3MessagePermutation[index]];
      }
      message = permuted;
    }
  }
  final output = List<int>.filled(16, 0);
  for (var index = 0; index < 8; index++) {
    output[index] = (state[index] ^ state[index + 8]) & _blake3Mask;
    output[index + 8] = (state[index + 8] ^ chainingValue[index]) & _blake3Mask;
  }
  return output;
}

List<int> _blake3BlockWords(List<int> input, int offset, int blockLength) {
  final words = List<int>.filled(16, 0);
  for (var word = 0; word < 16; word++) {
    var value = 0;
    for (var byte = 0; byte < 4; byte++) {
      final position = word * 4 + byte;
      if (position < blockLength) {
        value |= input[offset + position] << (8 * byte);
      }
    }
    words[word] = value & _blake3Mask;
  }
  return words;
}

List<int> _blake3BytesToWords(List<int> bytes) {
  final words = List<int>.filled(8, 0);
  for (var word = 0; word < 8; word++) {
    words[word] =
        bytes[word * 4] |
        (bytes[word * 4 + 1] << 8) |
        (bytes[word * 4 + 2] << 16) |
        (bytes[word * 4 + 3] << 24);
  }
  return words;
}

class _Blake3Output {
  const _Blake3Output({
    required this.inputChainingValue,
    required this.blockWords,
    required this.counter,
    required this.blockLength,
    required this.flags,
  });

  final List<int> inputChainingValue;
  final List<int> blockWords;
  final int counter;
  final int blockLength;
  final int flags;

  List<int> chainingValue() => _blake3Compress(
    inputChainingValue,
    blockWords,
    counter,
    blockLength,
    flags,
  ).sublist(0, 8);
}

_Blake3Output _blake3ParentOutput(
  List<int> leftCv,
  List<int> rightCv,
  List<int> keyWords,
  int baseFlags,
) {
  return _Blake3Output(
    inputChainingValue: List<int>.from(keyWords),
    blockWords: [...leftCv, ...rightCv],
    counter: 0,
    blockLength: 64,
    flags: baseFlags | _blake3Parent,
  );
}

_Blake3Output _blake3RootOutput(
  List<_Blake3Output> chunks,
  List<int> keyWords,
  int baseFlags,
  int start,
  int count,
) {
  if (count == 1) return chunks[start];
  var leftCount = 1;
  while (leftCount * 2 < count) {
    leftCount *= 2;
  }
  final left = _blake3RootOutput(
    chunks,
    keyWords,
    baseFlags,
    start,
    leftCount,
  ).chainingValue();
  final right = _blake3RootOutput(
    chunks,
    keyWords,
    baseFlags,
    start + leftCount,
    count - leftCount,
  ).chainingValue();
  return _blake3ParentOutput(left, right, keyWords, baseFlags);
}

List<int> _blake3RootBytes(_Blake3Output output, int length) {
  final bytes = <int>[];
  var blockCounter = 0;
  while (bytes.length < length) {
    final words = _blake3Compress(
      output.inputChainingValue,
      output.blockWords,
      blockCounter,
      output.blockLength,
      output.flags | _blake3Root,
    );
    for (final word in words) {
      bytes
        ..add(word & 0xFF)
        ..add((word >> 8) & 0xFF)
        ..add((word >> 16) & 0xFF)
        ..add((word >> 24) & 0xFF);
    }
    blockCounter++;
  }
  return bytes.sublist(0, length);
}

List<int> _blake3Run(
  List<int> input,
  List<int> keyWords,
  int baseFlags,
  int outputLength,
) {
  final chunkOutputs = <_Blake3Output>[];
  var offset = 0;
  var chunkCounter = 0;
  do {
    final chunkEnd = offset + 1024 < input.length
        ? offset + 1024
        : input.length;
    final chunkLength = chunkEnd - offset;
    var chainingValue = List<int>.from(keyWords);
    final blockCount = chunkLength == 0 ? 1 : (chunkLength + 63) ~/ 64;
    for (var blockIndex = 0; blockIndex < blockCount; blockIndex++) {
      final blockStart = offset + blockIndex * 64;
      final blockLength = blockStart + 64 > chunkEnd
          ? chunkEnd - blockStart
          : 64;
      final words = _blake3BlockWords(input, blockStart, blockLength);
      var flags = baseFlags;
      if (blockIndex == 0) flags |= _blake3ChunkStart;
      if (blockIndex == blockCount - 1) flags |= _blake3ChunkEnd;
      if (blockIndex == blockCount - 1) {
        chunkOutputs.add(
          _Blake3Output(
            inputChainingValue: chainingValue,
            blockWords: words,
            counter: chunkCounter,
            blockLength: blockLength,
            flags: flags,
          ),
        );
      } else {
        chainingValue = _blake3Compress(
          chainingValue,
          words,
          chunkCounter,
          blockLength,
          flags,
        ).sublist(0, 8);
      }
    }
    chunkCounter++;
    offset = chunkEnd;
    if (chunkLength == 0) break;
  } while (offset < input.length);
  final root = _blake3RootOutput(
    chunkOutputs,
    keyWords,
    baseFlags,
    0,
    chunkOutputs.length,
  );
  return _blake3RootBytes(root, outputLength);
}

void _validateBlake3Input(List<int> input) {
  if (input.length > _blake3MaxInputBytes) {
    throw ArgumentError(
      'BLAKE3 input must be at most $_blake3MaxInputBytes bytes.',
    );
  }
  for (final byte in input) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('BLAKE3 input bytes must be between 0 and 255.');
    }
  }
}

void _validateBlake3OutputLength(int length) {
  if (length < 1 || length > _blake3MaxOutputBytes) {
    throw ArgumentError(
      'BLAKE3 output length must be between 1 and $_blake3MaxOutputBytes bytes.',
    );
  }
}

List<int> _validateBlake3Key(List<int> key) {
  if (key.length != 32) {
    throw ArgumentError('BLAKE3 key must be exactly 32 bytes.');
  }
  for (final byte in key) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('BLAKE3 key bytes must be between 0 and 255.');
    }
  }
  return _blake3BytesToWords(key);
}

/// Computes a standard BLAKE3 hash with the requested output length.
List<int> blake3Hash(List<int> input, {int length = 32}) {
  _validateBlake3OutputLength(length);
  _validateBlake3Input(input);
  return _blake3Run(input, _blake3Iv, 0, length);
}

/// Computes a keyed BLAKE3 hash using a 32-byte key.
List<int> blake3KeyedHash({
  required List<int> key,
  required List<int> input,
  int length = 32,
}) {
  _validateBlake3OutputLength(length);
  _validateBlake3Input(input);
  final keyWords = _validateBlake3Key(key);
  return _blake3Run(input, keyWords, _blake3KeyedHash, length);
}

/// Derives a key from [keyMaterial] using a domain-separating context string.
List<int> blake3DeriveKey({
  required String context,
  required List<int> keyMaterial,
  int length = 32,
}) {
  _validateBlake3OutputLength(length);
  _validateBlake3Input(keyMaterial);
  final contextBytes = utf8.encode(context);
  if (contextBytes.length > 10000) {
    throw ArgumentError('BLAKE3 context must be at most 10000 bytes.');
  }
  final contextKey = _blake3Run(
    contextBytes,
    _blake3Iv,
    _blake3DeriveKeyContext,
    32,
  );
  final contextWords = _blake3BytesToWords(contextKey);
  return _blake3Run(
    keyMaterial,
    contextWords,
    _blake3DeriveKeyMaterial,
    length,
  );
}

List<int> parseBlake3Hex(String input, {String label = 'Hex input'}) {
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

String _blake3Hex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

enum Blake3Mode { hash, keyed, deriveKey }

extension Blake3ModeLabel on Blake3Mode {
  String get label => switch (this) {
    Blake3Mode.hash => 'Standard hash',
    Blake3Mode.keyed => 'Keyed hash',
    Blake3Mode.deriveKey => 'Derive key',
  };
}

class Blake3Screen extends StatefulWidget {
  const Blake3Screen({super.key});

  @override
  State<Blake3Screen> createState() => _Blake3ScreenState();
}

class _Blake3ScreenState extends State<Blake3Screen> {
  final _inputController = TextEditingController(text: 'hello world');
  final _keyController = TextEditingController(
    text: '77686174732074686520456c7669736820776f726420666f7220667269656e64',
  );
  final _contextController = TextEditingController(
    text: 'Dexor BLAKE3 context',
  );
  Blake3Mode _mode = Blake3Mode.hash;
  int _outputLength = 32;

  @override
  void dispose() {
    _inputController.dispose();
    _keyController.dispose();
    _contextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var digest = <int>[];
    var details = '';
    var error = '';
    try {
      final input = utf8.encode(_inputController.text);
      switch (_mode) {
        case Blake3Mode.hash:
          digest = blake3Hash(input, length: _outputLength);
          break;
        case Blake3Mode.keyed:
          final key = parseBlake3Hex(_keyController.text, label: 'Key');
          digest = blake3KeyedHash(
            key: key,
            input: input,
            length: _outputLength,
          );
          break;
        case Blake3Mode.deriveKey:
          digest = blake3DeriveKey(
            context: _contextController.text,
            keyMaterial: input,
            length: _outputLength,
          );
          break;
      }
      details =
          '${_mode.label} · Input: ${input.length} bytes · '
          'Digest: ${digest.length} bytes · Base64: ${base64Encode(digest)}';
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final digestHex = _blake3Hex(digest);
    final report = '$digestHex\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('BLAKE3 Hasher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Hash UTF-8 text with BLAKE3 in standard, keyed (32-byte key), or '
            'derive-key mode with a configurable output length.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<Blake3Mode>(
            initialValue: _mode,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final mode in Blake3Mode.values)
                DropdownMenuItem(value: mode, child: Text(mode.label)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _mode = value);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _outputLength,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Output length',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 16, child: Text('16 bytes (128-bit)')),
              DropdownMenuItem(value: 32, child: Text('32 bytes (256-bit)')),
              DropdownMenuItem(value: 48, child: Text('48 bytes (384-bit)')),
              DropdownMenuItem(value: 64, child: Text('64 bytes (512-bit)')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _outputLength = value);
            },
          ),
          if (_mode == Blake3Mode.keyed) ...[
            const SizedBox(height: 12),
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
          ],
          if (_mode == Blake3Mode.deriveKey) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _contextController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Context string',
                helperText: 'Domain-separation context for derive-key mode.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == Blake3Mode.deriveKey
                  ? 'Key material'
                  : 'Input text',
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
                          'BLAKE3 digest',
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
                    digestHex,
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
