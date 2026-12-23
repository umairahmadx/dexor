import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../base58/base58_screen.dart' show base58Decode, base58Encode;

Uint8List _doubleSha256(List<int> data) {
  final first = sha256.convert(data).bytes;
  return Uint8List.fromList(sha256.convert(first).bytes);
}

/// Encodes bytes with a 4-byte double-SHA256 Base58Check checksum.
String base58CheckEncode(List<int> payload) {
  if (payload.isEmpty) {
    throw ArgumentError('Base58Check payload must not be empty.');
  }
  if (payload.length > 100000) {
    throw ArgumentError('Base58Check payload must be at most 100000 bytes.');
  }
  final checksum = _doubleSha256(payload).sublist(0, 4);
  return base58Encode([...payload, ...checksum]);
}

/// Decodes Base58Check data and verifies its 4-byte checksum.
Uint8List base58CheckDecode(String input) {
  if (input.length > 200000) {
    throw ArgumentError('Base58Check input must be at most 200000 characters.');
  }
  final decoded = base58Decode(input);
  if (decoded.length < 4) {
    throw const FormatException('Base58Check data is too short.');
  }
  final payload = decoded.sublist(0, decoded.length - 4);
  final checksum = decoded.sublist(decoded.length - 4);
  final expected = _doubleSha256(payload).sublist(0, 4);
  for (var index = 0; index < 4; index++) {
    if (checksum[index] != expected[index]) {
      throw const FormatException('Base58Check checksum mismatch.');
    }
  }
  return Uint8List.fromList(payload);
}

List<int> parseBase58CheckHex(String input, {String label = 'Hex'}) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return const [];
  if (trimmed.length > 200000) {
    throw ArgumentError('$label must be at most 200000 characters.');
  }
  if (trimmed.length.isOdd) {
    throw FormatException('$label must have an even number of hex digits.');
  }
  if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(trimmed)) {
    throw FormatException('$label contains invalid hex characters.');
  }
  return <int>[
    for (var index = 0; index < trimmed.length; index += 2)
      int.parse(trimmed.substring(index, index + 2), radix: 16),
  ];
}

String _hex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

class Base58CheckScreen extends StatefulWidget {
  const Base58CheckScreen({super.key});

  @override
  State<Base58CheckScreen> createState() => _Base58CheckScreenState();
}

class _Base58CheckScreenState extends State<Base58CheckScreen> {
  final _versionController = TextEditingController(text: '00');
  final _payloadController = TextEditingController(
    text: '62e907b15cbf27d5425399ebf6f0fb50ebb88f18',
  );
  final _encodedController = TextEditingController(
    text: '1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNa',
  );
  bool _encode = true;

  @override
  void dispose() {
    _versionController.dispose();
    _payloadController.dispose();
    _encodedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    if (_encode) {
      try {
        final version = parseBase58CheckHex(
          _versionController.text,
          label: 'Version byte',
        );
        if (version.length != 1) {
          throw const FormatException(
            'Version must be exactly one byte (two hex digits).',
          );
        }
        final payload = parseBase58CheckHex(
          _payloadController.text,
          label: 'Payload hex',
        );
        output = base58CheckEncode([...version, ...payload]);
        details =
            'Version: 0x${_hex(version)} | Payload: ${payload.length} byte(s) | Checksum: 4 bytes';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        final decoded = base58CheckDecode(_encodedController.text);
        if (decoded.isEmpty) {
          throw const FormatException('Decoded payload is empty.');
        }
        final version = decoded.sublist(0, 1);
        final payload = decoded.sublist(1);
        output = _hex(payload);
        details =
            'Version: 0x${_hex(version)} | Payload: ${payload.length} byte(s)';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Base58Check Encoder/Decoder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode a version byte and payload with a double-SHA256 Base58Check '
            'checksum, or decode and verify a Base58Check string.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Encode')),
              ButtonSegment(value: false, label: Text('Decode')),
            ],
            selected: {_encode},
            onSelectionChanged: (selection) =>
                setState(() => _encode = selection.first),
          ),
          const SizedBox(height: 16),
          if (_encode) ...[
            Row(
              children: [
                SizedBox(
                  width: 140,
                  child: TextField(
                    controller: _versionController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontFamily: 'monospace'),
                    decoration: const InputDecoration(
                      labelText: 'Version (hex)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _payloadController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontFamily: 'monospace'),
                    decoration: const InputDecoration(
                      labelText: 'Payload hex',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ] else
            TextField(
              controller: _encodedController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Base58Check input',
                alignLabelWithHint: true,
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
                          _encode ? 'Base58Check output' : 'Decoded payload',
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
                    style: const TextStyle(fontFamily: 'monospace'),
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
