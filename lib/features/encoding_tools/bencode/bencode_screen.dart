import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

int _compareBencodeBytes(List<int> first, List<int> second) {
  final length = first.length < second.length ? first.length : second.length;
  for (var index = 0; index < length; index++) {
    final difference = first[index] - second[index];
    if (difference != 0) return difference;
  }
  return first.length - second.length;
}

class _BencodeParser {
  _BencodeParser(this.bytes);

  final List<int> bytes;
  int offset = 0;

  Object? parse() {
    if (bytes.isEmpty) {
      throw const FormatException('Bencode input is required.');
    }
    final value = _parseValue(0);
    if (offset != bytes.length) {
      throw const FormatException('Unexpected trailing data in bencode input.');
    }
    return value;
  }

  Object? _parseValue(int depth) {
    if (depth > 256) {
      throw const FormatException('Bencode nesting is too deep.');
    }
    if (offset >= bytes.length) {
      throw const FormatException('Unexpected end of bencode input.');
    }
    final byte = bytes[offset];
    if (byte == 105) return _parseInteger();
    if (byte == 108) return _parseList(depth);
    if (byte == 100) return _parseDictionary(depth);
    if (byte >= 48 && byte <= 57) {
      return _decodeUtf8(_parseByteString());
    }
    throw FormatException(
      'Unexpected bencode token "${String.fromCharCode(byte)}".',
    );
  }

  int _parseInteger() {
    offset++;
    final end = bytes.indexOf(101, offset);
    if (end < 0) {
      throw const FormatException('Unterminated bencode integer.');
    }
    if (end == offset) {
      throw const FormatException('Empty bencode integer.');
    }
    final text = String.fromCharCodes(bytes.sublist(offset, end));
    if (!RegExp(r'^(?:0|-?[1-9]\d*)$').hasMatch(text)) {
      throw FormatException('Invalid bencode integer "$text".');
    }
    final value = int.tryParse(text);
    if (value == null) {
      throw FormatException('Bencode integer "$text" is out of range.');
    }
    offset = end + 1;
    return value;
  }

  List<int> _parseByteString() {
    final colon = bytes.indexOf(58, offset);
    if (colon < 0) {
      throw const FormatException('Malformed bencode string length.');
    }
    final lengthText = String.fromCharCodes(bytes.sublist(offset, colon));
    if (!RegExp(r'^(?:0|[1-9]\d*)$').hasMatch(lengthText)) {
      throw FormatException('Invalid bencode string length "$lengthText".');
    }
    final length = int.tryParse(lengthText);
    if (length == null) {
      throw const FormatException('Bencode string length is too large.');
    }
    final start = colon + 1;
    final end = start + length;
    if (end > bytes.length) {
      throw const FormatException(
        'Bencode string extends past the end of input.',
      );
    }
    offset = end;
    return bytes.sublist(start, end);
  }

  String _decodeUtf8(List<int> raw) {
    try {
      return utf8.decode(raw);
    } on FormatException {
      throw const FormatException('Bencode string contains invalid UTF-8.');
    }
  }

  List<Object?> _parseList(int depth) {
    offset++;
    final values = <Object?>[];
    while (true) {
      if (offset >= bytes.length) {
        throw const FormatException('Unterminated bencode list.');
      }
      if (bytes[offset] == 101) {
        offset++;
        return values;
      }
      values.add(_parseValue(depth + 1));
    }
  }

  Map<String, dynamic> _parseDictionary(int depth) {
    offset++;
    final map = <String, dynamic>{};
    List<int>? previousKey;
    while (true) {
      if (offset >= bytes.length) {
        throw const FormatException('Unterminated bencode dictionary.');
      }
      if (bytes[offset] == 101) {
        offset++;
        return map;
      }
      if (bytes[offset] < 48 || bytes[offset] > 57) {
        throw const FormatException('Bencode dictionary keys must be strings.');
      }
      final keyBytes = _parseByteString();
      if (previousKey != null &&
          _compareBencodeBytes(previousKey, keyBytes) >= 0) {
        throw const FormatException(
          'Bencode dictionary keys must be sorted and unique.',
        );
      }
      previousKey = keyBytes;
      final key = _decodeUtf8(keyBytes);
      if (offset >= bytes.length) {
        throw const FormatException(
          'Bencode dictionary key is missing a value.',
        );
      }
      map[key] = _parseValue(depth + 1);
    }
  }
}

