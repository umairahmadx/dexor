import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _normalizeHkdfHash(String input) {
  final normalized = input.trim().toLowerCase().replaceAll('-', '');
  if (normalized == 'sha1' ||
      normalized == 'sha256' ||
      normalized == 'sha512') {
    return normalized;
  }
  throw ArgumentError(
    'Unsupported hash algorithm "$input". Use sha1, sha256, or sha512.',
  );
}

Hash _hkdfHash(String normalized) {
  return switch (normalized) {
    'sha1' => sha1,
    'sha256' => sha256,
    'sha512' => sha512,
    _ => throw ArgumentError('Unsupported HKDF hash "$normalized".'),
  };
}

int _hkdfDigestLength(String normalized) {
  return switch (normalized) {
    'sha1' => 20,
    'sha256' => 32,
    'sha512' => 64,
    _ => throw ArgumentError('Unsupported HKDF hash "$normalized".'),
  };
}

/// HKDF-Extract from RFC 5869: PRK = HMAC-Hash(salt, IKM).
List<int> hkdfExtract({
  required List<int> ikm,
  List<int> salt = const [],
  String hash = 'sha256',
}) {
  final algorithm = _normalizeHkdfHash(hash);
  final effectiveSalt = salt.isEmpty
      ? List<int>.filled(_hkdfDigestLength(algorithm), 0)
      : salt;
  final hmac = Hmac(_hkdfHash(algorithm), effectiveSalt);
  return hmac.convert(ikm).bytes;
}

/// HKDF-Expand from RFC 5869: expands [prk] with [info] to [length] bytes.
List<int> hkdfExpand({
  required List<int> prk,
  List<int> info = const [],
  required int length,
  String hash = 'sha256',
}) {
  final algorithm = _normalizeHkdfHash(hash);
  final digestLength = _hkdfDigestLength(algorithm);
  if (prk.isEmpty) {
    throw ArgumentError('PRK must not be empty.');
  }
  if (length < 0) {
    throw ArgumentError('Output length must be zero or greater.');
  }
  final maximum = 255 * digestLength;
  if (length > maximum) {
    throw ArgumentError(
      'Output length exceeds 255 × hash length ($maximum bytes).',
    );
  }
  if (length == 0) return const [];
  final hmac = Hmac(_hkdfHash(algorithm), prk);
  final output = <int>[];
  var previous = const <int>[];
  var counter = 1;
  while (output.length < length) {
    previous = hmac.convert([...previous, ...info, counter]).bytes;
    output.addAll(previous);
    counter++;
  }
  return output.sublist(0, length);
}

/// Combined HKDF-Extract and HKDF-Expand.
List<int> hkdfDerive({
  required List<int> ikm,
  List<int> salt = const [],
  List<int> info = const [],
  required int length,
  String hash = 'sha256',
}) {
  final prk = hkdfExtract(ikm: ikm, salt: salt, hash: hash);
  return hkdfExpand(prk: prk, info: info, length: length, hash: hash);
}

String _hkdfHex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

class HkdfScreen extends StatefulWidget {
  const HkdfScreen({super.key});

  @override
  State<HkdfScreen> createState() => _HkdfScreenState();
}

class _HkdfScreenState extends State<HkdfScreen> {
  final _ikmController = TextEditingController(text: 'input-key-material');
  final _saltController = TextEditingController(text: 'salt');
  final _infoController = TextEditingController(text: 'context');
  final _lengthController = TextEditingController(text: '32');
  String _hash = 'sha256';

  @override
  void dispose() {
    _ikmController.dispose();
    _saltController.dispose();
    _infoController.dispose();
    _lengthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var hex = '';
    var b64 = '';
    var prkHex = '';
    var parameters = '';
    var error = '';
    try {
      final length = int.tryParse(_lengthController.text.trim());
      if (length == null) {
        throw const FormatException('Output length must be an integer.');
      }
      final algorithm = _normalizeHkdfHash(_hash);
      final prk = hkdfExtract(
        ikm: utf8.encode(_ikmController.text),
        salt: utf8.encode(_saltController.text),
        hash: algorithm,
      );
      final key = hkdfExpand(
        prk: prk,
        info: utf8.encode(_infoController.text),
        length: length,
        hash: algorithm,
      );
      hex = _hkdfHex(key);
      b64 = base64Encode(key);
      prkHex = _hkdfHex(prk);
      final hashLabel = switch (algorithm) {
        'sha1' => 'SHA-1',
        'sha256' => 'SHA-256',
        _ => 'SHA-512',
      };
      parameters = '$hashLabel, $length bytes';
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report =
        'Hex: $hex\nBase64: $b64\nPRK (hex): $prkHex\nParameters: $parameters';
    return Scaffold(
      appBar: AppBar(title: const Text('HKDF Key Derivation')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Derive keys from input keying material using HKDF (RFC 5869) with '
            'HMAC-SHA1, SHA-256, or SHA-512, optional salt and info, and '
            'configurable output length.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _ikmController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'IKM (input key material)',
              helperText: 'UTF-8 text used as input keying material.',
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
              helperText: 'Optional UTF-8 salt; empty uses hash-length zeros.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _infoController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Info',
              helperText: 'Optional UTF-8 context/application info.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _hash,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Hash algorithm',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'sha256', child: Text('SHA-256')),
                    DropdownMenuItem(value: 'sha1', child: Text('SHA-1')),
                    DropdownMenuItem(value: 'sha512', child: Text('SHA-512')),
                  ],
                  onChanged: (value) =>
                      setState(() => _hash = value ?? 'sha256'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _lengthController,
                  onChanged: (_) => setState(() {}),
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Output length (bytes)',
                    helperText: '1–8160 bytes for SHA-256.',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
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
                    _detailRow(theme, 'PRK (hex)', prkHex),
                    _detailRow(theme, 'Parameters', parameters),
                  ] else
                    Text(
                      'Enter valid HKDF inputs to derive a key.',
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
