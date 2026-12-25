import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int webpMaxInputBytes = 500000;
const int webpMaxBase64Characters = 1000000;
const int _webpMaxChunks = 20000;

int _webpU16Le(List<int> data, int offset) =>
    (data[offset] & 0xFF) | ((data[offset + 1] & 0xFF) << 8);

int _webpU32Le(List<int> data, int offset) =>
    (data[offset] & 0xFF) |
    ((data[offset + 1] & 0xFF) << 8) |
    ((data[offset + 2] & 0xFF) << 16) |
    ((data[offset + 3] & 0xFF) << 24);

int _webpU24Le(List<int> data, int offset) =>
    (data[offset] & 0xFF) |
    ((data[offset + 1] & 0xFF) << 8) |
    ((data[offset + 2] & 0xFF) << 16);

void _validateWebpBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('WebP input is empty.');
  }
  if (bytes.length < 12) {
    throw const FormatException(
      'WebP input is too short to contain a RIFF header.',
    );
  }
  if (bytes.length > webpMaxInputBytes) {
    throw ArgumentError('WebP input must be at most $webpMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('WebP bytes must be between 0 and 255.');
    }
  }
}

class WebpChunk {
  const WebpChunk({
    required this.fourCc,
    required this.offset,
    required this.size,
    required this.payloadOffset,
    required this.detail,
  });

  final String fourCc;
  final int offset;
  final int size;
  final int payloadOffset;
  final String detail;
}

class WebpFrameInfo {
  const WebpFrameInfo({
    required this.index,
    required this.offset,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.durationMs,
    required this.flags,
  });

  final int index;
  final int offset;
  final int x;
  final int y;
  final int width;
  final int height;
  final int durationMs;
  final int flags;

  bool get blendsWithAlpha => (flags & 0x02) == 0;
  bool get disposesToBackground => (flags & 0x01) == 1;
}

class WebpInfo {
  const WebpInfo({
    required this.fileSize,
    required this.riffSize,
    required this.format,
    required this.width,
    required this.height,
    required this.hasAlpha,
    required this.hasAnimation,
    required this.hasIcc,
    required this.hasExif,
    required this.hasXmp,
    required this.loopCount,
    required this.backgroundColorRgba,
    required this.frames,
    required this.chunks,
    required this.warnings,
  });

  final int fileSize;
  final int riffSize;
  final String format;
  final int? width;
  final int? height;
  final bool hasAlpha;
  final bool hasAnimation;
  final bool hasIcc;
  final bool hasExif;
  final bool hasXmp;
  final int? loopCount;
  final String? backgroundColorRgba;
  final List<WebpFrameInfo> frames;
  final List<WebpChunk> chunks;
  final List<String> warnings;
}

String _hexColorFromBgra(int blue, int green, int red, int alpha) {
  String two(int value) => (value & 0xFF).toRadixString(16).padLeft(2, '0');
  return '#${two(red)}${two(green)}${two(blue)}${two(alpha)}'.toUpperCase();
}

