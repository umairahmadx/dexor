import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int _msgPackMaxDepth = 128;
const int _msgPackMaxInputBytes = 500000;

void _writeUint16(List<int> output, int value) {
  output.add((value >> 8) & 0xFF);
  output.add(value & 0xFF);
}

void _writeUint32(List<int> output, int value) {
  output.add((value >> 24) & 0xFF);
  output.add((value >> 16) & 0xFF);
  output.add((value >> 8) & 0xFF);
  output.add(value & 0xFF);
}

void _writeUint64(List<int> output, int value) {
  for (var shift = 56; shift >= 0; shift -= 8) {
    output.add((value >> shift) & 0xFF);
  }
}

List<int> _decodeBase64Marker(String encoded, String label) {
  if (!RegExp(r'^[A-Za-z0-9+/]*={0,2}$').hasMatch(encoded) ||
      encoded.length % 4 != 0) {
    throw FormatException('Invalid Base64 in $label marker.');
  }
  try {
    return base64Decode(encoded);
  } on FormatException {
    throw FormatException('Invalid Base64 in $label marker.');
  }
}

void _encodeMessagePackValue(
  Object? value,
  List<int> output, {
  required int depth,
}) {
  if (depth > _msgPackMaxDepth) {
    throw const FormatException('MessagePack nesting is too deep.');
  }
  if (value == null) {
    output.add(0xC0);
    return;
  }
  if (value is bool) {
    output.add(value ? 0xC3 : 0xC2);
    return;
  }
  if (value is int) {
    if (value >= 0) {
      if (value <= 0x7F) {
        output.add(value);
      } else if (value <= 0xFF) {
        output.add(0xCC);
        output.add(value);
      } else if (value <= 0xFFFF) {
        output.add(0xCD);
        _writeUint16(output, value);
      } else if (value <= 0xFFFFFFFF) {
        output.add(0xCE);
        _writeUint32(output, value);
      } else {
        output.add(0xCF);
        _writeUint64(output, value);
      }
    } else if (value >= -32) {
      output.add(value & 0xFF);
    } else if (value >= -128) {
      output.add(0xD0);
      output.add(value & 0xFF);
    } else if (value >= -32768) {
      output.add(0xD1);
      output.add((value >> 8) & 0xFF);
      output.add(value & 0xFF);
    } else if (value >= -2147483648) {
      output.add(0xD2);
      _writeUint32(output, value);
    } else {
      output.add(0xD3);
      _writeUint64(output, value);
    }
    return;
  }
  if (value is double) {
    if (!value.isFinite) {
      throw ArgumentError('MessagePack floats must be finite.');
    }
    output.add(0xCB);
    final data = ByteData(8)..setFloat64(0, value, Endian.big);
    output.addAll(data.buffer.asUint8List());
    return;
  }
  if (value is String) {
    final bytes = utf8.encode(value);
    final length = bytes.length;
    if (length <= 31) {
      output.add(0xA0 | length);
    } else if (length <= 0xFF) {
      output.add(0xD9);
      output.add(length);
    } else if (length <= 0xFFFF) {
      output.add(0xDA);
      _writeUint16(output, length);
    } else {
      output.add(0xDB);
      _writeUint32(output, length);
    }
    output.addAll(bytes);
    return;
  }
  if (value is List) {
    final length = value.length;
    if (length <= 15) {
      output.add(0x90 | length);
    } else if (length <= 0xFFFF) {
      output.add(0xDC);
      _writeUint16(output, length);
    } else {
      output.add(0xDD);
      _writeUint32(output, length);
    }
    for (final item in value) {
      _encodeMessagePackValue(item, output, depth: depth + 1);
    }
    return;
  }
  if (value is Map) {
    if (value.length == 1 && value.containsKey(r'$bytes')) {
      final encoded = value[r'$bytes'];
      if (encoded is String) {
        final bytes = _decodeBase64Marker(encoded, r'$bytes');
        final length = bytes.length;
        if (length <= 0xFF) {
          output.add(0xC4);
          output.add(length);
        } else if (length <= 0xFFFF) {
          output.add(0xC5);
          _writeUint16(output, length);
        } else {
          output.add(0xC6);
          _writeUint32(output, length);
        }
        output.addAll(bytes);
        return;
      }
    }
    if (value.length == 1 && value.containsKey(r'$ext')) {
      final extension = value[r'$ext'];
      if (extension is Map) {
        final type = extension['type'];
        final data = extension['data'];
        if (type is! int || type < -128 || type > 127 || data is! String) {
          throw const FormatException(
            'Extension marker needs an int8 type and Base64 data string.',
          );
        }
        final bytes = _decodeBase64Marker(data, r'$ext');
        final length = bytes.length;
        if (length == 1) {
          output.add(0xD4);
        } else if (length == 2) {
          output.add(0xD5);
        } else if (length == 4) {
          output.add(0xD6);
        } else if (length == 8) {
          output.add(0xD7);
        } else if (length == 16) {
          output.add(0xD8);
        } else if (length <= 0xFF) {
          output.add(0xC7);
          output.add(length);
        } else if (length <= 0xFFFF) {
          output.add(0xC8);
          _writeUint16(output, length);
        } else {
          output.add(0xC9);
          _writeUint32(output, length);
        }
        output.add(type & 0xFF);
        output.addAll(bytes);
        return;
      }
    }
    final length = value.length;
    if (length <= 15) {
      output.add(0x80 | length);
    } else if (length <= 0xFFFF) {
      output.add(0xDE);
      _writeUint16(output, length);
    } else {
      output.add(0xDF);
      _writeUint32(output, length);
    }
    for (final entry in value.entries) {
      if (entry.key is! String) {
        throw ArgumentError('MessagePack map keys must be strings.');
      }
      _encodeMessagePackValue(entry.key, output, depth: depth + 1);
      _encodeMessagePackValue(entry.value, output, depth: depth + 1);
    }
    return;
  }
  throw ArgumentError(
    'Unsupported MessagePack value type: ${value.runtimeType}',
  );
}

