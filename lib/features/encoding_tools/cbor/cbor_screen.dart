import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int _cborMaxInt = 0x7FFFFFFFFFFFFFFF;
const int _cborMaxDepth = 128;
const int _cborMaxInputBytes = 500000;

List<int> _encodeCborHead(int major, int value) {
  if (value < 0) {
    throw ArgumentError('CBOR head values cannot be negative.');
  }
  final prefix = major << 5;
  if (value < 24) return [prefix | value];
  if (value <= 0xFF) return [prefix | 24, value];
  if (value <= 0xFFFF) {
    return [prefix | 25, (value >> 8) & 0xFF, value & 0xFF];
  }
  if (value <= 0xFFFFFFFF) {
    return [
      prefix | 26,
      (value >> 24) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 8) & 0xFF,
      value & 0xFF,
    ];
  }
  return [
    prefix | 27,
    for (var shift = 56; shift >= 0; shift -= 8) (value >> shift) & 0xFF,
  ];
}

int _compareCborBytes(List<int> first, List<int> second) {
  final shared = first.length < second.length ? first.length : second.length;
  for (var index = 0; index < shared; index++) {
    final comparison = first[index].compareTo(second[index]);
    if (comparison != 0) return comparison;
  }
  return first.length.compareTo(second.length);
}

void _encodeCborValue(Object? value, List<int> output, {required int depth}) {
  if (depth > _cborMaxDepth) {
    throw const FormatException('CBOR nesting is too deep.');
  }
  if (value == null) {
    output.add(0xF6);
    return;
  }
  if (value is bool) {
    output.add(value ? 0xF5 : 0xF4);
    return;
  }
  if (value is int) {
    if (value >= 0) {
      if (value > _cborMaxInt) {
        throw ArgumentError('CBOR integer exceeds the supported 63-bit range.');
      }
      output.addAll(_encodeCborHead(0, value));
    } else {
      final magnitude = -1 - value;
      if (magnitude > _cborMaxInt) {
        throw ArgumentError('CBOR integer exceeds the supported 63-bit range.');
      }
      output.addAll(_encodeCborHead(1, magnitude));
    }
    return;
  }
  if (value is double) {
    if (!value.isFinite) {
      throw ArgumentError('CBOR floats must be finite.');
    }
    output.add(0xFB);
    final data = ByteData(8)..setFloat64(0, value, Endian.big);
    output.addAll(data.buffer.asUint8List());
    return;
  }
  if (value is String) {
    final bytes = utf8.encode(value);
    output.addAll(_encodeCborHead(3, bytes.length));
    output.addAll(bytes);
    return;
  }
  if (value is List) {
    output.addAll(_encodeCborHead(4, value.length));
    for (final item in value) {
      _encodeCborValue(item, output, depth: depth + 1);
    }
    return;
  }
  if (value is Map) {
    if (value.length == 1 &&
        value.containsKey(r'$bytes') &&
        value[r'$bytes'] is String) {
      final encoded = value[r'$bytes'] as String;
      if (!RegExp(r'^[A-Za-z0-9+/]*={0,2}$').hasMatch(encoded) ||
          encoded.length % 4 != 0) {
        throw const FormatException('Invalid Base64 in \$bytes marker.');
      }
      final List<int> bytes;
      try {
        bytes = base64Decode(encoded);
      } on FormatException {
        throw const FormatException('Invalid Base64 in \$bytes marker.');
      }
      output.addAll(_encodeCborHead(2, bytes.length));
      output.addAll(bytes);
      return;
    }
    final entries = <MapEntry<List<int>, List<int>>>[];
    for (final entry in value.entries) {
      if (entry.key is! String) {
        throw ArgumentError('CBOR map keys must be strings.');
      }
      final keyBytes = <int>[];
      _encodeCborValue(entry.key, keyBytes, depth: depth + 1);
      final valueBytes = <int>[];
      _encodeCborValue(entry.value, valueBytes, depth: depth + 1);
      entries.add(MapEntry(keyBytes, valueBytes));
    }
    entries.sort((first, second) => _compareCborBytes(first.key, second.key));
    output.addAll(_encodeCborHead(5, entries.length));
    for (final entry in entries) {
      output.addAll(entry.key);
      output.addAll(entry.value);
    }
    return;
  }
  throw ArgumentError('Unsupported CBOR value type: ${value.runtimeType}');
}

