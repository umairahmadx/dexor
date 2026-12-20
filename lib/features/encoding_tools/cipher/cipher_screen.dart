import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum TextCipherType { rot13, rot47, caesar, atbash }

extension TextCipherTypeX on TextCipherType {
  String get label => switch (this) {
    TextCipherType.rot13 => 'ROT13',
    TextCipherType.rot47 => 'ROT47',
    TextCipherType.caesar => 'Caesar shift',
    TextCipherType.atbash => 'Atbash',
  };
}

String _shiftLetters(String input, int shift) {
  final normalized = ((shift % 26) + 26) % 26;
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 65 && rune <= 90) {
      buffer.writeCharCode(65 + ((rune - 65 + normalized) % 26));
    } else if (rune >= 97 && rune <= 122) {
      buffer.writeCharCode(97 + ((rune - 97 + normalized) % 26));
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

String _rot47(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 33 && rune <= 126) {
      buffer.writeCharCode(33 + ((rune - 33 + 47) % 94));
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

String _atbash(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 65 && rune <= 90) {
      buffer.writeCharCode(90 - (rune - 65));
    } else if (rune >= 97 && rune <= 122) {
      buffer.writeCharCode(122 - (rune - 97));
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// Transforms [input] with the selected classical cipher.
/// For [TextCipherType.caesar], [decode] negates [shift].
String transformCipher(
  String input,
  TextCipherType type, {
  int shift = 3,
  bool decode = false,
}) {
  return switch (type) {
    TextCipherType.rot13 => _shiftLetters(input, 13),
    TextCipherType.rot47 => _rot47(input),
    TextCipherType.caesar => _shiftLetters(input, decode ? -shift : shift),
    TextCipherType.atbash => _atbash(input),
  };
}

class TextCipherScreen extends StatefulWidget {
  const TextCipherScreen({super.key});

  @override
  State<TextCipherScreen> createState() => _TextCipherScreenState();
}

class _TextCipherScreenState extends State<TextCipherScreen> {
  String _input = '';
  String _output = '';
  TextCipherType _type = TextCipherType.rot13;
  final _shiftController = TextEditingController(text: '3');
  bool _decode = false;
  String _error = '';

  @override
  void dispose() {
    _shiftController.dispose();
    super.dispose();
  }

  void _transform() {
    if (_input.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    final shift = int.tryParse(_shiftController.text.trim());
    if (_type == TextCipherType.caesar && shift == null) {
      setState(() {
        _output = '';
        _error = 'Enter a whole number shift.';
      });
      return;
    }
    setState(() {
      _output = transformCipher(
        _input,
        _type,
        shift: shift ?? 3,
        decode: _decode,
      );
      _error = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Cipher'),
        actions: [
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
                  child: DropdownButtonFormField<TextCipherType>(
                    initialValue: _type,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Cipher',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final type in TextCipherType.values)
                        DropdownMenuItem(value: type, child: Text(type.label)),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _type = value ?? TextCipherType.rot13;
                        if (_type == TextCipherType.rot13 ||
                            _type == TextCipherType.rot47 ||
                            _type == TextCipherType.atbash) {
                          _decode = false;
                        }
                      });
                      _transform();
                    },
                  ),
                ),
                if (_type == TextCipherType.caesar) ...[
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _shiftController,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Shift',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (_) => _transform(),
                    ),
                  ),
                ],
                if (_type == TextCipherType.caesar) ...[
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Decode'),
                    selected: _decode,
                    onSelected: (value) {
                      setState(() => _decode = value);
                      _transform();
                    },
                  ),
                ],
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
                        'Plain input',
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
                          _transform();
                        },
                        hint: 'Hello, World!',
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
                        _decode ? 'Decoded output' : 'Encoded output',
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
                        hint: 'Cipher output will appear here',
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
              _type.label,
              if (_type == TextCipherType.caesar)
                'shift ${_decode ? '-' : ''}${_shiftController.text.trim()}',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
