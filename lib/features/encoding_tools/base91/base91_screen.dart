import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const base91Alphabet =
    r'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&()*+,./:;<=>?@[]^_`{|}~"';

/// Encodes bytes using the basE91 binary-to-text encoding.
String encodeBase91(List<int> bytes) {
  final buffer = StringBuffer();
  var accumulator = 0;
  var bitCount = 0;
  var value = -1;
  for (final raw in bytes) {
    accumulator |= (raw & 0xFF) << bitCount;
    bitCount += 8;
    if (bitCount > 13) {
      value = accumulator & 8191;
      if (value > 88) {
        accumulator >>= 13;
        bitCount -= 13;
      } else {
        value = accumulator & 16383;
        accumulator >>= 14;
        bitCount -= 14;
      }
      buffer
        ..write(base91Alphabet[value % 91])
        ..write(base91Alphabet[value ~/ 91]);
    }
  }
  if (bitCount > 0) {
    buffer.write(base91Alphabet[accumulator % 91]);
    if (bitCount > 7 || accumulator > 90) {
      buffer.write(base91Alphabet[accumulator ~/ 91]);
    }
  }
  return buffer.toString();
}

/// Decodes basE91 text back into bytes.
Uint8List decodeBase91(String input) {
  final output = BytesBuilder(copy: false);
  var accumulator = 0;
  var bitCount = 0;
  var value = -1;
  for (final character in input.split('')) {
    final digit = base91Alphabet.indexOf(character);
    if (digit < 0) {
      throw FormatException('Invalid Base91 character "$character".');
    }
    if (value < 0) {
      value = digit;
    } else {
      value += digit * 91;
      accumulator |= value << bitCount;
      bitCount += (value & 8191) > 88 ? 13 : 14;
      while (bitCount > 7) {
        output.addByte(accumulator & 0xFF);
        accumulator >>= 8;
        bitCount -= 8;
      }
      value = -1;
    }
  }
  if (value != -1) {
    output.addByte((accumulator | (value << bitCount)) & 0xFF);
  }
  return output.toBytes();
}

class Base91Screen extends StatefulWidget {
  const Base91Screen({super.key});

  @override
  State<Base91Screen> createState() => _Base91ScreenState();
}

class _Base91ScreenState extends State<Base91Screen> {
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
        final encoded = encodeBase91(utf8.encode(_input));
        setState(() {
          _output = encoded;
          _error = '';
        });
      } else {
        final decoded = utf8.decode(decodeBase91(_input));
        setState(() {
          _output = decoded;
          _error = '';
        });
      }
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'Invalid Base91: ${error.message}'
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
        title: const Text('Base91 Encoder/Decoder'),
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
                  'basE91',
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
                        _isEncoding ? 'Text input' : 'Base91 input',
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
                        hint: _isEncoding ? 'Hello' : '>OwJh>A',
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
                        _isEncoding ? 'Base91 output' : 'Decoded text',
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
