import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _crockfordAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

/// Encodes bytes to Crockford Base32 (no padding by default).
String crockfordBase32Encode(List<int> bytes, {bool pad = false}) {
  final output = StringBuffer();
  var buffer = 0;
  var bits = 0;
  for (final byte in bytes) {
    buffer = (buffer << 8) | (byte & 0xFF);
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      output.write(_crockfordAlphabet[(buffer >> bits) & 31]);
    }
    buffer = bits == 0 ? 0 : buffer & ((1 << bits) - 1);
  }
  if (bits > 0) {
    output.write(_crockfordAlphabet[(buffer << (5 - bits)) & 31]);
  }
  var encoded = output.toString();
  if (pad) {
    while (encoded.length % 8 != 0) {
      encoded += '=';
    }
  }
  return encoded;
}

/// Decodes Crockford Base32 text, accepting lowercase, hyphens, and I/L/O aliases.
Uint8List crockfordBase32Decode(String input) {
  final cleaned = input
      .trim()
      .toUpperCase()
      .replaceAll('-', '')
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll('=', '');
  final output = BytesBuilder();
  var buffer = 0;
  var bits = 0;
  for (final char in cleaned.split('')) {
    final mapped = char == 'O'
        ? '0'
        : (char == 'I' || char == 'L')
        ? '1'
        : char;
    final value = _crockfordAlphabet.indexOf(mapped);
    if (value < 0) {
      throw FormatException('Invalid Crockford Base32 character "$char".');
    }
    buffer = (buffer << 5) | value;
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      output.addByte((buffer >> bits) & 0xFF);
      buffer = bits == 0 ? 0 : buffer & ((1 << bits) - 1);
    }
  }
  if (bits > 0 && buffer != 0) {
    throw const FormatException('Invalid padding bits in Base32 input.');
  }
  return output.toBytes();
}

class CrockfordBase32Screen extends StatefulWidget {
  const CrockfordBase32Screen({super.key});

  @override
  State<CrockfordBase32Screen> createState() => _CrockfordBase32ScreenState();
}

class _CrockfordBase32ScreenState extends State<CrockfordBase32Screen> {
  String _input = 'Hello, Dexor!';
  String _mode = 'encode';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      if (_mode == 'encode') {
        output = crockfordBase32Encode(utf8.encode(_input));
      } else {
        final bytes = crockfordBase32Decode(_input);
        output = utf8.decode(bytes, allowMalformed: true);
      }
    } on FormatException catch (exception) {
      error = exception.message;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Crockford Base32')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode text to Crockford Base32 or decode it back. Decoding accepts '
            'lowercase, hyphens, padding, and I/L/O aliases.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'encode',
                child: Text('Text → Crockford Base32'),
              ),
              DropdownMenuItem(
                value: 'decode',
                child: Text('Crockford Base32 → Text'),
              ),
            ],
            onChanged: (value) => setState(() {
              _mode = value ?? 'encode';
              _input = _mode == 'encode' ? 'Hello, Dexor!' : '91MGUQ37';
            }),
          ),
          const SizedBox(height: 16),
          Text('Input', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          ThemedCodeEditor(
            initialValue: _input,
            onChanged: (value) => setState(() => _input = value),
            minLines: 6,
            maxLines: 12,
            hint: _mode == 'encode'
                ? 'Enter text to encode…'
                : 'Enter Crockford Base32…',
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
                          'Result',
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
                    minLines: 4,
                    maxLines: 10,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _mode == 'encode' ? 'Encoded' : 'Decoded',
              '${_input.length} → ${output.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
