import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _z85Alphabet =
    '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ.-:+=^!/*?&<>()[]{}@%\$#';

enum Base85Variant { ascii85, z85 }

extension Base85VariantX on Base85Variant {
  String get label => switch (this) {
    Base85Variant.ascii85 => 'Ascii85 (Adobe)',
    Base85Variant.z85 => 'RFC 1924 / Z85',
  };
}

/// Encodes bytes as Adobe Ascii85, compressing full zero blocks to `z`.
String ascii85Encode(List<int> bytes) {
  if (bytes.isEmpty) return '';
  final buffer = StringBuffer();
  for (var offset = 0; offset < bytes.length; offset += 4) {
    final count = math.min(4, bytes.length - offset);
    var value = 0;
    for (var index = 0; index < 4; index++) {
      value = (value << 8) | (index < count ? bytes[offset + index] & 0xFF : 0);
    }
    if (count == 4 && value == 0) {
      buffer.write('z');
      continue;
    }
    final digits = List<int>.filled(5, 0);
    var remaining = value;
    for (var index = 4; index >= 0; index--) {
      digits[index] = remaining % 85;
      remaining ~/= 85;
    }
    final characters = count == 4 ? 5 : count + 1;
    for (var index = 0; index < characters; index++) {
      buffer.writeCharCode(digits[index] + 33);
    }
  }
  return buffer.toString();
}

/// Decodes Ascii85 text. Accepts optional `<~ ... ~>` wrappers and whitespace.
Uint8List ascii85Decode(String input) {
  var cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.startsWith('<~')) {
    if (!cleaned.endsWith('~>')) {
      throw const FormatException('Unterminated Ascii85 wrapper.');
    }
    cleaned = cleaned.substring(2, cleaned.length - 2);
  } else if (cleaned.endsWith('~>')) {
    throw const FormatException('Missing Ascii85 opening wrapper.');
  }
  if (cleaned.isEmpty) return Uint8List(0);
  final output = <int>[];
  var group = <int>[];
  void flushGroup(List<int> digits, int outputBytes) {
    var value = 0;
    for (final digit in digits) {
      value = value * 85 + digit;
    }
    if (value < 0 || value > 0xFFFFFFFF) {
      throw const FormatException('Ascii85 group value overflow.');
    }
    final bytes = [
      (value >> 24) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 8) & 0xFF,
      value & 0xFF,
    ];
    for (var index = 0; index < outputBytes; index++) {
      output.add(bytes[index]);
    }
  }

  for (final rune in cleaned.codeUnits) {
    if (rune == 122) {
      if (group.isNotEmpty) {
        throw const FormatException('"z" cannot appear inside an Ascii85 group.');
      }
      output.addAll(const [0, 0, 0, 0]);
      continue;
    }
    if (rune < 33 || rune > 117) {
      throw FormatException(
        'Invalid Ascii85 character "${String.fromCharCode(rune)}".',
      );
    }
    group.add(rune - 33);
    if (group.length == 5) {
      flushGroup(group, 4);
      group = <int>[];
    }
  }
  if (group.length == 1) {
    throw const FormatException('Invalid final Ascii85 group.');
  }
  if (group.isNotEmpty) {
    final outputBytes = group.length - 1;
    while (group.length < 5) {
      group.add(84);
    }
    flushGroup(group, outputBytes);
  }
  return Uint8List.fromList(output);
}

/// Encodes bytes as Z85 / RFC 1924 Base85. Input length must be a multiple
/// of four bytes.
String z85Encode(List<int> bytes) {
  if (bytes.length % 4 != 0) {
    throw const FormatException(
      'RFC 1924 / Z85 encoding requires a multiple of 4 bytes.',
    );
  }
  final buffer = StringBuffer();
  for (var offset = 0; offset < bytes.length; offset += 4) {
    final value =
        ((bytes[offset] & 0xFF) << 24) |
        ((bytes[offset + 1] & 0xFF) << 16) |
        ((bytes[offset + 2] & 0xFF) << 8) |
        (bytes[offset + 3] & 0xFF);
    final digits = List<int>.filled(5, 0);
    var remaining = value;
    for (var index = 4; index >= 0; index--) {
      digits[index] = remaining % 85;
      remaining ~/= 85;
    }
    for (final digit in digits) {
      buffer.write(_z85Alphabet[digit]);
    }
  }
  return buffer.toString();
}

/// Decodes Z85 / RFC 1924 Base85 text into bytes. Input length must be a
/// multiple of five characters.
Uint8List z85Decode(String input) {
  final cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.length % 5 != 0) {
    throw const FormatException(
      'RFC 1924 / Z85 decoding requires a multiple of 5 characters.',
    );
  }
  final output = <int>[];
  for (var offset = 0; offset < cleaned.length; offset += 5) {
    var value = 0;
    for (var index = 0; index < 5; index++) {
      final char = cleaned[offset + index];
      final digit = _z85Alphabet.indexOf(char);
      if (digit < 0) {
        throw FormatException('Invalid Z85 character "$char".');
      }
      value = value * 85 + digit;
    }
    if (value > 0xFFFFFFFF) {
      throw const FormatException('Z85 group value overflow.');
    }
    output.addAll([
      (value >> 24) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 8) & 0xFF,
      value & 0xFF,
    ]);
  }
  return Uint8List.fromList(output);
}

class Base85Screen extends StatefulWidget {
  const Base85Screen({super.key});

  @override
  State<Base85Screen> createState() => _Base85ScreenState();
}

class _Base85ScreenState extends State<Base85Screen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _isEncoding = true;
  Base85Variant _variant = Base85Variant.ascii85;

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
        final bytes = utf8.encode(_input);
        final encoded = _variant == Base85Variant.ascii85
            ? ascii85Encode(bytes)
            : z85Encode(bytes);
        setState(() {
          _output = encoded;
          _error = '';
        });
      } else {
        final bytes = _variant == Base85Variant.ascii85
            ? ascii85Decode(_input)
            : z85Decode(_input);
        final decoded = utf8.decode(bytes);
        setState(() {
          _output = decoded;
          _error = '';
        });
      }
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'Invalid Base85: ${error.message}'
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
        title: const Text('Base85 Encoder/Decoder'),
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
                Expanded(
                  child: DropdownButtonFormField<Base85Variant>(
                    initialValue: _variant,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Base85 variant',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final variant in Base85Variant.values)
                        DropdownMenuItem(
                          value: variant,
                          child: Text(variant.label),
                        ),
                    ],
                    onChanged: (value) {
                      setState(() => _variant = value ?? Base85Variant.ascii85);
                      _convert();
                    },
                  ),
                ),
                const Spacer(),
                Text(
                  _isEncoding ? 'Encoding' : 'Decoding',
                  style: theme.textTheme.bodySmall,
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
                        _isEncoding ? 'Text input' : 'Base85 input',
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
                        hint: _isEncoding ? 'Hello' : '87cURDZ',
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
                        _isEncoding ? 'Base85 output' : 'Decoded text',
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
              _variant.label,
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
