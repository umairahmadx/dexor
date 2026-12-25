import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int gifInspectorMaxInputBytes = 5000000;

String gifDisposalMethodLabel(int method) => switch (method) {
  0 => 'Unspecified',
  1 => 'Do not dispose',
  2 => 'Restore to background',
  3 => 'Restore to previous',
  _ => 'Reserved ($method)',
};

String formatGifDuration(int milliseconds) {
  if (milliseconds < 1000) return '$milliseconds ms';
  if (milliseconds % 1000 == 0) return '${milliseconds ~/ 1000} s';
  return '${(milliseconds / 1000).toStringAsFixed(2)} s';
}

class GifColor {
  const GifColor(this.red, this.green, this.blue);

  final int red;
  final int green;
  final int blue;

  String get hex =>
      '#${red.toRadixString(16).padLeft(2, '0')}'
              '${green.toRadixString(16).padLeft(2, '0')}'
              '${blue.toRadixString(16).padLeft(2, '0')}'
          .toUpperCase();
}

class GifGraphicControl {
  const GifGraphicControl({
    required this.disposalMethod,
    required this.userInput,
    required this.hasTransparency,
    required this.transparentColorIndex,
    required this.delayCentiseconds,
  });

  final int disposalMethod;
  final bool userInput;
  final bool hasTransparency;
  final int transparentColorIndex;
  final int delayCentiseconds;

  int get delayMs => delayCentiseconds * 10;
}

class GifFrameInfo {
  const GifFrameInfo({
    required this.index,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.interlaced,
    required this.hasLocalColorTable,
    required this.localPaletteSize,
    required this.lzwMinCodeSize,
    required this.dataBytes,
    required this.subBlockCount,
    required this.delayCentiseconds,
    required this.disposalMethod,
    required this.userInput,
    required this.hasTransparency,
    required this.transparentColorIndex,
  });

  final int index;
  final int left;
  final int top;
  final int width;
  final int height;
  final bool interlaced;
  final bool hasLocalColorTable;
  final int localPaletteSize;
  final int lzwMinCodeSize;
  final int dataBytes;
  final int subBlockCount;
  final int delayCentiseconds;
  final int disposalMethod;
  final bool userInput;
  final bool hasTransparency;
  final int? transparentColorIndex;

  int get delayMs => delayCentiseconds * 10;

  String get disposalLabel => gifDisposalMethodLabel(disposalMethod);

  String get paletteLabel => hasLocalColorTable
      ? 'local palette ($localPaletteSize colour(s))'
      : 'global palette';

  String get line =>
      'Frame $index · $width×$height at ($left,$top) · '
      '${interlaced ? 'interlaced' : 'non-interlaced'} · $paletteLabel';

  String get summaryLabel =>
      '$line · ${formatGifDuration(delayMs)} · $disposalLabel'
      '${hasTransparency ? ' · transparent index $transparentColorIndex' : ''}'
      '${userInput ? ' · user input' : ''} · LZW min code $lzwMinCodeSize · '
      '$dataBytes data byte(s) in $subBlockCount sub-block(s)';
}

class GifApplicationInfo {
  const GifApplicationInfo({
    required this.identifier,
    required this.authCode,
    required this.dataBytes,
    required this.subBlockCount,
    required this.loopCount,
  });

  final String identifier;
  final String authCode;
  final int dataBytes;
  final int subBlockCount;
  final int? loopCount;

  String get summaryLabel =>
      '$identifier ${authCode.isEmpty ? '' : '$authCode '}'
              '· $dataBytes byte(s) in $subBlockCount sub-block(s)'
              '${loopCount == null ? '' : ' · loop ${loopCount == 0 ? 'infinite' : loopCount}'}'
          .trim();
}

class GifInspectionResult {
  const GifInspectionResult({
    required this.version,
    required this.width,
    required this.height,
    required this.globalPalette,
    required this.backgroundColorIndex,
    required this.pixelAspectRatio,
    required this.frames,
    required this.comments,
    required this.plainTexts,
    required this.applications,
    required this.loopCount,
    required this.fileSize,
    required this.trailerOffset,
    required this.warnings,
  });

  final String version;
  final int width;
  final int height;
  final List<GifColor> globalPalette;
  final int backgroundColorIndex;
  final int pixelAspectRatio;
  final List<GifFrameInfo> frames;
  final List<String> comments;
  final List<String> plainTexts;
  final List<GifApplicationInfo> applications;
  final int? loopCount;
  final int fileSize;
  final int trailerOffset;
  final List<String> warnings;

  bool get hasGlobalColorTable => globalPalette.isNotEmpty;

