import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _encodeQpLine(String line, int lineLength) {
  final bytes = utf8.encode(line);
  final tokens = <String>[];
  for (var index = 0; index < bytes.length; index++) {
    final byte = bytes[index];
    final isLast = index == bytes.length - 1;
    if (byte == 32 || byte == 9) {
      if (isLast) {
        tokens.add('=${byte.toRadixString(16).padLeft(2, '0').toUpperCase()}');
      } else {
        tokens.add(String.fromCharCode(byte));
      }
    } else if (byte >= 33 && byte <= 126 && byte != 61) {
      tokens.add(String.fromCharCode(byte));
    } else {
      tokens.add('=${byte.toRadixString(16).padLeft(2, '0').toUpperCase()}');
    }
  }
  if (tokens.isEmpty) return '';
  final buffer = StringBuffer();
  var currentLength = 0;
  for (var index = 0; index < tokens.length; index++) {
    final token = tokens[index];
    final hasMore = index < tokens.length - 1;
    final limit = hasMore ? lineLength - 1 : lineLength;
    if (currentLength > 0 && currentLength + token.length > limit) {
      buffer.write('=\n');
      currentLength = 0;
    }
    buffer.write(token);
    currentLength += token.length;
  }
  return buffer.toString();
}

/// Encodes text using RFC 2045 Quoted-Printable with UTF-8 byte encoding.
String quotedPrintableEncode(String input, {int lineLength = 76}) {
  if (lineLength < 4) {
    throw ArgumentError('Line length must be at least 4.');
  }
  if (input.isEmpty) return '';
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final hasTrailingNewline = normalized.endsWith('\n');
  final lines = normalized.split('\n');
  if (hasTrailingNewline) lines.removeLast();
  final encoded = lines
      .map((line) => _encodeQpLine(line, lineLength))
      .join('\n');
  return hasTrailingNewline ? '$encoded\n' : encoded;
}

final _qpHexPattern = RegExp(r'^[0-9A-Fa-f]{2}$');

/// Decodes Quoted-Printable text into raw bytes.
Uint8List quotedPrintableDecode(String input) {
  final output = <int>[];
  var index = 0;
  while (index < input.length) {
    final unit = input.codeUnitAt(index);
    if (unit == 61) {
      if (index + 1 >= input.length) {
        throw const FormatException('Incomplete quoted-printable escape.');
      }
      final next = input.codeUnitAt(index + 1);
      if (next == 10) {
        index += 2;
        continue;
      }
      if (next == 13) {
        if (index + 2 < input.length && input.codeUnitAt(index + 2) == 10) {
          index += 3;
          continue;
        }
        throw const FormatException(
          'Invalid quoted-printable soft line break.',
        );
      }
      if (index + 2 >= input.length) {
        throw const FormatException('Incomplete quoted-printable escape.');
      }
      final hex = input.substring(index + 1, index + 3);
      if (!_qpHexPattern.hasMatch(hex)) {
        throw FormatException('Invalid quoted-printable escape "=$hex".');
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
    if (unit >= 0xD800 && unit <= 0xDBFF && index + 1 < input.length) {
      final low = input.codeUnitAt(index + 1);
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

/// Decodes Quoted-Printable text as UTF-8.
String quotedPrintableDecodeText(String input) =>
    utf8.decode(quotedPrintableDecode(input));

class QuotedPrintableScreen extends StatefulWidget {
  const QuotedPrintableScreen({super.key});

  @override
  State<QuotedPrintableScreen> createState() => _QuotedPrintableScreenState();
}

class _QuotedPrintableScreenState extends State<QuotedPrintableScreen> {
  final _lineLengthController = TextEditingController(text: '76');
  String _input = '';
  String _output = '';
  String _error = '';
  bool _isEncoding = true;

  @override
  void dispose() {
    _lineLengthController.dispose();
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
      if (_isEncoding) {
        final parsed = int.tryParse(_lineLengthController.text.trim()) ?? 76;
        final lineLength = parsed < 4 ? 76 : parsed;
        final encoded = quotedPrintableEncode(_input, lineLength: lineLength);
        setState(() {
          _output = encoded;
          _error = '';
        });
      } else {
        final bytes = quotedPrintableDecode(_input);
        final text = utf8.decode(bytes);
        setState(() {
          _output = text;
          _error = '';
        });
      }
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'Invalid Quoted-Printable: ${error.message}'
            : 'Error: $error';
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
        title: const Text('Quoted-Printable Encoder/Decoder'),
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
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: 180,
                child: TextField(
                  controller: _lineLengthController,
                  enabled: _isEncoding,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _convert(),
                  decoration: const InputDecoration(
                    labelText: 'Line length',
                    helperText: 'Default 76',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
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
                        _isEncoding ? 'Text input' : 'Quoted-Printable input',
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
                            ? 'Hello Café = world'
                            : 'Hello Caf=C3=A9 =3D world',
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
                        _isEncoding
                            ? 'Quoted-Printable output'
                            : 'Decoded text',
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
                            ? 'Encoded Quoted-Printable will appear here'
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
              _isEncoding ? 'Encode' : 'Decode',
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
