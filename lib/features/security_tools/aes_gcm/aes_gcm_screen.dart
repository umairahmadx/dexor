import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int aesGcmMaxInputBytes = 100000;

int _aesGfXtime(int value) =>
    (((value << 1) ^ ((value & 0x80) != 0 ? 0x1B : 0)) & 0xFF);

int _aesGfMul(int a, int b) {
  var result = 0;
  var x = a;
  var y = b;
  while (y > 0) {
    if ((y & 1) != 0) result ^= x;
    x = _aesGfXtime(x);
    y >>= 1;
  }
  return result;
}

int _aesGfPow(int base, int exponent) {
  var result = 1;
  var factor = base;
  var power = exponent;
  while (power > 0) {
    if ((power & 1) != 0) result = _aesGfMul(result, factor);
    factor = _aesGfMul(factor, factor);
    power >>= 1;
  }
  return result;
}

int _aesRotl8(int value, int shift) =>
    ((value << shift) | (value >>> (8 - shift))) & 0xFF;

int _aesSboxValue(int input) {
  final inverse = input == 0 ? 0 : _aesGfPow(input, 254);
  return inverse ^
      _aesRotl8(inverse, 1) ^
      _aesRotl8(inverse, 2) ^
      _aesRotl8(inverse, 3) ^
      _aesRotl8(inverse, 4) ^
      0x63;
}

final Uint8List _aesSbox = Uint8List.fromList(
  List<int>.generate(256, _aesSboxValue),
);

int _aesRotWord(int word) =>
    ((word << 8) & 0xFFFFFFFF) | ((word >>> 24) & 0xFF);

int _aesSubWord(int word) =>
    (_aesSbox[(word >>> 24) & 0xFF] << 24) |
    (_aesSbox[(word >>> 16) & 0xFF] << 16) |
    (_aesSbox[(word >>> 8) & 0xFF] << 8) |
    _aesSbox[word & 0xFF];

List<int> _aesExpandKeyWords(List<int> key) {
  final nk = key.length ~/ 4;
  final rounds = nk + 6;
  final totalWords = 4 * (rounds + 1);
  final words = List<int>.filled(totalWords, 0);
  for (var i = 0; i < nk; i++) {
    words[i] =
        (key[4 * i] << 24) |
        (key[4 * i + 1] << 16) |
        (key[4 * i + 2] << 8) |
        key[4 * i + 3];
  }
  var rcon = 1;
  for (var i = nk; i < totalWords; i++) {
    var temp = words[i - 1];
    if (i % nk == 0) {
      temp = _aesSubWord(_aesRotWord(temp)) ^ (rcon << 24);
      rcon = _aesGfXtime(rcon);
    } else if (nk > 6 && i % nk == 4) {
      temp = _aesSubWord(temp);
    }
    words[i] = (words[i - nk] ^ temp) & 0xFFFFFFFF;
  }
  return words;
}

void _aesAddRoundKey(Uint8List state, List<int> words, int round) {
  for (var column = 0; column < 4; column++) {
    final word = words[round * 4 + column];
    state[column * 4] ^= (word >>> 24) & 0xFF;
    state[column * 4 + 1] ^= (word >>> 16) & 0xFF;
    state[column * 4 + 2] ^= (word >>> 8) & 0xFF;
    state[column * 4 + 3] ^= word & 0xFF;
  }
}

void _aesShiftRows(Uint8List state) {
  final copy = Uint8List.fromList(state);
  for (var row = 0; row < 4; row++) {
    for (var column = 0; column < 4; column++) {
      state[column * 4 + row] = copy[((column + row) % 4) * 4 + row];
    }
  }
}

void _aesMixColumns(Uint8List state) {
  for (var column = 0; column < 4; column++) {
    final offset = column * 4;
    final a0 = state[offset];
    final a1 = state[offset + 1];
    final a2 = state[offset + 2];
    final a3 = state[offset + 3];
    final combined = a0 ^ a1 ^ a2 ^ a3;
    state[offset] = a0 ^ combined ^ _aesGfXtime(a0 ^ a1);
    state[offset + 1] = a1 ^ combined ^ _aesGfXtime(a1 ^ a2);
    state[offset + 2] = a2 ^ combined ^ _aesGfXtime(a2 ^ a3);
    state[offset + 3] = a3 ^ combined ^ _aesGfXtime(a3 ^ a0);
  }
}

