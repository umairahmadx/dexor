import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _base32Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

/// Encodes bytes using RFC 4648 base32 with optional `=` padding.
String base32Encode(List<int> bytes, {bool pad = true}) {
  if (bytes.isEmpty) return '';
  final chars = <String>[];
  var buffer = 0;
  var bitsLeft = 0;
  for (final byte in bytes) {
    buffer = (buffer << 8) | (byte & 0xFF);
    bitsLeft += 8;
    while (bitsLeft >= 5) {
      bitsLeft -= 5;
      chars.add(_base32Alphabet[(buffer >> bitsLeft) & 0x1F]);
      buffer &= (1 << bitsLeft) - 1;
    }
  }
  if (bitsLeft > 0) {
    chars.add(_base32Alphabet[(buffer << (5 - bitsLeft)) & 0x1F]);
  }
  if (pad) {
    while (chars.length % 8 != 0) {
      chars.add('=');
    }
  }
  return chars.join();
}

/// Decodes RFC 4648 base32 text into bytes.
Uint8List base32Decode(String input) {
  final cleaned = input.toUpperCase().replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) return Uint8List(0);
  var end = cleaned.length;
  while (end > 0 && cleaned[end - 1] == '=') {
    end--;
  }
  final body = cleaned.substring(0, end);
  if (body.contains('=')) {
    throw const FormatException('Invalid base32 padding.');
  }
  if (!RegExp(r'^[A-Z2-7]*$').hasMatch(body)) {
    throw const FormatException('Invalid base32 character.');
  }
  final remainder = body.length % 8;
  if (remainder == 1 || remainder == 3 || remainder == 6) {
    throw const FormatException('Invalid base32 length.');
  }
  final bytes = <int>[];
  var buffer = 0;
  var bitsLeft = 0;
  for (final rune in body.codeUnits) {
    final value = _base32Alphabet.indexOf(String.fromCharCode(rune));
    buffer = (buffer << 5) | value;
    bitsLeft += 5;
    if (bitsLeft >= 8) {
      bitsLeft -= 8;
      bytes.add((buffer >> bitsLeft) & 0xFF);
      buffer &= (1 << bitsLeft) - 1;
    }
  }
  return Uint8List.fromList(bytes);
}

class Base32Screen extends StatefulWidget {
  const Base32Screen({super.key});

  @override
  State<Base32Screen> createState() => _Base32ScreenState();
}

class _Base32ScreenState extends State<Base32Screen> {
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
        setState(() {
          _output = base32Encode(utf8.encode(_input));
          _error = '';
        });
      } else {
        final bytes = base32Decode(_input);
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
            ? 'Invalid Base32: ${error.message}'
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
        title: const Text('Base32 Encoder/Decoder'),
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
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _isEncoding ? 'Text input' : 'Base32 input',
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
                        hint: _isEncoding ? 'Enter text...' : 'MZXW6YTBOI======',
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
                        _isEncoding ? 'Base32 output' : 'Decoded text',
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
                            ? 'Encoded Base32 will appear here'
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

