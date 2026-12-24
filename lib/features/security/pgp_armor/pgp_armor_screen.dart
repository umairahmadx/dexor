import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// A decoded OpenPGP ASCII armor block.
class PgpArmorBlock {
  const PgpArmorBlock({
    required this.type,
    required this.headers,
    required this.data,
    required this.crc24,
  });

  final String type;
  final Map<String, String> headers;
  final List<int> data;
  final int crc24;
}

/// Computes the RFC 4880 OpenPGP ASCII armor CRC-24 checksum.
int pgpCrc24(List<int> data) {
  var crc = 0xB704CE;
  for (final byte in data) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Data bytes must be between 0 and 255.');
    }
    crc ^= byte << 16;
    for (var bit = 0; bit < 8; bit++) {
      crc <<= 1;
      if ((crc & 0x1000000) != 0) {
        crc ^= 0x1864CFB;
      }
    }
  }
  return crc & 0xFFFFFF;
}

String _crc24Base64(int crc) {
  final bytes = <int>[(crc >> 16) & 0xFF, (crc >> 8) & 0xFF, crc & 0xFF];
  return base64Encode(bytes);
}

/// Encodes bytes as an ASCII armored OpenPGP block with a CRC-24 checksum.
String encodePgpArmor(
  List<int> data, {
  String blockType = 'PGP MESSAGE',
  Map<String, String> headers = const <String, String>{},
  int lineLength = 64,
}) {
  final type = blockType.trim();
  if (!RegExp(r'^[A-Z0-9][A-Z0-9 ]*$').hasMatch(type) || type.length > 64) {
    throw ArgumentError(
      'Armor block type must be uppercase letters, digits, and spaces.',
    );
  }
  if (lineLength < 1 || lineLength > 1024) {
    throw ArgumentError('Armor line length must be between 1 and 1024.');
  }
  for (final entry in headers.entries) {
    if (!RegExp(r'^[A-Za-z][A-Za-z0-9-]*$').hasMatch(entry.key) ||
        entry.key.length > 64) {
      throw ArgumentError('Invalid armor header name: ${entry.key}');
    }
    if (entry.value.contains('\n') ||
        entry.value.contains('\r') ||
        entry.value.length > 512) {
      throw ArgumentError('Invalid armor header value for ${entry.key}.');
    }
  }
  final body = base64Encode(data);
  final lines = <String>['-----BEGIN $type-----'];
  for (final entry in headers.entries) {
    lines.add('${entry.key}: ${entry.value}');
  }
  lines.add('');
  for (var offset = 0; offset < body.length; offset += lineLength) {
    final end = offset + lineLength < body.length
        ? offset + lineLength
        : body.length;
    lines.add(body.substring(offset, end));
  }
  lines.add('=${_crc24Base64(pgpCrc24(data))}');
  lines.add('-----END $type-----');
  return '${lines.join('\n')}\n';
}

/// Decodes a single ASCII armored OpenPGP block and verifies its CRC-24.
PgpArmorBlock decodePgpArmor(String armored) {
  if (armored.length > 500000) {
    throw ArgumentError('Armored input must be at most 500000 characters.');
  }
  final normalized = armored
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final lines = normalized.split('\n');
  var start = 0;
  while (start < lines.length && lines[start].trim().isEmpty) {
    start++;
  }
  var end = lines.length - 1;
  while (end >= start && lines[end].trim().isEmpty) {
    end--;
  }
  if (start >= end) {
    throw const FormatException('PGP armor input is required.');
  }
  final beginLine = lines[start].trim();
  final endLine = lines[end].trim();
  final beginMatch = RegExp(
    r'^-----BEGIN ([A-Z0-9 ]+)-----$',
  ).firstMatch(beginLine);
  if (beginMatch == null) {
    throw const FormatException('Missing PGP armor BEGIN line.');
  }
  final type = beginMatch.group(1)!;
  final endMatch = RegExp(r'^-----END ([A-Z0-9 ]+)-----$').firstMatch(endLine);
  if (endMatch == null || endMatch.group(1) != type) {
    throw const FormatException('Missing or mismatched PGP armor END line.');
  }
  var blankIndex = -1;
  for (var index = start + 1; index < end; index++) {
    if (lines[index].trim().isEmpty) {
      blankIndex = index;
      break;
    }
  }
  if (blankIndex < 0) {
    throw const FormatException(
      'PGP armor is missing the blank line before data.',
    );
  }
  final headers = <String, String>{};
  for (var index = start + 1; index < blankIndex; index++) {
    final line = lines[index].trim();
    if (line.isEmpty) continue;
    final match = RegExp(
      r'^([A-Za-z][A-Za-z0-9-]*):[ \t]*(.*)$',
    ).firstMatch(line);
    if (match == null) {
      throw FormatException('Malformed PGP armor header: $line');
    }
    headers[match.group(1)!] = match.group(2)!.trim();
  }
  if (end - 1 <= blankIndex) {
    throw const FormatException('Missing PGP armor checksum line.');
  }
  final checksumLine = lines[end - 1].trim();
  if (!RegExp(r'^=[A-Za-z0-9+/]{4}$').hasMatch(checksumLine)) {
    throw const FormatException('Invalid PGP armor checksum line.');
  }
  final checksumBytes = base64Decode(checksumLine.substring(1));
  if (checksumBytes.length != 3) {
    throw const FormatException('Invalid PGP armor checksum line.');
  }
  final expectedCrc =
      (checksumBytes[0] << 16) | (checksumBytes[1] << 8) | checksumBytes[2];
  final bodyBuffer = StringBuffer();
  for (var index = blankIndex + 1; index < end - 1; index++) {
    final line = lines[index].trim();
    if (line.isEmpty) continue;
    bodyBuffer.write(line);
  }
  final body = bodyBuffer.toString();
  final List<int> data;
  if (body.isEmpty) {
    data = const <int>[];
  } else {
    if (!RegExp(r'^[A-Za-z0-9+/]+={0,2}$').hasMatch(body) ||
        body.length % 4 != 0) {
      throw const FormatException('Invalid Base64 data in PGP armor.');
    }
    try {
      data = base64Decode(body);
    } on FormatException {
      throw const FormatException('Invalid Base64 data in PGP armor.');
    }
  }
  final actualCrc = pgpCrc24(data);
  if (actualCrc != expectedCrc) {
    throw const FormatException('PGP armor CRC-24 checksum mismatch.');
  }
  return PgpArmorBlock(
    type: type,
    headers: Map<String, String>.unmodifiable(headers),
    data: List<int>.unmodifiable(data),
    crc24: actualCrc,
  );
}