Uint8List _aesEncryptBlockWithWords(List<int> input, List<int> words) {
  final state = Uint8List.fromList(input);
  final rounds = words.length ~/ 4 - 1;
  _aesAddRoundKey(state, words, 0);
  for (var round = 1; round <= rounds; round++) {
    for (var i = 0; i < 16; i++) {
      state[i] = _aesSbox[state[i]];
    }
    _aesShiftRows(state);
    if (round != rounds) {
      _aesMixColumns(state);
    }
    _aesAddRoundKey(state, words, round);
  }
  return state;
}

void _validateAesBytes(List<int> bytes, String label, {int? maxLength}) {
  if (maxLength != null && bytes.length > maxLength) {
    throw ArgumentError('$label must be at most $maxLength bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('$label bytes must be between 0 and 255.');
    }
  }
}

/// Encrypts a single 16-byte block using AES-128, AES-192, or AES-256.
Uint8List aesEncryptBlock(List<int> key, List<int> block) {
  if (key.length != 16 && key.length != 24 && key.length != 32) {
    throw ArgumentError('AES key must be 16, 24, or 32 bytes.');
  }
  if (block.length != 16) {
    throw ArgumentError('AES block must be exactly 16 bytes.');
  }
  _validateAesBytes(key, 'Key');
  _validateAesBytes(block, 'Block');
  return _aesEncryptBlockWithWords(block, _aesExpandKeyWords(key));
}

final BigInt _aesGcmReduction = BigInt.parse(
  'E1000000000000000000000000000000',
  radix: 16,
);

BigInt _aesGcmBytesToBigInt(List<int> bytes) {
  var value = BigInt.zero;
  for (final byte in bytes) {
    value = (value << 8) | BigInt.from(byte);
  }
  return value;
}

Uint8List _aesGcmBigIntToBytes16(BigInt value) {
  final out = Uint8List(16);
  var remaining = value;
  for (var i = 15; i >= 0; i--) {
    out[i] = (remaining & BigInt.from(0xFF)).toInt();
    remaining >>= 8;
  }
  return out;
}

BigInt _aesGcmGfMul(BigInt x, BigInt y) {
  var result = BigInt.zero;
  var accumulator = y;
  for (var i = 0; i < 128; i++) {
    if (((x >> (127 - i)) & BigInt.one) != BigInt.zero) {
      result ^= accumulator;
    }
    final carry = accumulator & BigInt.one;
    accumulator >>= 1;
    if (carry != BigInt.zero) {
      accumulator ^= _aesGcmReduction;
    }
  }
  return result;
}

BigInt _aesGcmGhash(BigInt h, List<int> aad, List<int> ciphertext) {
  var y = BigInt.zero;
  void process(List<int> data) {
    for (var offset = 0; offset < data.length; offset += 16) {
      final block = Uint8List(16);
      final take = math.min(16, data.length - offset);
      block.setRange(0, take, data, offset);
      y = _aesGcmGfMul(y ^ _aesGcmBytesToBigInt(block), h);
    }
  }

  process(aad);
  process(ciphertext);
  final lengthBlock =
      (BigInt.from(aad.length * 8) << 64) | BigInt.from(ciphertext.length * 8);
  y = _aesGcmGfMul(y ^ lengthBlock, h);
  return y;
}

List<int> _aesGcmGctr(
  List<int> words,
  List<int> nonce,
  List<int> input,
  int startCounter,
) {
  final output = Uint8List(input.length);
  final counterBlock = Uint8List(16);
  counterBlock.setRange(0, 12, nonce);
  var counter = startCounter;
  for (var offset = 0; offset < input.length; offset += 16) {
    counterBlock[12] = (counter >>> 24) & 0xFF;
    counterBlock[13] = (counter >>> 16) & 0xFF;
    counterBlock[14] = (counter >>> 8) & 0xFF;
    counterBlock[15] = counter & 0xFF;
    final keyStream = _aesEncryptBlockWithWords(counterBlock, words);
    final take = math.min(16, input.length - offset);
    for (var i = 0; i < take; i++) {
      output[offset + i] = input[offset + i] ^ keyStream[i];
    }
    counter = (counter + 1) & 0xFFFFFFFF;
  }
  return output;
}

