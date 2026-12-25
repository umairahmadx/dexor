import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int sm4BlockSize = 16;
const int sm4KeySize = 16;

const List<int> _sm4SBox = [
  0xd6,
  0x90,
  0xe9,
  0xfe,
  0xcc,
  0xe1,
  0x3d,
  0xb7,
  0x16,
  0xb6,
  0x14,
  0xc2,
  0x28,
  0xfb,
  0x2c,
  0x05,
  0x2b,
  0x67,
  0x9a,
  0x76,
  0x2a,
  0xbe,
  0x04,
  0xc3,
  0xaa,
  0x44,
  0x13,
  0x26,
  0x49,
  0x86,
  0x06,
  0x99,
  0x9c,
  0x42,
  0x50,
  0xf4,
  0x91,
  0xef,
  0x98,
  0x7a,
  0x33,
  0x54,
  0x0b,
  0x43,
  0xed,
  0xcf,
  0xac,
  0x62,
  0xe4,
  0xb3,
  0x1c,
  0xa9,
  0xc9,
  0x08,
  0xe8,
  0x95,
  0x80,
  0xdf,
  0x94,
  0xfa,
  0x75,
  0x8f,
  0x3f,
  0xa6,
  0x47,
  0x07,
  0xa7,
  0xfc,
  0xf3,
  0x73,
  0x17,
  0xba,
  0x83,
  0x59,
  0x3c,
  0x19,
  0xe6,
  0x85,
  0x4f,
  0xa8,
  0x68,
  0x6b,
  0x81,
  0xb2,
  0x71,
  0x64,
  0xda,
  0x8b,
  0xf8,
  0xeb,
  0x0f,
  0x4b,
  0x70,
  0x56,
  0x9d,
  0x35,
  0x1e,
  0x24,
  0x0e,
  0x5e,
  0x63,
  0x58,
  0xd1,
  0xa2,
  0x25,
  0x22,
  0x7c,
  0x3b,
  0x01,
  0x21,
  0x78,
  0x87,
  0xd4,
  0x00,
  0x46,
  0x57,
  0x9f,
  0xd3,
  0x27,
  0x52,
  0x4c,
  0x36,
  0x02,
  0xe7,
  0xa0,
  0xc4,
  0xc8,
  0x9e,
  0xea,
  0xbf,
  0x8a,
  0xd2,
  0x40,
  0xc7,
  0x38,
  0xb5,
  0xa3,
  0xf7,
  0xf2,
  0xce,
  0xf9,
  0x61,
  0x15,
  0xa1,
  0xe0,
  0xae,
  0x5d,
  0xa4,
  0x9b,
  0x34,
  0x1a,
  0x55,
  0xad,
  0x93,
  0x32,
  0x30,
  0xf5,
  0x8c,
  0xb1,
  0xe3,
  0x1d,
  0xf6,
  0xe2,
  0x2e,
  0x82,
  0x66,
  0xca,
  0x60,
  0xc0,
  0x29,
  0x23,
  0xab,
  0x0d,
  0x53,
  0x4e,
  0x6f,
  0xd5,
  0xdb,
  0x37,
  0x45,
  0xde,
  0xfd,
  0x8e,
  0x2f,
  0x03,
  0xff,
  0x6a,
  0x72,
  0x6d,
  0x6c,
  0x5b,
  0x51,
  0x8d,
  0x1b,
  0xaf,
  0x92,
  0xbb,
  0xdd,
  0xbc,
  0x7f,
  0x11,
  0xd9,
  0x5c,
  0x41,
  0x1f,
  0x10,
  0x5a,
  0xd8,
  0x0a,
  0xc1,
  0x31,
  0x88,
  0xa5,
  0xcd,
  0x7b,
  0xbd,
  0x2d,
  0x74,
  0xd0,
  0x12,
  0xb8,
  0xe5,
  0xb4,
  0xb0,
  0x89,
  0x69,
  0x97,
  0x4a,
  0x0c,
  0x96,
  0x77,
  0x7e,
  0x65,
  0xb9,
  0xf1,
  0x09,
  0xc5,
  0x6e,
  0xc6,
  0x84,
  0x18,
  0xf0,
  0x7d,
  0xec,
  0x3a,
  0xdc,
  0x4d,
  0x20,
  0x79,
  0xee,
  0x5f,
  0x3e,
  0xd7,
  0xcb,
  0x39,
  0x48,
];

