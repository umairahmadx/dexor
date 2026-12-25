import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int fernetMaxInputBytes = 1000000;
const int _fernetMaxTokenCharacters = 4000000;

const List<int> _aesSBox = [
  0x63,
  0x7c,
  0x77,
  0x7b,
  0xf2,
  0x6b,
  0x6f,
  0xc5,
  0x30,
  0x01,
  0x67,
  0x2b,
  0xfe,
  0xd7,
  0xab,
  0x76,
  0xca,
  0x82,
  0xc9,
  0x7d,
  0xfa,
  0x59,
  0x47,
  0xf0,
  0xad,
  0xd4,
  0xa2,
  0xaf,
  0x9c,
  0xa4,
  0x72,
  0xc0,
  0xb7,
  0xfd,
  0x93,
  0x26,
  0x36,
  0x3f,
  0xf7,
  0xcc,
  0x34,
  0xa5,
  0xe5,
  0xf1,
  0x71,
  0xd8,
  0x31,
  0x15,
  0x04,
  0xc7,
  0x23,
  0xc3,
  0x18,
  0x96,
  0x05,
  0x9a,
  0x07,
  0x12,
  0x80,
  0xe2,
  0xeb,
  0x27,
  0xb2,
  0x75,
  0x09,
  0x83,
  0x2c,
  0x1a,
  0x1b,
  0x6e,
  0x5a,
  0xa0,
  0x52,
  0x3b,
  0xd6,
  0xb3,
  0x29,
  0xe3,
  0x2f,
  0x84,
  0x53,
  0xd1,
  0x00,
  0xed,
  0x20,
  0xfc,
  0xb1,
  0x5b,
  0x6a,
  0xcb,
  0xbe,
  0x39,
  0x4a,
  0x4c,
  0x58,
  0xcf,
  0xd0,
  0xef,
  0xaa,
  0xfb,
  0x43,
  0x4d,
  0x33,
  0x85,
  0x45,
  0xf9,
  0x02,
  0x7f,
  0x50,
  0x3c,
  0x9f,
  0xa8,
  0x51,
  0xa3,
  0x40,
  0x8f,
  0x92,
  0x9d,
  0x38,
  0xf5,
  0xbc,
  0xb6,
  0xda,
  0x21,
  0x10,
  0xff,
  0xf3,
  0xd2,
  0xcd,
  0x0c,
  0x13,
  0xec,
  0x5f,
  0x97,
  0x44,
  0x17,
  0xc4,
  0xa7,
  0x7e,
  0x3d,
  0x64,
  0x5d,
  0x19,
  0x73,
  0x60,
  0x81,
  0x4f,
  0xdc,
  0x22,
  0x2a,
  0x90,
  0x88,
  0x46,
  0xee,
  0xb8,
  0x14,
  0xde,
  0x5e,
  0x0b,
  0xdb,
  0xe0,
  0x32,
  0x3a,
  0x0a,
  0x49,
  0x06,
  0x24,
  0x5c,
  0xc2,
  0xd3,
  0xac,
  0x62,
  0x91,
  0x95,
  0xe4,
  0x79,
  0xe7,
  0xc8,
  0x37,
  0x6d,
  0x8d,
  0xd5,
  0x4e,
  0xa9,
  0x6c,
  0x56,
  0xf4,
  0xea,
  0x65,
  0x7a,
  0xae,
  0x08,
  0xba,
  0x78,
  0x25,
  0x2e,
  0x1c,
  0xa6,
  0xb4,
  0xc6,
  0xe8,
  0xdd,
  0x74,
  0x1f,
  0x4b,
  0xbd,
  0x8b,
  0x8a,
  0x70,
  0x3e,
  0xb5,
  0x66,
  0x48,
  0x03,
  0xf6,
  0x0e,
  0x61,
  0x35,
  0x57,
  0xb9,
  0x86,
  0xc1,
  0x1d,
  0x9e,
  0xe1,
  0xf8,
  0x98,
  0x11,
  0x69,
  0xd9,
  0x8e,
  0x94,
  0x9b,
  0x1e,
  0x87,
  0xe9,
  0xce,
  0x55,
  0x28,
  0xdf,
  0x8c,
  0xa1,
  0x89,
  0x0d,
  0xbf,
  0xe6,
  0x42,
  0x68,
  0x41,
  0x99,
  0x2d,
  0x0f,
  0xb0,
  0x54,
  0xbb,
  0x16,
];

const List<int> _aesRcon = [
  0x00,
  0x01,
  0x02,
  0x04,
  0x08,
  0x10,
  0x20,
  0x40,
  0x80,
  0x1b,
  0x36,
];

