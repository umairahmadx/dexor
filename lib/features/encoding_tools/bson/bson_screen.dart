import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int bsonMaxInputBytes = 4000000;
const int bsonMaxBase64Characters = 8000000;
const int _bsonMaxDocumentBytes = 4 * 1024 * 1024;
const int _bsonMaxDepth = 100;

void _bsonWriteInt32(List<int> out, int value) {
  out.addAll([
    value & 0xFF,
    (value >>> 8) & 0xFF,
    (value >>> 16) & 0xFF,
    (value >>> 24) & 0xFF,
  ]);
}

void _bsonWriteInt64(List<int> out, int value) {
  for (var shift = 0; shift < 64; shift += 8) {
    out.add((value >>> shift) & 0xFF);
  }
}

void _bsonWriteDouble(List<int> out, double value) {
  if (!value.isFinite) {
    throw ArgumentError('BSON doubles must be finite.');
  }
  final data = ByteData(8)..setFloat64(0, value, Endian.little);
  out.addAll(data.buffer.asUint8List());
}

void _bsonWriteCString(List<int> out, String value, String context) {
  if (value.contains('\u0000')) {
    throw FormatException('BSON $context cannot contain a NUL character.');
  }
  out.addAll(utf8.encode(value));
  out.add(0);
}

void _bsonWriteStringBody(List<int> out, String value) {
  final bytes = utf8.encode(value);
  _bsonWriteInt32(out, bytes.length + 1);
  out.addAll(bytes);
  out.add(0);
}

Map<String, Object?> _bsonMap(Object? value, String context) {
  if (value is! Map) {
    throw FormatException('BSON $context must be a JSON object.');
  }
  final result = <String, Object?>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw const FormatException('BSON object keys must be strings.');
    }
    result[entry.key as String] = entry.value;
  }
  return result;
}

int _bsonHexInt(String input, String context) {
  if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(input)) {
    throw FormatException('BSON $context is not valid hexadecimal.');
  }
  return int.parse(input, radix: 16);
}

String _bsonStringField(Object? value, String context) {
  if (value is! String) {
    throw FormatException('BSON $context must be a string.');
  }
  return value;
}

int _bsonIntField(Object? value, String context) {
  if (value is! int) {
    throw FormatException('BSON $context must be an integer.');
  }
  return value;
}

