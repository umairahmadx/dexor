import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int _poly1305MaxMessageBytes = 100000;

BigInt _poly1305LittleEndian(List<int> bytes) {
  var value = BigInt.zero;
  for (var index = bytes.length - 1; index >= 0; index--) {
    value = (value << 8) | BigInt.from(bytes[index]);
  }
  return value;
}

List<int> _poly1305LeBytes(BigInt value, int length) {
  final output = List<int>.filled(length, 0);
  final mask = BigInt.from(0xFF);
  var remaining = value;
  for (var index = 0; index < length; index++) {
    output[index] = (remaining & mask).toInt();
    remaining >>= 8;
  }
  return output;
}

String _formatPoly1305Hex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

/// Computes a 16-byte Poly1305 authenticator tag as defined in RFC 8439.
List<int> poly1305Tag({required List<int> key, required List<int> message}) {
  if (key.length != 32) {
    throw ArgumentError('Poly1305 key must be exactly 32 bytes.');
  }
  for (final byte in key) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Poly1305 key bytes must be between 0 and 255.');
    }
  }
  if (message.length > _poly1305MaxMessageBytes) {
    throw ArgumentError(
      'Poly1305 message must be at most $_poly1305MaxMessageBytes bytes.',
    );
  }
  for (final byte in message) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Poly1305 message bytes must be between 0 and 255.');
    }
  }
  final rBytes = List<int>.from(key.sublist(0, 16));
  rBytes[3] &= 15;
  rBytes[7] &= 15;
  rBytes[11] &= 15;
  rBytes[15] &= 15;
  rBytes[4] &= 252;
  rBytes[8] &= 252;
  rBytes[12] &= 252;
  final r = _poly1305LittleEndian(rBytes);
  final s = _poly1305LittleEndian(key.sublist(16, 32));
  final prime = (BigInt.one << 130) - BigInt.from(5);
  final tagMask = (BigInt.one << 128) - BigInt.one;
  var accumulator = BigInt.zero;
  var offset = 0;
  while (offset < message.length) {
    final end = offset + 16 > message.length ? message.length : offset + 16;
    final block = <int>[...message.sublist(offset, end), 1];
    accumulator = ((accumulator + _poly1305LittleEndian(block)) * r) % prime;
    offset = end;
  }
  final tag = (accumulator + s) & tagMask;
  return _poly1305LeBytes(tag, 16);
}

/// Computes a Poly1305 tag and returns it as 32 lowercase hex characters.
String poly1305TagHex({required List<int> key, required List<int> message}) =>
    _formatPoly1305Hex(poly1305Tag(key: key, message: message));

/// Parses hex bytes separated by whitespace, colons, hyphens, or commas.
List<int> parsePoly1305Hex(String input, {String label = 'Hex input'}) {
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

class Poly1305Screen extends StatefulWidget {
  const Poly1305Screen({super.key});

  @override
  State<Poly1305Screen> createState() => _Poly1305ScreenState();
}

class _Poly1305ScreenState extends State<Poly1305Screen> {
  final _keyController = TextEditingController(
    text:
        '85d6be7857556d337f4452fe42d506a8'
        '0103808afb0db2fd4abff6af4149f51b',
  );
  final _messageController = TextEditingController(
    text: 'Cryptographic Forum Research Group',
  );

  @override
  void dispose() {
    _keyController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var tag = '';
    var details = '';
    var error = '';
    try {
      final key = parsePoly1305Hex(_keyController.text, label: 'Key');
      if (key.length != 32) {
        throw const FormatException(
          'Key must be exactly 32 bytes (64 hex characters).',
        );
      }
      final message = _messageController.text;
      final messageBytes = utf8.encode(message);
      tag = poly1305TagHex(key: key, message: messageBytes);
      details =
          'Key: ${key.length} bytes · Message: ${messageBytes.length} bytes · '
          'Tag: 16 bytes';
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = 'Poly1305 tag: $tag\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('Poly1305 MAC')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compute a 16-byte Poly1305 message authentication tag (RFC 8439) '
            'for UTF-8 text using a one-time 32-byte key split into r and s.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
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
          const SizedBox(height: 12),
          TextField(
            controller: _messageController,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Message',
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
                          'Authentication tag',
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
                    tag,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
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