  String get paletteLabel =>
      hasGlobalColorTable ? '${globalPalette.length} colour(s)' : 'none';

  String get loopLabel => switch (loopCount) {
    null => 'None',
    0 => 'Infinite',
    final count => '$count time(s)',
  };

  int get totalDurationMs =>
      frames.fold(0, (total, frame) => total + frame.delayMs);

  String get pixelAspectLabel {
    if (pixelAspectRatio == 0) return '1:1 (none)';
    final ratio = (pixelAspectRatio + 15) / 64;
    return '${ratio.toStringAsFixed(3)}:1';
  }

  String get summaryLabel =>
      '$version · $width×$height · ${frames.length} frame(s) · '
      '${formatGifDuration(totalDurationMs)} · loop $loopLabel';
}

int _gifReadU16Le(List<int> bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8);

List<GifColor> _readGifPalette(List<int> bytes, int offset, int entries) {
  final end = offset + entries * 3;
  if (end > bytes.length) {
    throw const FormatException('GIF colour table is truncated.');
  }
  final colors = <GifColor>[];
  for (var i = 0; i < entries; i++) {
    final base = offset + i * 3;
    colors.add(GifColor(bytes[base], bytes[base + 1], bytes[base + 2]));
  }
  return colors;
}

({List<int> data, int blocks, int next}) _readGifSubBlocks(
  List<int> bytes,
  int start,
) {
  var position = start;
  final data = BytesBuilder(copy: false);
  var blocks = 0;
  while (true) {
    if (position >= bytes.length) {
      throw const FormatException('GIF data sub-block is truncated.');
    }
    final size = bytes[position++];
    if (size == 0) break;
    if (position + size > bytes.length) {
      throw const FormatException(
        'GIF data sub-block extends past the end of file.',
      );
    }
    data.add(bytes.sublist(position, position + size));
    position += size;
    blocks++;
  }
  return (data: data.toBytes(), blocks: blocks, next: position);
}

void _validateGifBytes(List<int> bytes) {
  if (bytes.length > gifInspectorMaxInputBytes) {
    throw ArgumentError(
      'GIF input must be at most $gifInspectorMaxInputBytes bytes.',
    );
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('GIF input bytes must be between 0 and 255.');
    }
  }
}