/// Encodes a JSON-compatible value with optional `$bytes` and `$ext` markers.
List<int> encodeMessagePack(Object? value) {
  final output = <int>[];
  _encodeMessagePackValue(value, output, depth: 0);
  return output;
}

class _MsgPackReader {
  _MsgPackReader(this.bytes);

  final List<int> bytes;
  int offset = 0;
  int _depth = 0;

  int _readByte() {
    if (offset >= bytes.length) {
      throw const FormatException('Unexpected end of MessagePack data.');
    }
    final byte = bytes[offset++];
    if (byte < 0 || byte > 255) {
      throw ArgumentError('MessagePack bytes must be between 0 and 255.');
    }
    return byte;
  }

  List<int> _readBytes(int length) {
    if (length < 0 || offset + length > bytes.length) {
      throw const FormatException('Truncated MessagePack data.');
    }
    final chunk = bytes.sublist(offset, offset + length);
    offset += length;
    return chunk;
  }

  int _readUnsigned(int count) {
    var value = 0;
    for (var index = 0; index < count; index++) {
      value = (value << 8) | _readByte();
    }
    return value;
  }

  int _readUint64() {
    final first = _readByte();
    if (first >= 0x80) {
      throw const FormatException(
        'MessagePack uint64 exceeds the supported 63-bit range.',
      );
    }
    var value = first;
    for (var index = 1; index < 8; index++) {
      value = (value << 8) | _readByte();
    }
    return value;
  }

  int _readSigned(int count) {
    var value = _readByte();
    if (value >= 0x80) value -= 0x100;
    for (var index = 1; index < count; index++) {
      value = value * 256 + _readByte();
    }
    return value;
  }

  double _readFloat32() {
    final raw = Uint8List.fromList(_readBytes(4));
    return ByteData.sublistView(raw).getFloat32(0, Endian.big);
  }

  double _readFloat64() {
    final raw = Uint8List.fromList(_readBytes(8));
    return ByteData.sublistView(raw).getFloat64(0, Endian.big);
  }