List<int> _aesGcmComputeTag(
  List<int> words,
  List<int> nonce,
  List<int> aad,
  List<int> ciphertext,
  int tagLength,
) {
  final hashKey = _aesGcmBytesToBigInt(
    _aesEncryptBlockWithWords(Uint8List(16), words),
  );
  final s = _aesGcmGhash(hashKey, aad, ciphertext);
  final j0 = Uint8List(16);
  j0.setRange(0, 12, nonce);
  j0[15] = 1;
  final encryptedJ0 = _aesEncryptBlockWithWords(j0, words);
  final fullTag = _aesGcmBigIntToBytes16(_aesGcmBytesToBigInt(encryptedJ0) ^ s);
  return fullTag.sublist(0, tagLength);
}

void _validateAesGcmInputs({
  required List<int> key,
  required List<int> nonce,
  required List<int> aad,
  required List<int> payload,
  required int tagLength,
}) {
  if (key.length != 16 && key.length != 24 && key.length != 32) {
    throw ArgumentError('AES-GCM key must be 16, 24, or 32 bytes.');
  }
  if (nonce.length != 12) {
    throw ArgumentError('AES-GCM nonce must be exactly 12 bytes.');
  }
  if (tagLength < 12 || tagLength > 16) {
    throw ArgumentError('AES-GCM tag length must be between 12 and 16 bytes.');
  }
  _validateAesBytes(key, 'Key');
  _validateAesBytes(nonce, 'Nonce');
  _validateAesBytes(aad, 'AAD', maxLength: aesGcmMaxInputBytes);
  _validateAesBytes(payload, 'Payload', maxLength: aesGcmMaxInputBytes);
}

class AesGcmResult {
  const AesGcmResult({required this.ciphertext, required this.tag});

  final List<int> ciphertext;
  final List<int> tag;
}

/// Encrypts [plaintext] with AES-GCM (NIST SP 800-38D) using a 96-bit nonce.
AesGcmResult aesGcmEncrypt({
  required List<int> key,
  required List<int> nonce,
  required List<int> plaintext,
  List<int> aad = const [],
  int tagLength = 16,
}) {
  _validateAesGcmInputs(
    key: key,
    nonce: nonce,
    aad: aad,
    payload: plaintext,
    tagLength: tagLength,
  );
  final words = _aesExpandKeyWords(key);
  final ciphertext = _aesGcmGctr(words, nonce, plaintext, 2);
  final tag = _aesGcmComputeTag(words, nonce, aad, ciphertext, tagLength);
  return AesGcmResult(ciphertext: ciphertext, tag: tag);
}

/// Verifies the tag and decrypts [ciphertext] with AES-GCM.
List<int> aesGcmDecrypt({
  required List<int> key,
  required List<int> nonce,
  required List<int> ciphertext,
  required List<int> tag,
  List<int> aad = const [],
  int tagLength = 16,
}) {
  _validateAesGcmInputs(
    key: key,
    nonce: nonce,
    aad: aad,
    payload: ciphertext,
    tagLength: tagLength,
  );
  if (tag.length != tagLength) {
    throw ArgumentError('AES-GCM tag must be exactly $tagLength bytes.');
  }
  _validateAesBytes(tag, 'Tag');
  final words = _aesExpandKeyWords(key);
  final expected = _aesGcmComputeTag(words, nonce, aad, ciphertext, tagLength);
  var difference = 0;
  for (var i = 0; i < tagLength; i++) {
    difference |= tag[i] ^ expected[i];
  }
  if (difference != 0) {
    throw const FormatException(
      'Authentication failed: AES-GCM tag does not match.',
    );
  }
  return _aesGcmGctr(words, nonce, ciphertext, 2);
}

List<int> parseAesGcmHex(String input, {String label = 'Hex input'}) {
  final cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) {
    throw FormatException('$label is required.');
  }
  if (cleaned.length.isOdd) {
    throw FormatException('$label must have an even number of hex digits.');
  }
  if (cleaned.length > 400000) {
    throw ArgumentError('$label is too long.');
  }
  final bytes = Uint8List(cleaned.length ~/ 2);
  for (var i = 0; i < bytes.length; i++) {
    final value = int.tryParse(cleaned.substring(i * 2, i * 2 + 2), radix: 16);
    if (value == null) {
      throw FormatException('$label contains invalid hex characters.');
    }
    bytes[i] = value;
  }
  return bytes;
}

