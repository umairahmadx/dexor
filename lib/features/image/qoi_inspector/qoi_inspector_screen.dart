import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int qoiMaxInputBytes = 1000000;
const int qoiMaxBase64Characters = 2000000;
const int _qoiMaxPixels = 4000000;
const List<int> _qoiEndMarker = [0, 0, 0, 0, 0, 0, 0, 1];

class QoiOpCounts {
  const QoiOpCounts({
    required this.rgb,
    required this.rgba,
    required this.indexed,
    required this.diff,
    required this.luma,
    required this.run,
    required this.runPixels,
  });

  final int rgb;
  final int rgba;
  final int indexed;
  final int diff;
  final int luma;
  final int run;
  final int runPixels;

  int get totalOps => rgb + rgba + indexed + diff + luma + run;
}

class QoiInfo {
  const QoiInfo({
    required this.fileSize,
    required this.width,
    required this.height,
    required this.channels,
    required this.colorspace,
    required this.pixelCount,
    required this.chunkDataLength,
    required this.opCounts,
    required this.endMarkerValid,
    required this.warnings,
  });

  final int fileSize;
  final int width;
  final int height;
  final int channels;
  final int colorspace;
  final int pixelCount;
  final int chunkDataLength;
  final QoiOpCounts opCounts;
  final bool endMarkerValid;
  final List<String> warnings;

  String get channelName => channels == 4 ? 'RGBA' : 'RGB';
  String get colorspaceName =>
      colorspace == 0 ? 'sRGB with linear alpha' : 'all channels linear';
}

