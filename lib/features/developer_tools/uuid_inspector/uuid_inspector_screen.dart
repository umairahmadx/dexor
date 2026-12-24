import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int _gregorianEpoch100ns = 122192928000000000;

/// Parsed details for a UUID string.
class UuidInspection {
  const UuidInspection({
    required this.canonical,
    required this.compact,
    required this.version,
    required this.versionLabel,
    required this.variant,
    required this.variantLabel,
    required this.isNil,
    required this.isMax,
    required this.timestamp,
    required this.node,
    required this.clockSequence,
  });

  final String canonical;
  final String compact;
  final int version;
  final String versionLabel;
  final int variant;
  final String variantLabel;
  final bool isNil;
  final bool isMax;
  final DateTime? timestamp;
  final String? node;
  final int? clockSequence;
}

/// Parses canonical, compact, braced, or URN-prefixed UUID text into bytes.
Uint8List parseUuidBytes(String input) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('urn:uuid:')) {
    text = text.substring(9).trim();
  }
  if (text.startsWith('{') && text.endsWith('}')) {
    text = text.substring(1, text.length - 1).trim();
  }
  final hyphenated = RegExp(
    r'^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-'
    r'[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$',
  ).hasMatch(text);
  final compactForm = RegExp(r'^[0-9A-Fa-f]{32}$').hasMatch(text);
  if (!hyphenated && !compactForm) {
    throw const FormatException(
      'Invalid UUID: expected 32 hexadecimal digits, optionally hyphenated.',
    );
  }
  final hex = text.replaceAll('-', '');
  final bytes = Uint8List(16);
  for (var index = 0; index < 16; index++) {
    bytes[index] = int.parse(
      hex.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
  }
  return bytes;
}

int _readUint16(Uint8List bytes, int offset) =>
    (bytes[offset] << 8) | bytes[offset + 1];

int _readUint32(Uint8List bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

int _readUint48(Uint8List bytes, int offset) =>
    _readUint32(bytes, offset) * 65536 + _readUint16(bytes, offset + 4);

String _bytesToHex(Uint8List bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    buffer.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

DateTime? _utcFromGregorianTicks(int ticks) {
  final unix100ns = ticks - _gregorianEpoch100ns;
  final micros = unix100ns >= 0 ? unix100ns ~/ 10 : -((-unix100ns + 9) ~/ 10);
  try {
    return DateTime.fromMicrosecondsSinceEpoch(micros, isUtc: true);
  } catch (_) {
    return null;
  }
}

String _versionLabel(int version, {required bool isNil, required bool isMax}) {
  if (isNil) return 'Nil UUID';
  if (isMax) return 'Max UUID';
  return switch (version) {
    1 => 'Version 1 (Gregorian time-based)',
    2 => 'Version 2 (DCE security)',
    3 => 'Version 3 (MD5 name-based)',
    4 => 'Version 4 (random)',
    5 => 'Version 5 (SHA-1 name-based)',
    6 => 'Version 6 (reordered Gregorian time-based)',
    7 => 'Version 7 (Unix epoch time-based)',
    8 => 'Version 8 (custom)',
    _ => 'Reserved (version $version)',
  };
}

/// Inspects a UUID string and extracts its version, variant, and timestamp.
UuidInspection inspectUuid(String input) {
  final bytes = parseUuidBytes(input);
  final hex = _bytesToHex(bytes);
  final canonical =
      '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  final isNil = bytes.every((byte) => byte == 0);
  final isMax = bytes.every((byte) => byte == 0xFF);
  final version = (bytes[6] >> 4) & 0x0F;
  final variantByte = bytes[8];
  final int variant;
  final String variantLabel;
  if ((variantByte & 0x80) == 0) {
    variant = 0;
    variantLabel = 'NCS (0xxx)';
  } else if ((variantByte & 0xC0) == 0x80) {
    variant = 1;
    variantLabel = 'RFC 4122/9562 (10xx)';
  } else if ((variantByte & 0xE0) == 0xC0) {
    variant = 2;
    variantLabel = 'Microsoft (110x)';
  } else {
    variant = 3;
    variantLabel = 'Future reserved (111x)';
  }
  DateTime? timestamp;
  if (!isNil && !isMax) {
    if (version == 1) {
      final low = _readUint32(bytes, 0);
      final mid = _readUint16(bytes, 4);
      final high = _readUint16(bytes, 6) & 0x0FFF;
      timestamp = _utcFromGregorianTicks((high << 48) | (mid << 32) | low);
    } else if (version == 6) {
      final high = _readUint32(bytes, 0);
      final mid = _readUint16(bytes, 4);
      final low = _readUint16(bytes, 6) & 0x0FFF;
      timestamp = _utcFromGregorianTicks((high << 28) | (mid << 12) | low);
    } else if (version == 7) {
      final millis = _readUint48(bytes, 0);
      try {
        timestamp = DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
      } catch (_) {
        timestamp = null;
      }
    }
  }
  String? node;
  int? clockSequence;
  if (version == 1 || version == 6) {
    node = [
      for (var index = 10; index < 16; index++)
        bytes[index].toRadixString(16).padLeft(2, '0'),
    ].join(':');
    clockSequence = ((bytes[8] & 0x3F) << 8) | bytes[9];
  }
  return UuidInspection(
    canonical: canonical,
    compact: hex,
    version: version,
    versionLabel: _versionLabel(version, isNil: isNil, isMax: isMax),
    variant: variant,
    variantLabel: variantLabel,
    isNil: isNil,
    isMax: isMax,
    timestamp: timestamp,
    node: node,
    clockSequence: clockSequence,
  );
}

class UuidInspectorScreen extends StatefulWidget {
  const UuidInspectorScreen({super.key});

  @override
  State<UuidInspectorScreen> createState() => _UuidInspectorScreenState();
}

class _UuidInspectorScreenState extends State<UuidInspectorScreen> {
  final _controller = TextEditingController(
    text: '550e8400-e29b-41d4-a716-446655440000',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    UuidInspection? inspection;
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        inspection = inspectUuid(_controller.text);
      } on FormatException catch (caught) {
        error = caught.message;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('UUID Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Parse a UUID to inspect its version, variant, embedded timestamp, '
            'node, and clock sequence fields.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'UUID string',
              helperText: 'Canonical, compact, braced, or URN-prefixed form.',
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
                          'UUID details',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: inspection?.canonical ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (inspection != null) ...[
                    _detailRow(theme, 'Canonical', inspection.canonical),
                    _detailRow(theme, 'Compact', inspection.compact),
                    _detailRow(theme, 'Version', inspection.versionLabel),
                    _detailRow(theme, 'Variant', inspection.variantLabel),
                    if (inspection.timestamp != null)
                      _detailRow(
                        theme,
                        'Timestamp (UTC)',
                        inspection.timestamp!.toIso8601String(),
                      ),
                    if (inspection.node != null)
                      _detailRow(theme, 'Node', inspection.node!),
                    if (inspection.clockSequence != null)
                      _detailRow(
                        theme,
                        'Clock sequence',
                        '0x${inspection.clockSequence!.toRadixString(16).padLeft(3, '0')}',
                      ),
                  ] else
                    Text(
                      'Enter a UUID to inspect its fields.',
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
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
