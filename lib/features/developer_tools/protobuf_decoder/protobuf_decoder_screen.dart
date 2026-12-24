import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class ProtobufField {
  const ProtobufField({
    required this.fieldNumber,
    required this.wireType,
    required this.offset,
    required this.value,
    this.bytes,
    this.stringValue,
    this.nestedFields,
  });

  final int fieldNumber;
  final int wireType;
  final int offset;
  final String value;
  final List<int>? bytes;
  final String? stringValue;
  final List<ProtobufField>? nestedFields;

  String get wireTypeName => protobufWireTypeName(wireType);
}

String protobufWireTypeName(int wireType) {
  return switch (wireType) {
    0 => 'varint',
    1 => 'fixed64',
    2 => 'length-delimited',
    5 => 'fixed32',
    3 => 'start-group',
    4 => 'end-group',
    _ => 'unknown',
  };
}

String _toHex(List<int> bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    buffer.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

BigInt _readLittleEndianUint(List<int> bytes) {
  var value = BigInt.zero;
  for (var index = bytes.length - 1; index >= 0; index--) {
    value = (value << 8) | BigInt.from(bytes[index]);
  }
  return value;
}

(BigInt, int) _readVarint(List<int> bytes, int offset) {
  var result = BigInt.zero;
  var shift = 0;
  var index = offset;
  var count = 0;
  while (true) {
    if (index >= bytes.length) {
      throw const FormatException('Truncated varint.');
    }
    final byte = bytes[index++];
    count++;
    if (count > 10) {
      throw const FormatException('Varint exceeds 10 bytes.');
    }
    result |= BigInt.from(byte & 0x7F) << shift;
    if ((byte & 0x80) == 0) {
      if (count == 10 && byte > 1) {
        throw const FormatException('Varint overflows 64 bits.');
      }
      return (result, index);
    }
    shift += 7;
  }
}

bool _isReadableText(String text) {
  if (text.isEmpty) return false;
  for (final rune in text.runes) {
    if (rune == 0x09 || rune == 0x0A || rune == 0x0D) continue;
    if (rune < 0x20 || rune == 0x7F) return false;
  }
  return true;
}

List<ProtobufField> _decodeFields(List<int> bytes, {required int depth}) {
  if (depth > 16) {
    throw const FormatException('Nested message depth exceeded.');
  }
  final fields = <ProtobufField>[];
  var offset = 0;
  while (offset < bytes.length) {
    final fieldStart = offset;
    final (keyBig, keyNext) = _readVarint(bytes, offset);
    offset = keyNext;
    if (keyBig <= BigInt.zero || keyBig > BigInt.from(0xFFFFFFFF)) {
      throw FormatException('Invalid field key at offset $fieldStart.');
    }
    final key = keyBig.toInt();
    final fieldNumber = key >> 3;
    final wireType = key & 7;
    if (fieldNumber == 0) {
      throw FormatException('Invalid field number 0 at offset $fieldStart.');
    }
    switch (wireType) {
      case 0:
        final (varintValue, next) = _readVarint(bytes, offset);
        offset = next;
        fields.add(
          ProtobufField(
            fieldNumber: fieldNumber,
            wireType: wireType,
            offset: fieldStart,
            value: varintValue.toString(),
          ),
        );
      case 1:
        if (offset + 8 > bytes.length) {
          throw FormatException(
            'Truncated fixed64 field $fieldNumber at offset $fieldStart.',
          );
        }
        final fixed64Chunk = bytes.sublist(offset, offset + 8);
        offset += 8;
        final fixed64Value = _readLittleEndianUint(fixed64Chunk);
        fields.add(
          ProtobufField(
            fieldNumber: fieldNumber,
            wireType: wireType,
            offset: fieldStart,
            value:
                '0x${fixed64Value.toRadixString(16).padLeft(16, '0')} '
                '($fixed64Value)',
          ),
        );
      case 2:
        final (lengthBig, lengthNext) = _readVarint(bytes, offset);
        offset = lengthNext;
        if (lengthBig > BigInt.from(bytes.length - offset)) {
          throw FormatException(
            'Length-delimited field $fieldNumber exceeds remaining input.',
          );
        }
        final length = lengthBig.toInt();
        final payload = bytes.sublist(offset, offset + length);
        offset += length;
        String? text;
        try {
          final decoded = utf8.decode(payload);
          if (_isReadableText(decoded)) text = decoded;
        } on FormatException {
          text = null;
        }
        List<ProtobufField>? nested;
        if (payload.isNotEmpty) {
          try {
            final subFields = _decodeFields(payload, depth: depth + 1);
            if (subFields.isNotEmpty) nested = subFields;
          } on FormatException {
            nested = null;
          }
        }
        fields.add(
          ProtobufField(
            fieldNumber: fieldNumber,
            wireType: wireType,
            offset: fieldStart,
            value: '${payload.length} bytes',
            bytes: payload,
            stringValue: text,
            nestedFields: nested,
          ),
        );
      case 5:
        if (offset + 4 > bytes.length) {
          throw FormatException(
            'Truncated fixed32 field $fieldNumber at offset $fieldStart.',
          );
        }
        final fixed32Chunk = bytes.sublist(offset, offset + 4);
        offset += 4;
        final fixed32Value = _readLittleEndianUint(fixed32Chunk).toInt();
        fields.add(
          ProtobufField(
            fieldNumber: fieldNumber,
            wireType: wireType,
            offset: fieldStart,
            value:
                '0x${fixed32Value.toRadixString(16).padLeft(8, '0')} '
                '($fixed32Value)',
          ),
        );
      default:
        throw FormatException(
          'Unsupported wire type $wireType for field $fieldNumber at '
          'offset $fieldStart.',
        );
    }
  }
  return fields;
}

/// Decodes schema-less Protobuf wire data from bytes.
List<ProtobufField> decodeProtobufWireBytes(List<int> bytes) {
  return _decodeFields(bytes, depth: 0);
}

/// Parses hex bytes and decodes schema-less Protobuf wire fields.
List<ProtobufField> decodeProtobufWireHex(String input) {
  final bytes = parseProtobufWireHex(input);
  return decodeProtobufWireBytes(bytes);
}

/// Parses whitespace-separated or contiguous hex Protobuf bytes.
List<int> parseProtobufWireHex(String input) {
  if (input.length > 500000) {
    throw ArgumentError(
      'Protobuf hex input must be at most 500000 characters.',
    );
  }
  var cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) return const [];
  if (cleaned.startsWith('0x') || cleaned.startsWith('0X')) {
    cleaned = cleaned.substring(2);
  }
  if (cleaned.isEmpty) return const [];
  if (cleaned.length.isOdd) {
    throw const FormatException(
      'Hex input must contain an even number of digits.',
    );
  }
  if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException(
      'Hex input contains non-hexadecimal characters.',
    );
  }
  final bytes = List<int>.filled(cleaned.length ~/ 2, 0);
  for (var index = 0; index < bytes.length; index++) {
    bytes[index] = int.parse(
      cleaned.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
  }
  return bytes;
}

