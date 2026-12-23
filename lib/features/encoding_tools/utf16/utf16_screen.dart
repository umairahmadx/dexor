import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _encodingLabels = <String, String>{
  'utf16le': 'UTF-16 LE',
  'utf16be': 'UTF-16 BE',
  'utf32le': 'UTF-32 LE',
  'utf32be': 'UTF-32 BE',
};

/// Encodes text as UTF-16 bytes (without a BOM).
List<int> encodeUtf16(String text, {bool bigEndian = false}) {
  if (text.length > 200000) {
    throw ArgumentError('Text must be at most 200000 characters.');
  }
  final bytes = <int>[];
  for (final unit in text.codeUnits) {
    if (bigEndian) {
      bytes
        ..add((unit >> 8) & 0xFF)
        ..add(unit & 0xFF);
    } else {
      bytes
        ..add(unit & 0xFF)
        ..add((unit >> 8) & 0xFF);
    }
  }
  return bytes;
}

/// Decodes UTF-16 bytes, validating surrogate pairs and stripping a leading BOM.
String decodeUtf16(List<int> bytes, {bool bigEndian = false}) {
  if (bytes.length.isOdd) {
    throw const FormatException(
      'UTF-16 data must have an even number of bytes.',
    );
  }
  final units = <int>[];
  for (var index = 0; index < bytes.length; index += 2) {
    final first = bytes[index];
    final second = bytes[index + 1];
    if (first < 0 || first > 255 || second < 0 || second > 255) {
      throw ArgumentError('UTF-16 bytes must be between 0 and 255.');
    }
    units.add(bigEndian ? (first << 8) | second : second << 8 | first);
  }
  var start = 0;
  if (units.isNotEmpty && units.first == 0xFEFF) start = 1;
  final output = StringBuffer();
  for (var index = start; index < units.length; index++) {
    final unit = units[index];
    if (unit >= 0xD800 && unit <= 0xDBFF) {
      if (index + 1 >= units.length) {
        throw const FormatException('Unpaired high surrogate in UTF-16 data.');
      }
      final low = units[index + 1];
      if (low < 0xDC00 || low > 0xDFFF) {
        throw const FormatException('Invalid UTF-16 surrogate pair.');
      }
      final codePoint = 0x10000 + ((unit - 0xD800) << 10) + (low - 0xDC00);
      output.writeCharCode(codePoint);
      index++;
    } else if (unit >= 0xDC00 && unit <= 0xDFFF) {
      throw const FormatException('Unpaired low surrogate in UTF-16 data.');
    } else {
      output.writeCharCode(unit);
    }
  }
  return output.toString();
}

/// Encodes text as UTF-32 bytes (without a BOM).
List<int> encodeUtf32(String text, {bool bigEndian = false}) {
  if (text.length > 200000) {
    throw ArgumentError('Text must be at most 200000 characters.');
  }
  final bytes = <int>[];
  for (final codePoint in text.runes) {
    if (codePoint > 0x10FFFF || (codePoint >= 0xD800 && codePoint <= 0xDFFF)) {
      throw FormatException(
        'Text contains an invalid Unicode code point: 0x${codePoint.toRadixString(16)}',
      );
    }
    final b0 = (codePoint >> 24) & 0xFF;
    final b1 = (codePoint >> 16) & 0xFF;
    final b2 = (codePoint >> 8) & 0xFF;
    final b3 = codePoint & 0xFF;
    if (bigEndian) {
      bytes.addAll([b0, b1, b2, b3]);
    } else {
      bytes.addAll([b3, b2, b1, b0]);
    }
  }
  return bytes;
}

/// Decodes UTF-32 bytes, validating scalar values and stripping a leading BOM.
String decodeUtf32(List<int> bytes, {bool bigEndian = false}) {
  if (bytes.length % 4 != 0) {
    throw const FormatException(
      'UTF-32 data length must be a multiple of 4 bytes.',
    );
  }
  final output = StringBuffer();
  var skipBom = true;
  for (var index = 0; index < bytes.length; index += 4) {
    for (var offset = 0; offset < 4; offset++) {
      final byte = bytes[index + offset];
      if (byte < 0 || byte > 255) {
        throw ArgumentError('UTF-32 bytes must be between 0 and 255.');
      }
    }
    final codePoint = bigEndian
        ? (bytes[index] << 24) |
              (bytes[index + 1] << 16) |
              (bytes[index + 2] << 8) |
              bytes[index + 3]
        : (bytes[index + 3] << 24) |
              (bytes[index + 2] << 16) |
              (bytes[index + 1] << 8) |
              bytes[index];
    if (skipBom && codePoint == 0xFEFF) {
      skipBom = false;
      continue;
    }
    skipBom = false;
    if (codePoint > 0x10FFFF || (codePoint >= 0xD800 && codePoint <= 0xDFFF)) {
      throw FormatException(
        'Invalid UTF-32 code point: 0x${codePoint.toRadixString(16)}',
      );
    }
    output.writeCharCode(codePoint);
  }
  return output.toString();
}