const List<int> _sm4Fk = [0xA3B1BAC6, 0x56AA3350, 0x677D9197, 0xB27022DC];

int _sm4Rotl(int value, int bits) =>
    ((value << bits) | (value >>> (32 - bits))) & 0xFFFFFFFF;

int _sm4ReadWord(List<int> bytes, int offset) =>
    ((bytes[offset] & 0xFF) << 24) |
    ((bytes[offset + 1] & 0xFF) << 16) |
    ((bytes[offset + 2] & 0xFF) << 8) |
    (bytes[offset + 3] & 0xFF);

void _sm4WriteWord(List<int> bytes, int offset, int word) {
  bytes[offset] = (word >>> 24) & 0xFF;
  bytes[offset + 1] = (word >>> 16) & 0xFF;
  bytes[offset + 2] = (word >>> 8) & 0xFF;
  bytes[offset + 3] = word & 0xFF;
}

int _sm4Tau(int value) =>
    (_sm4SBox[(value >>> 24) & 0xFF] << 24) |
    (_sm4SBox[(value >>> 16) & 0xFF] << 16) |
    (_sm4SBox[(value >>> 8) & 0xFF] << 8) |
    _sm4SBox[value & 0xFF];

int _sm4Linear(int value) {
  final mixed =
      value ^
      _sm4Rotl(value, 2) ^
      _sm4Rotl(value, 10) ^
      _sm4Rotl(value, 18) ^
      _sm4Rotl(value, 24);
  return mixed & 0xFFFFFFFF;
}

int _sm4LinearKey(int value) {
  final mixed = value ^ _sm4Rotl(value, 13) ^ _sm4Rotl(value, 23);
  return mixed & 0xFFFFFFFF;
}

int _sm4T(int value) => _sm4Linear(_sm4Tau(value));

int _sm4TKey(int value) => _sm4LinearKey(_sm4Tau(value));

int _sm4Ck(int round) {
  var value = 0;
  for (var index = 0; index < 4; index++) {
    final byte = (((round * 4 + index) * 7) & 0xFF);
    value = (value << 8) | byte;
  }
  return value;
}

List<int> _sm4RoundKeys(List<int> key, {required bool decrypt}) {
  if (key.length != sm4KeySize) {
    throw ArgumentError('SM4 key must be exactly 16 bytes.');
  }
  final state = List<int>.filled(36, 0);
  for (var index = 0; index < 4; index++) {
    state[index] = _sm4ReadWord(key, index * 4) ^ _sm4Fk[index];
  }
  final roundKeys = List<int>.filled(32, 0);
  for (var round = 0; round < 32; round++) {
    final input =
        state[round + 1] ^ state[round + 2] ^ state[round + 3] ^ _sm4Ck(round);
    final next = state[round] ^ _sm4TKey(input);
    state[round + 4] = next & 0xFFFFFFFF;
    roundKeys[round] = state[round + 4];
  }
  return decrypt ? roundKeys.reversed.toList() : roundKeys;
}

void _sm4ValidateBlock(List<int> block, String label) {
  if (block.length != sm4BlockSize) {
    throw ArgumentError('$label must be exactly 16 bytes.');
  }
}

Uint8List _sm4CryptBlock(
  List<int> block,
  List<int> roundKeys, {
  required String label,
}) {
  _sm4ValidateBlock(block, label);
  final state = List<int>.filled(36, 0);
  for (var index = 0; index < 4; index++) {
    state[index] = _sm4ReadWord(block, index * 4);
  }
  for (var round = 0; round < 32; round++) {
    final input =
        state[round + 1] ^
        state[round + 2] ^
        state[round + 3] ^
        roundKeys[round];
    state[round + 4] = (state[round] ^ _sm4T(input)) & 0xFFFFFFFF;
  }
  final output = Uint8List(sm4BlockSize);
  _sm4WriteWord(output, 0, state[35]);
  _sm4WriteWord(output, 4, state[34]);
  _sm4WriteWord(output, 8, state[33]);
  _sm4WriteWord(output, 12, state[32]);
  return output;
}