/// Formats decoded fields as an indented human-readable report.
String formatProtobufFields(List<ProtobufField> fields, {String indent = ''}) {
  final lines = <String>[];
  for (final field in fields) {
    final prefix = '$indent#${field.fieldNumber} ${field.wireTypeName}';
    if (field.wireType == 2) {
      final bytes = field.bytes ?? const [];
      final detail = field.stringValue != null
          ? jsonEncode(field.stringValue)
          : _toHex(bytes);
      lines.add('$prefix (${bytes.length} bytes): $detail');
    } else {
      lines.add('$prefix: ${field.value}');
    }
    if (field.nestedFields != null) {
      lines.add(formatProtobufFields(field.nestedFields!, indent: '$indent  '));
    }
  }
  return lines.join('\n');
}

const String _defaultProtobufHex =
    '08 96 01 12 07 74 65 73 74 69 6e 67 1a 03 08 96 01';

class ProtobufWireDecoderScreen extends StatefulWidget {
  const ProtobufWireDecoderScreen({super.key});

  @override
  State<ProtobufWireDecoderScreen> createState() =>
      _ProtobufWireDecoderScreenState();
}

class _ProtobufWireDecoderScreenState extends State<ProtobufWireDecoderScreen> {
  final _controller = TextEditingController(text: _defaultProtobufHex);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    List<ProtobufField>? fields;
    var byteCount = 0;
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        final bytes = parseProtobufWireHex(_controller.text);
        byteCount = bytes.length;
        fields = decodeProtobufWireBytes(bytes);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final decoded = fields;
    final report = decoded == null ? '' : formatProtobufFields(decoded);
    return Scaffold(
      appBar: AppBar(title: const Text('Protobuf Wire Decoder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Decode schema-less Protocol Buffers wire data from hex bytes into '
            'field numbers, wire types, varints, fixed values, strings, and '
            'nested messages.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 9,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Protobuf bytes (hex)',
              helperText:
                  'Whitespace-separated or contiguous hex bytes; optional 0x prefix.',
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
                          'Decoded fields',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (decoded != null) ...[
                    _detailRow(
                      theme,
                      'Top-level fields',
                      '${decoded.length} fields',
                    ),
                    _detailRow(theme, 'Input bytes', '$byteCount bytes'),
                    const SizedBox(height: 8),
                    ThemedCodeEditor(
                      initialValue: report,
                      onChanged: (_) {},
                      readOnly: true,
                      minLines: 5,
                      maxLines: 16,
                      hint: 'Decoded Protobuf fields will appear here',
                    ),
                  ] else
                    Text(
                      'Enter Protobuf wire bytes in hex.',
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
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
