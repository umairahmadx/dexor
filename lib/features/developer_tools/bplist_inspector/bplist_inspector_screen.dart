import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int bplistMaxInputBytes = 2000000;
const int bplistMaxBase64Characters = 4000000;
const int _bplistMaxObjects = 200000;
const int _bplistMaxCollectionItems = 500000;
const String _bplistMagic = 'bplist00';

class BplistUid {
  const BplistUid(this.value);

  final int value;

  @override
  bool operator ==(Object other) => other is BplistUid && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'BplistUid($value)';
}

class BplistInfo {
  const BplistInfo({
    required this.fileSize,
    required this.formatVersion,
    required this.offsetIntSize,
    required this.objectRefSize,
    required this.objectCount,
    required this.topObjectIndex,
    required this.offsetTableOffset,
    required this.objectOffsets,
    required this.resolvedCount,
    required this.rootValue,
    required this.warnings,
  });

  final int fileSize;
  final String formatVersion;
  final int offsetIntSize;
  final int objectRefSize;
  final int objectCount;
  final int topObjectIndex;
  final int offsetTableOffset;
  final List<int> objectOffsets;
  final int resolvedCount;
  final Object? rootValue;
  final List<String> warnings;
}

String bplistTypeName(Object? value) {
  if (value == null) return 'null';
  if (value is Uint8List) return 'data (${value.length} bytes)';
  if (value is DateTime) return 'date';
  if (value is BplistUid) return 'UID ${value.value}';
  if (value is Map<String, Object?>) {
    return 'dictionary (${value.length} keys)';
  }
  if (value is List<Object?>) return 'array (${value.length} items)';
  if (value is String) return 'string (${value.length} chars)';
  if (value is bool) return 'boolean';
  if (value is int) return 'integer';
  if (value is double) return 'real';
  return value.runtimeType.toString();
}

/// Converts parsed plist values to JSON-compatible primitives.
Object? bplistToJsonCompatible(Object? value) {
  if (value is DateTime) return value.toUtc().toIso8601String();
  if (value is Uint8List) return base64Encode(value);
  if (value is BplistUid) return {r'$uid': value.value};
  if (value is double) {
    if (value.isNaN) return 'NaN';
    if (value.isInfinite) return value.isNegative ? '-Infinity' : 'Infinity';
    return value;
  }
  if (value is List<Object?>) {
    return value.map(bplistToJsonCompatible).toList(growable: false);
  }
  if (value is Map<String, Object?>) {
    return {
      for (final entry in value.entries)
        entry.key: bplistToJsonCompatible(entry.value),
    };
  }
  return value;
}

/// Formats a parsed binary plist root as indented JSON.
String bplistValueToJson(Object? value) {
  return const JsonEncoder.withIndent(
    '  ',
  ).convert(bplistToJsonCompatible(value));
}

String _cleanBplistBase64(String input) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('data:')) {
    final comma = text.indexOf(',');
    if (comma > 0 &&
        text.substring(0, comma).toLowerCase().contains(';base64')) {
      text = text.substring(comma + 1);
    }
  }
  return text.replaceAll(RegExp(r'\s+'), '');
}

