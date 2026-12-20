import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const base45Alphabet = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ \$%*+-./:';

/// Encodes bytes using RFC 9285 Base45.
String encodeBase45(List<int> bytes) {
  final buffer = StringBuffer();
  for (var index = 0; index < bytes.length; index += 2) {
    final first = bytes[index] & 0xFF;
    if (index + 1 < bytes.length) {
      final second = bytes[index + 1] & 0xFF;
      final value = (first << 8) | second;
      buffer
        ..write(base45Alphabet[value % 45])
        ..write(base45Alphabet[(value ~/ 45) % 45])
        ..write(base45Alphabet[value ~/ 2025]);
    } else {
      buffer
        ..write(base45Alphabet[first % 45])
        ..write(base45Alphabet[first ~/ 45]);
    }
  }
  return buffer.toString();
}

/// Decodes RFC 9285 Base45 text back into bytes.
Uint8List decodeBase45(String input) {
  if (input.isEmpty) return Uint8List(0);
  final output = BytesBuilder(copy: false);
  var index = 0;
  while (index < input.length) {
    final remaining = input.length - index;
    final groupLength = remaining >= 3 ? 3 : remaining;
    if (groupLength == 1) {
      throw const FormatException('Invalid Base45 length.');
    }
    int digitAt(int offset) {
      final character = input[index + offset];
      final digit = base45Alphabet.indexOf(character);
      if (digit < 0) {
        throw FormatException('Invalid Base45 character "$character".');
      }
      return digit;
    }

    final c = digitAt(0);
    final d = digitAt(1);
    if (groupLength == 3) {
      final e = digitAt(2);
      final value = c + d * 45 + e * 2025;
      if (value > 0xFFFF) {
        throw const FormatException('Invalid Base45 triplet.');
      }
      output
        ..addByte((value >> 8) & 0xFF)
        ..addByte(value & 0xFF);
      index += 3;
    } else {
      final value = c + d * 45;
      if (value > 0xFF) {
        throw const FormatException('Invalid Base45 pair.');
      }
      output.addByte(value);
      index += 2;
    }
  }
  return output.toBytes();
}

class Base45Screen extends StatefulWidget {
  const Base45Screen({super.key});

  @override
  State<Base45Screen> createState() => _Base45ScreenState();
}

class _Base45ScreenState extends State<Base45Screen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _isEncoding = true;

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
        final encoded = encodeBase45(utf8.encode(_input));
        setState(() {
          _output = encoded;
          _error = '';
        });
      } else {
        final decoded = utf8.decode(decodeBase45(_input));
        setState(() {
          _output = decoded;
          _error = '';
        });
      }
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'Invalid Base45: ${error.message}'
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
        title: const Text('Base45 Encoder/Decoder'),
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
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Row(
              children: [
                Text(
                  _isEncoding ? 'Encoding' : 'Decoding',
                  style: theme.textTheme.bodySmall,
                ),
                const Spacer(),
                Text(
                  'RFC 9285',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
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
                        _isEncoding ? 'Text input' : 'Base45 input',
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
                        hint: _isEncoding ? 'Hello' : 'BB8',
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
                        _isEncoding ? 'Base45 output' : 'Decoded text',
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
                        hint: 'Converted output will appear here',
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