/// Parses a 16-byte SM4 key, IV, or single block from hex text.
List<int> parseSm4Hex(String input, String label) {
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

/// Formats bytes as lowercase hexadecimal text.
String formatSm4Hex(List<int> bytes) =>
    bytes.map((byte) => (byte & 0xFF).toRadixString(16).padLeft(2, '0')).join();

/// Encrypts one 16-byte block with SM4.
Uint8List sm4EncryptBlock(List<int> plaintext, List<int> key) {
  final keys = _sm4RoundKeys(key, decrypt: false);
  return _sm4CryptBlock(plaintext, keys, label: 'SM4 plaintext block');
}

/// Decrypts one 16-byte block with SM4.
Uint8List sm4DecryptBlock(List<int> ciphertext, List<int> key) {
  final keys = _sm4RoundKeys(key, decrypt: true);
  return _sm4CryptBlock(ciphertext, keys, label: 'SM4 ciphertext block');
}

List<int> _sm4Pkcs7Pad(List<int> data) {
  final pad = sm4BlockSize - (data.length % sm4BlockSize);
  return [
    ...data,
    ...List<int>.filled(
      pad == 0 ? sm4BlockSize : pad,
      pad == 0 ? sm4BlockSize : pad,
    ),
  ];
}

List<int> _sm4Pkcs7Unpad(List<int> data) {
  if (data.isEmpty || data.length % sm4BlockSize != 0) {
    throw const FormatException(
      'SM4 ciphertext must be a non-empty multiple of 16 bytes.',
    );
  }
  final pad = data.last;
  if (pad < 1 || pad > sm4BlockSize || pad > data.length) {
    throw const FormatException('Invalid PKCS#7 padding in SM4 output.');
  }
  for (var index = data.length - pad; index < data.length; index++) {
    if (data[index] != pad) {
      throw const FormatException('Invalid PKCS#7 padding in SM4 output.');
    }
  }
  return data.sublist(0, data.length - pad);
}

Uint8List _sm4EncryptPadded(List<int> data, List<int> key) {
  if (key.length != sm4KeySize) {
    throw ArgumentError('SM4 key must be exactly 16 bytes.');
  }
  final padded = _sm4Pkcs7Pad(data);
  final keys = _sm4RoundKeys(key, decrypt: false);
  final output = BytesBuilder(copy: false);
  for (var offset = 0; offset < padded.length; offset += sm4BlockSize) {
    output.add(
      _sm4CryptBlock(
        padded.sublist(offset, offset + sm4BlockSize),
        keys,
        label: 'SM4 plaintext block',
      ),
    );
  }
  return output.toBytes();
}

Uint8List _sm4DecryptPadded(List<int> data, List<int> key) {
  if (key.length != sm4KeySize) {
    throw ArgumentError('SM4 key must be exactly 16 bytes.');
  }
  if (data.isEmpty || data.length % sm4BlockSize != 0) {
    throw const FormatException(
      'SM4 ciphertext must be a non-empty multiple of 16 bytes.',
    );
  }
  final keys = _sm4RoundKeys(key, decrypt: true);
  final output = BytesBuilder(copy: false);
  for (var offset = 0; offset < data.length; offset += sm4BlockSize) {
    output.add(
      _sm4CryptBlock(
        data.sublist(offset, offset + sm4BlockSize),
        keys,
        label: 'SM4 ciphertext block',
      ),
    );
  }
  return Uint8List.fromList(_sm4Pkcs7Unpad(output.toBytes()));
}

/// Encrypts data with SM4-ECB and PKCS#7 padding.
Uint8List sm4EncryptEcbPkcs7(List<int> data, List<int> key) =>
    _sm4EncryptPadded(data, key);

/// Decrypts SM4-ECB ciphertext and removes PKCS#7 padding.
Uint8List sm4DecryptEcbPkcs7(List<int> data, List<int> key) =>
    _sm4DecryptPadded(data, key);

void _sm4ValidateIv(List<int> iv) {
  if (iv.length != sm4BlockSize) {
    throw ArgumentError('SM4 IV must be exactly 16 bytes.');
  }
}

/// Encrypts data with SM4-CBC and PKCS#7 padding.
Uint8List sm4EncryptCbcPkcs7(List<int> data, List<int> key, List<int> iv) {
  if (key.length != sm4KeySize) {
    throw ArgumentError('SM4 key must be exactly 16 bytes.');
  }
  _sm4ValidateIv(iv);
  final padded = _sm4Pkcs7Pad(data);
  final keys = _sm4RoundKeys(key, decrypt: false);
  final output = BytesBuilder(copy: false);
  var previous = List<int>.from(iv);
  for (var offset = 0; offset < padded.length; offset += sm4BlockSize) {
    final block = List<int>.generate(
      sm4BlockSize,
      (index) => padded[offset + index] ^ previous[index],
    );
    final encrypted = _sm4CryptBlock(block, keys, label: 'SM4 plaintext block');
    output.add(encrypted);
    previous = encrypted;
  }
  return output.toBytes();
}

/// Decrypts SM4-CBC ciphertext and removes PKCS#7 padding.
Uint8List sm4DecryptCbcPkcs7(List<int> data, List<int> key, List<int> iv) {
  if (key.length != sm4KeySize) {
    throw ArgumentError('SM4 key must be exactly 16 bytes.');
  }
  _sm4ValidateIv(iv);
  if (data.isEmpty || data.length % sm4BlockSize != 0) {
    throw const FormatException(
      'SM4 ciphertext must be a non-empty multiple of 16 bytes.',
    );
  }
  final keys = _sm4RoundKeys(key, decrypt: true);
  final output = BytesBuilder(copy: false);
  var previous = List<int>.from(iv);
  for (var offset = 0; offset < data.length; offset += sm4BlockSize) {
    final cipherBlock = data.sublist(offset, offset + sm4BlockSize);
    final decrypted = _sm4CryptBlock(
      cipherBlock,
      keys,
      label: 'SM4 ciphertext block',
    );
    output.add(
      List<int>.generate(
        sm4BlockSize,
        (index) => decrypted[index] ^ previous[index],
      ),
    );
    previous = cipherBlock;
  }
  return Uint8List.fromList(_sm4Pkcs7Unpad(output.toBytes()));
}

/// Encrypts UTF-8 text with SM4 and returns lowercase hexadecimal output.
String sm4EncryptTextToHex(
  String plaintext,
  String keyHex, {
  bool cbc = false,
  String ivHex = '',
}) {
  final key = parseSm4Hex(keyHex, 'SM4 key');
  if (key.length != sm4KeySize) {
    throw const FormatException(
      'SM4 key must be exactly 32 hex digits (16 bytes).',
    );
  }
  final input = utf8.encode(plaintext);
  Uint8List output;
  if (cbc) {
    final iv = parseSm4Hex(ivHex, 'SM4 IV');
    if (iv.length != sm4BlockSize) {
      throw const FormatException(
        'SM4 IV must be exactly 32 hex digits (16 bytes).',
      );
    }
    output = sm4EncryptCbcPkcs7(input, key, iv);
  } else {
    output = sm4EncryptEcbPkcs7(input, key);
  }
  return formatSm4Hex(output);
}

/// Decrypts hexadecimal SM4 ciphertext and returns UTF-8 plaintext.
String sm4DecryptHexToText(
  String ciphertextHex,
  String keyHex, {
  bool cbc = false,
  String ivHex = '',
}) {
  final key = parseSm4Hex(keyHex, 'SM4 key');
  if (key.length != sm4KeySize) {
    throw const FormatException(
      'SM4 key must be exactly 32 hex digits (16 bytes).',
    );
  }
  final ciphertext = parseSm4Hex(ciphertextHex, 'SM4 ciphertext');
  Uint8List output;
  if (cbc) {
    final iv = parseSm4Hex(ivHex, 'SM4 IV');
    if (iv.length != sm4BlockSize) {
      throw const FormatException(
        'SM4 IV must be exactly 32 hex digits (16 bytes).',
      );
    }
    output = sm4DecryptCbcPkcs7(ciphertext, key, iv);
  } else {
    output = sm4DecryptEcbPkcs7(ciphertext, key);
  }
  try {
    return utf8.decode(output);
  } on FormatException {
    throw const FormatException('Decrypted bytes are not valid UTF-8 text.');
  }
}

class Sm4CipherScreen extends StatefulWidget {
  const Sm4CipherScreen({super.key});

  @override
  State<Sm4CipherScreen> createState() => _Sm4CipherScreenState();
}

class _Sm4CipherScreenState extends State<Sm4CipherScreen> {
  static const String _sampleKey = '0123456789abcdeffedcba9876543210';
  static const String _sampleIv = '000102030405060708090a0b0c0d0e0f';
  static const String _sampleCipher = '72cd7e69238be5096e376f1a569ee56d';

  final _keyController = TextEditingController(text: _sampleKey);
  final _ivController = TextEditingController(text: _sampleIv);
  final _encryptController = TextEditingController(text: 'Dexor SM4 demo');
  final _decryptController = TextEditingController(text: _sampleCipher);
  var _encryptMode = true;
  var _cbc = false;

  @override
  void dispose() {
    _keyController.dispose();
    _ivController.dispose();
    _encryptController.dispose();
    _decryptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inputController = _encryptMode
        ? _encryptController
        : _decryptController;
    var output = '';
    var error = '';
    try {
      if (_encryptMode) {
        output = sm4EncryptTextToHex(
          inputController.text,
          _keyController.text,
          cbc: _cbc,
          ivHex: _ivController.text,
        );
      } else {
        output = sm4DecryptHexToText(
          inputController.text,
          _keyController.text,
          cbc: _cbc,
          ivHex: _ivController.text,
        );
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final outputLabel = _encryptMode ? 'Ciphertext (hex)' : 'Plaintext';
    final inputLabel = _encryptMode ? 'Plaintext' : 'Ciphertext (hex)';
    return Scaffold(
      appBar: AppBar(title: const Text('SM4 Block Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt or decrypt with the SM4 128-bit block cipher (GB/T '
            '32907). Supports ECB and CBC modes with PKCS#7 padding, hex keys '
            'and IVs, and UTF-8 text.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(value: true, label: Text('Encrypt')),
              ButtonSegment<bool>(value: false, label: Text('Decrypt')),
            ],
            selected: {_encryptMode},
            onSelectionChanged: (selection) {
              setState(() => _encryptMode = selection.first);
            },
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(value: false, label: Text('ECB')),
              ButtonSegment<bool>(value: true, label: Text('CBC')),
            ],
            selected: {_cbc},
            onSelectionChanged: (selection) {
              setState(() => _cbc = selection.first);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _keyController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'SM4 key (hex)',
              helperText: '32 hex digits (16 bytes).',
              border: OutlineInputBorder(),
            ),
          ),
          if (_cbc) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _ivController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: const InputDecoration(
                labelText: 'IV (hex)',
                helperText: '32 hex digits (16 bytes), used in CBC mode.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: inputController,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: inputLabel,
              helperText: _encryptMode
                  ? 'UTF-8 plaintext, padded with PKCS#7.'
                  : 'Hex ciphertext, unpadded with PKCS#7.',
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
          if (error.isEmpty && output.isNotEmpty)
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
                            'SM4 output',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: output),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_encryptMode ? 'Encrypt' : 'Decrypt'} · '
                      '${_cbc ? 'CBC' : 'ECB'} · $outputLabel',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      output,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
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