String _cleanQoiBase64(String input) {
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

/// Decodes Base64 QOI bytes, accepting whitespace and data URLs.
Uint8List decodeQoiBase64(String input) {
  if (input.length > qoiMaxBase64Characters) {
    throw ArgumentError(
      'QOI Base64 input must be at most $qoiMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanQoiBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('QOI Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Parses a Quite OK Image (QOI) file and validates its operation stream.
QoiInfo parseQoiBytes(List<int> input) {
  if (input.isEmpty) {
    throw const FormatException('QOI input is empty.');
  }
  if (input.length < 14) {
    throw const FormatException('QOI input is too short for its header.');
  }
  if (input.length > qoiMaxInputBytes) {
    throw ArgumentError('QOI input must be at most $qoiMaxInputBytes bytes.');
  }
  for (final byte in input) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('QOI bytes must be between 0 and 255.');
    }
  }
  final bytes = Uint8List.fromList(input);
  if (bytes[0] != 0x71 ||
      bytes[1] != 0x6F ||
      bytes[2] != 0x69 ||
      bytes[3] != 0x66) {
    throw const FormatException('Invalid QOI signature; expected qoif.');
  }
  final bd = ByteData.sublistView(bytes);
  final width = bd.getUint32(4, Endian.big);
  final height = bd.getUint32(8, Endian.big);
  if (width == 0 || height == 0) {
    throw FormatException(
      'QOI dimensions must be non-zero ($width x $height).',
    );
  }
  final channels = bytes[12];
  if (channels != 3 && channels != 4) {
    throw FormatException('Unsupported QOI channel count $channels.');
  }
  final colorspace = bytes[13];
  if (colorspace != 0 && colorspace != 1) {
    throw FormatException('Unsupported QOI colorspace $colorspace.');
  }
  final pixelCount = width * height;
  if (pixelCount > _qoiMaxPixels) {
    throw FormatException(
      'QOI dimensions $width x $height exceed the inspection limit of '
      '$_qoiMaxPixels pixels.',
    );
  }
  if (bytes.length < 22) {
    throw const FormatException('QOI input is missing its 8-byte end marker.');
  }
  for (var index = 0; index < 8; index++) {
    if (bytes[bytes.length - 8 + index] != _qoiEndMarker[index]) {
      throw const FormatException('QOI end marker is missing or invalid.');
    }
  }
  final chunksEnd = bytes.length - 8;
  final endMarkerValid = true;
  final px = <int>[0, 0, 0, 255];
  final colorIndex = List<List<int>>.generate(
    64,
    (_) => <int>[0, 0, 0, 0],
    growable: false,
  );
  var cursor = 14;
  var decodedPixels = 0;
  var rgbCount = 0;
  var rgbaCount = 0;
  var indexCount = 0;
  var diffCount = 0;
  var lumaCount = 0;
  var runCount = 0;
  var runPixels = 0;
  void addPixels(int count) {
    if (decodedPixels + count > pixelCount) {
      throw const FormatException(
        'QOI operation stream exceeds the header pixel count.',
      );
    }
    decodedPixels += count;
  }

  void updateIndex() {
    final hash = (px[0] * 3 + px[1] * 5 + px[2] * 7 + px[3] * 11) % 64;
    colorIndex[hash] = <int>[px[0], px[1], px[2], px[3]];
  }

  while (cursor < chunksEnd) {
    if (decodedPixels >= pixelCount) {
      throw const FormatException(
        'QOI stream contains extra chunk data after all pixels.',
      );
    }
    final op = bytes[cursor++];
    if (op == 0xFE) {
      if (cursor + 3 > chunksEnd) {
        throw const FormatException('QOI RGB operation is truncated.');
      }
      px[0] = bytes[cursor++];
      px[1] = bytes[cursor++];
      px[2] = bytes[cursor++];
      rgbCount++;
      addPixels(1);
    } else if (op == 0xFF) {
      if (cursor + 4 > chunksEnd) {
        throw const FormatException('QOI RGBA operation is truncated.');
      }
      px[0] = bytes[cursor++];
      px[1] = bytes[cursor++];
      px[2] = bytes[cursor++];
      px[3] = bytes[cursor++];
      rgbaCount++;
      addPixels(1);
    } else if ((op & 0xC0) == 0x00) {
      final slot = colorIndex[op & 0x3F];
      px[0] = slot[0];
      px[1] = slot[1];
      px[2] = slot[2];
      px[3] = slot[3];
      indexCount++;
      addPixels(1);
    } else if ((op & 0xC0) == 0x40) {
      final dr = ((op >> 4) & 0x03) - 2;
      final dg = ((op >> 2) & 0x03) - 2;
      final db = (op & 0x03) - 2;
      px[0] = (px[0] + dr) & 0xFF;
      px[1] = (px[1] + dg) & 0xFF;
      px[2] = (px[2] + db) & 0xFF;
      diffCount++;
      addPixels(1);
    } else if ((op & 0xC0) == 0x80) {
      if (cursor >= chunksEnd) {
        throw const FormatException('QOI LUMA operation is truncated.');
      }
      final second = bytes[cursor++];
      final dg = (op & 0x3F) - 32;
      final dr = dg + ((second >> 4) & 0x0F) - 8;
      final db = dg + (second & 0x0F) - 8;
      px[0] = (px[0] + dr) & 0xFF;
      px[1] = (px[1] + dg) & 0xFF;
      px[2] = (px[2] + db) & 0xFF;
      lumaCount++;
      addPixels(1);
    } else {
      final run = (op & 0x3F) + 1;
      addPixels(run);
      runCount++;
      runPixels += run;
    }
    updateIndex();
  }
  if (decodedPixels != pixelCount) {
    throw FormatException(
      'QOI chunks decoded $decodedPixels pixel(s), expected $pixelCount.',
    );
  }
  return QoiInfo(
    fileSize: bytes.length,
    width: width,
    height: height,
    channels: channels,
    colorspace: colorspace,
    pixelCount: pixelCount,
    chunkDataLength: chunksEnd - 14,
    opCounts: QoiOpCounts(
      rgb: rgbCount,
      rgba: rgbaCount,
      indexed: indexCount,
      diff: diffCount,
      luma: lumaCount,
      run: runCount,
      runPixels: runPixels,
    ),
    endMarkerValid: endMarkerValid,
    warnings: const <String>[],
  );
}

/// Decodes Base64 QOI data and inspects its header and operation counts.
QoiInfo inspectQoiBase64(String input) {
  return parseQoiBytes(decodeQoiBase64(input));
}

class QoiInspectorScreen extends StatefulWidget {
  const QoiInspectorScreen({super.key});

  @override
  State<QoiInspectorScreen> createState() => _QoiInspectorScreenState();
}

class _QoiInspectorScreenState extends State<QoiInspectorScreen> {
  static const String _sampleBase64 =
      'cW9pZgAAAAQAAAACBAD+ChQe/ygyPMgJeaKXwgAAAAAAAAAB';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    QoiInfo? info;
    var error = '';
    try {
      info = inspectQoiBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var opLines = '';
    if (info != null) {
      final ops = info.opCounts;
      summary =
          'Quite OK Image (QOI) · ${info.fileSize} bytes\n'
          'Dimensions: ${info.width} x ${info.height} '
          '(${info.pixelCount} pixels) · ${info.channels} channels '
          '(${info.channelName}) · ${info.colorspaceName}\n'
          'Chunks: ${info.chunkDataLength} B · ${ops.totalOps} operations · '
          'end marker ${info.endMarkerValid ? 'valid' : 'invalid'} · '
          'decoded pixels ${info.pixelCount}';
      opLines =
          'RGB ops: ${ops.rgb}\n'
          'RGBA ops: ${ops.rgba}\n'
          'INDEX ops: ${ops.indexed}\n'
          'DIFF ops: ${ops.diff}\n'
          'LUMA ops: ${ops.luma}\n'
          'RUN ops: ${ops.run} (${ops.runPixels} pixels)\n'
          'Total operations: ${ops.totalOps}';
    }
    final report =
        '$summary\n\nQOI operations (${info?.opCounts.totalOps ?? 0})\n$opLines';
    return Scaffold(
      appBar: AppBar(title: const Text('QOI Image Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect Quite OK Image (QOI) files from Base64: header '
            'dimensions, channels, colorspace, end marker, decoded pixel '
            'count validation, and operation breakdown.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'QOI Base64',
              helperText: 'Base64 of a .qoi image file (max 1 MB).',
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
          if (info != null) ...[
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
                            'QOI summary',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: report),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(summary, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'QOI operations (${info.opCounts.totalOps})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      opLines,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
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