String _formatHex(List<int> data) => data
    .map((byte) => byte.toRadixString(16).padLeft(2, '0').toUpperCase())
    .join(' ');

List<int> _parseHexInput(String input) {
  final cleaned = input
      .replaceAll(RegExp('0x', caseSensitive: false), '')
      .replaceAll(RegExp(r'[\s,:-]+'), '');
  if (cleaned.isEmpty) return const <int>[];
  if (cleaned.length.isOdd || !RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException(
      'Hex input must contain complete hexadecimal byte pairs.',
    );
  }
  return <int>[
    for (var index = 0; index < cleaned.length; index += 2)
      int.parse(cleaned.substring(index, index + 2), radix: 16),
  ];
}

class PgpArmorScreen extends StatefulWidget {
  const PgpArmorScreen({super.key});

  @override
  State<PgpArmorScreen> createState() => _PgpArmorScreenState();
}

class _PgpArmorScreenState extends State<PgpArmorScreen> {
  final _textController = TextEditingController(text: 'Hello, PGP armor!');
  final _hexController = TextEditingController(text: '48 65 6C 6C 6F');
  final _commentController = TextEditingController(text: 'Dexor offline armor');
  late final TextEditingController _decodeController;
  bool _encode = true;
  bool _hexInput = false;
  String _armorType = 'PGP MESSAGE';

  @override
  void initState() {
    super.initState();
    _decodeController = TextEditingController(
      text: encodePgpArmor(
        utf8.encode('Hello, PGP armor!'),
        headers: const {'Comment': 'Dexor offline armor'},
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _hexController.dispose();
    _commentController.dispose();
    _decodeController.dispose();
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
        final data = _hexInput
            ? _parseHexInput(_hexController.text)
            : utf8.encode(_textController.text);
        final headers = _commentController.text.trim().isEmpty
            ? const <String, String>{}
            : <String, String>{'Comment': _commentController.text.trim()};
        output = encodePgpArmor(data, blockType: _armorType, headers: headers);
        final crc = pgpCrc24(data).toRadixString(16).padLeft(6, '0');
        details =
            'Block type: $_armorType\n'
            'Bytes: ${data.length}\n'
            'CRC-24: 0x${crc.toUpperCase()}';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        final block = decodePgpArmor(_decodeController.text);
        output = _formatHex(block.data);
        String? decodedText;
        try {
          decodedText = utf8.decode(block.data);
        } on FormatException {
          decodedText = null;
        }
        final headerText = block.headers.entries
            .map((entry) => '${entry.key}: ${entry.value}')
            .join('\n');
        final crc = block.crc24.toRadixString(16).padLeft(6, '0');
        details =
            'Block type: ${block.type}\n'
            '${headerText.isEmpty ? 'No headers' : headerText}\n'
            'Bytes: ${block.data.length}\n'
            'CRC-24: 0x${crc.toUpperCase()}'
            '${decodedText == null ? '' : '\nText: $decodedText'}';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('PGP ASCII Armor Encoder/Decoder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode bytes as OpenPGP ASCII armor with CRC-24 checksums, or '
            'decode armored blocks and verify their integrity.',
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
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _armorType,
              decoration: const InputDecoration(
                labelText: 'Armor type',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'PGP MESSAGE',
                  child: Text('PGP MESSAGE'),
                ),
                DropdownMenuItem(
                  value: 'PGP PUBLIC KEY BLOCK',
                  child: Text('PGP PUBLIC KEY BLOCK'),
                ),
                DropdownMenuItem(
                  value: 'PGP PRIVATE KEY BLOCK',
                  child: Text('PGP PRIVATE KEY BLOCK'),
                ),
                DropdownMenuItem(
                  value: 'PGP SIGNATURE',
                  child: Text('PGP SIGNATURE'),
                ),
              ],
              onChanged: (value) =>
                  setState(() => _armorType = value ?? 'PGP MESSAGE'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Input is hex bytes'),
              value: _hexInput,
              onChanged: (value) => setState(() => _hexInput = value),
            ),
            TextField(
              controller: _hexInput ? _hexController : _textController,
              minLines: 4,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: InputDecoration(
                labelText: _hexInput ? 'Hex bytes' : 'Text input',
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _commentController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Comment (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ] else
            TextField(
              controller: _decodeController,
              minLines: 8,
              maxLines: 14,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: const InputDecoration(
                labelText: 'Armored PGP input',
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
                          _encode ? 'Armor output' : 'Decoded bytes',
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
