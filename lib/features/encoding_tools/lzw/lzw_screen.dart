import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int lzwMaxInputBytes = 100000;
const int lzwMaxOutputBytes = 200000;
const int lzwMaxCompressedBytes = 500000;
const int _lzwClearCode = 256;
const int _lzwEndCode = 257;
const int _lzwFirstCode = 258;
const int _lzwMaxCode = 4096;

void _validateLzwBytes(
  List<int> bytes, {
  required String label,
  required int maxLength,
}) {
  if (bytes.length > maxLength) {
    throw ArgumentError('$label must be at most $maxLength bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('$label bytes must be between 0 and 255.');
    }
  }
}

class _LzwBitWriter {
  final List<int> bytes = <int>[];
  int _buffer = 0;
  int _bits = 0;

  void write(int value, int width) {
    _buffer = ((_buffer << width) | value) & 0xFFFFFF;
    _bits += width;
    while (_bits >= 8) {
      _bits -= 8;
      bytes.add((_buffer >> _bits) & 0xFF);
      _buffer &= _bits == 0 ? 0 : (1 << _bits) - 1;
    }
  }

  Uint8List finish() {
    if (_bits > 0) {
      bytes.add((_buffer << (8 - _bits)) & 0xFF);
    }
    return Uint8List.fromList(bytes);
  }
}

class _LzwBitReader {
  _LzwBitReader(this.data) : _totalBits = data.length * 8;

  final List<int> data;
  final int _totalBits;
  int _bitOffset = 0;

  int read(int width) {
    if (_bitOffset + width > _totalBits) {
      throw const FormatException(
        'Truncated LZW stream: missing end-of-stream code.',
      );
    }
    var value = 0;
    var remaining = width;
    while (remaining > 0) {
      final byteIndex = _bitOffset >> 3;
      final bitInByte = _bitOffset & 7;
      final available = 8 - bitInByte;
      final take = remaining < available ? remaining : available;
      final shift = available - take;
      final mask = (1 << take) - 1;
      final chunk = (data[byteIndex] >> shift) & mask;
      value = (value << take) | chunk;
      _bitOffset += take;
      remaining -= take;
    }
    return value;
  }
}

/// Compresses arbitrary bytes with variable-width LZW (9–12 bit codes,
/// MSB-first packing, CLEAR=256, END=257).
Uint8List lzwCompress(List<int> input) {
  _validateLzwBytes(input, label: 'LZW input', maxLength: lzwMaxInputBytes);
  final writer = _LzwBitWriter();
  var width = 9;
  var nextCode = _lzwFirstCode;
  final dictionary = <int, int>{};
  writer.write(_lzwClearCode, width);
  if (input.isEmpty) {
    writer.write(_lzwEndCode, width);
    return writer.finish();
  }
  var current = input[0] & 0xFF;
  for (var index = 1; index < input.length; index++) {
    final byte = input[index] & 0xFF;
    final key = (current << 8) | byte;
    final found = dictionary[key];
    if (found != null) {
      current = found;
      continue;
    }
    writer.write(current, width);
    if (nextCode < _lzwMaxCode) {
      dictionary[key] = nextCode;
      nextCode++;
      if (nextCode == (1 << width) && width < 12) {
        width++;
      }
    }
    if (nextCode == _lzwMaxCode) {
      writer.write(_lzwClearCode, width);
      dictionary.clear();
      nextCode = _lzwFirstCode;
      width = 9;
    }
    current = byte;
  }
  writer.write(current, width);
  writer.write(_lzwEndCode, width);
  return writer.finish();
}