void _bsonEncodeElement(List<int> out, String key, Object? value, int depth) {
  if (depth > _bsonMaxDepth) {
    throw const FormatException('BSON nesting is too deep.');
  }
  void header(int type) {
    out.add(type);
    _bsonWriteCString(out, key, 'key');
  }

  if (value == null) {
    header(0x0A);
    return;
  }
  if (value is bool) {
    header(0x08);
    out.add(value ? 1 : 0);
    return;
  }
  if (value is int) {
    if (value >= -2147483648 && value <= 2147483647) {
      header(0x10);
      _bsonWriteInt32(out, value);
    } else {
      header(0x12);
      _bsonWriteInt64(out, value);
    }
    return;
  }
  if (value is double) {
    header(0x01);
    _bsonWriteDouble(out, value);
    return;
  }
  if (value is String) {
    header(0x02);
    _bsonWriteStringBody(out, value);
    return;
  }
  if (value is List) {
    header(0x04);
    out.addAll(_bsonEncodeArray(value, depth + 1));
    return;
  }
  if (value is Map) {
    final map = _bsonMap(value, 'value');
    if (map.length == 1 && map.containsKey(r'$oid')) {
      final hex = _bsonStringField(map[r'$oid'], r'$oid');
      if (hex.length != 24 || !RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(hex)) {
        throw const FormatException('BSON \$oid must be 24 hex digits.');
      }
      header(0x07);
      for (var index = 0; index < 12; index++) {
        out.add(int.parse(hex.substring(index * 2, index * 2 + 2), radix: 16));
      }
      return;
    }
    if (map.length == 1 && map.containsKey(r'$date')) {
      final rawDate = map[r'$date'];
      int millis;
      if (rawDate is int) {
        millis = rawDate;
      } else if (rawDate is String) {
        final parsed = DateTime.tryParse(rawDate);
        if (parsed == null) {
          throw const FormatException(
            'BSON \$date string is not a valid date.',
          );
        }
        millis = parsed.toUtc().millisecondsSinceEpoch;
      } else {
        throw const FormatException(
          'BSON \$date must be an integer or ISO date.',
        );
      }
      header(0x09);
      _bsonWriteInt64(out, millis);
      return;
    }
    if (map.length == 1 && map.containsKey(r'$binary')) {
      final binary = _bsonMap(map[r'$binary'], r'$binary');
      final base64Text = _bsonStringField(binary['base64'], r'$binary.base64');
      List<int> bytes;
      try {
        bytes = base64Decode(base64Text.replaceAll(RegExp(r'\s+'), ''));
      } on FormatException {
        throw const FormatException(
          'BSON \$binary.base64 is not valid Base64.',
        );
      }
      final rawSubType = binary['subType'] ?? 0;
      int subType;
      if (rawSubType is int) {
        subType = rawSubType;
      } else {
        final subTypeText = _bsonStringField(rawSubType, r'$binary.subType');
        if (subTypeText.length > 2) {
          throw const FormatException('BSON \$binary.subType is too long.');
        }
        subType = _bsonHexInt(subTypeText, r'$binary.subType');
      }
      if (subType < 0 || subType > 255) {
        throw const FormatException('BSON \$binary.subType must be 0..255.');
      }
      header(0x05);
      _bsonWriteInt32(out, bytes.length);
      out.add(subType);
      out.addAll(bytes);
      return;
    }
    if (map.containsKey(r'$regex') &&
        map.keys.every((item) => item == r'$regex' || item == r'$options')) {
      final pattern = _bsonStringField(map[r'$regex'], r'$regex');
      final options = map.containsKey(r'$options')
          ? _bsonStringField(map[r'$options'], r'$options')
          : '';
      header(0x0B);
      _bsonWriteCString(out, pattern, r'$regex pattern');
      _bsonWriteCString(out, options, r'$regex options');
      return;
    }
    if (map.length == 1 && map.containsKey(r'$timestamp')) {
      final timestamp = _bsonMap(map[r'$timestamp'], r'$timestamp');
      final time = _bsonIntField(timestamp['t'], r'$timestamp.t');
      final increment = _bsonIntField(timestamp['i'], r'$timestamp.i');
      if (time < 0 ||
          time > 0xFFFFFFFF ||
          increment < 0 ||
          increment > 0xFFFFFFFF) {
        throw const FormatException('BSON \$timestamp fields must be uint32.');
      }
      header(0x11);
      _bsonWriteInt32(out, increment);
      _bsonWriteInt32(out, time);
      return;
    }
    if (map.length == 1 && map.containsKey(r'$decimal128')) {
      final hex = _bsonStringField(map[r'$decimal128'], r'$decimal128');
      if (hex.length != 32 || !RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(hex)) {
        throw const FormatException('BSON \$decimal128 must be 32 hex digits.');
      }
      header(0x13);
      for (var index = 0; index < 16; index++) {
        out.add(int.parse(hex.substring(index * 2, index * 2 + 2), radix: 16));
      }
      return;
    }
    if (map.length == 1 && map.containsKey(r'$minKey')) {
      header(0xFF);
      return;
    }
    if (map.length == 1 && map.containsKey(r'$maxKey')) {
      header(0x7F);
      return;
    }
    if (map.containsKey(r'$code') &&
        map.keys.every((item) => item == r'$code' || item == r'$scope')) {
      final code = _bsonStringField(map[r'$code'], r'$code');
      if (map.containsKey(r'$scope')) {
        final scope = _bsonEncodeDocument(
          _bsonMap(map[r'$scope'], r'$scope'),
          depth: depth + 1,
        );
        final codeBytes = <int>[];
        _bsonWriteStringBody(codeBytes, code);
        header(0x0F);
        _bsonWriteInt32(out, 4 + codeBytes.length + scope.length);
        out.addAll(codeBytes);
        out.addAll(scope);
      } else {
        header(0x0D);
        _bsonWriteStringBody(out, code);
      }
      return;
    }
    if (map.length == 1 && map.containsKey(r'$symbol')) {
      header(0x0E);
      _bsonWriteStringBody(out, _bsonStringField(map[r'$symbol'], r'$symbol'));
      return;
    }
    if (map.length == 1 && map.containsKey(r'$undefined')) {
      header(0x06);
      return;
    }
    if (map.length == 1 && map.containsKey(r'$numberLong')) {
      final text = _bsonStringField(map[r'$numberLong'], r'$numberLong');
      final value64 = int.tryParse(text);
      if (value64 == null) {
        throw const FormatException('BSON \$numberLong is not an integer.');
      }
      header(0x12);
      _bsonWriteInt64(out, value64);
      return;
    }
    header(0x03);
    out.addAll(_bsonEncodeDocument(map, depth: depth + 1));
    return;
  }
  throw ArgumentError('Unsupported BSON value type ${value.runtimeType}.');
}

