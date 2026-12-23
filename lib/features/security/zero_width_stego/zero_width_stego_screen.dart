import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _zeroWidthZero = '\u200B';
const _zeroWidthOne = '\u200C';
const _zeroWidthStart = '\u2060\u2063\u2060';
const _zeroWidthEnd = '\u2060\u2062\u2060';

String _encodeBitsToZeroWidth(List<int> bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    for (var bit = 7; bit >= 0; bit--) {
      buffer.write((byte >> bit) & 1 == 1 ? _zeroWidthOne : _zeroWidthZero);
    }
  }
  return buffer.toString();
}

/// Embeds [secret] as zero-width bits after [cover] using framed markers.
String encodeZeroWidthStego(String cover, String secret) {
  if (cover.length > 200000) {
    throw ArgumentError('Cover text must be at most 200000 characters.');
  }
  if (secret.length > 5000) {
    throw ArgumentError('Secret message must be at most 5000 characters.');
  }
  final bytes = utf8.encode(secret);
  final hidden =
      '$_zeroWidthStart${_encodeBitsToZeroWidth(bytes)}$_zeroWidthEnd';
  final output = '$cover$hidden';
  if (output.length > 300000) {
    throw ArgumentError('Encoded text would exceed 300000 characters.');
  }
  return output;
}

/// Extracts and decodes a hidden payload, throwing when markers are missing.
String decodeZeroWidthStego(String stego) {
  if (stego.length > 300000) {
    throw ArgumentError('Stego text must be at most 300000 characters.');
  }
  final start = stego.indexOf(_zeroWidthStart);
  if (start < 0) {
    throw const FormatException('No hidden zero-width payload found.');
  }
  final contentStart = start + _zeroWidthStart.length;
  final end = stego.indexOf(_zeroWidthEnd, contentStart);
  if (end < 0) {
    throw const FormatException('Hidden payload is missing its end marker.');
  }
  final bits = stego.substring(contentStart, end);
  if (bits.length % 8 != 0) {
    throw const FormatException(
      'Hidden payload is not a whole number of bytes.',
    );
  }
  final bytes = <int>[];
  for (var offset = 0; offset < bits.length; offset += 8) {
    var value = 0;
    for (var bit = 0; bit < 8; bit++) {
      final char = bits[offset + bit];
      if (char == _zeroWidthZero) {
        value = value << 1;
      } else if (char == _zeroWidthOne) {
        value = (value << 1) | 1;
      } else {
        throw const FormatException(
          'Hidden payload contains invalid characters.',
        );
      }
    }
    bytes.add(value);
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    throw const FormatException('Hidden payload is not valid UTF-8.');
  }
}

/// Removes one framed hidden payload while leaving the visible cover intact.
String removeZeroWidthStego(String stego) {
  final start = stego.indexOf(_zeroWidthStart);
  if (start < 0) return stego;
  final contentStart = start + _zeroWidthStart.length;
  final end = stego.indexOf(_zeroWidthEnd, contentStart);
  if (end < 0) return stego;
  return stego.substring(0, start) +
      stego.substring(end + _zeroWidthEnd.length);
}

/// Removes all common zero-width characters from text for inspection.
String stripZeroWidthCharacters(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final hidden =
        rune == 0x200B ||
        rune == 0x200C ||
        rune == 0x200D ||
        rune == 0x2060 ||
        rune == 0x2062 ||
        rune == 0x2063 ||
        rune == 0xFEFF;
    if (!hidden) buffer.writeCharCode(rune);
  }
  return buffer.toString();
}

class ZeroWidthStegoScreen extends StatefulWidget {
  const ZeroWidthStegoScreen({super.key});

  @override
  State<ZeroWidthStegoScreen> createState() => _ZeroWidthStegoScreenState();
}

class _ZeroWidthStegoScreenState extends State<ZeroWidthStegoScreen> {
  final _coverController = TextEditingController(
    text: 'The launch is at noon as planned.',
  );
  final _secretController = TextEditingController(text: 'Meet at the pier');
  final _stegoController = TextEditingController();
  bool _encode = true;

  @override
  void dispose() {
    _coverController.dispose();
    _secretController.dispose();
    _stegoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    if (_encode) {
      try {
        output = encodeZeroWidthStego(
          _coverController.text,
          _secretController.text,
        );
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        output = decodeZeroWidthStego(_stegoController.text);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final visibleCover = _encode
        ? _coverController.text
        : stripZeroWidthCharacters(_stegoController.text);
    return Scaffold(
      appBar: AppBar(title: const Text('Zero-Width Steganography')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Hide a secret message inside ordinary text using invisible '
            'zero-width characters, or decode a hidden payload from stego text.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Encode')),
              ButtonSegment(value: false, label: Text('Decode')),
            ],
            selected: {_encode},
            onSelectionChanged: (selection) =>
                setState(() => _encode = selection.first),
          ),
          const SizedBox(height: 16),
          if (_encode) ...[
            TextField(
              controller: _coverController,
              minLines: 3,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Cover text',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _secretController,
              minLines: 2,
              maxLines: 6,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Secret message',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
          ] else
            TextField(
              controller: _stegoController,
              minLines: 5,
              maxLines: 12,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Stego text',
                helperText:
                    'Paste text containing the hidden zero-width payload.',
                alignLabelWithHint: true,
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
                          _encode ? 'Stego text' : 'Hidden message',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_encode) ...[
                    SelectableText(
                      output,
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Visible cover: $visibleCover',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${output.length - _coverController.text.length} hidden char(s) appended.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ] else
                    SelectableText(output, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