String _aesGcmHex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

class AesGcmScreen extends StatefulWidget {
  const AesGcmScreen({super.key});

  @override
  State<AesGcmScreen> createState() => _AesGcmScreenState();
}

class _AesGcmScreenState extends State<AesGcmScreen> {
  final _keyController = TextEditingController(
    text:
        '000102030405060708090a0b0c0d0e0f'
        '101112131415161718191a1b1c1d1e1f',
  );
  final _nonceController = TextEditingController(
    text: '000102030405060708090a0b',
  );
  final _aadController = TextEditingController(text: 'Dexor header');
  final _messageController = TextEditingController(text: 'Hello, AES-GCM!');
  final _tagController = TextEditingController();
  bool _encrypt = true;

  @override
  void dispose() {
    _keyController.dispose();
    _nonceController.dispose();
    _aadController.dispose();
    _messageController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var tagHex = '';
    var details = '';
    var error = '';
    try {
      final key = parseAesGcmHex(_keyController.text, label: 'Key');
      if (key.length != 16 && key.length != 24 && key.length != 32) {
        throw const FormatException(
          'Key must be 16, 24, or 32 bytes (32, 48, or 64 hex characters).',
        );
      }
      final nonce = parseAesGcmHex(_nonceController.text, label: 'Nonce');
      if (nonce.length != 12) {
        throw const FormatException(
          'Nonce must be exactly 12 bytes (24 hex characters).',
        );
      }
      final aad = utf8.encode(_aadController.text);
      final keyLabel = switch (key.length) {
        16 => 'AES-128-GCM',
        24 => 'AES-192-GCM',
        _ => 'AES-256-GCM',
      };
      if (_encrypt) {
        final plaintext = utf8.encode(_messageController.text);
        final result = aesGcmEncrypt(
          key: key,
          nonce: nonce,
          aad: aad,
          plaintext: plaintext,
        );
        output = _aesGcmHex(result.ciphertext);
        tagHex = _aesGcmHex(result.tag);
        details =
            '$keyLabel · Plaintext: ${plaintext.length} bytes · '
            'AAD: ${aad.length} bytes · '
            'Ciphertext: ${result.ciphertext.length} bytes';
      } else {
        final ciphertext = parseAesGcmHex(
          _messageController.text,
          label: 'Ciphertext',
        );
        final tag = parseAesGcmHex(_tagController.text, label: 'Tag');
        if (tag.length != 16) {
          throw const FormatException(
            'Tag must be exactly 16 bytes (32 hex characters).',
          );
        }
        final plaintext = aesGcmDecrypt(
          key: key,
          nonce: nonce,
          aad: aad,
          ciphertext: ciphertext,
          tag: tag,
        );
        output = utf8.decode(plaintext, allowMalformed: true);
        tagHex = _aesGcmHex(tag);
        details =
            '$keyLabel · Ciphertext: ${ciphertext.length} bytes · '
            'AAD: ${aad.length} bytes · '
            'Plaintext: ${plaintext.length} bytes · Tag verified';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report =
        '${_encrypt ? 'Ciphertext' : 'Plaintext'}:\n$output\n'
        'Tag: $tagHex\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('AES-GCM Encryption')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt UTF-8 plaintext or decrypt hex ciphertext with AES-GCM '
            'authenticated encryption using a 96-bit nonce and optional AAD.',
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
              helperText: '16, 24, or 32 bytes (AES-128/192/256).',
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
            controller: _aadController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'AAD',
              helperText: 'Additional authenticated data as UTF-8 text.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _messageController,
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
          if (!_encrypt) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _tagController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Tag (hex)',
                helperText: '16 bytes, e.g. 32 hex characters.',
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
                          _encrypt ? 'Ciphertext (hex)' : 'Decrypted text',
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
                  if (tagHex.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text('Tag (hex)', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 4),
                    SelectableText(
                      tagHex,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ],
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
