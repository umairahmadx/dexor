import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const xorCipherFormats = <String>['hex', 'base64'];

List<int> _xorBytes(List<int> data, List<int> key) => [
  for (var index = 0; index < data.length; index++)
    data[index] ^ key[index % key.length],
];

List<int> _parseXorKey(String key) {
  if (key.isEmpty) {
    throw ArgumentError('Key cannot be empty.');
  }
  return utf8.encode(key);
}

String _validateXorFormat(String format) {
  if (!xorCipherFormats.contains(format)) {
    throw ArgumentError('Output format must be hex or base64.');
  }
  return format;
}

/// Encodes text with a repeating-key XOR cipher.
String encodeXorText(String input, String key, {String format = 'hex'}) {
  _validateXorFormat(format);
  final keyBytes = _parseXorKey(key);
  final bytes = _xorBytes(utf8.encode(input), keyBytes);
  if (format == 'hex') {
    return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }
  return base64.encode(bytes);
}

/// Decodes hex or Base64 XOR ciphertext back to UTF-8 text.
String decodeXorText(String input, String key, {String format = 'hex'}) {
  _validateXorFormat(format);
  final keyBytes = _parseXorKey(key);
  final cleaned = input.trim();
  final List<int> bytes;
  if (format == 'hex') {
    final compact = cleaned.replaceAll(RegExp(r'\s+'), '');
    if (compact.length.isOdd) {
      throw const FormatException(
        'Hex input must contain an even number of digits.',
      );
    }
    if (!RegExp(r'^[0-9a-fA-F]*$').hasMatch(compact)) {
      throw const FormatException('Hex input contains non-hex characters.');
    }
    bytes = [
      for (var index = 0; index < compact.length; index += 2)
        int.parse(compact.substring(index, index + 2), radix: 16),
    ];
  } else {
    try {
      bytes = base64.decode(cleaned);
    } on FormatException {
      throw const FormatException('Invalid Base64 input.');
    }
  }
  final decoded = _xorBytes(bytes, keyBytes);
  try {
    return utf8.decode(decoded);
  } on FormatException {
    throw const FormatException(
      'Decoded bytes are not valid UTF-8; check the key and format.',
    );
  }
}

class XorCipherScreen extends StatefulWidget {
  const XorCipherScreen({super.key});

  @override
  State<XorCipherScreen> createState() => _XorCipherScreenState();
}

class _XorCipherScreenState extends State<XorCipherScreen> {
  final _inputController = TextEditingController(text: 'Dexor offline tools');
  final _keyController = TextEditingController(text: 'secret');
  String _mode = 'encode';
  String _format = 'hex';

  @override
  void dispose() {
    _inputController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = _mode == 'encode'
          ? encodeXorText(
              _inputController.text,
              _keyController.text,
              format: _format,
            )
          : decodeXorText(
              _inputController.text,
              _keyController.text,
              format: _format,
            );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    } on FormatException catch (exception) {
      error = exception.message;
    }
    final byteCount = output.isEmpty
        ? 0
        : _format == 'hex'
        ? output.replaceAll(RegExp(r'\s+'), '').length ~/ 2
        : _mode == 'decode'
        ? utf8.encode(output).length
        : (output.length * 3 ~/ 4);
    return Scaffold(
      appBar: AppBar(title: const Text('XOR Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode or decode text with a repeating-key XOR cipher and copy '
            'the result as hex or Base64. XOR is obfuscation, not secure encryption.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _mode,
                  decoration: const InputDecoration(
                    labelText: 'Conversion mode',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'encode', child: Text('Encode')),
                    DropdownMenuItem(value: 'decode', child: Text('Decode')),
                  ],
                  onChanged: (value) =>
                      setState(() => _mode = value ?? 'encode'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _format,
                  decoration: const InputDecoration(
                    labelText: 'Format',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'hex', child: Text('Hex')),
                    DropdownMenuItem(value: 'base64', child: Text('Base64')),
                  ],
                  onChanged: (value) =>
                      setState(() => _format = value ?? 'hex'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == 'encode' ? 'Text input' : 'Encoded input',
              hintText: _mode == 'encode'
                  ? 'Text to XOR encode…'
                  : 'Hex or Base64 ciphertext…',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _keyController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Key',
              helperText: 'Repeated across the input; UTF-8 encoded.',
              border: OutlineInputBorder(),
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
                          'XOR result',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 5,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _format == 'hex' ? 'Hex' : 'Base64',
              '$byteCount byte(s)',
              _mode == 'encode' ? 'Encoded' : 'Decoded',
            ],
          ),
        ],
      ),
    );
  }
}