void _encodeBencodeValue(Object? value, List<int> out, {int depth = 0}) {
  if (depth > 256) {
    throw ArgumentError('Bencode nesting is too deep.');
  }
  if (value is int) {
    out.addAll(utf8.encode('i${value}e'));
    return;
  }
  if (value is String) {
    final encoded = utf8.encode(value);
    out.addAll(utf8.encode('${encoded.length}:'));
    out.addAll(encoded);
    return;
  }
  if (value is List) {
    out.add(108);
    for (final item in value) {
      _encodeBencodeValue(item, out, depth: depth + 1);
    }
    out.add(101);
    return;
  }
  if (value is Map) {
    final entries = <MapEntry<String, Object?>>[];
    for (final entry in value.entries) {
      if (entry.key is! String) {
        throw ArgumentError('Bencode dictionary keys must be strings.');
      }
      entries.add(MapEntry<String, Object?>(entry.key as String, entry.value));
    }
    entries.sort(
      (first, second) =>
          _compareBencodeBytes(utf8.encode(first.key), utf8.encode(second.key)),
    );
    out.add(100);
    for (final entry in entries) {
      _encodeBencodeValue(entry.key, out, depth: depth + 1);
      _encodeBencodeValue(entry.value, out, depth: depth + 1);
    }
    out.add(101);
    return;
  }
  if (value == null) {
    throw ArgumentError('Bencode does not support null values.');
  }
  if (value is num) {
    throw ArgumentError('Bencode supports integers only, not decimals.');
  }
  throw ArgumentError('Unsupported bencode value type: ${value.runtimeType}.');
}

/// Encodes JSON-compatible values as bencode bytes sorted by dictionary keys.
List<int> encodeBencodeBytes(Object? value) {
  final out = <int>[];
  _encodeBencodeValue(value, out);
  return out;
}

/// Encodes JSON-compatible values as a bencode string.
String encodeBencode(Object? value) => utf8.decode(encodeBencodeBytes(value));

/// Decodes bencode bytes, requiring UTF-8 encoded byte strings.
Object? decodeBencodeBytes(List<int> bytes) {
  if (bytes.length > 500000) {
    throw ArgumentError('Bencode input must be at most 500000 bytes.');
  }
  return _BencodeParser(Uint8List.fromList(bytes)).parse();
}

/// Decodes a bencode string into JSON-compatible Dart values.
Object? decodeBencode(String input) {
  if (input.length > 500000) {
    throw ArgumentError('Bencode input must be at most 500000 characters.');
  }
  return decodeBencodeBytes(utf8.encode(input));
}

class BencodeScreen extends StatefulWidget {
  const BencodeScreen({super.key});

  @override
  State<BencodeScreen> createState() => _BencodeScreenState();
}

class _BencodeScreenState extends State<BencodeScreen> {
  static const _defaultJson =
      '{"name":"de xor","sizes":[1,2,3],"meta":{"private":0,"public":1}}';

  final _jsonController = TextEditingController(text: _defaultJson);
  late final TextEditingController _bencodeController;
  bool _encode = true;

  @override
  void initState() {
    super.initState();
    _bencodeController = TextEditingController(
      text: encodeBencode(jsonDecode(_defaultJson)),
    );
  }

  @override
  void dispose() {
    _jsonController.dispose();
    _bencodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    if (_encode) {
      try {
        final decoded = jsonDecode(_jsonController.text);
        output = encodeBencode(decoded);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        final decoded = decodeBencode(_bencodeController.text);
        output = const JsonEncoder.withIndent('  ').convert(decoded);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Bencode Encoder/Decoder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode JSON values into canonical bencode or decode bencode back '
            'to formatted JSON, with sorted dictionaries and UTF-8 strings.',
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
          const SizedBox(height: 12),
          if (_encode)
            TextField(
              controller: _jsonController,
              minLines: 6,
              maxLines: 14,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: const InputDecoration(
                labelText: 'JSON input',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            )
          else
            TextField(
              controller: _bencodeController,
              minLines: 6,
              maxLines: 14,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: const InputDecoration(
                labelText: 'Bencode input',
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
                          _encode ? 'Bencode output' : 'Decoded JSON',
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