  String _readString(int length) {
    final raw = _readBytes(length);
    try {
      return utf8.decode(raw);
    } on FormatException {
      throw const FormatException('Invalid UTF-8 string in MessagePack data.');
    }
  }

  Map<String, Object?> _readExtension(int typeByte, int length) {
    final type = typeByte >= 0x80 ? typeByte - 0x100 : typeByte;
    final data = _readBytes(length);
    return <String, Object?>{
      r'$ext': <String, Object?>{'type': type, 'data': base64Encode(data)},
    };
  }

  Object? _readMap(int length) {
    final map = <String, Object?>{};
    for (var index = 0; index < length; index++) {
      final key = readValue();
      if (key is! String) {
        throw const FormatException(
          'MessagePack map keys must be text strings.',
        );
      }
      if (map.containsKey(key)) {
        throw const FormatException('Duplicate MessagePack map key.');
      }
      map[key] = readValue();
    }
    return map;
  }

  Object? _readArray(int length) {
    final list = <Object?>[];
    for (var index = 0; index < length; index++) {
      list.add(readValue());
    }
    return list;
  }

  Object? readValue() {
    if (++_depth > _msgPackMaxDepth) {
      throw const FormatException('MessagePack nesting is too deep.');
    }
    try {
      final byte = _readByte();
      if (byte <= 0x7F) return byte;
      if (byte >= 0xE0) return byte - 0x100;
      if (byte >= 0x80 && byte <= 0x8F) {
        return _readMap(byte & 0x0F);
      }
      if (byte >= 0x90 && byte <= 0x9F) {
        return _readArray(byte & 0x0F);
      }
      if (byte >= 0xA0 && byte <= 0xBF) {
        return _readString(byte & 0x1F);
      }
      switch (byte) {
        case 0xC0:
          return null;
        case 0xC1:
          throw const FormatException('Reserved MessagePack type byte 0xC1.');
        case 0xC2:
          return false;
        case 0xC3:
          return true;
        case 0xC4:
          return <String, Object?>{
            r'$bytes': base64Encode(_readBytes(_readUnsigned(1))),
          };
        case 0xC5:
          return <String, Object?>{
            r'$bytes': base64Encode(_readBytes(_readUnsigned(2))),
          };
        case 0xC6:
          return <String, Object?>{
            r'$bytes': base64Encode(_readBytes(_readUnsigned(4))),
          };
        case 0xC7:
          final length = _readUnsigned(1);
          return _readExtension(_readByte(), length);
        case 0xC8:
          final length = _readUnsigned(2);
          return _readExtension(_readByte(), length);
        case 0xC9:
          final length = _readUnsigned(4);
          return _readExtension(_readByte(), length);
        case 0xCA:
          return _readFloat32();
        case 0xCB:
          return _readFloat64();
        case 0xCC:
          return _readUnsigned(1);
        case 0xCD:
          return _readUnsigned(2);
        case 0xCE:
          return _readUnsigned(4);
        case 0xCF:
          return _readUint64();
        case 0xD0:
          return _readSigned(1);
        case 0xD1:
          return _readSigned(2);
        case 0xD2:
          return _readSigned(4);
        case 0xD3:
          return _readSigned(8);
        case 0xD4:
          return _readExtension(_readByte(), 1);
        case 0xD5:
          return _readExtension(_readByte(), 2);
        case 0xD6:
          return _readExtension(_readByte(), 4);
        case 0xD7:
          return _readExtension(_readByte(), 8);
        case 0xD8:
          return _readExtension(_readByte(), 16);
        case 0xD9:
          return _readString(_readUnsigned(1));
        case 0xDA:
          return _readString(_readUnsigned(2));
        case 0xDB:
          return _readString(_readUnsigned(4));
        case 0xDC:
          return _readArray(_readUnsigned(2));
        case 0xDD:
          return _readArray(_readUnsigned(4));
        case 0xDE:
          return _readMap(_readUnsigned(2));
        case 0xDF:
          return _readMap(_readUnsigned(4));
        default:
          throw FormatException(
            'Unsupported MessagePack type byte 0x'
            '${byte.toRadixString(16).padLeft(2, '0')}.',
          );
      }
    } finally {
      _depth--;
    }
  }
}

