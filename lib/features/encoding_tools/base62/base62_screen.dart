import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const base62Alphabet =
    '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';

String _cleanBase62(String input) => input.replaceAll(RegExp(r'\s+'), '');

/// Encodes a non-negative BigInt into Base62 using a URL-safe alphabet.
String base62EncodeBigInt(BigInt value) {
  if (value < BigInt.zero) {
    throw ArgumentError('Base62 encodes non-negative integers only.');
  }
  if (value == BigInt.zero) return '0';
  final radix = BigInt.from(62);
  final chars = <String>[];
  var remaining = value;
  while (remaining > BigInt.zero) {
    chars.add(base62Alphabet[(remaining % radix).toInt()]);
    remaining ~/= radix;
  }
  return chars.reversed.join();
}

/// Decodes Base62 text into a BigInt.
BigInt base62DecodeBigInt(String input) {
  final cleaned = _cleanBase62(input);
  if (cleaned.isEmpty) {
    throw const FormatException('Base62 input is empty.');
  }
  final radix = BigInt.from(62);
  var value = BigInt.zero;
  for (final rune in cleaned.runes) {
    final char = String.fromCharCode(rune);
    final digit = base62Alphabet.indexOf(char);
    if (digit < 0) {
      throw FormatException('Invalid Base62 character "$char".');
    }
    value = value * radix + BigInt.from(digit);
  }
  return value;
}

/// Encodes bytes as big-endian Base62, preserving leading zero bytes as `0`.
String base62Encode(List<int> bytes) {
  if (bytes.isEmpty) return '';
  var leadingZeros = 0;
  while (leadingZeros < bytes.length && (bytes[leadingZeros] & 0xFF) == 0) {
    leadingZeros++;
  }
  var value = BigInt.zero;
  for (final byte in bytes) {
    value = (value << 8) + BigInt.from(byte & 0xFF);
  }
  final radix = BigInt.from(62);
  final chars = <String>[];
  while (value > BigInt.zero) {
    chars.add(base62Alphabet[(value % radix).toInt()]);
    value ~/= radix;
  }
  return '${'0' * leadingZeros}${chars.reversed.join()}';
}

/// Decodes Base62 text into bytes, restoring leading zero bytes.
Uint8List base62Decode(String input) {
  final cleaned = _cleanBase62(input);
  if (cleaned.isEmpty) return Uint8List(0);
  var leadingZeros = 0;
  while (leadingZeros < cleaned.length && cleaned[leadingZeros] == '0') {
    leadingZeros++;
  }
  final radix = BigInt.from(62);
  var value = BigInt.zero;
  for (final rune in cleaned.runes) {
    final char = String.fromCharCode(rune);
    final digit = base62Alphabet.indexOf(char);
    if (digit < 0) {
      throw FormatException('Invalid Base62 character "$char".');
    }
    value = value * radix + BigInt.from(digit);
  }
  final bytes = <int>[];
  final mask = BigInt.from(0xFF);
  while (value > BigInt.zero) {
    bytes.add((value & mask).toInt());
    value >>= 8;
  }
  return Uint8List.fromList([
    ...List<int>.filled(leadingZeros, 0),
    ...bytes.reversed,
  ]);
}

class Base62Screen extends StatefulWidget {
  const Base62Screen({super.key});

  @override
  State<Base62Screen> createState() => _Base62ScreenState();
}

class _Base62ScreenState extends State<Base62Screen> {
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
          _output = base62Encode(utf8.encode(_input));
          _error = '';
        });
      } else {
        final text = utf8.decode(base62Decode(_input));
        setState(() {
          _output = text;
          _error = '';
        });
      }
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'Invalid Base62: ${error.message}'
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
        title: const Text('Base62 Encoder/Decoder'),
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
                        _isEncoding ? 'Text input' : 'Base62 input',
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
                        hint: _isEncoding ? 'Hello world' : 'T8dgcjRGkZ3',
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
                        _isEncoding ? 'Base62 output' : 'Decoded text',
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
                            ? 'Encoded Base62 will appear here'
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