WebpInfo inspectWebpBytes(List<int> bytes) {
  _validateWebpBytes(bytes);
  if (bytes[0] != 0x52 ||
      bytes[1] != 0x49 ||
      bytes[2] != 0x46 ||
      bytes[3] != 0x46) {
    throw const FormatException('WebP input is missing the RIFF signature.');
  }
  if (bytes[8] != 0x57 ||
      bytes[9] != 0x45 ||
      bytes[10] != 0x42 ||
      bytes[11] != 0x50) {
    throw const FormatException('RIFF container is not a WEBP file.');
  }
  final riffSize = _webpU32Le(bytes, 4);
  if (riffSize < 4) {
    throw const FormatException('Invalid WebP RIFF size.');
  }
  final end = 8 + riffSize;
  if (end > bytes.length) {
    throw const FormatException(
      'WebP RIFF size exceeds the available data length.',
    );
  }
  final warnings = <String>[];
  if (end < bytes.length) {
    warnings.add('Skipped ${bytes.length - end} trailing byte(s) after RIFF.');
  }
  final chunks = <WebpChunk>[];
  final frames = <WebpFrameInfo>[];
  var position = 12;
  var hasVp8x = false;
  var hasAnimation = false;
  var hasAlpha = false;
  var hasIcc = false;
  var hasExif = false;
  var hasXmp = false;
  var sawLossy = false;
  var sawLossless = false;
  var sawAnimChunk = false;
  int? width;
  int? height;
  int? loopCount;
  String? backgroundColor;

  while (position < end) {
    if (chunks.length >= _webpMaxChunks) {
      throw ArgumentError('WebP contains more than $_webpMaxChunks chunks.');
    }
    if (end - position < 8) {
      throw FormatException('Truncated WebP chunk header at offset $position.');
    }
    final fourCcBytes = bytes.sublist(position, position + 4);
    for (final byte in fourCcBytes) {
      if ((byte & 0xFF) < 0x20) {
        throw FormatException('Invalid WebP chunk FourCC at offset $position.');
      }
    }
    final fourCc = String.fromCharCodes(fourCcBytes);
    final size = _webpU32Le(bytes, position + 4);
    final payloadOffset = position + 8;
    final paddedSize = size + (size.isOdd ? 1 : 0);
    if (payloadOffset + size > end) {
      throw FormatException('WebP chunk "$fourCc" exceeds the RIFF payload.');
    }
    if (payloadOffset + paddedSize > end) {
      throw FormatException(
        'WebP chunk "$fourCc" padding exceeds the RIFF payload.',
      );
    }
    var detail = '';
    switch (fourCc) {
      case 'VP8X':
        if (size < 10) {
          throw const FormatException('VP8X chunk is too short.');
        }
        final flags = bytes[payloadOffset] & 0xFF;
        hasVp8x = true;
        hasIcc = hasIcc || (flags & 0x20) != 0;
        hasAlpha = hasAlpha || (flags & 0x10) != 0;
        hasExif = hasExif || (flags & 0x08) != 0;
        hasXmp = hasXmp || (flags & 0x04) != 0;
        hasAnimation = hasAnimation || (flags & 0x02) != 0;
        if ((flags & 0xC1) != 0) {
          warnings.add('VP8X reserved flag bits are set.');
        }
        width = _webpU24Le(bytes, payloadOffset + 4) + 1;
        height = _webpU24Le(bytes, payloadOffset + 7) + 1;
        detail = 'canvas ${width}x$height';
        break;
      case 'VP8 ':
        if (size < 10) {
          throw const FormatException('VP8 chunk is too short.');
        }
        sawLossy = true;
        final frameTag =
            (bytes[payloadOffset] & 0xFF) |
            ((bytes[payloadOffset + 1] & 0xFF) << 8) |
            ((bytes[payloadOffset + 2] & 0xFF) << 16);
        final keyFrame = (frameTag & 0x01) == 0;
        if (keyFrame) {
          if (bytes[payloadOffset + 3] != 0x9D ||
              bytes[payloadOffset + 4] != 0x01 ||
              bytes[payloadOffset + 5] != 0x2A) {
            warnings.add('VP8 key frame start code is invalid.');
          } else {
            final frameWidth = _webpU16Le(bytes, payloadOffset + 6) & 0x3FFF;
            final frameHeight = _webpU16Le(bytes, payloadOffset + 8) & 0x3FFF;
            if (!hasVp8x) {
              width = frameWidth;
              height = frameHeight;
            }
            detail = 'key frame ${frameWidth}x$frameHeight';
            break;
          }
        }
        detail = 'inter frame';
        break;
      case 'VP8L':
        if (size < 5) {
          throw const FormatException('VP8L chunk is too short.');
        }
        if ((bytes[payloadOffset] & 0xFF) != 0x2F) {
          throw const FormatException('Invalid VP8L signature byte.');
        }
        final bits = _webpU32Le(bytes, payloadOffset + 1);
        final version = (bits >> 29) & 0x07;
        if (version != 0) {
          throw FormatException('Unsupported VP8L version $version.');
        }
        final losslessWidth = (bits & 0x3FFF) + 1;
        final losslessHeight = ((bits >> 14) & 0x3FFF) + 1;
        final alpha = ((bits >> 28) & 0x01) == 1;
        sawLossless = true;
        hasAlpha = hasAlpha || alpha;
        if (!hasVp8x) {
          width = losslessWidth;
          height = losslessHeight;
        }
        detail = '${losslessWidth}x$losslessHeight${alpha ? ' + alpha' : ''}';
        break;
      case 'ALPH':
        hasAlpha = true;
        detail = 'alpha data ($size bytes)';
        break;
      case 'ANIM':
        if (size < 6) {
          throw const FormatException('ANIM chunk is too short.');
        }
        backgroundColor = _hexColorFromBgra(
          bytes[payloadOffset],
          bytes[payloadOffset + 1],
          bytes[payloadOffset + 2],
          bytes[payloadOffset + 3],
        );
        loopCount = _webpU16Le(bytes, payloadOffset + 4);
        hasAnimation = true;
        sawAnimChunk = true;
        detail =
            'loop ${loopCount == 0 ? 'infinite' : loopCount} · '
            'bg $backgroundColor';
        break;
      case 'ANMF':
        if (size < 16) {
          throw const FormatException('ANMF chunk is too short.');
        }
        final frameX = _webpU24Le(bytes, payloadOffset) * 2;
        final frameY = _webpU24Le(bytes, payloadOffset + 3) * 2;
        final frameWidth = _webpU24Le(bytes, payloadOffset + 6) + 1;
        final frameHeight = _webpU24Le(bytes, payloadOffset + 9) + 1;
        final duration = _webpU24Le(bytes, payloadOffset + 12);
        final flags = bytes[payloadOffset + 15] & 0xFF;
        frames.add(
          WebpFrameInfo(
            index: frames.length + 1,
            offset: position,
            x: frameX,
            y: frameY,
            width: frameWidth,
            height: frameHeight,
            durationMs: duration,
            flags: flags,
          ),
        );
        hasAnimation = true;
        detail =
            '${frameWidth}x$frameHeight at ($frameX,$frameY) · '
            '$duration ms';
        break;
      case 'ICCP':
        hasIcc = true;
        detail = 'ICC profile ($size bytes)';
        break;
      case 'EXIF':
        hasExif = true;
        detail = 'EXIF metadata ($size bytes)';
        break;
      case 'XMP ':
        hasXmp = true;
        detail = 'XMP metadata ($size bytes)';
        break;
      default:
        detail = 'chunk data ($size bytes)';
        break;
    }
    chunks.add(
      WebpChunk(
        fourCc: fourCc,
        offset: position,
        size: size,
        payloadOffset: payloadOffset,
        detail: detail,
      ),
    );
    position = payloadOffset + paddedSize;
  }

  String format;
  if (hasVp8x) {
    format = 'Extended (VP8X)';
  } else if (sawLossless && sawLossy) {
    warnings.add('WebP contains both VP8 and VP8L bitstream chunks.');
    format = 'Lossless (VP8L)';
  } else if (sawLossless) {
    format = 'Lossless (VP8L)';
  } else if (sawLossy) {
    format = 'Lossy (VP8)';
  } else {
    warnings.add('No VP8X, VP8, or VP8L image chunk was found.');
    format = 'Unknown';
  }
  if (chunks.isEmpty) {
    warnings.add('WebP RIFF payload contains no chunks.');
  }
  if (hasAnimation && !sawAnimChunk) {
    warnings.add('Animation flag is set but no ANIM chunk was found.');
  }
  return WebpInfo(
    fileSize: bytes.length,
    riffSize: riffSize,
    format: format,
    width: width,
    height: height,
    hasAlpha: hasAlpha,
    hasAnimation: hasAnimation,
    hasIcc: hasIcc,
    hasExif: hasExif,
    hasXmp: hasXmp,
    loopCount: loopCount,
    backgroundColorRgba: backgroundColor,
    frames: List<WebpFrameInfo>.unmodifiable(frames),
    chunks: List<WebpChunk>.unmodifiable(chunks),
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanWebpBase64(String input) {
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

/// Decodes Base64 WebP bytes, accepting whitespace and data URLs.
Uint8List decodeWebpBase64(String input) {
  if (input.length > webpMaxBase64Characters) {
    throw ArgumentError(
      'WebP Base64 input must be at most $webpMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanWebpBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('WebP Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 WebP data and inspects its RIFF chunks.
WebpInfo inspectWebpBase64(String input) {
  return inspectWebpBytes(decodeWebpBase64(input));
}

class WebpInspectorScreen extends StatefulWidget {
  const WebpInspectorScreen({super.key});

  @override
  State<WebpInspectorScreen> createState() => _WebpInspectorScreenState();
}

class _WebpInspectorScreenState extends State<WebpInspectorScreen> {
  static const String _sampleBase64 =
      'UklGRooAAABXRUJQVlA4WAoAAAAyAAAAPwEA7wAASUNDUBAAAABmYWtlLWljYy1wcm9maWxlQU5JTQYAAAAAAAAAAABBTk1GIAAAAAAAAAAAAJ8AAHcAAOgDAABWUDhMBwAAAC+fwB0AAAAARVhJRgoAAABFeGlmAAB0ZXN0WE1QIAwAAAA8eDp4bXBtZXRhLz4=';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    WebpInfo? info;
    var error = '';
    try {
      info = inspectWebpBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final dimensions = info?.width != null && info?.height != null
        ? '${info!.width}x${info.height}'
        : 'unknown';
    final features = <String>[
      if (info != null) ...[
        if (info.hasAlpha) 'alpha',
        if (info.hasAnimation) 'animation',
        if (info.hasIcc) 'ICC',
        if (info.hasExif) 'EXIF',
        if (info.hasXmp) 'XMP',
      ],
    ];
    final summary = info == null
        ? ''
        : 'Format: ${info.format} · ${info.fileSize} bytes\n'
              'Canvas: $dimensions · RIFF payload: ${info.riffSize} bytes\n'
              'Features: ${features.isEmpty ? 'none' : features.join(', ')}\n'
              'Chunks: ${info.chunks.length} · Frames: ${info.frames.length}'
              '${info.loopCount == null ? '' : ' · Loop count: ${info.loopCount == 0 ? 'infinite' : info.loopCount}'}'
              '${info.backgroundColorRgba == null ? '' : ' · Background: ${info.backgroundColorRgba}'}'
              '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
    final frameLines = <String>[
      for (final frame in info?.frames ?? const <WebpFrameInfo>[])
        'Frame ${frame.index} @${frame.offset} · '
            '${frame.width}x${frame.height} at (${frame.x},${frame.y}) · '
            '${frame.durationMs} ms · '
            '${frame.disposesToBackground ? 'dispose to background' : 'do not dispose'} · '
            '${frame.blendsWithAlpha ? 'alpha blend' : 'overwrite'}',
    ].join('\n');
    final chunks = info?.chunks ?? const <WebpChunk>[];
    final chunkLines = <String>[
      for (var index = 0; index < chunks.length; index++)
        '#${index + 1} ${chunks[index].fourCc} @${chunks[index].offset} '
            '(${chunks[index].size} bytes) · ${chunks[index].detail}',
    ].join('\n');
    final report = '$summary\n$frameLines\n\n$chunkLines';
    return Scaffold(
      appBar: AppBar(title: const Text('WebP RIFF Chunk Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect WebP files from Base64: RIFF chunk layout, lossy/lossless '
            'dimensions, alpha and animation flags, loop counts, frames, ICC, '
            'EXIF, and XMP metadata chunks.',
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
              labelText: 'WebP Base64',
              helperText: 'Base64 of a .webp file (max 500 KB).',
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
                            'WebP summary',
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
                    if (frameLines.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SelectableText(
                        frameLines,
                        style: theme.textTheme.bodySmall,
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
                      'Chunks (${info.chunks.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      chunkLines,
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