/// Decodes MessagePack bytes into JSON-compatible values and markers.
Object? decodeMessagePack(List<int> bytes) {
  if (bytes.length > _msgPackMaxInputBytes) {
    throw ArgumentError('MessagePack input must be at most 500000 bytes.');
  }
  final reader = _MsgPackReader(bytes);
  final value = reader.readValue();
  if (reader.offset != bytes.length) {
    throw const FormatException('Trailing bytes after MessagePack data.');
  }
  return value;
}

/// Formats bytes as uppercase space-separated hexadecimal pairs.
String formatMessagePackHex(List<int> bytes) => bytes
    .map((byte) => byte.toRadixString(16).padLeft(2, '0').toUpperCase())
    .join(' ');

/// Parses hex bytes separated by whitespace, colons, hyphens, or commas.
List<int> parseMessagePackHex(String input) {
  if (input.length > 1000000) {
    throw ArgumentError(
      'MessagePack hex input must be at most 1000000 characters.',
    );
  }
  var cleaned = input.replaceAll(RegExp(r'[\s,:-]+'), '');
  if (cleaned.startsWith('0x') || cleaned.startsWith('0X')) {
    cleaned = cleaned.substring(2);
  }
  if (cleaned.isEmpty) {
    throw const FormatException('MessagePack hex input is required.');
  }
  if (cleaned.length.isOdd || !RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException(
      'MessagePack hex input must contain complete hexadecimal byte pairs.',
    );
  }
  return <int>[
    for (var index = 0; index < cleaned.length; index += 2)
      int.parse(cleaned.substring(index, index + 2), radix: 16),
  ];
}

const String _defaultMessagePackJson =
    '{\n'
    '  "name": "Dexor",\n'
    '  "tools": 582,\n'
    '  "active": true,\n'
    '  "tags": ["offline", "dart"]\n'
    '}';

class MessagePackScreen extends StatefulWidget {
  const MessagePackScreen({super.key});

  @override
  State<MessagePackScreen> createState() => _MessagePackScreenState();
}

class _MessagePackScreenState extends State<MessagePackScreen> {
  final _encodeController = TextEditingController(
    text: _defaultMessagePackJson,
  );
  late final TextEditingController _decodeController;
  bool _encode = true;

  @override
  void initState() {
    super.initState();
    _decodeController = TextEditingController(
      text: formatMessagePackHex(
        encodeMessagePack(jsonDecode(_defaultMessagePackJson)),
      ),
    );
  }

  @override
  void dispose() {
    _encodeController.dispose();
    _decodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    try {
      if (_encode) {
        if (_encodeController.text.length > 500000) {
          throw ArgumentError('JSON input must be at most 500000 characters.');
        }
        final Object? decoded;
        try {
          decoded = jsonDecode(_encodeController.text);
        } on FormatException catch (caught) {
          throw FormatException('Invalid JSON: ${caught.message}');
        }
        final bytes = encodeMessagePack(decoded);
        output = formatMessagePackHex(bytes);
        details = '${bytes.length} byte(s)';
      } else {
        final bytes = parseMessagePackHex(_decodeController.text);
        final value = decodeMessagePack(bytes);
        output = const JsonEncoder.withIndent('  ').convert(value);
        details = '${bytes.length} byte(s)';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('MessagePack Encoder/Decoder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode JSON values as MessagePack hex or decode MessagePack back '
            'to JSON. Byte strings use a {"\$bytes": "base64"} marker; '
            'extensions use {"\$ext": {"type": int, "data": "base64"}}.',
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
          TextField(
            controller: _encode ? _encodeController : _decodeController,
            minLines: 8,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: _encode ? 'JSON input' : 'MessagePack hex input',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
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
                          _encode ? 'MessagePack hex output' : 'JSON output',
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