final List<int> _aesInvSBox = _buildAesInvSBox();

List<int> _buildAesInvSBox() {
  final inverse = List<int>.filled(256, 0);
  for (var index = 0; index < 256; index++) {
    inverse[_aesSBox[index]] = index;
  }
  return inverse;
}

int _aesMul(int a, int b) {
  var result = 0;
  var left = a;
  var right = b;
  for (var index = 0; index < 8; index++) {
    if (right & 1 != 0) result ^= left;
    final high = left & 0x80;
    left = (left << 1) & 0xFF;
    if (high != 0) left ^= 0x1B;
    right >>= 1;
  }
  return result;
}

List<int> _aesExpandKey(List<int> key) {
  if (key.length != 16) {
    throw ArgumentError('AES-128 key must be exactly 16 bytes.');
  }
  final words = List<int>.filled(44, 0);
  for (var index = 0; index < 4; index++) {
    words[index] =
        (key[index * 4] << 24) |
        (key[index * 4 + 1] << 16) |
        (key[index * 4 + 2] << 8) |
        key[index * 4 + 3];
  }
  int subWord(int word) =>
      (_aesSBox[(word >>> 24) & 0xFF] << 24) |
      (_aesSBox[(word >>> 16) & 0xFF] << 16) |
      (_aesSBox[(word >>> 8) & 0xFF] << 8) |
      _aesSBox[word & 0xFF];
  int rotWord(int word) => ((word << 8) | (word >>> 24)) & 0xFFFFFFFF;
  for (var index = 4; index < 44; index++) {
    var temp = words[index - 1];
    if (index % 4 == 0) {
      temp =
          (subWord(rotWord(temp)) ^ (_aesRcon[index ~/ 4] << 24)) & 0xFFFFFFFF;
    }
    words[index] = (words[index - 4] ^ temp) & 0xFFFFFFFF;
  }
  final roundKeys = Uint8List(176);
  for (var index = 0; index < 44; index++) {
    final word = words[index];
    roundKeys[index * 4] = (word >>> 24) & 0xFF;
    roundKeys[index * 4 + 1] = (word >>> 16) & 0xFF;
    roundKeys[index * 4 + 2] = (word >>> 8) & 0xFF;
    roundKeys[index * 4 + 3] = word & 0xFF;
  }
  return roundKeys;
}

void _aesAddRoundKey(List<int> state, List<int> roundKeys, int round) {
  final base = round * 16;
  for (var index = 0; index < 16; index++) {
    state[index] ^= roundKeys[base + index];
  }
}

void _aesSubBytes(List<int> state, List<int> box) {
  for (var index = 0; index < 16; index++) {
    state[index] = box[state[index]];
  }
}

void _aesShiftRows(List<int> state, {required bool inverse}) {
  final old = List<int>.from(state);
  for (var row = 0; row < 4; row++) {
    for (var column = 0; column < 4; column++) {
      var sourceColumn = inverse ? column - row : column + row;
      sourceColumn %= 4;
      if (sourceColumn < 0) sourceColumn += 4;
      state[column * 4 + row] = old[sourceColumn * 4 + row];
    }
  }
}

void _aesMixColumns(List<int> state, {required bool inverse}) {
  for (var column = 0; column < 4; column++) {
    final base = column * 4;
    final a0 = state[base];
    final a1 = state[base + 1];
    final a2 = state[base + 2];
    final a3 = state[base + 3];
    if (!inverse) {
      state[base] = _aesMul(a0, 2) ^ _aesMul(a1, 3) ^ a2 ^ a3;
      state[base + 1] = a0 ^ _aesMul(a1, 2) ^ _aesMul(a2, 3) ^ a3;
      state[base + 2] = a0 ^ a1 ^ _aesMul(a2, 2) ^ _aesMul(a3, 3);
      state[base + 3] = _aesMul(a0, 3) ^ a1 ^ a2 ^ _aesMul(a3, 2);
    } else {
      state[base] =
          _aesMul(a0, 14) ^ _aesMul(a1, 11) ^ _aesMul(a2, 13) ^ _aesMul(a3, 9);
      state[base + 1] =
          _aesMul(a0, 9) ^ _aesMul(a1, 14) ^ _aesMul(a2, 11) ^ _aesMul(a3, 13);
      state[base + 2] =
          _aesMul(a0, 13) ^ _aesMul(a1, 9) ^ _aesMul(a2, 14) ^ _aesMul(a3, 11);
      state[base + 3] =
          _aesMul(a0, 11) ^ _aesMul(a1, 13) ^ _aesMul(a2, 9) ^ _aesMul(a3, 14);
    }
  }
}