GifInspectionResult inspectGif(List<int> bytes) {
  _validateGifBytes(bytes);
  if (bytes.length < 13) {
    throw const FormatException('GIF data is truncated.');
  }
  final header = latin1.decode(bytes.sublist(0, 6));
  if (header != 'GIF87a' && header != 'GIF89a') {
    throw const FormatException('Input is not a GIF87a or GIF89a file.');
  }
  final width = _gifReadU16Le(bytes, 6);
  final height = _gifReadU16Le(bytes, 8);
  if (width == 0 || height == 0) {
    throw const FormatException('GIF logical screen dimensions are invalid.');
  }
  final packed = bytes[10];
  final hasGlobalColorTable = (packed & 0x80) != 0;
  final globalColorTableSize = 1 << ((packed & 0x07) + 1);
  final backgroundColorIndex = bytes[11];
  final pixelAspectRatio = bytes[12];
  var position = 13;
  var globalPalette = const <GifColor>[];
  if (hasGlobalColorTable) {
    globalPalette = _readGifPalette(bytes, position, globalColorTableSize);
    position += globalColorTableSize * 3;
  }
  final frames = <GifFrameInfo>[];
  final comments = <String>[];
  final plainTexts = <String>[];
  final applications = <GifApplicationInfo>[];
  final warnings = <String>[];
  int? loopCount;
  GifGraphicControl? pendingControl;
  var sawTrailer = false;
  var trailerOffset = -1;
  while (position < bytes.length) {
    final block = bytes[position++];
    if (block == 0x3B) {
      sawTrailer = true;
      trailerOffset = position - 1;
      break;
    }
    if (block == 0x2C) {
      if (position + 9 > bytes.length) {
        throw const FormatException('GIF image descriptor is truncated.');
      }
      final left = _gifReadU16Le(bytes, position);
      final top = _gifReadU16Le(bytes, position + 2);
      final frameWidth = _gifReadU16Le(bytes, position + 4);
      final frameHeight = _gifReadU16Le(bytes, position + 6);
      final imagePacked = bytes[position + 8];
      position += 9;
      if (frameWidth == 0 || frameHeight == 0) {
        throw const FormatException('GIF frame dimensions are invalid.');
      }
      final hasLocalColorTable = (imagePacked & 0x80) != 0;
      final interlaced = (imagePacked & 0x40) != 0;
      final localColorTableSize = 1 << ((imagePacked & 0x07) + 1);
      var localPaletteSize = 0;
      if (hasLocalColorTable) {
        _readGifPalette(bytes, position, localColorTableSize);
        localPaletteSize = localColorTableSize;
        position += localColorTableSize * 3;
      }
      if (position >= bytes.length) {
        throw const FormatException('GIF LZW minimum code size is missing.');
      }
      final lzwMinCodeSize = bytes[position++];
      if (lzwMinCodeSize < 2 || lzwMinCodeSize > 8) {
        throw const FormatException(
          'GIF LZW minimum code size must be between 2 and 8.',
        );
      }
      final imageData = _readGifSubBlocks(bytes, position);
      position = imageData.next;
      if (left + frameWidth > width || top + frameHeight > height) {
        warnings.add(
          'Frame ${frames.length + 1} extends beyond the logical screen.',
        );
      }
      final control = pendingControl;
      pendingControl = null;
      frames.add(
        GifFrameInfo(
          index: frames.length + 1,
          left: left,
          top: top,
          width: frameWidth,
          height: frameHeight,
          interlaced: interlaced,
          hasLocalColorTable: hasLocalColorTable,
          localPaletteSize: localPaletteSize,
          lzwMinCodeSize: lzwMinCodeSize,
          dataBytes: imageData.data.length,
          subBlockCount: imageData.blocks,
          delayCentiseconds: control?.delayCentiseconds ?? 0,
          disposalMethod: control?.disposalMethod ?? 0,
          userInput: control?.userInput ?? false,
          hasTransparency: control?.hasTransparency ?? false,
          transparentColorIndex: (control?.hasTransparency ?? false)
              ? control!.transparentColorIndex
              : null,
        ),
      );
      continue;
    }
    if (block == 0x21) {
      if (position >= bytes.length) {
        throw const FormatException('GIF extension label is missing.');
      }
      final label = bytes[position++];
      if (label == 0xF9) {
        if (position >= bytes.length) {
          throw const FormatException(
            'GIF graphic control extension is truncated.',
          );
        }
        final blockSize = bytes[position++];
        if (blockSize != 4 || position + 4 >= bytes.length) {
          throw const FormatException(
            'GIF graphic control extension is malformed.',
          );
        }
        final controlPacked = bytes[position];
        final delay = _gifReadU16Le(bytes, position + 1);
        final transparentIndex = bytes[position + 3];
        position += 4;
        if (bytes[position++] != 0) {
          throw const FormatException(
            'GIF graphic control extension is missing its terminator.',
          );
        }
        pendingControl = GifGraphicControl(
          disposalMethod: (controlPacked >> 2) & 0x07,
          userInput: (controlPacked & 0x02) != 0,
          hasTransparency: (controlPacked & 0x01) != 0,
          transparentColorIndex: transparentIndex,
          delayCentiseconds: delay,
        );
      } else if (label == 0xFE) {
        final comment = _readGifSubBlocks(bytes, position);
        position = comment.next;
        comments.add(latin1.decode(comment.data));
      } else if (label == 0x01) {
        if (position >= bytes.length) {
          throw const FormatException('GIF plain text extension is truncated.');
        }
        final blockSize = bytes[position++];
        if (blockSize != 12 || position + 12 > bytes.length) {
          throw const FormatException(
            'GIF plain text extension has an invalid header.',
          );
        }
        position += 12;
        final textData = _readGifSubBlocks(bytes, position);
        position = textData.next;
        plainTexts.add(latin1.decode(textData.data));
        pendingControl = null;
      } else if (label == 0xFF) {
        if (position >= bytes.length) {
          throw const FormatException(
            'GIF application extension is truncated.',
          );
        }
        final blockSize = bytes[position++];
        if (blockSize != 11 || position + 11 > bytes.length) {
          throw const FormatException(
            'GIF application extension has an invalid header.',
          );
        }
        final identifier = latin1
            .decode(bytes.sublist(position, position + 8))
            .replaceAll('\u0000', '');
        final authCode = latin1
            .decode(bytes.sublist(position + 8, position + 11))
            .replaceAll('\u0000', '');
        position += 11;
        final appData = _readGifSubBlocks(bytes, position);
        position = appData.next;
        int? appLoop;
        final combinedIdentifier = '$identifier$authCode';
        if ((combinedIdentifier == 'NETSCAPE2.0' ||
                combinedIdentifier == 'ANIMEXTS1.0') &&
            appData.data.length >= 3 &&
            appData.data[0] == 1) {
          appLoop = appData.data[1] | (appData.data[2] << 8);
          loopCount = appLoop;
        }
        applications.add(
          GifApplicationInfo(
            identifier: identifier,
            authCode: authCode,
            dataBytes: appData.data.length,
            subBlockCount: appData.blocks,
            loopCount: appLoop,
          ),
        );
      } else {
        final skipped = _readGifSubBlocks(bytes, position);
        position = skipped.next;
      }
      continue;
    }
    throw FormatException(
      'Unexpected GIF block byte 0x${block.toRadixString(16).padLeft(2, '0')}.',
    );
  }
  if (!sawTrailer) {
    throw const FormatException('GIF is missing its trailer byte.');
  }
  if (trailerOffset + 1 < bytes.length) {
    warnings.add(
      'Trailing data after GIF trailer (${bytes.length - trailerOffset - 1} '
      'byte(s)).',
    );
  }
  if (frames.isEmpty) {
    throw const FormatException('GIF contains no image frames.');
  }
  return GifInspectionResult(
    version: header,
    width: width,
    height: height,
    globalPalette: globalPalette,
    backgroundColorIndex: backgroundColorIndex,
    pixelAspectRatio: pixelAspectRatio,
    frames: frames,
    comments: comments,
    plainTexts: plainTexts,
    applications: applications,
    loopCount: loopCount,
    fileSize: bytes.length,
    trailerOffset: trailerOffset,
    warnings: warnings,
  );
}