/// Encodes a JSON-compatible value (or `$bytes` marker) as canonical CBOR.
List<int> encodeCbor(Object? value) {
  final output = <int>[];
  _encodeCborValue(value, output, depth: 0);
  return output;
}

double _decodeCborFloat16(int bits) {
  final sign = (bits >> 15) & 1;
  final exponent = (bits >> 10) & 0x1F;
  final mantissa = bits & 0x3FF;
  double value;
  if (exponent == 0) {
    value = (mantissa * math.pow(2, -24)).toDouble();
  } else if (exponent == 31) {
    value = mantissa == 0 ? double.infinity : double.nan;
  } else {
    value = ((1024 + mantissa) * math.pow(2, exponent - 25)).toDouble();
  }
  return sign == 1 ? -value : value;
}

class _CborReader {
  _CborReader(this.bytes);

  final List<int> bytes;
  int offset = 0;
  int _depth = 0;

  int _readByte() {
    if (offset >= bytes.length) {
      throw const FormatException('Unexpected end of CBOR data.');
    }
    final byte = bytes[offset++];
    if (byte < 0 || byte > 255) {
      throw ArgumentError('CBOR bytes must be between 0 and 255.');
    }
    return byte;
  }

  List<int> _readBytes(int length) {
    if (length < 0 || offset + length > bytes.length) {
      throw const FormatException('Truncated CBOR data.');
    }
    final chunk = bytes.sublist(offset, offset + length);
    offset += length;
    return chunk;
  }

  BigInt _readArgument(int additional) {
    if (additional < 24) return BigInt.from(additional);
    final count = switch (additional) {
      24 => 1,
      25 => 2,
      26 => 4,
      27 => 8,
      _ => throw const FormatException(
        'Invalid or unsupported CBOR additional information.',
      ),
    };
    var value = BigInt.zero;
    for (var index = 0; index < count; index++) {
      value = (value << 8) | BigInt.from(_readByte());
    }
    return value;
  }

  int _readLength(int additional) {
    if (additional == 31) {
      throw const FormatException(
        'Indefinite-length CBOR items are not supported.',
      );
    }
    final value = _readArgument(additional);
    if (value > BigInt.from(bytes.length)) {
      throw const FormatException('CBOR length exceeds the remaining data.');
    }
    return value.toInt();
  }

  Object? _readSimpleOrFloat(int additional) {
    switch (additional) {
      case 20:
        return false;
      case 21:
        return true;
      case 22:
        return null;
      case 25:
        final raw = _readBytes(2);
        final value = _decodeCborFloat16((raw[0] << 8) | raw[1]);
        if (!value.isFinite) {
          throw const FormatException(
            'Non-finite CBOR floats are not supported.',
          );
        }
        return value;
      case 26:
        final raw = _readBytes(4);
        final data = ByteData.sublistView(Uint8List.fromList(raw));
        final value = data.getFloat32(0, Endian.big);
        if (!value.isFinite) {
          throw const FormatException(
            'Non-finite CBOR floats are not supported.',
          );
        }
        return value;
      case 27:
        final raw = _readBytes(8);
        final data = ByteData.sublistView(Uint8List.fromList(raw));
        final value = data.getFloat64(0, Endian.big);
        if (!value.isFinite) {
          throw const FormatException(
            'Non-finite CBOR floats are not supported.',
          );
        }
        return value;
      default:
        throw const FormatException(
          'Unsupported CBOR simple value or break code.',
        );
    }
  }

