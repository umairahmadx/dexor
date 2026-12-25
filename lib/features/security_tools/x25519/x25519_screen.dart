import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int x25519KeyLength = 32;

final BigInt _x25519Prime = (BigInt.one << 255) - BigInt.from(19);
final BigInt _x25519BaseA24 = BigInt.from(121665);
final List<int> _x25519BasePoint = List<int>.filled(32, 0)..[0] = 9;

BigInt _x25519Mod(BigInt value) {
  final remainder = value % _x25519Prime;
  return remainder.isNegative ? remainder + _x25519Prime : remainder;
}

void _validateX25519Bytes(List<int> bytes, String label) {
  if (bytes.length != x25519KeyLength) {
    throw ArgumentError('$label must be exactly 32 bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('$label bytes must be between 0 and 255.');
    }
  }
}

BigInt _decodeX25519LittleEndian(List<int> bytes, {bool maskTopBit = false}) {
  final copy = List<int>.from(bytes);
  if (maskTopBit) copy[31] &= 0x7F;
  var value = BigInt.zero;
  for (var index = copy.length - 1; index >= 0; index--) {
    value = (value << 8) | BigInt.from(copy[index] & 0xFF);
  }
  return value;
}

List<int> _encodeX25519LittleEndian(BigInt value) {
  final output = List<int>.filled(x25519KeyLength, 0);
  var remaining = value;
  for (var index = 0; index < x25519KeyLength; index++) {
    output[index] = (remaining & BigInt.from(0xFF)).toInt();
    remaining >>= 8;
  }
  return output;
}

List<int> _x25519ScalarMult(List<int> scalar, List<int> uCoordinate) {
  final clamped = List<int>.from(scalar);
  clamped[0] &= 248;
  clamped[31] &= 127;
  clamped[31] |= 64;
  final k = _decodeX25519LittleEndian(clamped);
  final x1 = _decodeX25519LittleEndian(uCoordinate, maskTopBit: true);
  var x2 = BigInt.one;
  var z2 = BigInt.zero;
  var x3 = x1;
  var z3 = BigInt.one;
  var swap = 0;

  for (var bitIndex = 254; bitIndex >= 0; bitIndex--) {
    final bit = ((k >> bitIndex) & BigInt.one).toInt();
    swap ^= bit;
    if (swap == 1) {
      final tempX = x2;
      x2 = x3;
      x3 = tempX;
      final tempZ = z2;
      z2 = z3;
      z3 = tempZ;
    }
    swap = bit;
    final a = _x25519Mod(x2 + z2);
    final aa = _x25519Mod(a * a);
    final b = _x25519Mod(x2 - z2);
    final bb = _x25519Mod(b * b);
    final e = _x25519Mod(aa - bb);
    final c = _x25519Mod(x3 + z3);
    final d = _x25519Mod(x3 - z3);
    final da = _x25519Mod(d * a);
    final cb = _x25519Mod(c * b);
    x3 = _x25519Mod((da + cb) * (da + cb));
    z3 = _x25519Mod(x1 * _x25519Mod((da - cb) * (da - cb)));
    x2 = _x25519Mod(aa * bb);
    z2 = _x25519Mod(e * _x25519Mod(aa + _x25519BaseA24 * e));
  }
  if (swap == 1) {
    final tempX = x2;
    x2 = x3;
    x3 = tempX;
    final tempZ = z2;
    z2 = z3;
    z3 = tempZ;
  }
  final inverse = z2.modPow(_x25519Prime - BigInt.two, _x25519Prime);
  return _encodeX25519LittleEndian(_x25519Mod(x2 * inverse));
}

/// Computes the RFC 7748 X25519 scalar multiplication of [scalar] by
/// [uCoordinate].
List<int> x25519ScalarMult(List<int> scalar, List<int> uCoordinate) {
  _validateX25519Bytes(scalar, 'X25519 scalar');
  _validateX25519Bytes(uCoordinate, 'X25519 u-coordinate');
  return _x25519ScalarMult(scalar, uCoordinate);
}

/// Derives the 32-byte X25519 public key for a private scalar.
List<int> x25519PublicKey(List<int> scalar) {
  _validateX25519Bytes(scalar, 'X25519 private scalar');
  return _x25519ScalarMult(scalar, _x25519BasePoint);
}