GifInspectionResult inspectGifBase64(String input) {
  if (input.length > gifInspectorMaxInputBytes * 2) {
    throw ArgumentError(
      'Base64 GIF input is too long '
      '(maximum $gifInspectorMaxInputBytes bytes).',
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
    throw const FormatException('GIF Base64 input is required.');
  }
  List<int> bytes;
  try {
    bytes = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return inspectGif(bytes);
}

const String _sampleGifBase64 =
    'R0lGODlhBAAEAPEAAP8AAAD/AAAA/////yH/C05FVFNDQVBFMi4wAwEAAAAh/gtEZXhvciBHSUYhIQAh'
    '+QQACgAAACwAAAAABAAEAAACBIQdCgAAIfkECRQAAgAsAQABAAMAAgDAAAAA//8AAgNEAQACqlUAOw==';

class GifInspectorScreen extends StatefulWidget {
  const GifInspectorScreen({super.key});

  @override
  State<GifInspectorScreen> createState() => _GifInspectorScreenState();
}

class _GifInspectorScreenState extends State<GifInspectorScreen> {
  final _controller = TextEditingController(text: _sampleGifBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    GifInspectionResult? result;
    var error = '';
    try {
      result = inspectGifBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = result == null
        ? ''
        : [
            'GIF summary',
            result.summaryLabel,
            'Logical screen: ${result.width}×${result.height}',
            'Global colour table: ${result.paletteLabel}',
            'Background index: ${result.backgroundColorIndex}',
            'Pixel aspect ratio: ${result.pixelAspectLabel}',
            'Loop: ${result.loopLabel}',
            'Frames: ${result.frames.length}',
            for (final frame in result.frames) frame.summaryLabel,
            for (final comment in result.comments) 'Comment: $comment',
            for (final text in result.plainTexts) 'Plain text: $text',
            for (final app in result.applications)
              'Application: ${app.summaryLabel}',
            for (final warning in result.warnings) 'Warning: $warning',
          ].join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('GIF Frame Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect animated GIF structure, logical screen, colour tables, '
            'frame delays, disposal methods, transparency, loops, comments, '
            'and extensions offline.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'GIF Base64',
              helperText: 'Paste a GIF87a or GIF89a file encoded as Base64.',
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
                            'GIF summary',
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
                      'Logical screen: ${result.width}×${result.height} · '
                      'global palette: ${result.paletteLabel} · background: '
                      '${result.backgroundColorIndex}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pixel aspect: ${result.pixelAspectLabel} · loop: '
                      '${result.loopLabel} · ${result.fileSize} byte(s) · '
                      'trailer @${result.trailerOffset}',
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
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Frames (${result.frames.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < result.frames.length; i++) ...[
                      if (i > 0) const Divider(height: 16),
                      Text(
                        result.frames[i].line,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        result.frames[i].summaryLabel,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (result.comments.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Comments (${result.comments.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final comment in result.comments)
                        SelectableText(
                          comment,
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (result.plainTexts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Plain text extensions',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final text in result.plainTexts)
                        SelectableText(
                          text,
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (result.applications.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Applications (${result.applications.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final app in result.applications)
                        Text(
                          app.summaryLabel,
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
