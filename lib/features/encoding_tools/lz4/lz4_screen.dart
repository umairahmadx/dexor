import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int lz4MaxInputBytes = 1000000;
const int lz4MaxOutputBytes = 1000000;
const int lz4MaxCompressedBytes = 2000000;

int _lz4Read32(List<int> data, int offset) =>
    data[offset] |
    (data[offset + 1] << 8) |
    (data[offset + 2] << 16) |
    (data[offset + 3] << 24);

int _lz4Hash(List<int> data, int offset) =>
    ((_lz4Read32(data, offset) * 2654435761) & 0xFFFFFFFF) >> 16;

void _lz4WriteExtraLength(BytesBuilder out, int extra) {
  var remaining = extra;
  while (remaining >= 255) {
    out.addByte(255);
    remaining -= 255;
  }
  out.addByte(remaining);
}

void _lz4WriteSequence(
  BytesBuilder out,
  List<int> input,
  int anchor,
  int matchStart, {
  required int offset,
  required int matchLength,
}) {
  final literalLength = matchStart - anchor;
  final matchCode = matchLength - 4;
  final token =
      ((literalLength < 15 ? literalLength : 15) << 4) |
      (matchCode < 15 ? matchCode : 15);
  out.addByte(token);
  if (literalLength >= 15) {
    _lz4WriteExtraLength(out, literalLength - 15);
  }
  for (var i = anchor; i < matchStart; i++) {
    out.addByte(input[i]);
  }
  out.addByte(offset & 0xFF);
  out.addByte((offset >> 8) & 0xFF);
  if (matchCode >= 15) {
    _lz4WriteExtraLength(out, matchCode - 15);
  }
}

void _lz4WriteFinalLiterals(BytesBuilder out, List<int> input, int anchor) {
  final literalLength = input.length - anchor;
  out.addByte((literalLength < 15 ? literalLength : 15) << 4);
  if (literalLength >= 15) {
    _lz4WriteExtraLength(out, literalLength - 15);
  }
  for (var i = anchor; i < input.length; i++) {
    out.addByte(input[i]);
  }
}