String _validateUtfEncoding(String encoding) {
  final normalized = encoding.trim().toLowerCase().replaceAll(
    RegExp(r'[_\s-]'),
    '',
  );
  if (!_encodingLabels.containsKey(normalized)) {
    throw ArgumentError(
      'Encoding must be utf16le, utf16be, utf32le, or utf32be.',
    );
  }
  return normalized;
}

List<int> encodeUtfCodec(String text, {required String encoding}) {
  final normalized = _validateUtfEncoding(encoding);
  switch (normalized) {
    case 'utf16le':
      return encodeUtf16(text);
    case 'utf16be':
      return encodeUtf16(text, bigEndian: true);
    case 'utf32le':
      return encodeUtf32(text);
    default:
      return encodeUtf32(text, bigEndian: true);
  }
}

String decodeUtfCodec(List<int> bytes, {required String encoding}) {
  final normalized = _validateUtfEncoding(encoding);
  switch (normalized) {
    case 'utf16le':
      return decodeUtf16(bytes);
    case 'utf16be':
      return decodeUtf16(bytes, bigEndian: true);
    case 'utf32le':
      return decodeUtf32(bytes);
    default:
      return decodeUtf32(bytes, bigEndian: true);
  }
}

/// Parses whitespace-separated or contiguous hex bytes.
List<int> parseUtfHexBytes(String input) {
  if (input.length > 1000000) {
    throw ArgumentError('Hex input must be at most 1000000 characters.');
  }
  var cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.startsWith('0x') || cleaned.startsWith('0X')) {
    cleaned = cleaned.substring(2);
  }
  if (cleaned.isEmpty) return const [];
  if (cleaned.length.isOdd) {
    throw const FormatException(
      'Hex input must have an even number of digits.',
    );
  }
  if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException('Hex input contains invalid characters.');
  }
  return <int>[
    for (var index = 0; index < cleaned.length; index += 2)
      int.parse(cleaned.substring(index, index + 2), radix: 16),
  ];
}

String formatUtfHexBytes(List<int> bytes) => bytes
    .map((byte) => byte.toRadixString(16).padLeft(2, '0').toUpperCase())
    .join(' ');

class Utf16Utf32Screen extends StatefulWidget {
  const Utf16Utf32Screen({super.key});

  @override
  State<Utf16Utf32Screen> createState() => _Utf16Utf32ScreenState();
}

class _Utf16Utf32ScreenState extends State<Utf16Utf32Screen> {
  final _controller = TextEditingController(text: 'Hello 😀');
  String _encoding = 'utf16le';
  bool _encode = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setMode(bool encode) {
    setState(() {
      _encode = encode;
      _controller.text = encode
          ? 'Hello 😀'
          : '48 00 65 00 6C 00 6C 00 6F 00 20 00 3D D8 00 DE';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    if (_encode) {
      try {
        final bytes = encodeUtfCodec(_controller.text, encoding: _encoding);
        output = formatUtfHexBytes(bytes);
        details = '${bytes.length} byte(s) | ${_encodingLabels[_encoding]}';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        final bytes = parseUtfHexBytes(_controller.text);
        output = decodeUtfCodec(bytes, encoding: _encoding);
        details = '${bytes.length} byte(s) | ${_encodingLabels[_encoding]}';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('UTF-16/UTF-32 Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode text to UTF-16 or UTF-32 hexadecimal bytes, or decode hex '
            'bytes back to text with surrogate and scalar validation.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Encode')),
              ButtonSegment(value: false, label: Text('Decode')),
            ],
            selected: {_encode},
            onSelectionChanged: (selection) => _setMode(selection.first),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _encoding,
            decoration: const InputDecoration(
              labelText: 'Encoding',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final entry in _encodingLabels.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (value) =>
                setState(() => _encoding = value ?? 'utf16le'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _encode ? 'Text input' : 'Hex bytes',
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
                          _encode ? 'Encoded hex' : 'Decoded text',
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