/// Decodes Base64 binary plist data, accepting whitespace and data URLs.
Uint8List decodeBplistBase64(String input) {
  if (input.length > bplistMaxBase64Characters) {
    throw ArgumentError(
      'Binary plist Base64 input must be at most '
      '$bplistMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanBplistBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('Binary plist Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

String _bplistTypeHex(int type) =>
    '0x${type.toRadixString(16).padLeft(2, '0')}';

/// Parses an Apple binary property list (`bplist00`).
BplistInfo parseBplistBytes(List<int> input) {
  if (input.isEmpty) {
    throw const FormatException('Binary plist input is empty.');
  }
  if (input.length > bplistMaxInputBytes) {
    throw ArgumentError(
      'Binary plist input must be at most $bplistMaxInputBytes bytes.',
    );
  }
  for (final byte in input) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Binary plist bytes must be between 0 and 255.');
    }
  }
  final bytes = Uint8List.fromList(input);
  final header = latin1.decode(
    bytes.sublist(0, bytes.length < 8 ? bytes.length : 8),
  );
  if (bytes.length < 8 || header != _bplistMagic) {
    throw const FormatException(
      'Invalid binary plist signature; expected bplist00.',
    );
  }
  if (bytes.length < 40) {
    throw const FormatException('Binary plist is too short for its trailer.');
  }
  final bd = ByteData.sublistView(bytes);
  final trailerStart = bytes.length - 32;
  final offsetIntSize = bytes[trailerStart + 6];
  final objectRefSize = bytes[trailerStart + 7];
  if (offsetIntSize < 1 || offsetIntSize > 8) {
    throw FormatException(
      'Unsupported binary plist offset integer size $offsetIntSize.',
    );
  }
  if (objectRefSize < 1 || objectRefSize > 8) {
    throw FormatException(
      'Unsupported binary plist object reference size $objectRefSize.',
    );
  }
  final objectCount = bd.getUint64(trailerStart + 8, Endian.big);
  final topObjectIndex = bd.getUint64(trailerStart + 16, Endian.big);
  final offsetTableOffset = bd.getUint64(trailerStart + 24, Endian.big);
  if (objectCount <= 0 || objectCount > _bplistMaxObjects) {
    throw FormatException(
      'Binary plist has an unsupported object count $objectCount.',
    );
  }
  if (topObjectIndex >= objectCount) {
    throw FormatException(
      'Binary plist top object $topObjectIndex is outside $objectCount objects.',
    );
  }
  if (offsetTableOffset < 8 || offsetTableOffset >= trailerStart) {
    throw const FormatException('Binary plist offset table is out of bounds.');
  }
  final tableBytes = objectCount * offsetIntSize;
  if (offsetTableOffset + tableBytes > trailerStart) {
    throw const FormatException(
      'Binary plist offset table overlaps the trailer or is truncated.',
    );
  }
  int readUintBE(int offset, int size) {
    if (offset < 0 || offset + size > bytes.length) {
      throw const FormatException('Binary plist data is truncated.');
    }
    var value = 0;
    for (var index = 0; index < size; index++) {
      value = value * 256 + bytes[offset + index];
    }
    return value;
  }

  final offsets = <int>[];
  for (var index = 0; index < objectCount; index++) {
    final offset = readUintBE(
      offsetTableOffset + index * offsetIntSize,
      offsetIntSize,
    );
    if (offset < 8 || offset >= offsetTableOffset) {
      throw FormatException(
        'Binary plist object $index offset $offset is out of bounds.',
      );
    }
    offsets.add(offset);
  }
  final warnings = <String>[];
  final cache = <int, Object?>{};
  final visiting = <int>{};
  var resolvedCount = 0;

  (int, int) readLength(int lowNibble, int cursor, String context) {
    if (lowNibble != 0x0F) return (lowNibble, cursor);
    if (cursor + 1 > offsetTableOffset) {
      throw FormatException('Extended $context length is truncated.');
    }
    final marker = bytes[cursor];
    final markerType = marker >> 4;
    if (markerType != 0x01) {
      throw FormatException(
        'Extended $context length uses ${_bplistTypeHex(markerType)} instead of an integer.',
      );
    }
    final exponent = marker & 0x0F;
    if (exponent > 3) {
      throw FormatException('Unsupported integer size exponent $exponent.');
    }
    final size = 1 << exponent;
    final start = cursor + 1;
    if (start + size > offsetTableOffset) {
      throw FormatException('Extended $context length integer is truncated.');
    }
    var value = 0;
    for (var index = 0; index < size; index++) {
      value = value * 256 + bytes[start + index];
    }
    if (value < 0) {
      throw FormatException('Extended $context length is negative.');
    }
    return (value, start + size);
  }

  Object? resolve(int ref, int depth) {
    if (ref < 0 || ref >= objectCount) {
      throw FormatException(
        'Binary plist object reference $ref is out of range.',
      );
    }
    if (cache.containsKey(ref)) return cache[ref];
    if (depth > 512) {
      throw const FormatException('Binary plist object nesting is too deep.');
    }
    if (!visiting.add(ref)) {
      throw FormatException('Cyclic binary plist reference at object $ref.');
    }
    try {
      final offset = offsets[ref];
      if (offset >= offsetTableOffset) {
        throw FormatException('Binary plist object $ref is out of bounds.');
      }
      final marker = bytes[offset];
      final type = marker >> 4;
      final info = marker & 0x0F;
      var cursor = offset + 1;
      Object? result;
      switch (type) {
        case 0x00:
          if (info == 0x00) {
            result = null;
          } else if (info == 0x08) {
            result = false;
          } else if (info == 0x09) {
            result = true;
          } else {
            throw FormatException(
              'Unsupported binary plist primitive marker ${_bplistTypeHex(marker)}.',
            );
          }
        case 0x01:
          if (info > 3) {
            throw FormatException('Unsupported integer size exponent $info.');
          }
          final size = 1 << info;
          if (cursor + size > offsetTableOffset) {
            throw const FormatException('Binary plist integer is truncated.');
          }
          result = switch (size) {
            1 => bd.getInt8(cursor),
            2 => bd.getInt16(cursor, Endian.big),
            4 => bd.getInt32(cursor, Endian.big),
            _ => bd.getInt64(cursor, Endian.big),
          };
        case 0x02:
          if (info == 2) {
            if (cursor + 4 > offsetTableOffset) {
              throw const FormatException('Binary plist float is truncated.');
            }
            result = bd.getFloat32(cursor, Endian.big);
          } else if (info == 3) {
            if (cursor + 8 > offsetTableOffset) {
              throw const FormatException('Binary plist double is truncated.');
            }
            result = bd.getFloat64(cursor, Endian.big);
          } else {
            throw FormatException('Unsupported binary plist real size $info.');
          }
        case 0x03:
          if (info != 3) {
            throw FormatException('Unsupported binary plist date size $info.');
          }
          if (cursor + 8 > offsetTableOffset) {
            throw const FormatException('Binary plist date is truncated.');
          }
          final seconds = bd.getFloat64(cursor, Endian.big);
          if (!seconds.isFinite) {
            throw const FormatException('Binary plist date is not finite.');
          }
          final unixMicros = 978307200 * 1000000 + (seconds * 1000000).round();
          try {
            result = DateTime.fromMicrosecondsSinceEpoch(
              unixMicros,
              isUtc: true,
            );
          } on ArgumentError {
            throw const FormatException('Binary plist date is out of range.');
          }
        case 0x04:
          final (length, dataStart) = readLength(info, cursor, 'data');
          if (length < 0 || dataStart + length > offsetTableOffset) {
            throw const FormatException('Binary plist data is truncated.');
          }
          result = Uint8List.fromList(
            bytes.sublist(dataStart, dataStart + length),
          );
        case 0x05:
          final (length, stringStart) = readLength(
            info,
            cursor,
            'ASCII string',
          );
          if (length < 0 || stringStart + length > offsetTableOffset) {
            throw const FormatException(
              'Binary plist ASCII string is truncated.',
            );
          }
          result = latin1.decode(
            bytes.sublist(stringStart, stringStart + length),
          );
        case 0x06:
          final (length, stringStart) = readLength(
            info,
            cursor,
            'UTF-16 string',
          );
          if (length < 0 || stringStart + length * 2 > offsetTableOffset) {
            throw const FormatException(
              'Binary plist UTF-16 string is truncated.',
            );
          }
          final units = <int>[];
          for (var index = 0; index < length; index++) {
            units.add(bd.getUint16(stringStart + index * 2, Endian.big));
          }
          result = String.fromCharCodes(units);
        case 0x07:
          final (length, stringStart) = readLength(
            info,
            cursor,
            'UTF-8 string',
          );
          if (length < 0 || stringStart + length > offsetTableOffset) {
            throw const FormatException(
              'Binary plist UTF-8 string is truncated.',
            );
          }
          try {
            result = utf8.decode(
              bytes.sublist(stringStart, stringStart + length),
            );
          } on FormatException {
            throw const FormatException(
              'Binary plist UTF-8 string contains invalid bytes.',
            );
          }
        case 0x08:
          final size = info + 1;
          if (size > 8) {
            throw FormatException('Unsupported binary plist UID size $size.');
          }
          if (cursor + size > offsetTableOffset) {
            throw const FormatException('Binary plist UID is truncated.');
          }
          var uid = 0;
          for (var index = 0; index < size; index++) {
            uid = uid * 256 + bytes[cursor + index];
          }
          result = BplistUid(uid);
        case 0x0A:
        case 0x0C:
          final (count, refsStart) = readLength(info, cursor, 'array');
          if (count < 0 || count > _bplistMaxCollectionItems) {
            throw FormatException(
              'Unsupported binary plist array size $count.',
            );
          }
          final refsBytes = count * objectRefSize;
          if (refsStart + refsBytes > offsetTableOffset) {
            throw const FormatException('Binary plist array is truncated.');
          }
          final values = <Object?>[];
          for (var index = 0; index < count; index++) {
            final ref = readUintBE(
              refsStart + index * objectRefSize,
              objectRefSize,
            );
            values.add(resolve(ref, depth + 1));
          }
          result = List<Object?>.unmodifiable(values);
        case 0x0D:
          final (count, refsStart) = readLength(info, cursor, 'dictionary');
          if (count < 0 || count > _bplistMaxCollectionItems) {
            throw FormatException(
              'Unsupported binary plist dictionary size $count.',
            );
          }
          final refsBytes = count * objectRefSize;
          if (refsStart + refsBytes * 2 > offsetTableOffset) {
            throw const FormatException(
              'Binary plist dictionary is truncated.',
            );
          }
          final valuesStart = refsStart + refsBytes;
          final map = <String, Object?>{};
          for (var index = 0; index < count; index++) {
            final keyRef = readUintBE(
              refsStart + index * objectRefSize,
              objectRefSize,
            );
            final valueRef = readUintBE(
              valuesStart + index * objectRefSize,
              objectRefSize,
            );
            final key = resolve(keyRef, depth + 1);
            if (key is! String) {
              throw FormatException(
                'Binary plist dictionary key is ${bplistTypeName(key)} instead of string.',
              );
            }
            if (map.containsKey(key)) {
              warnings.add('Duplicate binary plist dictionary key "$key".');
            }
            map[key] = resolve(valueRef, depth + 1);
          }
          result = Map<String, Object?>.unmodifiable(map);
        default:
          throw FormatException(
            'Unsupported binary plist object type ${_bplistTypeHex(type)}.',
          );
      }
      cache[ref] = result;
      resolvedCount++;
      return result;
    } finally {
      visiting.remove(ref);
    }
  }

  final rootValue = resolve(topObjectIndex, 0);
  if (resolvedCount < objectCount) {
    warnings.add(
      '${objectCount - resolvedCount} binary plist object(s) are not reachable '
      'from the top object.',
    );
  }
  return BplistInfo(
    fileSize: bytes.length,
    formatVersion: _bplistMagic,
    offsetIntSize: offsetIntSize,
    objectRefSize: objectRefSize,
    objectCount: objectCount,
    topObjectIndex: topObjectIndex,
    offsetTableOffset: offsetTableOffset,
    objectOffsets: List<int>.unmodifiable(offsets),
    resolvedCount: resolvedCount,
    rootValue: rootValue,
    warnings: List<String>.unmodifiable(warnings),
  );
}

/// Decodes Base64 binary plist data and inspects its object graph.
BplistInfo inspectBplistBase64(String input) {
  return parseBplistBytes(decodeBplistBase64(input));
}

class BplistInspectorScreen extends StatefulWidget {
  const BplistInspectorScreen({super.key});

  @override
  State<BplistInspectorScreen> createState() => _BplistInspectorScreenState();
}

class _BplistInspectorScreenState extends State<BplistInspectorScreen> {
  static const String _sampleBase64 =
      'YnBsaXN0MDDZAQIDBAUGBwgJCgsMDQ4PEBEUVG5hbWVXdmVyc2lvbldlbmFibGVkVXJhdGlvWG5lZ2F0aXZlV2NyZWF0ZWRXcGF5bG9hZFVpdGVtc1ZuZXN0ZWRVRGV4b3IQKgkjP/gAAAAAAAAT//////////kzQcWh2lMAAABEAAEC/6ISE1VhbHBoYVRiZXRh0hUWFxhVY291bnRXdW5pY29kZRADZwBjAGEAZgDpACDYPd0QCBsgKDA2P0dPVVxiZGVud4CFiI6TmJ6mqAAAAAAAAAEBAAAAAAAAABkAAAAAAAAAAAAAAAAAAAC3';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    BplistInfo? info;
    var error = '';
    try {
      info = inspectBplistBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var jsonText = '';
    if (info != null) {
      final root = info.rootValue;
      final keys = root is Map<String, Object?>
          ? root.keys.map((key) => '"$key"').join(', ')
          : '';
      summary =
          'Binary property list ${info.formatVersion} · ${info.fileSize} bytes\n'
          'Objects: ${info.objectCount} (${info.resolvedCount} resolved) · '
          'top object #${info.topObjectIndex} · '
          'offset table @${info.offsetTableOffset} '
          '(${info.objectOffsets.length} × ${info.offsetIntSize} B offsets, '
          '${info.objectRefSize} B refs)\n'
          'Root: ${bplistTypeName(root)}'
          '${keys.isEmpty ? '' : '\nKeys: $keys'}'
          '${info.warnings.isEmpty ? '' : '\nWarnings:\n${info.warnings.join('\n')}'}';
      jsonText = bplistValueToJson(root);
    }
    final report = '$summary\n\nPlist JSON\n$jsonText';
    return Scaffold(
      appBar: AppBar(title: const Text('Binary Plist Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect Apple binary property lists (bplist00) from Base64: '
            'trailer metadata, offset table, object references, and decoded '
            'dictionaries, arrays, numbers, dates, data, UIDs, and strings.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Binary plist Base64',
              helperText: 'Base64 of a binary plist (bplist00, max 2 MB).',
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
          if (info != null) ...[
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
                            'Plist summary',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: report),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(summary, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Plist JSON',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      jsonText,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