/// Encrypts one 16-byte block with AES-128.
Uint8List aes128EncryptBlock(List<int> block, List<int> key) {
  if (block.length != 16) {
    throw ArgumentError('AES-128 block must be exactly 16 bytes.');
  }
  final roundKeys = _aesExpandKey(key);
  final state = List<int>.from(block);
  _aesAddRoundKey(state, roundKeys, 0);
  for (var round = 1; round <= 9; round++) {
    _aesSubBytes(state, _aesSBox);
    _aesShiftRows(state, inverse: false);
    _aesMixColumns(state, inverse: false);
    _aesAddRoundKey(state, roundKeys, round);
  }
  _aesSubBytes(state, _aesSBox);
  _aesShiftRows(state, inverse: false);
  _aesAddRoundKey(state, roundKeys, 10);
  return Uint8List.fromList(state);
}

/// Decrypts one 16-byte block with AES-128.
Uint8List aes128DecryptBlock(List<int> block, List<int> key) {
  if (block.length != 16) {
    throw ArgumentError('AES-128 block must be exactly 16 bytes.');
  }
  final roundKeys = _aesExpandKey(key);
  final state = List<int>.from(block);
  _aesAddRoundKey(state, roundKeys, 10);
  for (var round = 9; round >= 1; round--) {
    _aesShiftRows(state, inverse: true);
    _aesSubBytes(state, _aesInvSBox);
    _aesAddRoundKey(state, roundKeys, round);
    _aesMixColumns(state, inverse: true);
  }
  _aesShiftRows(state, inverse: true);
  _aesSubBytes(state, _aesInvSBox);
  _aesAddRoundKey(state, roundKeys, 0);
  return Uint8List.fromList(state);
}

Uint8List _fernetCbcEncrypt(List<int> plaintext, List<int> key, List<int> iv) {
  if (iv.length != 16) {
    throw ArgumentError('AES-CBC IV must be exactly 16 bytes.');
  }
  final pad = 16 - (plaintext.length % 16);
  final padded = [...plaintext, ...List<int>.filled(pad, pad)];
  final output = BytesBuilder(copy: false);
  var previous = List<int>.from(iv);
  for (var offset = 0; offset < padded.length; offset += 16) {
    final block = List<int>.generate(
      16,
      (index) => padded[offset + index] ^ previous[index],
    );
    final encrypted = aes128EncryptBlock(block, key);
    output.add(encrypted);
    previous = encrypted;
  }
  return output.toBytes();
}

Uint8List _fernetCbcDecrypt(List<int> ciphertext, List<int> key, List<int> iv) {
  if (iv.length != 16) {
    throw ArgumentError('AES-CBC IV must be exactly 16 bytes.');
  }
  if (ciphertext.isEmpty || ciphertext.length % 16 != 0) {
    throw const FormatException('Fernet ciphertext length is invalid.');
  }
  final output = BytesBuilder(copy: false);
  var previous = List<int>.from(iv);
  for (var offset = 0; offset < ciphertext.length; offset += 16) {
    final block = ciphertext.sublist(offset, offset + 16);
    final decrypted = aes128DecryptBlock(block, key);
    output.add(
      List<int>.generate(16, (index) => decrypted[index] ^ previous[index]),
    );
    previous = block;
  }
  final data = output.toBytes();
  final pad = data.last;
  if (pad < 1 || pad > 16 || pad > data.length) {
    throw const FormatException(
      'Fernet ciphertext has invalid PKCS#7 padding.',
    );
  }
  for (var index = data.length - pad; index < data.length; index++) {
    if (data[index] != pad) {
      throw const FormatException(
        'Fernet ciphertext has invalid PKCS#7 padding.',
      );
    }
  }
  return Uint8List.fromList(data.sublist(0, data.length - pad));
}

List<int> _fernetRandomBytes(int length) {
  final random = Random.secure();
  return List<int>.generate(length, (_) => random.nextInt(256));
}

/// Generates a random 32-byte Fernet key encoded as Base64URL.
String generateFernetKey() => base64Url.encode(_fernetRandomBytes(32));

