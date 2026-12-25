import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';

const int pngChunksMaxInputBytes = 5000000;

final List<int> _pngCrcTable = List<int>.generate(256, (index) {
  var crc = index;
  for (var bit = 0; bit < 8; bit++) {
    if ((crc & 1) != 0) {
      crc = 0xEDB88320 ^ (crc >> 1);
    } else {
      crc >>= 1;
    }
  }
  return crc & 0xFFFFFFFF;
});

int pngCrc32(List<int> bytes, [int start = 0, int? length]) {
  final end = start + (length ?? (bytes.length - start));
  if (start < 0 || end < start || end > bytes.length) {
    throw ArgumentError('CRC range is out of bounds.');
  }
  var crc = 0xFFFFFFFF;
  for (var i = start; i < end; i++) {
    crc = _pngCrcTable[(crc ^ bytes[i]) & 0xFF] ^ (crc >> 8);
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

int _readUint32BE(List<int> bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

String _readChunkType(List<int> bytes, int offset) {
  final chars = <int>[];
  for (var i = 0; i < 4; i++) {
    final byte = bytes[offset + i];
    final isUpper = byte >= 0x41 && byte <= 0x5A;
    final isLower = byte >= 0x61 && byte <= 0x7A;
    if (!isUpper && !isLower) {
      throw const FormatException('PNG chunk type is invalid.');
    }
    chars.add(byte);
  }
  return String.fromCharCodes(chars);
}

String pngColorTypeLabel(int colorType) => switch (colorType) {
  0 => 'Grayscale',
  2 => 'Truecolor RGB',
  3 => 'Indexed palette',
  4 => 'Grayscale + alpha',
  6 => 'Truecolor RGBA',
  _ => 'Unknown ($colorType)',
};

bool _isValidBitDepth(int colorType, int bitDepth) => switch (colorType) {
  0 =>
    bitDepth == 1 ||
        bitDepth == 2 ||
        bitDepth == 4 ||
        bitDepth == 8 ||
        bitDepth == 16,
  2 => bitDepth == 8 || bitDepth == 16,
  3 => bitDepth == 1 || bitDepth == 2 || bitDepth == 4 || bitDepth == 8,
  4 => bitDepth == 8 || bitDepth == 16,
  6 => bitDepth == 8 || bitDepth == 16,
  _ => false,
};

class PngChunkInfo {
  const PngChunkInfo({
    required this.type,
    required this.length,
    required this.crc,
    required this.computedCrc,
    required this.summary,
  });

  final String type;
  final int length;
  final int crc;
  final int computedCrc;
  final String summary;

  bool get crcValid => crc == computedCrc;

  String get crcHex => crc.toRadixString(16).padLeft(8, '0');

  String get line =>
      '$type · $length byte(s) · ${crcValid ? 'CRC ok' : 'CRC mismatch'}';
}

class PngTextEntry {
  const PngTextEntry({
    required this.kind,
    required this.keyword,
    required this.text,
  });

  final String kind;
  final String keyword;
  final String text;
}

class PngInspectionResult {
  const PngInspectionResult({
    required this.fileSize,
    required this.width,
    required this.height,
    required this.bitDepth,
    required this.colorType,
    required this.interlace,
    required this.chunks,
    required this.texts,
    required this.warnings,
  });

  final int fileSize;
  final int width;
  final int height;
  final int bitDepth;
  final int colorType;
  final int interlace;
  final List<PngChunkInfo> chunks;
  final List<PngTextEntry> texts;
  final List<String> warnings;

  String get colorTypeLabel => pngColorTypeLabel(colorType);

  String get dimensionsLabel => '$width × $height';

  String get interlaceLabel =>
      interlace == 1 ? 'Adam7 interlaced' : 'Non-interlaced';

  int get validCrcCount => chunks.where((chunk) => chunk.crcValid).length;

  String get summaryLabel =>
      '$dimensionsLabel · $bitDepth-bit · $colorTypeLabel · '
      '$interlaceLabel · ${chunks.length} chunk(s)';
}

String? _decodeZlibText(List<int> compressed, {required bool latin1Text}) {
  if (compressed.isEmpty) return '';
  try {
    final decoded = ZLibDecoder().convert(compressed);
    return latin1Text
        ? latin1.decode(decoded)
        : utf8.decode(decoded, allowMalformed: true);
  } catch (_) {
    throw const FormatException('PNG text chunk contains invalid zlib data.');
  }
}

PngInspectionResult inspectPng(List<int> bytes) {
  if (bytes.length > pngChunksMaxInputBytes) {
    throw ArgumentError(
      'PNG input must be at most $pngChunksMaxInputBytes bytes.',
    );
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('PNG input bytes must be between 0 and 255.');
    }
  }
  const signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (bytes.length < 8) {
    throw const FormatException('PNG data is truncated.');
  }
  for (var i = 0; i < signature.length; i++) {
    if (bytes[i] != signature[i]) {
      throw const FormatException('Input is not a PNG file (bad signature).');
    }
  }
  final chunks = <PngChunkInfo>[];
  final texts = <PngTextEntry>[];
  final warnings = <String>[];
  var width = 0;
  var height = 0;
  var bitDepth = 0;
  var colorType = 0;
  var interlace = 0;
  var seenIhdr = false;
  var seenIend = false;
  var seenIdat = false;
  var seenPlte = false;
  var position = 8;
  while (position < bytes.length) {
    if (seenIend) {
      warnings.add(
        'Trailing data after IEND (${bytes.length - position} byte(s)).',
      );
      break;
    }
    if (position + 12 > bytes.length) {
      throw const FormatException('PNG chunk header is truncated.');
    }
    final length = _readUint32BE(bytes, position);
    if (length > pngChunksMaxInputBytes) {
      throw const FormatException('PNG chunk length exceeds input limit.');
    }
    final type = _readChunkType(bytes, position + 4);
    final dataStart = position + 8;
    final dataEnd = dataStart + length;
    if (dataEnd + 4 > bytes.length) {
      throw FormatException('PNG $type chunk extends past the end of file.');
    }
    final data = bytes.sublist(dataStart, dataEnd);
    final storedCrc = _readUint32BE(bytes, dataEnd);
    final computedCrc = pngCrc32(bytes, position + 4, 4 + length);
    var summary = '$length byte(s)';
    if (!seenIhdr && type != 'IHDR') {
      throw const FormatException('PNG must start with an IHDR chunk.');
    }
    if (type == 'IHDR') {
      if (seenIhdr) {
        throw const FormatException('PNG contains multiple IHDR chunks.');
      }
      if (length != 13) {
        throw const FormatException('PNG IHDR chunk must be 13 bytes.');
      }
      width = _readUint32BE(data, 0);
      height = _readUint32BE(data, 4);
      bitDepth = data[8];
      colorType = data[9];
      final compression = data[10];
      final filter = data[11];
      interlace = data[12];
      if (width == 0 || height == 0 || width > 1000000 || height > 1000000) {
        throw const FormatException('PNG dimensions are out of range.');
      }
      if (!_isValidBitDepth(colorType, bitDepth)) {
        throw FormatException(
          'Invalid PNG bit depth $bitDepth for color type $colorType.',
        );
      }
      if (compression != 0 || filter != 0 || interlace > 1) {
        throw const FormatException(
          'Invalid PNG compression, filter, or interlace method.',
        );
      }
      summary =
          '$width×$height · $bitDepth-bit · ${pngColorTypeLabel(colorType)} · '
          '${interlace == 1 ? 'Adam7' : 'non-interlaced'}';
      seenIhdr = true;
    } else if (type == 'PLTE') {
      if (length == 0 || length % 3 != 0 || length > 768) {
        throw const FormatException('PNG PLTE chunk has invalid length.');
      }
      seenPlte = true;
      summary = '${length ~/ 3} palette entries';
    } else if (type == 'IDAT') {
      seenIdat = true;
      summary = length == 0 ? 'empty image data' : 'zlib image data';
    } else if (type == 'IEND') {
      if (length != 0) {
        throw const FormatException('PNG IEND chunk must be empty.');
      }
      summary = 'end of image';
      seenIend = true;
    } else if (type == 'tEXt') {
      final zero = data.indexOf(0);
      if (zero <= 0) {
        throw const FormatException('PNG tEXt chunk is malformed.');
      }
      final keyword = latin1.decode(data.sublist(0, zero));
      final text = latin1.decode(data.sublist(zero + 1));
      texts.add(PngTextEntry(kind: 'tEXt', keyword: keyword, text: text));
      summary = '$keyword: $text';
    } else if (type == 'zTXt') {
      final zero = data.indexOf(0);
      if (zero <= 0 || zero + 2 > data.length) {
        throw const FormatException('PNG zTXt chunk is malformed.');
      }
      if (data[zero + 1] != 0) {
        throw const FormatException(
          'PNG zTXt compression method is unsupported.',
        );
      }
      final keyword = latin1.decode(data.sublist(0, zero));
      final text = _decodeZlibText(data.sublist(zero + 2), latin1Text: true)!;
      texts.add(PngTextEntry(kind: 'zTXt', keyword: keyword, text: text));
      summary = '$keyword: $text';
    } else if (type == 'iTXt') {
      final firstZero = data.indexOf(0);
      if (firstZero <= 0 || firstZero + 4 > data.length) {
        throw const FormatException('PNG iTXt chunk is malformed.');
      }
      final keyword = latin1.decode(data.sublist(0, firstZero));
      final compressionFlag = data[firstZero + 1];
      final compressionMethod = data[firstZero + 2];
      if (compressionFlag > 1 ||
          (compressionFlag == 1 && compressionMethod != 0)) {
        throw const FormatException('PNG iTXt compression is unsupported.');
      }
      var cursor = firstZero + 3;
      final languageEnd = data.indexOf(0, cursor);
      if (languageEnd < 0) {
        throw const FormatException('PNG iTXt chunk is malformed.');
      }
      cursor = languageEnd + 1;
      final translatedEnd = data.indexOf(0, cursor);
      if (translatedEnd < 0) {
        throw const FormatException('PNG iTXt chunk is malformed.');
      }
      final textBytes = data.sublist(translatedEnd + 1);
      final text = compressionFlag == 1
          ? _decodeZlibText(textBytes, latin1Text: false)!
          : utf8.decode(textBytes, allowMalformed: true);
      texts.add(PngTextEntry(kind: 'iTXt', keyword: keyword, text: text));
      summary = '$keyword: $text';
    } else if (type == 'pHYs') {
      if (length != 9) {
        throw const FormatException('PNG pHYs chunk must be 9 bytes.');
      }
      final ppuX = _readUint32BE(data, 0);
      final ppuY = _readUint32BE(data, 4);
      final unit = data[8];
      if (unit == 1) {
        final dpiX = (ppuX * 0.0254).toStringAsFixed(1);
        final dpiY = (ppuY * 0.0254).toStringAsFixed(1);
        summary = '$dpiX × $dpiY DPI ($ppuX × $ppuY px/m)';
      } else {
        summary = '$ppuX × $ppuY px (aspect ratio)';
      }
    } else if (type == 'gAMA') {
      if (length != 4) {
        throw const FormatException('PNG gAMA chunk must be 4 bytes.');
      }
      summary = 'gamma ${(_readUint32BE(data, 0) / 100000).toStringAsFixed(5)}';
    } else if (type == 'sRGB') {
      if (length != 1) {
        throw const FormatException('PNG sRGB chunk must be 1 byte.');
      }
      const intents = [
        'Perceptual',
        'Relative colorimetric',
        'Saturation',
        'Absolute colorimetric',
      ];
      final intent = data[0] < intents.length
          ? intents[data[0]]
          : 'Unknown (${data[0]})';
      summary = 'rendering intent: $intent';
    } else if (type == 'cHRM') {
      if (length != 32) {
        throw const FormatException('PNG cHRM chunk must be 32 bytes.');
      }
      final whiteX = _readUint32BE(data, 0) / 100000;
      final whiteY = _readUint32BE(data, 4) / 100000;
      summary =
          'white (${whiteX.toStringAsFixed(4)}, '
          '${whiteY.toStringAsFixed(4)})';
    } else if (type == 'iCCP') {
      final zero = data.indexOf(0);
      if (zero <= 0 || zero + 2 > data.length || data[zero + 1] != 0) {
        throw const FormatException('PNG iCCP chunk is malformed.');
      }
      final keyword = latin1.decode(data.sublist(0, zero));
      summary = '$keyword profile (${data.length - zero - 2} compressed bytes)';
    } else if (type == 'tIME') {
      if (length != 7) {
        throw const FormatException('PNG tIME chunk must be 7 bytes.');
      }
      final year = (data[0] << 8) | data[1];
      final month = data[2].toString().padLeft(2, '0');
      final day = data[3].toString().padLeft(2, '0');
      final hour = data[4].toString().padLeft(2, '0');
      final minute = data[5].toString().padLeft(2, '0');
      final second = data[6].toString().padLeft(2, '0');
      summary = '$year-$month-$day $hour:$minute:$second UTC';
    } else if (type == 'tRNS') {
      summary = 'transparency data ($length byte(s))';
    } else if (type == 'bKGD') {
      summary = 'background colour ($length byte(s))';
    } else if (type == 'sBIT') {
      summary = 'significant bits ($length byte(s))';
    } else if (type == 'eXIf') {
      summary = 'Exif metadata ($length byte(s))';
    } else if (type == 'cICP') {
      summary = 'coding-independent code points ($length byte(s))';
    } else if (type == 'sPLT') {
      final zero = data.indexOf(0);
      summary = zero > 0
          ? 'suggested palette ${latin1.decode(data.sublist(0, zero))}'
          : 'suggested palette';
    } else if (type == 'dSIG') {
      summary = 'digital signature';
    }
    chunks.add(
      PngChunkInfo(
        type: type,
        length: length,
        crc: storedCrc,
        computedCrc: computedCrc,
        summary: summary,
      ),
    );
    position = dataEnd + 4;
  }
  if (!seenIhdr) {
    throw const FormatException('PNG is missing an IHDR chunk.');
  }
  if (!seenIend) {
    throw const FormatException('PNG is missing an IEND chunk.');
  }
  if (!seenIdat) {
    warnings.add('PNG has no IDAT image data chunk.');
  }
  if (colorType == 3 && !seenPlte) {
    warnings.add('Indexed PNG has no PLTE palette chunk.');
  }
  return PngInspectionResult(
    fileSize: bytes.length,
    width: width,
    height: height,
    bitDepth: bitDepth,
    colorType: colorType,
    interlace: interlace,
    chunks: chunks,
    texts: texts,
    warnings: warnings,
  );
}

PngInspectionResult inspectPngBase64(String input) {
  if (input.length > pngChunksMaxInputBytes * 2) {
    throw ArgumentError(
      'Base64 PNG input is too long (maximum $pngChunksMaxInputBytes bytes).',
    );
  }
  var cleaned = input.trim();
  if (cleaned.toLowerCase().startsWith('data:')) {
    final comma = cleaned.indexOf(',');
    if (comma > 0 &&
        cleaned.substring(0, comma).toLowerCase().contains(';base64')) {
      cleaned = cleaned.substring(comma + 1);
    }
  }
  cleaned = cleaned.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) {
    throw const FormatException('PNG Base64 input is required.');
  }
  List<int> bytes;
  try {
    bytes = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return inspectPng(bytes);
}

const String _samplePngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAABGdBTUEAALGPC/xhBQAAAAlwSFlz'
    'AAALEwAACxMBAJqcGAAAAA50RVh0U29mdHdhcmUARGV4b3IPVb2qAAAAKnpUWHRDb21tZW50AAB4'
    'nHNJrcgvUgjwc1dIzijNy1bIzCsuSE0uyS8CAHIKCTgQQ1tMAAAAF2lUWHRUaXRsZQAAAAAARGV4'
    'b3IgRml4dHVyZU/1SI0AAAAHdElNRQfqAQIDBAX6IvytAAAAE0lEQVR4nGP4z8DwHwyBNAg0AABJ'
    'SQl4KKDbdwAAAABJRU5ErkJggg==';

class PngChunksScreen extends StatefulWidget {
  const PngChunksScreen({super.key});

  @override
  State<PngChunksScreen> createState() => _PngChunksScreenState();
}

class _PngChunksScreenState extends State<PngChunksScreen> {
  final _controller = TextEditingController(text: _samplePngBase64);
  String _error = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickPng() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _controller.text = base64Encode(bytes);
        _error = '';
      });
    } catch (caught) {
      if (mounted) setState(() => _error = 'Unable to read file: $caught');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    PngInspectionResult? result;
    var error = _error;
    try {
      result = inspectPngBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = result == null
        ? ''
        : [
            result.summaryLabel,
            '${result.fileSize} bytes · ${result.validCrcCount}/'
                '${result.chunks.length} CRC valid',
            result.chunks.map((chunk) => chunk.type).join(', '),
            for (final text in result.texts)
              '${text.kind} ${text.keyword}: ${text.text}',
          ].join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('PNG Chunk Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect PNG headers, chunks, CRC validity, metadata, physical '
            'dimensions, and embedded text without uploading the image.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _pickPng,
                icon: const Icon(Icons.image_outlined),
                label: const Text('Pick PNG'),
              ),
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  _controller.text = _samplePngBase64;
                  _error = '';
                }),
                icon: const Icon(Icons.restart_alt),
                label: const Text('Load sample'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() => _error = ''),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'PNG Base64',
              helperText: 'Paste a complete PNG file encoded as Base64.',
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
          if (result != null) ...[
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
                            'PNG summary',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: report),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      result.summaryLabel,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${result.fileSize} bytes · ${result.validCrcCount}/'
                      '${result.chunks.length} chunk CRC valid',
                      style: theme.textTheme.bodySmall,
                    ),
                    for (final warning in result.warnings) ...[
                      const SizedBox(height: 4),
                      Text(
                        warning,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (result.texts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Embedded text',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final entry in result.texts) ...[
                        Text(
                          '${entry.kind} · ${entry.keyword}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        SelectableText(
                          entry.text,
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Chunks (${result.chunks.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < result.chunks.length; i++) ...[
                      if (i > 0) const Divider(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              result.chunks[i].line,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                color: result.chunks[i].crcValid
                                    ? null
                                    : theme.colorScheme.error,
                              ),
                            ),
                          ),
                          Text(
                            '0x${result.chunks[i].crcHex}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        result.chunks[i].summary,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
