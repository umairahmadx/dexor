import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _base58Alphabet =
    '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';

/// Encodes bytes using Bitcoin Base58 (leading zero bytes become `1`).
String base58Encode(List<int> bytes) {
  if (bytes.isEmpty) return '';
  var leadingZeros = 0;
  while (leadingZeros < bytes.length && bytes[leadingZeros] == 0) {
    leadingZeros++;
  }
  var value = BigInt.zero;
  for (final byte in bytes) {
    value = (value << 8) + BigInt.from(byte & 0xFF);
  }
  final chars = <String>[];
  final radix = BigInt.from(58);
  while (value > BigInt.zero) {
    final remainder = (value % radix).toInt();
    chars.add(_base58Alphabet[remainder]);
    value ~/= radix;
  }
  return '${'1' * leadingZeros}${chars.reversed.join()}';
}

/// Decodes Bitcoin Base58 text into bytes.
Uint8List base58Decode(String input) {
  final cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) return Uint8List(0);
  var leadingOnes = 0;
  while (leadingOnes < cleaned.length && cleaned[leadingOnes] == '1') {
    leadingOnes++;
  }
  var value = BigInt.zero;
  final radix = BigInt.from(58);
  for (final rune in cleaned.codeUnits) {
    final char = String.fromCharCode(rune);
    final digit = _base58Alphabet.indexOf(char);
    if (digit < 0) {
      throw FormatException('Invalid Base58 character "$char".');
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
    ...List<int>.filled(leadingOnes, 0),
    ...bytes.reversed,
  ]);
}

class Base58Screen extends StatefulWidget {
  const Base58Screen({super.key});

  @override
  State<Base58Screen> createState() => _Base58ScreenState();
}

class _Base58ScreenState extends State<Base58Screen> {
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
          _output = base58Encode(utf8.encode(_input));
          _error = '';
        });
      } else {
        final text = utf8.decode(base58Decode(_input));
        setState(() {
          _output = text;
          _error = '';
        });
      }
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'Invalid Base58: ${error.message}'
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
        title: const Text('Base58 Encoder/Decoder'),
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
                        _isEncoding ? 'Text input' : 'Base58 input',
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
                        hint: _isEncoding ? 'Hello world' : 'StV1DL6CwTryKyV',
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
                        _isEncoding ? 'Base58 output' : 'Decoded text',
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
                            ? 'Encoded Base58 will appear here'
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