/// Derives the X25519 shared secret. Throws [FormatException] if the result
/// is the all-zero low-order point shared secret.
List<int> x25519SharedSecret(List<int> privateScalar, List<int> peerPublicKey) {
  _validateX25519Bytes(privateScalar, 'X25519 private scalar');
  _validateX25519Bytes(peerPublicKey, 'X25519 peer public key');
  final secret = _x25519ScalarMult(privateScalar, peerPublicKey);
  if (secret.every((byte) => byte == 0)) {
    throw const FormatException(
      'X25519 shared secret is all zero; reject this peer public key.',
    );
  }
  return secret;
}

/// Parses a 32-byte X25519 value from hex, optionally prefixed with `0x`.
List<int> parseX25519Hex(String input, {String label = 'X25519 value'}) {
  var text = input.trim();
  if (text.startsWith('0x') || text.startsWith('0X')) {
    text = text.substring(2);
  }
  text = text.replaceAll(RegExp(r'[\s:]+'), '');
  if (text.isEmpty) {
    throw FormatException('$label is required.');
  }
  if (text.length.isOdd) {
    throw FormatException('$label hex must contain an even number of digits.');
  }
  if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(text)) {
    throw FormatException('$label contains non-hex characters.');
  }
  final bytes = <int>[
    for (var index = 0; index < text.length; index += 2)
      int.parse(text.substring(index, index + 2), radix: 16),
  ];
  if (bytes.length != x25519KeyLength) {
    throw FormatException('$label must be exactly 32 bytes (64 hex digits).');
  }
  return bytes;
}

String formatX25519Hex(List<int> bytes) =>
    bytes.map((byte) => (byte & 0xFF).toRadixString(16).padLeft(2, '0')).join();

class X25519Screen extends StatefulWidget {
  const X25519Screen({super.key});

  @override
  State<X25519Screen> createState() => _X25519ScreenState();
}

class _X25519ScreenState extends State<X25519Screen> {
  final _privateController = TextEditingController(
    text: '77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a',
  );
  final _peerController = TextEditingController(
    text: 'de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f',
  );

  @override
  void dispose() {
    _privateController.dispose();
    _peerController.dispose();
    super.dispose();
  }

  void _generateScalar() {
    final random = Random.secure();
    final bytes = List<int>.generate(
      x25519KeyLength,
      (_) => random.nextInt(256),
    );
    bytes[0] &= 248;
    bytes[31] &= 127;
    bytes[31] |= 64;
    setState(() {
      _privateController.text = formatX25519Hex(bytes);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var publicKeyHex = '';
    var sharedSecretHex = '';
    var details = '';
    var error = '';
    try {
      final privateScalar = parseX25519Hex(
        _privateController.text,
        label: 'Private scalar',
      );
      final publicKey = x25519PublicKey(privateScalar);
      publicKeyHex = formatX25519Hex(publicKey);
      final peerText = _peerController.text.trim();
      if (peerText.isNotEmpty) {
        final peerPublicKey = parseX25519Hex(
          peerText,
          label: 'Peer public key',
        );
        final sharedSecret = x25519SharedSecret(privateScalar, peerPublicKey);
        sharedSecretHex = formatX25519Hex(sharedSecret);
        details =
            'Public key: 32 bytes · Shared secret: 32 bytes · '
            'Curve25519 base point u=9';
      } else {
        details = 'Public key: 32 bytes · Enter a peer public key for ECDH.';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report =
        'Public key (hex):\n$publicKeyHex\n\n'
        'Shared secret (hex):\n$sharedSecretHex\n\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('X25519 Key Exchange')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Derive an RFC 7748 X25519 public key from a 32-byte private '
            'scalar and compute the Curve25519 shared secret with a peer '
            'public key. All arithmetic runs locally with BigInt.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _privateController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Private scalar (hex)',
              helperText: '32 bytes (64 hex digits); clamped per RFC 7748.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _generateScalar,
              icon: const Icon(Icons.casino_outlined),
              label: const Text('Generate random scalar'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _peerController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Peer public key (hex)',
              helperText:
                  '32-byte peer public key; leave blank for public key only.',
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
                          'X25519 output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Public key (hex)', style: theme.textTheme.labelMedium),
                  const SizedBox(height: 4),
                  SelectableText(
                    publicKeyHex,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                  if (sharedSecretHex.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Shared secret (hex)',
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      sharedSecretHex,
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
