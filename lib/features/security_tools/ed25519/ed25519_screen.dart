import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int ed25519MaxMessageBytes = 1000000;

final BigInt _ed25519P = (BigInt.one << 255) - BigInt.from(19);
final BigInt _ed25519L =
    (BigInt.one << 252) +
    BigInt.parse('27742317777372353535851937790883648493');

BigInt _ed25519Mod(BigInt value) => value % _ed25519P;

BigInt _ed25519Inv(BigInt value) =>
    value.modPow(_ed25519P - BigInt.two, _ed25519P);

final BigInt _ed25519D = _ed25519Mod(
  BigInt.from(-121665) * _ed25519Inv(BigInt.from(121666)),
);
final BigInt _ed25519SqrtM1 = BigInt.two.modPow(
  (_ed25519P - BigInt.one) >> 2,
  _ed25519P,
);

class _Ed25519Point {
  const _Ed25519Point({
    required this.x,
    required this.y,
    required this.z,
    required this.t,
  });

  final BigInt x;
  final BigInt y;
  final BigInt z;
  final BigInt t;
}

final _Ed25519Point _ed25519Identity = _Ed25519Point(
  x: BigInt.zero,
  y: BigInt.one,
  z: BigInt.one,
  t: BigInt.zero,
);

final _Ed25519Point _ed25519Base = _Ed25519Point(
  x: BigInt.parse(
    '15112221349535400772501151409588531511454012693041857206046113283949847762202',
  ),
  y: BigInt.parse(
    '46316835694926478169428394003475163141307993866256225615783033603165251855960',
  ),
  z: BigInt.one,
  t: _ed25519Mod(
    BigInt.parse(
          '15112221349535400772501151409588531511454012693041857206046113283949847762202',
        ) *
        BigInt.parse(
          '46316835694926478169428394003475163141307993866256225615783033603165251855960',
        ),
  ),
);

_Ed25519Point _ed25519Add(_Ed25519Point p, _Ed25519Point q) {
  final a = _ed25519Mod((p.y - p.x) * (q.y - q.x));
  final b = _ed25519Mod((p.y + p.x) * (q.y + q.x));
  final c = _ed25519Mod(p.t * BigInt.two * _ed25519D * q.t);
  final d = _ed25519Mod(p.z * BigInt.two * q.z);
  final e = _ed25519Mod(b - a);
  final f = _ed25519Mod(d - c);
  final g = _ed25519Mod(d + c);
  final h = _ed25519Mod(b + a);
  return _Ed25519Point(
    x: _ed25519Mod(e * f),
    y: _ed25519Mod(g * h),
    z: _ed25519Mod(f * g),
    t: _ed25519Mod(e * h),
  );
}

_Ed25519Point _ed25519Double(_Ed25519Point p) {
  final a = _ed25519Mod(p.x * p.x);
  final b = _ed25519Mod(p.y * p.y);
  final c = _ed25519Mod(BigInt.two * p.z * p.z);
  final d = _ed25519Mod(-a);
  final sum = _ed25519Mod(p.x + p.y);
  final e = _ed25519Mod(sum * sum - a - b);
  final g = _ed25519Mod(d + b);
  final f = _ed25519Mod(g - c);
  final h = _ed25519Mod(d - b);
  return _Ed25519Point(
    x: _ed25519Mod(e * f),
    y: _ed25519Mod(g * h),
    z: _ed25519Mod(f * g),
    t: _ed25519Mod(e * h),
  );
}

_Ed25519Point _ed25519ScalarMult(_Ed25519Point point, BigInt scalar) {
  var result = _ed25519Identity;
  var addend = point;
  var remaining = scalar;
  while (remaining > BigInt.zero) {
    if (remaining.isOdd) {
      result = _ed25519Add(result, addend);
    }
    addend = _ed25519Double(addend);
    remaining >>= 1;
  }
  return result;
}

void _validateEd25519Bytes(
  List<int> bytes, {
  required String label,
  int? expectedLength,
  int? maxLength,
}) {
  if (expectedLength != null && bytes.length != expectedLength) {
    throw FormatException('$label must be exactly $expectedLength bytes.');
  }
  if (maxLength != null && bytes.length > maxLength) {
    throw ArgumentError('$label must be at most $maxLength bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('$label bytes must be between 0 and 255.');
    }
  }
}

String _ed25519BytesToHex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

String ed25519ToHex(List<int> bytes) => _ed25519BytesToHex(bytes);