/// Decompresses variable-width LZW data produced by [lzwCompress].
Uint8List lzwDecompress(
  List<int> input, {
  int maxOutputBytes = lzwMaxOutputBytes,
}) {
  _validateLzwBytes(
    input,
    label: 'LZW compressed input',
    maxLength: lzwMaxCompressedBytes,
  );
  if (maxOutputBytes < 0) {
    throw ArgumentError.value(
      maxOutputBytes,
      'maxOutputBytes',
      'Must be >= 0.',
    );
  }
  final reader = _LzwBitReader(input);
  final output = <int>[];
  Map<int, List<int>> table = {
    for (var value = 0; value < 256; value++) value: [value],
  };
  var width = 9;
  var nextCode = _lzwFirstCode;
  List<int>? previous;

  while (true) {
    final code = reader.read(width);
    if (code == _lzwClearCode) {
      table = {
        for (var value = 0; value < 256; value++) value: [value],
      };
      width = 9;
      nextCode = _lzwFirstCode;
      previous = null;
      continue;
    }
    if (code == _lzwEndCode) break;
    List<int> entry;
    final existing = table[code];
    if (existing != null && code < nextCode) {
      entry = existing;
    } else if (code == nextCode && previous != null) {
      entry = [...previous, previous.first];
      if (entry.length > maxOutputBytes) {
        throw ArgumentError(
          'Decompressed output would exceed $maxOutputBytes bytes.',
        );
      }
    } else {
      throw FormatException('Invalid LZW code $code.');
    }
    if (output.length + entry.length > maxOutputBytes) {
      throw ArgumentError(
        'Decompressed output would exceed $maxOutputBytes bytes.',
      );
    }
    output.addAll(entry);
    if (previous != null) {
      if (nextCode < _lzwMaxCode) {
        final newEntry = [...previous, entry.first];
        table[nextCode] = newEntry;
        nextCode++;
        if (nextCode == (1 << width) - 1 && width < 12) {
          width++;
        }
      }
    }
    previous = entry;
  }
  return Uint8List.fromList(output);
}

String lzwCompressTextToBase64(String text) {
  final bytes = utf8.encode(text);
  return base64Encode(lzwCompress(bytes));
}

String _cleanLzwBase64(String input) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('data:')) {
    final comma = text.indexOf(',');
    if (comma > 0 &&
        text.substring(0, comma).toLowerCase().contains(';base64')) {
      text = text.substring(comma + 1);
    }
  }
  return text.replaceAll(RegExp(r'\s+'), '');
}

String lzwDecompressBase64ToText(
  String input, {
  int maxOutputBytes = lzwMaxOutputBytes,
}) {
  if (input.length > 2000000) {
    throw ArgumentError('Base64 LZW input must be at most 2000000 characters.');
  }
  final cleaned = _cleanLzwBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('LZW Base64 input is required.');
  }
  List<int> compressed;
  try {
    compressed = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  final decoded = lzwDecompress(compressed, maxOutputBytes: maxOutputBytes);
  try {
    return utf8.decode(decoded);
  } on FormatException {
    throw const FormatException('Decompressed data is not valid UTF-8 text.');
  }
}

class LzwScreen extends StatefulWidget {
  const LzwScreen({super.key});

  @override
  State<LzwScreen> createState() => _LzwScreenState();
}

class _LzwScreenState extends State<LzwScreen> {
  final _compressController = TextEditingController(
    text:
        'LZW learns repeated phrases as it scans text offline.\n'
        'LZW learns repeated phrases as it scans text offline.\n'
        'LZW learns repeated phrases as it scans text offline.\n',
  );
  final _decompressController = TextEditingController(
    text: 'gBUJ5CIpPKROJ5UgUEg0LgsHhMBA',
  );
  bool _compress = true;

  @override
  void dispose() {
    _compressController.dispose();
    _decompressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    try {
      if (_compress) {
        final bytes = utf8.encode(_compressController.text);
        final compressed = lzwCompress(bytes);
        output = base64Encode(compressed);
        final percentage = bytes.isEmpty
            ? 0
            : (compressed.length / bytes.length * 100).round();
        details =
            '${bytes.length} input byte(s) → ${compressed.length} '
            'compressed byte(s) · $percentage% of original';
      } else {
        output = lzwDecompressBase64ToText(_decompressController.text);
        details = '${utf8.encode(output).length} decompressed byte(s)';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = '$output\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('LZW Compressor & Decompressor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compress UTF-8 text into Base64-encoded LZW data or decompress it '
            'back to text. Uses 9–12 bit variable-width codes with CLEAR and '
            'END codes, entirely offline.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('Compress'),
                icon: Icon(Icons.compress_outlined),
              ),
              ButtonSegment(
                value: false,
                label: Text('Decompress'),
                icon: Icon(Icons.expand_outlined),
              ),
            ],
            selected: {_compress},
            onSelectionChanged: (selection) {
              setState(() => _compress = selection.first);
            },
          ),
          const SizedBox(height: 16),
          if (_compress)
            TextField(
              controller: _compressController,
              minLines: 6,
              maxLines: 14,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Input text',
                helperText: 'UTF-8 text to compress with LZW.',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            )
          else
            TextField(
              controller: _decompressController,
              minLines: 4,
              maxLines: 10,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'LZW Base64',
                helperText: 'LZW stream encoded as Base64.',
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
                          _compress ? 'LZW Base64' : 'Decompressed text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: TextStyle(
                      fontFamily: _compress ? 'monospace' : null,
                      fontSize: 15,
                    ),
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(details, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
