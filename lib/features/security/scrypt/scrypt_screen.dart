import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

int _rotl32(int value, int shift) {
  final masked = value & 0xFFFFFFFF;
  return ((masked << shift) & 0xFFFFFFFF) | (masked >> (32 - shift));
}

void _salsaQuarterRound(Uint32List x, int a, int b, int c, int d) {
  x[b] = (x[b] ^ _rotl32((x[a] + x[d]) & 0xFFFFFFFF, 7)) & 0xFFFFFFFF;
  x[c] = (x[c] ^ _rotl32((x[b] + x[a]) & 0xFFFFFFFF, 9)) & 0xFFFFFFFF;
  x[d] = (x[d] ^ _rotl32((x[c] + x[b]) & 0xFFFFFFFF, 13)) & 0xFFFFFFFF;
  x[a] = (x[a] ^ _rotl32((x[d] + x[c]) & 0xFFFFFFFF, 18)) & 0xFFFFFFFF;
}

void _salsa208Core(Uint32List x) {
  final original = Uint32List.fromList(x);
  for (var round = 0; round < 8; round += 2) {
    _salsaQuarterRound(x, 0, 4, 8, 12);
    _salsaQuarterRound(x, 5, 9, 13, 1);
    _salsaQuarterRound(x, 10, 14, 2, 6);
    _salsaQuarterRound(x, 15, 3, 7, 11);
    _salsaQuarterRound(x, 0, 1, 2, 3);
    _salsaQuarterRound(x, 5, 6, 7, 4);
    _salsaQuarterRound(x, 10, 11, 8, 9);
    _salsaQuarterRound(x, 15, 12, 13, 14);
  }
  for (var i = 0; i < 16; i++) {
    x[i] = (x[i] + original[i]) & 0xFFFFFFFF;
  }
}

void _scryptBlockMix(Uint32List input, Uint32List output, int r) {
  final blockWords = 32 * r;
  final x = Uint32List(16);
  x.setRange(0, 16, input, blockWords - 16);
  for (var i = 0; i < 2 * r; i++) {
    final offset = i * 16;
    for (var k = 0; k < 16; k++) {
      x[k] = (x[k] ^ input[offset + k]) & 0xFFFFFFFF;
    }
    _salsa208Core(x);
    final outputOffset = (i.isEven ? i ~/ 2 : r + i ~/ 2) * 16;
    output.setRange(outputOffset, outputOffset + 16, x);
  }
}

Uint32List _scryptWordsFromBytes(List<int> bytes) {
  final words = Uint32List(bytes.length ~/ 4);
  for (var i = 0; i < words.length; i++) {
    final offset = i * 4;
    words[i] =
        bytes[offset] |
        (bytes[offset + 1] << 8) |
        (bytes[offset + 2] << 16) |
        (bytes[offset + 3] << 24);
  }
  return words;
}

void _scryptWriteWords(List<int> destination, int offset, Uint32List words) {
  for (var i = 0; i < words.length; i++) {
    final value = words[i];
    final target = offset + i * 4;
    destination[target] = value & 0xFF;
    destination[target + 1] = (value >> 8) & 0xFF;
    destination[target + 2] = (value >> 16) & 0xFF;
    destination[target + 3] = (value >> 24) & 0xFF;
  }
}

Uint32List _scryptRomix(Uint32List block, int n, int r) {
  final blockWords = 32 * r;
  final v = Uint32List(n * blockWords);
  var x = Uint32List.fromList(block);
  var y = Uint32List(blockWords);
  for (var i = 0; i < n; i++) {
    v.setRange(i * blockWords, (i + 1) * blockWords, x);
    _scryptBlockMix(x, y, r);
    final swap = x;
    x = y;
    y = swap;
  }
  for (var i = 0; i < n; i++) {
    final j = x[blockWords - 16] & (n - 1);
    final offset = j * blockWords;
    for (var k = 0; k < blockWords; k++) {
      x[k] = (x[k] ^ v[offset + k]) & 0xFFFFFFFF;
    }
    _scryptBlockMix(x, y, r);
    final swap = x;
    x = y;
    y = swap;
  }
  return x;
}

List<int> _scryptPbkdf2Sha256(
  List<int> password,
  List<int> salt,
  int iterations,
  int keyLength,
) {
  final hmac = Hmac(sha256, password);
  final output = <int>[];
  var counter = 1;
  while (output.length < keyLength) {
    final block = Uint8List(salt.length + 4);
    block.setRange(0, salt.length, salt);
    block[salt.length] = (counter >> 24) & 0xFF;
    block[salt.length + 1] = (counter >> 16) & 0xFF;
    block[salt.length + 2] = (counter >> 8) & 0xFF;
    block[salt.length + 3] = counter & 0xFF;
    var u = hmac.convert(block).bytes;
    final mixed = List<int>.from(u);
    for (var iteration = 1; iteration < iterations; iteration++) {
      u = hmac.convert(u).bytes;
      for (var i = 0; i < mixed.length; i++) {
        mixed[i] ^= u[i];
      }
    }
    output.addAll(mixed);
    counter++;
  }
  return output.sublist(0, keyLength);
}