List<int> parseEd25519Hex(String input, {String label = 'Hex input'}) {
  final cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) {
    throw FormatException('$label is required.');
  }
  if (cleaned.length.isOdd) {
    throw FormatException('$label must have an even number of hex digits.');
  }
  if (cleaned.length > 2000000) {
    throw ArgumentError('$label must be at most 2000000 hex digits.');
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

BigInt _ed25519ScalarFromBytes(List<int> bytes) {
  var value = BigInt.zero;
  for (var i = bytes.length - 1; i >= 0; i--) {
    value = (value << 8) | BigInt.from(bytes[i]);
  }
  return value;
}

Uint8List _ed25519EncodeScalar(BigInt scalar) {
  final out = Uint8List(32);
  var value = scalar;
  for (var i = 0; i < 32; i++) {
    out[i] = (value & BigInt.from(0xFF)).toInt();
    value >>= 8;
  }
  return out;
}

Uint8List _ed25519ClampedScalar(List<int> digest) {
  final scalar = Uint8List.fromList(digest.sublist(0, 32));
  scalar[0] &= 248;
  scalar[31] &= 127;
  scalar[31] |= 64;
  return scalar;
}

Uint8List _ed25519EncodePoint(_Ed25519Point point) {
  final zInv = _ed25519Inv(point.z);
  final x = _ed25519Mod(point.x * zInv);
  final y = _ed25519Mod(point.y * zInv);
  final out = Uint8List(32);
  var value = y;
  for (var i = 0; i < 32; i++) {
    out[i] = (value & BigInt.from(0xFF)).toInt();
    value >>= 8;
  }
  if (x.isOdd) {
    out[31] |= 0x80;
  }
  return out;
}

_Ed25519Point? _ed25519DecodePoint(List<int> bytes) {
  if (bytes.length != 32) return null;
  final signBit = (bytes[31] >> 7) & 1;
  final yBytes = Uint8List.fromList(bytes);
  yBytes[31] &= 0x7F;
  var y = BigInt.zero;
  for (var i = 31; i >= 0; i--) {
    y = (y << 8) | BigInt.from(yBytes[i]);
  }
  if (y >= _ed25519P) return null;
  final y2 = _ed25519Mod(y * y);
  final u = _ed25519Mod(y2 - BigInt.one);
  final v = _ed25519Mod(_ed25519D * y2 + BigInt.one);
  final v3 = _ed25519Mod(v * v * v);
  final v7 = _ed25519Mod(v3 * v3 * v);
  final uv7 = _ed25519Mod(u * v7);
  var x = _ed25519Mod(
    u * v3 * uv7.modPow((_ed25519P - BigInt.from(5)) >> 3, _ed25519P),
  );
  if (x == BigInt.zero && signBit == 1) return null;
  final check = _ed25519Mod(v * x * x);
  if (check == u) {
    // Candidate is already a square root.
  } else if (check == _ed25519Mod(-u)) {
    x = _ed25519Mod(x * _ed25519SqrtM1);
  } else {
    return null;
  }
  if (_ed25519Mod(v * x * x) != u) return null;
  if (x.isOdd != (signBit == 1)) {
    x = _ed25519Mod(-x);
  }
  return _Ed25519Point(x: x, y: y, z: BigInt.one, t: _ed25519Mod(x * y));
}

Uint8List ed25519PublicKey(List<int> seed) {
  _validateEd25519Bytes(seed, label: 'Ed25519 seed', expectedLength: 32);
  final digest = crypto.sha512.convert(seed).bytes;
  final scalar = _ed25519ScalarFromBytes(_ed25519ClampedScalar(digest));
  return _ed25519EncodePoint(_ed25519ScalarMult(_ed25519Base, scalar));
}

Uint8List ed25519Sign(List<int> seed, List<int> message) {
  _validateEd25519Bytes(seed, label: 'Ed25519 seed', expectedLength: 32);
  _validateEd25519Bytes(
    message,
    label: 'Message',
    maxLength: ed25519MaxMessageBytes,
  );
  final digest = Uint8List.fromList(crypto.sha512.convert(seed).bytes);
  final scalar = _ed25519ScalarFromBytes(_ed25519ClampedScalar(digest));
  final prefix = digest.sublist(32);
  final publicKey = ed25519PublicKey(seed);
  final r = _ed25519ScalarFromBytes(
    crypto.sha512.convert([...prefix, ...message]).bytes,
  );
  final rEncoded = _ed25519EncodePoint(_ed25519ScalarMult(_ed25519Base, r));
  final k = _ed25519ScalarFromBytes(
    crypto.sha512.convert([...rEncoded, ...publicKey, ...message]).bytes,
  );
  final s = (r + k * scalar) % _ed25519L;
  final signature = Uint8List(64);
  signature.setRange(0, 32, rEncoded);
  signature.setRange(32, 64, _ed25519EncodeScalar(s));
  return signature;
}

bool ed25519Verify(
  List<int> publicKey,
  List<int> message,
  List<int> signature,
) {
  _validateEd25519Bytes(publicKey, label: 'Public key', expectedLength: 32);
  _validateEd25519Bytes(
    message,
    label: 'Message',
    maxLength: ed25519MaxMessageBytes,
  );
  _validateEd25519Bytes(signature, label: 'Signature', expectedLength: 64);
  final rBytes = signature.sublist(0, 32);
  final s = _ed25519ScalarFromBytes(signature.sublist(32));
  if (s >= _ed25519L) return false;
  final publicPoint = _ed25519DecodePoint(publicKey);
  final rPoint = _ed25519DecodePoint(rBytes);
  if (publicPoint == null || rPoint == null) return false;
  final k = _ed25519ScalarFromBytes(
    crypto.sha512.convert([...rBytes, ...publicKey, ...message]).bytes,
  );
  final left = _ed25519ScalarMult(_ed25519Base, s);
  final right = _ed25519Add(rPoint, _ed25519ScalarMult(publicPoint, k));
  final leftBytes = _ed25519EncodePoint(left);
  final rightBytes = _ed25519EncodePoint(right);
  for (var i = 0; i < 32; i++) {
    if (leftBytes[i] != rightBytes[i]) return false;
  }
  return true;
}

enum Ed25519Operation { sign, verify }

extension Ed25519OperationLabel on Ed25519Operation {
  String get label => switch (this) {
    Ed25519Operation.sign => 'Sign',
    Ed25519Operation.verify => 'Verify',
  };
}

class Ed25519Screen extends StatefulWidget {
  const Ed25519Screen({super.key});

  @override
  State<Ed25519Screen> createState() => _Ed25519ScreenState();
}

class _Ed25519ScreenState extends State<Ed25519Screen> {
  final _seedController = TextEditingController(
    text: '9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60',
  );
  final _signMessageController = TextEditingController(
    text: 'Dexor offline tools',
  );
  final _verifyKeyController = TextEditingController(
    text: '3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c',
  );
  final _verifyMessageController = TextEditingController(text: 'r');
  final _verifySignatureController = TextEditingController(
    text:
        '92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da'
        '085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00',
  );
  Ed25519Operation _operation = Ed25519Operation.sign;

  @override
  void dispose() {
    _seedController.dispose();
    _signMessageController.dispose();
    _verifyKeyController.dispose();
    _verifyMessageController.dispose();
    _verifySignatureController.dispose();
    super.dispose();
  }

  void _generateSeed() {
    final random = math.Random.secure();
    final seed = List<int>.generate(32, (_) => random.nextInt(256));
    setState(() {
      _seedController.text = ed25519ToHex(seed);
      _operation = Ed25519Operation.sign;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    var valid = false;
    try {
      if (_operation == Ed25519Operation.sign) {
        final seed = parseEd25519Hex(
          _seedController.text,
          label: 'Ed25519 seed',
        );
        if (seed.length != 32) {
          throw const FormatException('Ed25519 seed must be exactly 32 bytes.');
        }
        final message = utf8.encode(_signMessageController.text);
        final publicKey = ed25519PublicKey(seed);
        final signature = ed25519Sign(seed, message);
        output =
            'Public key: ${ed25519ToHex(publicKey)}\n'
            'Signature: ${ed25519ToHex(signature)}';
        details =
            'Ed25519 · ${message.length} message byte(s) · '
            '64-byte signature';
      } else {
        final publicKey = parseEd25519Hex(
          _verifyKeyController.text,
          label: 'Public key',
        );
        final signature = parseEd25519Hex(
          _verifySignatureController.text,
          label: 'Signature',
        );
        if (publicKey.length != 32) {
          throw const FormatException('Public key must be exactly 32 bytes.');
        }
        if (signature.length != 64) {
          throw const FormatException('Signature must be exactly 64 bytes.');
        }
        final message = utf8.encode(_verifyMessageController.text);
        valid = ed25519Verify(publicKey, message, signature);
        output = valid ? 'VALID signature' : 'INVALID signature';
        details =
            'Ed25519 · ${message.length} message byte(s) · '
            '${publicKey.length}-byte public key';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = '$output\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('Ed25519 Signer & Verifier')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Derive Ed25519 public keys, sign UTF-8 messages, and verify '
            'RFC 8032 signatures offline.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<Ed25519Operation>(
            segments: [
              for (final operation in Ed25519Operation.values)
                ButtonSegment(
                  value: operation,
                  label: Text(operation.label),
                  icon: Icon(
                    operation == Ed25519Operation.sign
                        ? Icons.draw_outlined
                        : Icons.verified_outlined,
                  ),
                ),
            ],
            selected: {_operation},
            onSelectionChanged: (selection) {
              setState(() => _operation = selection.first);
            },
          ),
          const SizedBox(height: 16),
          if (_operation == Ed25519Operation.sign) ...[
            TextField(
              controller: _seedController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Seed (hex)',
                helperText: '32-byte Ed25519 private seed.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: _generateSeed,
                icon: const Icon(Icons.casino_outlined),
                label: const Text('Random seed'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _signMessageController,
              minLines: 3,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Message',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
          ] else ...[
            TextField(
              controller: _verifyKeyController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Public key (hex)',
                helperText: '32-byte Ed25519 public key.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _verifyMessageController,
              minLines: 2,
              maxLines: 6,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Message',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _verifySignatureController,
              minLines: 3,
              maxLines: 6,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Signature (hex)',
                helperText: '64-byte Ed25519 signature.',
                alignLabelWithHint: true,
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
                          _operation == Ed25519Operation.sign
                              ? 'Key & signature'
                              : 'Verification result',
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
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 15,
                      color:
                          _operation == Ed25519Operation.verify &&
                              output.isNotEmpty
                          ? (valid
                                ? theme.colorScheme.primary
                                : theme.colorScheme.error)
                          : null,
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