Uint8List _bsonEncodeArray(List<dynamic> list, int depth) {
  final body = <int>[];
  for (var index = 0; index < list.length; index++) {
    _bsonEncodeElement(body, '$index', list[index], depth + 1);
  }
  final total = 4 + body.length + 1;
  if (total > _bsonMaxDocumentBytes) {
    throw ArgumentError('BSON document exceeds $_bsonMaxDocumentBytes bytes.');
  }
  final output = <int>[];
  _bsonWriteInt32(output, total);
  output.addAll(body);
  output.add(0);
  return Uint8List.fromList(output);
}

Uint8List _bsonEncodeDocument(
  Map<String, Object?> document, {
  required int depth,
}) {
  if (depth > _bsonMaxDepth) {
    throw const FormatException('BSON nesting is too deep.');
  }
  final body = <int>[];
  for (final entry in document.entries) {
    _bsonEncodeElement(body, entry.key, entry.value, depth + 1);
  }
  final total = 4 + body.length + 1;
  if (total > _bsonMaxDocumentBytes) {
    throw ArgumentError('BSON document exceeds $_bsonMaxDocumentBytes bytes.');
  }
  final output = <int>[];
  _bsonWriteInt32(output, total);
  output.addAll(body);
  output.add(0);
  return Uint8List.fromList(output);
}

/// Encodes a JSON-like map as a BSON document.
Uint8List encodeBson(Map<String, Object?> document) =>
    _bsonEncodeDocument(document, depth: 0);

class _BsonCursor {
  _BsonCursor(List<int> bytes)
    : bytes = Uint8List.fromList(bytes),
      data = ByteData.sublistView(Uint8List.fromList(bytes));

  final Uint8List bytes;
  final ByteData data;
  int offset = 0;

  void _check(int length) {
    if (length < 0 || offset + length > bytes.length) {
      throw const FormatException('BSON data is truncated.');
    }
  }

  int u8() {
    _check(1);
    return bytes[offset++];
  }

  int i32() {
    _check(4);
    final value = data.getInt32(offset, Endian.little);
    offset += 4;
    return value;
  }

  int u32() {
    _check(4);
    final value = data.getUint32(offset, Endian.little);
    offset += 4;
    return value;
  }

  int i64() {
    _check(8);
    final value = data.getInt64(offset, Endian.little);
    offset += 8;
    return value;
  }

  double f64() {
    _check(8);
    final value = data.getFloat64(offset, Endian.little);
    offset += 8;
    return value;
  }

  List<int> slice(int length) {
    _check(length);
    final value = Uint8List.sublistView(bytes, offset, offset + length);
    offset += length;
    return value;
  }

  String cstring() {
    final start = offset;
    while (offset < bytes.length && bytes[offset] != 0) {
      offset++;
    }
    if (offset >= bytes.length) {
      throw const FormatException('BSON cstring is not NUL-terminated.');
    }
    final value = utf8.decode(
      bytes.sublist(start, offset),
      allowMalformed: true,
    );
    offset++;
    return value;
  }

  String string() {
    final length = i32();
    if (length < 1) {
      throw FormatException('Invalid BSON string length $length.');
    }
    _check(length);
    if (bytes[offset + length - 1] != 0) {
      throw const FormatException('BSON string is missing its terminator.');
    }
    final value = utf8.decode(
      bytes.sublist(offset, offset + length - 1),
      allowMalformed: true,
    );
    offset += length;
    return value;
  }
}