void _validateScryptParameters({
  required int n,
  required int r,
  required int p,
  required int keyLength,
}) {
  if (n < 2 || (n & (n - 1)) != 0) {
    throw ArgumentError('Cost N must be a power of two and at least 2.');
  }
  if (r < 1 || r > 64) {
    throw ArgumentError('Block size r must be between 1 and 64.');
  }
  if (p < 1 || p > 64) {
    throw ArgumentError('Parallelization p must be between 1 and 64.');
  }
  if (keyLength < 1 || keyLength > 1024) {
    throw ArgumentError('Derived key length must be between 1 and 1024 bytes.');
  }
  if (n * r > 262144) {
    throw ArgumentError('Scrypt parameters exceed the 32 MB memory limit.');
  }
}

/// Derives a key with scrypt (RFC 7914) using HMAC-SHA256, Salsa20/8, and
/// the specified cost parameters.
List<int> scryptDeriveKey(
  List<int> password,
  List<int> salt, {
  required int n,
  required int r,
  required int p,
  required int keyLength,
}) {
  _validateScryptParameters(n: n, r: r, p: p, keyLength: keyLength);
  final blockBytes = 128 * r;
  final blocks = _scryptPbkdf2Sha256(password, salt, 1, p * blockBytes);
  for (var index = 0; index < p; index++) {
    final offset = index * blockBytes;
    final words = _scryptWordsFromBytes(
      blocks.sublist(offset, offset + blockBytes),
    );
    final mixed = _scryptRomix(words, n, r);
    _scryptWriteWords(blocks, offset, mixed);
  }
  return _scryptPbkdf2Sha256(password, blocks, 1, keyLength);
}

/// Derives a key from UTF-8 password and salt strings and returns hex.
String scryptDeriveHex(
  String password,
  String salt, {
  int n = 1024,
  int r = 8,
  int p = 1,
  int keyLength = 32,
}) {
  final key = scryptDeriveKey(
    utf8.encode(password),
    utf8.encode(salt),
    n: n,
    r: r,
    p: p,
    keyLength: keyLength,
  );
  return key.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}

/// Derives a key from UTF-8 password and salt strings and returns Base64.
String scryptDeriveBase64(
  String password,
  String salt, {
  int n = 1024,
  int r = 8,
  int p = 1,
  int keyLength = 32,
}) {
  final key = scryptDeriveKey(
    utf8.encode(password),
    utf8.encode(salt),
    n: n,
    r: r,
    p: p,
    keyLength: keyLength,
  );
  return base64Encode(key);
}

class ScryptScreen extends StatefulWidget {
  const ScryptScreen({super.key});

  @override
  State<ScryptScreen> createState() => _ScryptScreenState();
}

class _ScryptScreenState extends State<ScryptScreen> {
  final _passwordController = TextEditingController(text: 'password');
  final _saltController = TextEditingController(text: 'NaCl');
  final _nController = TextEditingController(text: '1024');
  final _rController = TextEditingController(text: '8');
  final _pController = TextEditingController(text: '1');
  final _lengthController = TextEditingController(text: '32');

  @override
  void dispose() {
    _passwordController.dispose();
    _saltController.dispose();
    _nController.dispose();
    _rController.dispose();
    _pController.dispose();
    _lengthController.dispose();
    super.dispose();
  }

  int _readInt(TextEditingController controller, String label) {
    final value = int.tryParse(controller.text.trim());
    if (value == null) {
      throw FormatException('$label must be an integer.');
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var hex = '';
    var b64 = '';
    var parameters = '';
    var error = '';
    try {
      final n = _readInt(_nController, 'Cost N');
      final r = _readInt(_rController, 'Block size r');
      final p = _readInt(_pController, 'Parallelism p');
      final keyLength = _readInt(_lengthController, 'Key length');
      final key = scryptDeriveKey(
        utf8.encode(_passwordController.text),
        utf8.encode(_saltController.text),
        n: n,
        r: r,
        p: p,
        keyLength: keyLength,
      );
      hex = key.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
      b64 = base64Encode(key);
      parameters = 'N=$n, r=$r, p=$p, keyLength=$keyLength bytes';
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = 'Hex: $hex\nBase64: $b64\nParameters: $parameters';
    Widget numberField(
      TextEditingController controller,
      String label,
      String helper,
    ) {
      return TextField(
        controller: controller,
        onChanged: (_) => setState(() {}),
        keyboardType: TextInputType.number,
        style: const TextStyle(fontFamily: 'monospace'),
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          border: const OutlineInputBorder(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Scrypt Key Derivation')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Derive a key from a password and salt using scrypt (RFC 7914) with '
            'configurable cost N, block size r, parallelization p, and output '
            'length.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Password',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _saltController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Salt',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          numberField(
            _nController,
            'Cost N',
            'Power of two; 1024 for this UI, 16384+ recommended for passwords.',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: numberField(_rController, 'Block size r', '1–64'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: numberField(_pController, 'Parallelism p', '1–64'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          numberField(_lengthController, 'Key length (bytes)', '1–1024 bytes'),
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
                          'Derived key',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (hex.isNotEmpty) ...[
                    _detailRow(theme, 'Hex', hex),
                    _detailRow(theme, 'Base64', b64),
                    _detailRow(theme, 'Parameters', parameters),
                  ] else
                    Text(
                      'Enter parameters to derive a key.',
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