  Object? readItem() {
    if (_depth > _cborMaxDepth) {
      throw const FormatException('CBOR nesting is too deep.');
    }
    final head = _readByte();
    final major = head >> 5;
    final additional = head & 0x1F;
    switch (major) {
      case 0:
        final value = _readArgument(additional);
        if (value > BigInt.from(_cborMaxInt)) {
          throw const FormatException(
            'CBOR integer exceeds the supported 63-bit range.',
          );
        }
        return value.toInt();
      case 1:
        final value = _readArgument(additional);
        if (value > BigInt.from(_cborMaxInt)) {
          throw const FormatException(
            'CBOR integer exceeds the supported 63-bit range.',
          );
        }
        return -1 - value.toInt();
      case 2:
        final length = _readLength(additional);
        return <String, Object?>{r'$bytes': base64Encode(_readBytes(length))};
      case 3:
        final length = _readLength(additional);
        final raw = _readBytes(length);
        try {
          return utf8.decode(raw);
        } on FormatException {
          throw const FormatException('Invalid UTF-8 text string in CBOR.');
        }
      case 4:
        final length = _readLength(additional);
        _depth++;
        try {
          final list = <Object?>[];
          for (var index = 0; index < length; index++) {
            list.add(readItem());
          }
          return list;
        } finally {
          _depth--;
        }
      case 5:
        final length = _readLength(additional);
        _depth++;
        try {
          final map = <String, Object?>{};
          for (var index = 0; index < length; index++) {
            final key = readItem();
            if (key is! String) {
              throw const FormatException(
                'CBOR map keys must be text strings.',
              );
            }
            if (map.containsKey(key)) {
              throw const FormatException('Duplicate CBOR map key.');
            }
            map[key] = readItem();
          }
          return map;
        } finally {
          _depth--;
        }
      case 6:
        throw const FormatException('CBOR tags are not supported.');
      case 7:
        return _readSimpleOrFloat(additional);
      default:
        throw const FormatException('Unsupported CBOR major type.');
    }
  }
}

/// Decodes one CBOR value into JSON-compatible Dart values.
Object? decodeCbor(List<int> bytes) {
  if (bytes.length > _cborMaxInputBytes) {
    throw ArgumentError('CBOR input must be at most 500000 bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('CBOR bytes must be between 0 and 255.');
    }
  }
  if (bytes.isEmpty) {
    throw const FormatException('CBOR input is empty.');
  }
  final reader = _CborReader(bytes);
  final value = reader.readItem();
  if (reader.offset != bytes.length) {
    throw const FormatException('Trailing bytes after CBOR value.');
  }
  return value;
}

/// Formats bytes as uppercase space-separated hexadecimal pairs.
String formatCborHex(List<int> bytes) => bytes
    .map((byte) => byte.toRadixString(16).padLeft(2, '0').toUpperCase())
    .join(' ');

/// Parses hex bytes separated by whitespace, colons, hyphens, or commas.
List<int> parseCborHex(String input) {
  if (input.length > 1000000) {
    throw ArgumentError('CBOR hex input must be at most 1000000 characters.');
  }
  var cleaned = input.replaceAll(RegExp(r'[\s,:-]+'), '');
  if (cleaned.startsWith('0x') || cleaned.startsWith('0X')) {
    cleaned = cleaned.substring(2);
  }
  if (cleaned.isEmpty) {
    throw const FormatException('CBOR hex input is required.');
  }
  if (cleaned.length.isOdd || !RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException(
      'CBOR hex input must contain complete hexadecimal byte pairs.',
    );
  }
  return <int>[
    for (var index = 0; index < cleaned.length; index += 2)
      int.parse(cleaned.substring(index, index + 2), radix: 16),
  ];
}

const String _defaultCborJson =
    '{\n'
    '  "name": "Dexor",\n'
    '  "tools": 517,\n'
    '  "active": true,\n'
    '  "tags": ["offline", "dart"]\n'
    '}';

class CborCodecScreen extends StatefulWidget {
  const CborCodecScreen({super.key});

  @override
  State<CborCodecScreen> createState() => _CborCodecScreenState();
}

class _CborCodecScreenState extends State<CborCodecScreen> {
  final _encodeController = TextEditingController(text: _defaultCborJson);
  late final TextEditingController _decodeController;
  bool _encode = true;

  @override
  void initState() {
    super.initState();
    _decodeController = TextEditingController(
      text: formatCborHex(encodeCbor(jsonDecode(_defaultCborJson))),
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
        final bytes = encodeCbor(decoded);
        output = formatCborHex(bytes);
        details = '${bytes.length} byte(s)';
      } else {
        final bytes = parseCborHex(_decodeController.text);
        final value = decodeCbor(bytes);
        output = const JsonEncoder.withIndent('  ').convert(value);
        details = '${bytes.length} byte(s)';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CBOR Encoder/Decoder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode JSON values as canonical CBOR hex or decode CBOR back to '
            'JSON. Byte strings use a {"\$bytes": "base64"} marker object.',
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
              labelText: _encode ? 'JSON input' : 'CBOR hex input',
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
                          _encode ? 'CBOR hex output' : 'JSON output',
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