/// Parses a Base64URL-encoded Fernet key into 32 raw bytes.
List<int> parseFernetKey(String input) {
  var text = input.trim().replaceAll(RegExp(r'\s+'), '');
  if (text.isEmpty) {
    throw const FormatException('Fernet key is required.');
  }
  text = text.replaceAll('+', '-').replaceAll('/', '_');
  final remainder = text.length % 4;
  if (remainder == 1) {
    throw const FormatException('Fernet key is not valid Base64URL.');
  }
  if (remainder > 0) {
    text = text.padRight(text.length + (4 - remainder), '=');
  }
  List<int> bytes;
  try {
    bytes = base64Url.decode(text);
  } on FormatException {
    throw const FormatException('Fernet key is not valid Base64URL.');
  }
  if (bytes.length != 32) {
    throw FormatException(
      'Fernet key must decode to 32 bytes (got ${bytes.length}).',
    );
  }
  return bytes;
}

List<int> _decodeFernetTokenBytes(String token) {
  var text = token.trim().replaceAll(RegExp(r'\s+'), '');
  if (text.isEmpty) {
    throw const FormatException('Fernet token is required.');
  }
  if (text.length > _fernetMaxTokenCharacters) {
    throw ArgumentError('Fernet token is too long.');
  }
  text = text.replaceAll('+', '-').replaceAll('/', '_');
  final remainder = text.length % 4;
  if (remainder == 1) {
    throw const FormatException('Fernet token is not valid Base64URL.');
  }
  if (remainder > 0) {
    text = text.padRight(text.length + (4 - remainder), '=');
  }
  try {
    return base64Url.decode(text);
  } on FormatException {
    throw const FormatException('Fernet token is not valid Base64URL.');
  }
}

List<int> _fernnetHmac(List<int> signingKey, List<int> payload) {
  return crypto.Hmac(crypto.sha256, signingKey).convert(payload).bytes;
}

int _fernetReadTimestamp(List<int> bytes) {
  var value = 0;
  for (var index = 1; index < 9; index++) {
    value = (value << 8) | bytes[index];
  }
  if (value < 0) {
    throw const FormatException('Fernet token timestamp is out of range.');
  }
  return value;
}

/// Encrypts bytes into a raw Fernet token (version + timestamp + IV + ciphertext + HMAC).
Uint8List fernetEncryptBytes(
  List<int> plaintext,
  String keyText, {
  int? timestampSeconds,
  List<int>? iv,
}) {
  if (plaintext.length > fernetMaxInputBytes) {
    throw ArgumentError(
      'Fernet plaintext must be at most $fernetMaxInputBytes bytes.',
    );
  }
  for (final byte in plaintext) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Fernet plaintext bytes must be between 0 and 255.');
    }
  }
  final key = parseFernetKey(keyText);
  final signingKey = key.sublist(0, 16);
  final encryptionKey = key.sublist(16, 32);
  final timestamp =
      timestampSeconds ??
      (DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000);
  if (timestamp < 0) {
    throw ArgumentError('Fernet timestamp must be non-negative.');
  }
  final ivBytes = iv == null ? _fernetRandomBytes(16) : List<int>.from(iv);
  if (ivBytes.length != 16) {
    throw ArgumentError('Fernet IV must be exactly 16 bytes.');
  }
  final ciphertext = _fernetCbcEncrypt(plaintext, encryptionKey, ivBytes);
  final payload = <int>[
    0x80,
    for (var shift = 56; shift >= 0; shift -= 8) (timestamp >>> shift) & 0xFF,
    ...ivBytes,
    ...ciphertext,
  ];
  final tag = _fernnetHmac(signingKey, payload);
  return Uint8List.fromList([...payload, ...tag]);
}

/// Encrypts UTF-8 text and returns a Base64URL Fernet token.
String fernetEncryptTextToToken(
  String plaintext,
  String keyText, {
  int? timestampSeconds,
  List<int>? iv,
}) => base64Url.encode(
  fernetEncryptBytes(
    utf8.encode(plaintext),
    keyText,
    timestampSeconds: timestampSeconds,
    iv: iv,
  ),
);

