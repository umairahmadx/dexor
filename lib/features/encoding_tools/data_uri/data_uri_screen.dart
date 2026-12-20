import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class DataUriResult {
  const DataUriResult({
    required this.mimeType,
    required this.isBase64,
    required this.bytes,
  });

  final String mimeType;
  final bool isBase64;
  final Uint8List bytes;
}

bool _isUnreserved(int byte) =>
    (byte >= 65 && byte <= 90) ||
    (byte >= 97 && byte <= 122) ||
    (byte >= 48 && byte <= 57) ||
    byte == 45 ||
    byte == 46 ||
    byte == 95 ||
    byte == 126;

String _percentEncode(List<int> bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    final value = byte & 0xFF;
    if (_isUnreserved(value)) {
      buffer.writeCharCode(value);
    } else {
      buffer.write('%${value.toRadixString(16).padLeft(2, '0').toUpperCase()}');
    }
  }
  return buffer.toString();
}

String _validateMimeType(String mimeType) {
  final cleaned = mimeType.trim();
  if (cleaned.isEmpty) {
    throw ArgumentError('Enter a MIME type.');
  }
  if (cleaned.contains(',') ||
      cleaned.contains('\n') ||
      cleaned.contains('\r')) {
    throw ArgumentError('MIME type cannot contain commas or newlines.');
  }
  return cleaned;
}

/// Encodes bytes as an RFC 2397 data URI (Base64 or percent-encoded).
String encodeDataUriBytes(
  List<int> bytes, {
  String mimeType = 'application/octet-stream',
  bool base64 = true,
}) {
  final mediaType = _validateMimeType(mimeType);
  if (base64) {
    return 'data:$mediaType;base64,${base64Encode(bytes)}';
  }
  return 'data:$mediaType,${_percentEncode(bytes)}';
}

/// Encodes UTF-8 text as an RFC 2397 data URI.
String encodeDataUri(
  String text, {
  String mimeType = 'text/plain',
  bool base64 = true,
}) => encodeDataUriBytes(utf8.encode(text), mimeType: mimeType, base64: base64);

final _hexPattern = RegExp(r'^[0-9A-Fa-f]{2}$');

Uint8List _percentDecode(String payload) {
  final output = <int>[];
  var index = 0;
  while (index < payload.length) {
    final unit = payload.codeUnitAt(index);
    if (unit == 37) {
      if (index + 2 >= payload.length) {
        throw const FormatException('Incomplete percent-escape in data URI.');
      }
      final hex = payload.substring(index + 1, index + 3);
      if (!_hexPattern.hasMatch(hex)) {
        throw FormatException('Invalid percent-escape "%$hex".');
      }
      output.add(int.parse(hex, radix: 16));
      index += 3;
      continue;
    }
    if (unit < 0x80) {
      output.add(unit);
      index++;
      continue;
    }
    var codePoint = unit;
    var advance = 1;
    if (unit >= 0xD800 && unit <= 0xDBFF && index + 1 < payload.length) {
      final low = payload.codeUnitAt(index + 1);
      if (low >= 0xDC00 && low <= 0xDFFF) {
        codePoint = 0x10000 + ((unit - 0xD800) << 10) + (low - 0xDC00);
        advance = 2;
      }
    }
    output.addAll(utf8.encode(String.fromCharCode(codePoint)));
    index += advance;
  }
  return Uint8List.fromList(output);
}

/// Parses an RFC 2397 data URI into its media type, encoding, and bytes.
DataUriResult decodeDataUri(String input) {
  final trimmed = input.trim();
  if (trimmed.length < 5 || trimmed.substring(0, 5).toLowerCase() != 'data:') {
    throw const FormatException('Data URI must start with "data:".');
  }
  final comma = trimmed.indexOf(',');
  if (comma < 0) {
    throw const FormatException('Data URI is missing a comma before its data.');
  }
  final metadata = trimmed.substring(5, comma);
  final payload = trimmed.substring(comma + 1);
  final tokens = metadata.split(';');
  var isBase64 = false;
  if (tokens.isNotEmpty && tokens.last.trim().toLowerCase() == 'base64') {
    isBase64 = true;
    tokens.removeLast();
  }
  final mimeType = tokens.isNotEmpty && tokens.first.trim().isNotEmpty
      ? tokens.first.trim()
      : 'text/plain';
  final Uint8List bytes;
  if (isBase64) {
    final cleaned = payload.replaceAll(RegExp(r'\s+'), '');
    try {
      bytes = base64Decode(cleaned);
    } on FormatException {
      throw const FormatException('Data URI contains invalid Base64.');
    }
  } else {
    bytes = _percentDecode(payload);
  }
  return DataUriResult(mimeType: mimeType, isBase64: isBase64, bytes: bytes);
}

/// Decodes a data URI as UTF-8 text.
String decodeDataUriText(String input) {
  final result = decodeDataUri(input);
  try {
    return utf8.decode(result.bytes);
  } on FormatException {
    throw const FormatException('Data URI payload is not valid UTF-8 text.');
  }
}

class DataUriScreen extends StatefulWidget {
  const DataUriScreen({super.key});

  @override
  State<DataUriScreen> createState() => _DataUriScreenState();
}

class _DataUriScreenState extends State<DataUriScreen> {
  final _mimeController = TextEditingController(text: 'text/plain');
  String _input = '';
  String _output = '';
  String _error = '';
  bool _isEncoding = true;
  bool _useBase64 = true;

  @override
  void dispose() {
    _mimeController.dispose();
    super.dispose();
  }

  void _convert() {
    if (_input.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = _isEncoding
          ? encodeDataUri(
              _input,
              mimeType: _mimeController.text,
              base64: _useBase64,
            )
          : decodeDataUriText(_input);
      setState(() {
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = switch (error) {
          FormatException(:final message) => 'Invalid Data URI: $message',
          ArgumentError(:final message) => 'Invalid MIME type: $message',
          _ => 'Error: $error',
        };
      });
    }
  }

  void _swap() {
    setState(() {
      _isEncoding = !_isEncoding;
      if (_output.isNotEmpty && _error.isEmpty) {
        final previous = _input;
        _input = _output;
        _output = previous;
      } else {
        _output = '';
      }
      _error = '';
    });
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Data URI Codec'),
        actions: [
          IconButton(
            tooltip: _isEncoding ? 'Switch to decode' : 'Switch to encode',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 220,
                  child: TextField(
                    controller: _mimeController,
                    onChanged: (_) {
                      if (_isEncoding) _convert();
                    },
                    decoration: const InputDecoration(
                      labelText: 'MIME type',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                FilterChip(
                  label: const Text('Base64'),
                  selected: _useBase64,
                  onSelected: (value) {
                    setState(() => _useBase64 = value);
                    _convert();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _isEncoding ? 'Text input' : 'Data URI input',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _input,
                        onChanged: (value) {
                          _input = value;
                          _convert();
                        },
                        hint: _isEncoding
                            ? 'Hello world'
                            : 'data:text/plain;base64,SGVsbG8gd29ybGQ=',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _isEncoding ? 'Data URI output' : 'Decoded text',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: _isEncoding
                            ? 'Encoded data URI will appear here'
                            : 'Decoded text will appear here',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              _isEncoding
                  ? (_useBase64 ? 'Encode Base64' : 'Encode percent')
                  : 'Decode',
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