String _bsonHex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

Map<String, Object?> _bsonDecodeDocument(_BsonCursor cursor, int depth) {
  if (depth > _bsonMaxDepth) {
    throw const FormatException('BSON nesting is too deep.');
  }
  final start = cursor.offset;
  final total = cursor.i32();
  if (total < 5) {
    throw FormatException('Invalid BSON document length $total.');
  }
  final end = start + total;
  if (end > cursor.bytes.length) {
    throw const FormatException('BSON document exceeds input length.');
  }
  final bodyEnd = end - 1;
  final result = <String, Object?>{};
  while (cursor.offset < bodyEnd) {
    final type = cursor.u8();
    if (type == 0x00) {
      throw const FormatException('BSON document has an early terminator.');
    }
    final key = cursor.cstring();
    if (result.containsKey(key)) {
      throw FormatException('Duplicate BSON key "$key".');
    }
    result[key] = _bsonDecodeValue(cursor, type, depth + 1);
    if (cursor.offset > bodyEnd) {
      throw const FormatException('BSON element exceeds document bounds.');
    }
  }
  if (cursor.offset != bodyEnd) {
    throw const FormatException('BSON document body is misaligned.');
  }
  if (cursor.u8() != 0) {
    throw const FormatException('BSON document is missing its terminator.');
  }
  return result;
}

List<Object?> _bsonDecodeArray(_BsonCursor cursor, int depth) {
  final map = _bsonDecodeDocument(cursor, depth);
  final result = <Object?>[];
  var index = 0;
  for (final entry in map.entries) {
    if (entry.key != '$index') {
      throw FormatException('Invalid BSON array key "${entry.key}".');
    }
    result.add(entry.value);
    index++;
  }
  return result;
}

Object? _bsonDecodeValue(_BsonCursor cursor, int type, int depth) {
  switch (type) {
    case 0x01:
      final value = cursor.f64();
      if (!value.isFinite) {
        throw const FormatException('BSON double is not finite.');
      }
      return value;
    case 0x02:
      return cursor.string();
    case 0x03:
      return _bsonDecodeDocument(cursor, depth);
    case 0x04:
      return _bsonDecodeArray(cursor, depth);
    case 0x05:
      final length = cursor.i32();
      if (length < 0) {
        throw const FormatException('BSON binary length is negative.');
      }
      final subType = cursor.u8();
      final bytes = cursor.slice(length);
      return {
        r'$binary': {
          'base64': base64Encode(bytes),
          'subType': subType.toRadixString(16).padLeft(2, '0'),
        },
      };
    case 0x06:
      return {r'$undefined': true};
    case 0x07:
      return {r'$oid': _bsonHex(cursor.slice(12))};
    case 0x08:
      final value = cursor.u8();
      if (value > 1) {
        throw FormatException('Invalid BSON boolean byte $value.');
      }
      return value == 1;
    case 0x09:
      final millis = cursor.i64();
      try {
        return {
          r'$date': DateTime.fromMillisecondsSinceEpoch(
            millis,
            isUtc: true,
          ).toIso8601String(),
        };
      } on ArgumentError {
        throw const FormatException('BSON date value is out of range.');
      }
    case 0x0A:
      return null;
    case 0x0B:
      final pattern = cursor.cstring();
      final options = cursor.cstring();
      return {r'$regex': pattern, r'$options': options};
    case 0x0D:
      return {r'$code': cursor.string()};
    case 0x0E:
      return {r'$symbol': cursor.string()};
    case 0x0F:
      final start = cursor.offset;
      final total = cursor.i32();
      if (total < 13) {
        throw FormatException('Invalid BSON code_w_scope length $total.');
      }
      final code = cursor.string();
      final scope = _bsonDecodeDocument(cursor, depth);
      if (cursor.offset - start != total) {
        throw const FormatException('BSON code_w_scope length mismatch.');
      }
      return {r'$code': code, r'$scope': scope};
    case 0x10:
      return cursor.i32();
    case 0x11:
      final increment = cursor.u32();
      final time = cursor.u32();
      return {
        r'$timestamp': {'t': time, 'i': increment},
      };
    case 0x12:
      return cursor.i64();
    case 0x13:
      return {r'$decimal128': _bsonHex(cursor.slice(16))};
    case 0xFF:
      return {r'$minKey': true};
    case 0x7F:
      return {r'$maxKey': true};
    default:
      throw FormatException(
        'Unsupported BSON element type 0x${type.toRadixString(16).padLeft(2, '0')}.',
      );
  }
}