/// Verifies and decrypts a Base64URL Fernet token to raw bytes.
Uint8List fernetDecryptToken(
  String token,
  String keyText, {
  int? nowSeconds,
  int? ttlSeconds,
}) {
  final key = parseFernetKey(keyText);
  final signingKey = key.sublist(0, 16);
  final encryptionKey = key.sublist(16, 32);
  final bytes = _decodeFernetTokenBytes(token);
  if (bytes.length < 73) {
    throw const FormatException('Fernet token is too short.');
  }
  if (bytes[0] != 0x80) {
    throw FormatException(
      'Unsupported Fernet token version 0x${bytes[0].toRadixString(16)}.',
    );
  }
  final timestamp = _fernetReadTimestamp(bytes);
  final payloadEnd = bytes.length - 32;
  final payload = bytes.sublist(0, payloadEnd);
  final tag = bytes.sublist(payloadEnd);
  final expected = _fernnetHmac(signingKey, payload);
  var mismatch = tag.length ^ expected.length;
  for (var index = 0; index < expected.length; index++) {
    mismatch |= tag[index] ^ expected[index];
  }
  if (mismatch != 0) {
    throw const FormatException('Fernet token signature is invalid.');
  }
  final now =
      nowSeconds ?? (DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000);
  if (ttlSeconds != null) {
    if (ttlSeconds < 0) {
      throw ArgumentError('Fernet TTL must be non-negative.');
    }
    if (timestamp + ttlSeconds < now) {
      throw const FormatException('Fernet token has expired.');
    }
    if (timestamp > now + 60) {
      throw const FormatException('Fernet token timestamp is in the future.');
    }
  }
  final iv = bytes.sublist(9, 25);
  final ciphertext = bytes.sublist(25, payloadEnd);
  final plaintext = _fernetCbcDecrypt(ciphertext, encryptionKey, iv);
  return Uint8List.fromList(plaintext);
}

/// Verifies and decrypts a Fernet token into UTF-8 text.
String fernetDecryptTokenToText(
  String token,
  String keyText, {
  int? nowSeconds,
  int? ttlSeconds,
}) {
  final plaintext = fernetDecryptToken(
    token,
    keyText,
    nowSeconds: nowSeconds,
    ttlSeconds: ttlSeconds,
  );
  try {
    return utf8.decode(plaintext);
  } on FormatException {
    throw const FormatException('Decrypted Fernet payload is not valid UTF-8.');
  }
}

class FernetScreen extends StatefulWidget {
  const FernetScreen({super.key});

  @override
  State<FernetScreen> createState() => _FernetScreenState();
}

class _FernetScreenState extends State<FernetScreen> {
  static const String _sampleKey =
      'cw_0x689RpI-jtRR7oE8h_eQsKImvJapLeSbXpwF4e4=';
  static const String _sampleToken =
      'gAAAAABlU_EAAAECAwQFBgcICQoLDA0OD645bo6moyIv22DwO6tFxugSpTndXPWml8PMJxVAlQYblyWGfVhdfWaHsq1-vLTaEFoK29yivKaipsRy5dBE2G8=';

  final _keyController = TextEditingController(text: _sampleKey);
  final _encryptController = TextEditingController(text: 'Dexor Fernet demo');
  final _decryptController = TextEditingController(text: _sampleToken);
  final _ttlController = TextEditingController();
  var _encryptMode = true;

  @override
  void dispose() {
    _keyController.dispose();
    _encryptController.dispose();
    _decryptController.dispose();
    _ttlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inputController = _encryptMode
        ? _encryptController
        : _decryptController;
    var output = '';
    var details = '';
    var error = '';
    try {
      if (_encryptMode) {
        output = fernetEncryptTextToToken(
          _encryptController.text,
          _keyController.text,
        );
        details = 'Encrypt · token ${output.length} characters';
      } else {
        int? ttl;
        if (_ttlController.text.trim().isNotEmpty) {
          ttl = int.tryParse(_ttlController.text.trim());
          if (ttl == null || ttl < 0) {
            throw const FormatException('TTL must be a non-negative integer.');
          }
        }
        output = fernetDecryptTokenToText(
          _decryptController.text,
          _keyController.text,
          ttlSeconds: ttl,
        );
        details = 'Decrypt · plaintext ${utf8.encode(output).length} bytes';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Fernet Encryption')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt text into a Fernet token or verify and decrypt one. Uses '
            'AES-128-CBC with PKCS#7 padding and HMAC-SHA256 with a 32-byte '
            'Base64URL key.',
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
          const SizedBox(height: 16),
          TextField(
            controller: _keyController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: 'Fernet key',
              helperText: '32-byte Base64URL key.',
              border: const OutlineInputBorder(),
              suffixIcon: TextButton(
                onPressed: () {
                  setState(() {
                    _keyController.text = generateFernetKey();
                  });
                },
                child: const Text('Generate key'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: inputController,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: _encryptMode ? 'Plaintext' : 'Fernet token',
              helperText: _encryptMode
                  ? 'UTF-8 plaintext to encrypt.'
                  : 'Base64URL token produced by Fernet.',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          if (!_encryptMode) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _ttlController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: const InputDecoration(
                labelText: 'TTL (seconds, optional)',
                helperText:
                    'Reject tokens older than this; leave empty to skip.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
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
                            'Fernet output',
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