void _validateLz4Bytes(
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

Uint8List lz4Compress(List<int> input) {
  _validateLz4Bytes(input, label: 'LZ4 input', maxLength: lz4MaxInputBytes);
  final length = input.length;
  if (length == 0) return Uint8List(0);
  final out = BytesBuilder(copy: false);
  if (length < 13) {
    _lz4WriteFinalLiterals(out, input, 0);
    return out.toBytes();
  }
  final table = Int32List(65536)..fillRange(0, 65536, -1);
  final matchFindLimit = length - 12;
  final matchEndLimit = length - 5;
  var anchor = 0;
  var position = 0;
  while (position <= matchFindLimit && position + 4 <= length) {
    final hash = _lz4Hash(input, position);
    final reference = table[hash];
    table[hash] = position;
    if (reference >= 0 &&
        position - reference <= 65535 &&
        _lz4Read32(input, reference) == _lz4Read32(input, position)) {
      var matchLength = 4;
      while (position + matchLength < matchEndLimit &&
          input[reference + matchLength] == input[position + matchLength]) {
        matchLength++;
      }
      _lz4WriteSequence(
        out,
        input,
        anchor,
        position,
        offset: position - reference,
        matchLength: matchLength,
      );
      position += matchLength;
      anchor = position;
      continue;
    }
    position++;
  }
  _lz4WriteFinalLiterals(out, input, anchor);
  return out.toBytes();
}

Uint8List lz4Decompress(
  List<int> input, {
  int maxOutputBytes = lz4MaxOutputBytes,
}) {
  if (maxOutputBytes < 1 || maxOutputBytes > 10000000) {
    throw ArgumentError('Maximum output size must be between 1 and 10000000.');
  }
  _validateLz4Bytes(
    input,
    label: 'LZ4 compressed data',
    maxLength: lz4MaxCompressedBytes,
  );
  final output = <int>[];
  var position = 0;
  while (position < input.length) {
    final token = input[position++];
    var literalLength = token >> 4;
    if (literalLength == 15) {
      while (true) {
        if (position >= input.length) {
          throw const FormatException('Truncated LZ4 literal length.');
        }
        final extra = input[position++];
        literalLength += extra;
        if (extra != 255) break;
        if (literalLength > maxOutputBytes) {
          throw ArgumentError(
            'Decompressed output would exceed $maxOutputBytes bytes.',
          );
        }
      }
    }
    if (literalLength > 0) {
      if (position + literalLength > input.length) {
        throw const FormatException('Truncated LZ4 literals.');
      }
      if (output.length + literalLength > maxOutputBytes) {
        throw ArgumentError(
          'Decompressed output would exceed $maxOutputBytes bytes.',
        );
      }
      for (var i = 0; i < literalLength; i++) {
        output.add(input[position++]);
      }
    }
    if (position >= input.length) {
      if ((token & 0x0F) != 0) {
        throw const FormatException('Truncated LZ4 match.');
      }
      break;
    }
    if (position + 2 > input.length) {
      throw const FormatException('Truncated LZ4 match offset.');
    }
    final offset = input[position] | (input[position + 1] << 8);
    position += 2;
    if (offset <= 0 || offset > output.length) {
      throw const FormatException('Invalid LZ4 match offset.');
    }
    var matchLength = (token & 0x0F) + 4;
    if ((token & 0x0F) == 15) {
      while (true) {
        if (position >= input.length) {
          throw const FormatException('Truncated LZ4 match length.');
        }
        final extra = input[position++];
        matchLength += extra;
        if (extra != 255) break;
        if (matchLength > maxOutputBytes) {
          throw ArgumentError(
            'Decompressed output would exceed $maxOutputBytes bytes.',
          );
        }
      }
    }
    if (output.length + matchLength > maxOutputBytes) {
      throw ArgumentError(
        'Decompressed output would exceed $maxOutputBytes bytes.',
      );
    }
    for (var i = 0; i < matchLength; i++) {
      output.add(output[output.length - offset]);
    }
  }
  return Uint8List.fromList(output);
}

String lz4CompressTextToBase64(String text) {
  final bytes = utf8.encode(text);
  return base64Encode(lz4Compress(bytes));
}

String _cleanLz4Base64(String input) {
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

String lz4DecompressBase64ToText(
  String input, {
  int maxOutputBytes = lz4MaxOutputBytes,
}) {
  if (input.length > 4000000) {
    throw ArgumentError('Base64 LZ4 input must be at most 4000000 characters.');
  }
  final cleaned = _cleanLz4Base64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('LZ4 Base64 input is required.');
  }
  List<int> compressed;
  try {
    compressed = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  final decoded = lz4Decompress(compressed, maxOutputBytes: maxOutputBytes);
  try {
    return utf8.decode(decoded);
  } on FormatException {
    throw const FormatException('Decompressed data is not valid UTF-8 text.');
  }
}

class Lz4Screen extends StatefulWidget {
  const Lz4Screen({super.key});

  @override
  State<Lz4Screen> createState() => _Lz4ScreenState();
}

class _Lz4ScreenState extends State<Lz4Screen> {
  final _compressController = TextEditingController(
    text:
        'LZ4 compresses repeated data offline and fast.\n'
        'LZ4 compresses repeated data offline and fast.\n'
        'LZ4 compresses repeated data offline and fast.\n',
  );
  final _decompressController = TextEditingController(text: 'kEhlbGxvIExaNA==');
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
        final compressed = lz4Compress(bytes);
        output = base64Encode(compressed);
        final percentage = bytes.isEmpty
            ? 0
            : (compressed.length / bytes.length * 100).round();
        details =
            '${bytes.length} input byte(s) → ${compressed.length} '
            'compressed byte(s) · $percentage% of original';
      } else {
        output = lz4DecompressBase64ToText(_decompressController.text);
        details = '${utf8.encode(output).length} decompressed byte(s)';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = '$output\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('LZ4 Block Compressor & Decompressor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compress UTF-8 text into a raw LZ4 block (Base64) or decompress '
            'LZ4 Base64 blocks back to text, entirely offline.',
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
                helperText: 'UTF-8 text to encode as a raw LZ4 block.',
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
                labelText: 'LZ4 Base64',
                helperText: 'Raw LZ4 block encoded as Base64.',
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
                          _compress ? 'LZ4 Base64' : 'Decompressed text',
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