/// Decodes one BSON document from bytes.
Map<String, Object?> decodeBson(List<int> input) {
  if (input.isEmpty) {
    throw const FormatException('BSON input is empty.');
  }
  if (input.length < 5) {
    throw const FormatException('BSON input is too short for a document.');
  }
  if (input.length > bsonMaxInputBytes) {
    throw ArgumentError('BSON input must be at most $bsonMaxInputBytes bytes.');
  }
  for (final byte in input) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('BSON bytes must be between 0 and 255.');
    }
  }
  final cursor = _BsonCursor(input);
  final document = _bsonDecodeDocument(cursor, 0);
  if (cursor.offset != input.length) {
    throw const FormatException('BSON input has trailing bytes.');
  }
  return document;
}

/// Formats bytes as lowercase hexadecimal text.
String formatBsonHex(List<int> bytes) =>
    bytes.map((byte) => (byte & 0xFF).toRadixString(16).padLeft(2, '0')).join();

/// Parses BSON hexadecimal text, ignoring whitespace and separators.
List<int> parseBsonHex(String input) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('0x')) {
    text = text.substring(2);
  }
  text = text.replaceAll(RegExp(r'[\s:_-]'), '');
  if (text.isEmpty) {
    throw const FormatException('BSON hex input is required.');
  }
  if (text.length.isOdd) {
    throw const FormatException('BSON hex input must have an even length.');
  }
  if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(text)) {
    throw const FormatException('BSON hex input contains non-hex characters.');
  }
  final bytes = Uint8List(text.length ~/ 2);
  for (var index = 0; index < bytes.length; index++) {
    bytes[index] = int.parse(
      text.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
  }
  return bytes;
}

/// Encodes a JSON object string as BSON hexadecimal text.
String encodeBsonJsonToHex(String jsonText) {
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  if (decoded is! Map) {
    throw const FormatException('BSON document root must be a JSON object.');
  }
  final bytes = encodeBson(_bsonMap(decoded, 'document'));
  return formatBsonHex(bytes);
}

/// Decodes BSON hex text into pretty-printed JSON text.
String decodeBsonHexToJson(String hexText) {
  final bytes = parseBsonHex(hexText);
  final value = decodeBson(bytes);
  return const JsonEncoder.withIndent('  ').convert(value);
}

class BsonCodecScreen extends StatefulWidget {
  const BsonCodecScreen({super.key});

  @override
  State<BsonCodecScreen> createState() => _BsonCodecScreenState();
}

class _BsonCodecScreenState extends State<BsonCodecScreen> {
  static const String _defaultJson = '''{
  "name": "Dexor",
  "version": 1,
  "price": 9.5,
  "active": true,
  "tags": ["bson", "codec"],
  "meta": {"count": 2, "note": "ok"},
  "nothing": null
}''';

  final _encodeController = TextEditingController(text: _defaultJson);
  late final TextEditingController _decodeController;
  var _encode = true;

  @override
  void initState() {
    super.initState();
    _decodeController = TextEditingController(
      text: encodeBsonJsonToHex(_defaultJson),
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
        final hexText = encodeBsonJsonToHex(_encodeController.text);
        output = hexText;
        details = '${hexText.length ~/ 2} byte(s)';
      } else {
        final bytes = parseBsonHex(_decodeController.text);
        final value = decodeBson(bytes);
        output = const JsonEncoder.withIndent('  ').convert(value);
        details = '${bytes.length} byte(s)';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('BSON Encoder/Decoder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode JSON objects as BSON hexadecimal or decode BSON back to '
            'JSON. Extended JSON markers support \$oid, \$date, \$binary, '
            '\$regex, \$timestamp, \$decimal128, \$code, \$symbol, \$minKey, '
            'and \$maxKey.',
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
              labelText: _encode ? 'JSON input' : 'BSON hex input',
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
                          _encode ? 'BSON hex output' : 'JSON output',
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
