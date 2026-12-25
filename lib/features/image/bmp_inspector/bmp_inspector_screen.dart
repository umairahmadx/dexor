import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int bmpMaxInputBytes = 1000000;
const int bmpMaxBase64Characters = 2000000;

const Map<int, String> _bmpCompressionNames = {
  0: 'BI_RGB',
  1: 'BI_RLE8',
  2: 'BI_RLE4',
  3: 'BI_BITFIELDS',
  4: 'BI_JPEG',
  5: 'BI_PNG',
  6: 'BI_ALPHABITFIELDS',
  11: 'BI_CMYK',
  12: 'BI_CMYKRLE8',
  13: 'BI_CMYKRLE4',
};

const Map<int, String> _bmpDibHeaderNames = {
  12: 'BITMAPCOREHEADER',
  40: 'BITMAPINFOHEADER',
  52: 'BITMAPV2INFOHEADER',
  56: 'BITMAPV3INFOHEADER',
  108: 'BITMAPV4HEADER',
  124: 'BITMAPV5HEADER',
};

const Map<int, String> _bmpColorSpaceNames = {
  0: 'Calibrated RGB',
  1: 'sRGB',
  2: 'Windows Color Space',
  3: 'Adobe RGB',
  4: 'Apple RGB',
  5: 'Photo CD',
  6: 'Photo CD (YCC)',
  7: 'Display P3',
  8: 'Display P3 D50',
  0x73524742: 'sRGB (LCS_sRGB)',
  0x57696E20: 'Windows (LCS_WINDOWS_COLOR_SPACE)',
};

int _bmpU16(List<int> bytes, int offset, String context) {
  if (offset < 0 || offset + 2 > bytes.length) {
    throw FormatException('BMP $context is truncated.');
  }
  return bytes[offset] | (bytes[offset + 1] << 8);
}

int _bmpU32(List<int> bytes, int offset, String context) {
  if (offset < 0 || offset + 4 > bytes.length) {
    throw FormatException('BMP $context is truncated.');
  }
  return bytes[offset] |
      (bytes[offset + 1] << 8) |
      (bytes[offset + 2] << 16) |
      (bytes[offset + 3] << 24);
}

int _bmpI32(List<int> bytes, int offset, String context) {
  final value = _bmpU32(bytes, offset, context);
  return value >= 0x80000000 ? value - 0x100000000 : value;
}

class BmpInfo {
  const BmpInfo({
    required this.fileSize,
    required this.declaredFileSize,
    required this.pixelDataOffset,
    required this.reserved1,
    required this.reserved2,
    required this.dibHeaderSize,
    required this.dibHeaderName,
    required this.width,
    required this.height,
    required this.rawHeight,
    required this.topDown,
    required this.planes,
    required this.bitCount,
    required this.compression,
    required this.compressionName,
    required this.imageSize,
    required this.xPixelsPerMeter,
    required this.yPixelsPerMeter,
    required this.colorsUsed,
    required this.colorsImportant,
    required this.paletteColors,
    required this.paletteEntrySize,
    required this.paletteBytes,
    required this.redMask,
    required this.greenMask,
    required this.blueMask,
    required this.alphaMask,
    required this.colorSpaceType,
    required this.colorSpaceName,
    required this.rowStride,
    required this.expectedPixelBytes,
    required this.pixelBytesAvailable,
    required this.warnings,
  });

  final int fileSize;
  final int declaredFileSize;
  final int pixelDataOffset;
  final int reserved1;
  final int reserved2;
  final int dibHeaderSize;
  final String dibHeaderName;
  final int width;
  final int height;
  final int rawHeight;
  final bool topDown;
  final int planes;
  final int bitCount;
  final int compression;
  final String compressionName;
  final int imageSize;
  final int xPixelsPerMeter;
  final int yPixelsPerMeter;
  final int colorsUsed;
  final int colorsImportant;
  final int paletteColors;
  final int paletteEntrySize;
  final int paletteBytes;
  final int? redMask;
  final int? greenMask;
  final int? blueMask;
  final int? alphaMask;
  final int? colorSpaceType;
  final String? colorSpaceName;
  final int rowStride;
  final int? expectedPixelBytes;
  final int pixelBytesAvailable;
  final List<String> warnings;

  String get dimensionsText => '${width}x$height';
  bool get hasMasks =>
      redMask != null ||
      greenMask != null ||
      blueMask != null ||
      alphaMask != null;
  bool get isCompressed =>
      compression != 0 && compression != 3 && compression != 6;
  String get orientationText => topDown ? 'top-down' : 'bottom-up';
  String get maskSummary {
    String hex(int? value) =>
        value == null ? 'none' : '0x${value.toRadixString(16).padLeft(8, '0')}';
    return 'R ${hex(redMask)} · G ${hex(greenMask)} · '
        'B ${hex(blueMask)} · A ${hex(alphaMask)}';
  }
}

void _validateBmpBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('BMP input is empty.');
  }
  if (bytes.length < 26) {
    throw const FormatException('BMP input is too short for its headers.');
  }
  if (bytes.length > bmpMaxInputBytes) {
    throw ArgumentError('BMP input must be at most $bmpMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('BMP bytes must be between 0 and 255.');
    }
  }
}

/// Parses a Windows BMP/DIB file header, palette, and pixel layout.
BmpInfo parseBmpBytes(List<int> input) {
  _validateBmpBytes(input);
  final bytes = Uint8List.fromList(input);
  if (bytes[0] != 0x42 || bytes[1] != 0x4D) {
    throw const FormatException('Invalid BMP magic; expected BM.');
  }
  final declaredFileSize = _bmpU32(bytes, 2, 'file size');
  final reserved1 = _bmpU16(bytes, 6, 'reserved field');
  final reserved2 = _bmpU16(bytes, 8, 'reserved field');
  final pixelDataOffset = _bmpU32(bytes, 10, 'pixel data offset');
  final dibHeaderSize = _bmpU32(bytes, 14, 'DIB header size');
  if (dibHeaderSize != 12 && dibHeaderSize < 40) {
    throw FormatException('Unsupported BMP DIB header size $dibHeaderSize.');
  }
  if (dibHeaderSize > bytes.length - 14) {
    throw const FormatException('BMP DIB header exceeds file length.');
  }
  int width;
  int rawHeight;
  int planes;
  int bitCount;
  int compression = 0;
  int imageSize = 0;
  int xPixelsPerMeter = 0;
  int yPixelsPerMeter = 0;
  int colorsUsed = 0;
  int colorsImportant = 0;
  int? redMask;
  int? greenMask;
  int? blueMask;
  int? alphaMask;
  int? colorSpaceType;
  if (dibHeaderSize == 12) {
    width = _bmpU16(bytes, 18, 'core width');
    rawHeight = _bmpU16(bytes, 20, 'core height');
    planes = _bmpU16(bytes, 22, 'core planes');
    bitCount = _bmpU16(bytes, 24, 'core bit count');
  } else {
    width = _bmpI32(bytes, 18, 'width');
    rawHeight = _bmpI32(bytes, 22, 'height');
    planes = _bmpU16(bytes, 26, 'planes');
    bitCount = _bmpU16(bytes, 28, 'bit count');
    compression = _bmpU32(bytes, 30, 'compression');
    imageSize = _bmpU32(bytes, 34, 'image size');
    xPixelsPerMeter = _bmpI32(bytes, 38, 'X pixels per meter');
    yPixelsPerMeter = _bmpI32(bytes, 42, 'Y pixels per meter');
    colorsUsed = _bmpU32(bytes, 46, 'colors used');
    colorsImportant = _bmpU32(bytes, 50, 'colors important');
    if (dibHeaderSize >= 52) {
      redMask = _bmpU32(bytes, 54, 'red mask');
      greenMask = _bmpU32(bytes, 58, 'green mask');
      blueMask = _bmpU32(bytes, 62, 'blue mask');
      if (dibHeaderSize >= 56) {
        alphaMask = _bmpU32(bytes, 66, 'alpha mask');
      }
    }
    if (dibHeaderSize >= 108) {
      colorSpaceType = _bmpU32(bytes, 70, 'color space type');
    }
  }
  if (width == 0 || rawHeight == 0) {
    throw const FormatException('BMP dimensions must be non-zero.');
  }
  if (bitCount != 1 &&
      bitCount != 4 &&
      bitCount != 8 &&
      bitCount != 16 &&
      bitCount != 24 &&
      bitCount != 32) {
    throw FormatException('Unsupported BMP bit depth $bitCount.');
  }
  if (planes == 0) {
    throw const FormatException('BMP plane count must be non-zero.');
  }
  final warnings = <String>[];
  if (planes != 1) {
    warnings.add('BMP declares $planes color planes (expected 1).');
  }
  if (!_bmpCompressionNames.containsKey(compression)) {
    warnings.add('Unrecognized BMP compression method $compression.');
  }
  final topDown = rawHeight < 0;
  final height = rawHeight.abs();
  final paletteEntrySize = dibHeaderSize == 12 ? 3 : 4;
  var paletteColors = 0;
  if (bitCount <= 8) {
    paletteColors = colorsUsed != 0 ? colorsUsed : 1 << bitCount;
    if (paletteColors > 256) {
      throw FormatException('BMP palette size $paletteColors is invalid.');
    }
  } else {
    paletteColors = colorsUsed;
  }
  final paletteBytes = paletteColors * paletteEntrySize;
  final headerAndPaletteEnd = 14 + dibHeaderSize + paletteBytes;
  if (headerAndPaletteEnd > bytes.length) {
    throw const FormatException('BMP palette exceeds file length.');
  }
  if (pixelDataOffset < 14 + dibHeaderSize ||
      pixelDataOffset < headerAndPaletteEnd) {
    warnings.add('BMP pixel data offset overlaps the header or palette.');
  }
  if (pixelDataOffset > bytes.length) {
    throw const FormatException('BMP pixel data offset exceeds file length.');
  }
  if (declaredFileSize != bytes.length) {
    warnings.add(
      'BMP header declares $declaredFileSize byte(s), but file has ${bytes.length}.',
    );
  }
  final rowStride = ((width * bitCount + 31) ~/ 32) * 4;
  final uncompressed = compression == 0 || compression == 3 || compression == 6;
  final expectedPixelBytes = uncompressed ? rowStride * height : null;
  final available = bytes.length - pixelDataOffset;
  if (expectedPixelBytes != null && expectedPixelBytes > available) {
    warnings.add(
      'BMP pixel data needs $expectedPixelBytes byte(s), but only $available '
      'are available.',
    );
  }
  if (imageSize != 0 &&
      uncompressed &&
      imageSize != expectedPixelBytes &&
      compression == 0) {
    warnings.add(
      'BMP header image size $imageSize differs from expected '
      '$expectedPixelBytes.',
    );
  }
  final colorSpaceName = colorSpaceType == null
      ? null
      : _bmpColorSpaceNames[colorSpaceType] ??
            '0x${colorSpaceType.toRadixString(16).padLeft(8, '0')}';
  return BmpInfo(
    fileSize: bytes.length,
    declaredFileSize: declaredFileSize,
    pixelDataOffset: pixelDataOffset,
    reserved1: reserved1,
    reserved2: reserved2,
    dibHeaderSize: dibHeaderSize,
    dibHeaderName:
        _bmpDibHeaderNames[dibHeaderSize] ?? 'DIB header $dibHeaderSize',
    width: width,
    height: height,
    rawHeight: rawHeight,
    topDown: topDown,
    planes: planes,
    bitCount: bitCount,
    compression: compression,
    compressionName:
        _bmpCompressionNames[compression] ?? 'Compression $compression',
    imageSize: imageSize,
    xPixelsPerMeter: xPixelsPerMeter,
    yPixelsPerMeter: yPixelsPerMeter,
    colorsUsed: colorsUsed,
    colorsImportant: colorsImportant,
    paletteColors: paletteColors,
    paletteEntrySize: paletteEntrySize,
    paletteBytes: paletteBytes,
    redMask: redMask,
    greenMask: greenMask,
    blueMask: blueMask,
    alphaMask: alphaMask,
    colorSpaceType: colorSpaceType,
    colorSpaceName: colorSpaceName,
    rowStride: rowStride,
    expectedPixelBytes: expectedPixelBytes,
    pixelBytesAvailable: available,
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanBmpBase64(String input) {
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

/// Decodes Base64 BMP bytes, accepting whitespace and data URLs.
Uint8List decodeBmpBase64(String input) {
  if (input.length > bmpMaxBase64Characters) {
    throw ArgumentError(
      'BMP Base64 input must be at most $bmpMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanBmpBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('BMP Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 BMP data and inspects headers, palette, and pixels.
BmpInfo inspectBmpBase64(String input) {
  return parseBmpBytes(decodeBmpBase64(input));
}

class BmpInspectorScreen extends StatefulWidget {
  const BmpInspectorScreen({super.key});

  @override
  State<BmpInspectorScreen> createState() => _BmpInspectorScreenState();
}

class _BmpInspectorScreenState extends State<BmpInspectorScreen> {
  static const String _sampleBase64 =
      'Qk1aAAAAAAAAADYAAAAoAAAABAAAAAMAAAABABgAAAAAACQAAAATCwAAEwsAAAAAAAAAAAAAAAAAPAAoeABQtAB4AFAePFBGeFButFCWAKA8PKBkeKCMtKC0';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    BmpInfo? info;
    var error = '';
    try {
      info = inspectBmpBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var details = '';
    if (info != null) {
      summary =
          '${info.dimensionsText} · ${info.bitCount}-bit · ${info.orientationText} · '
          '${info.compressionName}\n'
          'DIB header: ${info.dibHeaderName} (${info.dibHeaderSize} B) · '
          'Planes: ${info.planes} · Palette: ${info.paletteColors} color(s) '
          '(${info.paletteBytes} B)\n'
          'Pixel data @${info.pixelDataOffset} · '
          'File: ${info.fileSize} bytes'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      final lines = <String>[
        'Header: ${info.dibHeaderName} (${info.dibHeaderSize} B) · '
            'width ${info.width} · height ${info.height} · '
            'raw height ${info.rawHeight} · ${info.orientationText}',
        'Format: ${info.bitCount} bpp · planes ${info.planes} · '
            'compression ${info.compressionName} (${info.compression}) · '
            'image size ${info.imageSize} B',
        'Layout: row stride ${info.rowStride} B · expected pixels '
            '${info.expectedPixelBytes == null ? 'n/a (compressed)' : '${info.expectedPixelBytes} B'} · '
            'available ${info.pixelBytesAvailable} B',
        'Palette: ${info.paletteColors} entry(ies) × ${info.paletteEntrySize} B '
            '= ${info.paletteBytes} B · colors used ${info.colorsUsed} · '
            'important ${info.colorsImportant}',
      ];
      if (info.hasMasks || info.compressionName == 'BI_BITFIELDS') {
        lines.add('Masks: ${info.maskSummary}');
      }
      if (info.xPixelsPerMeter != 0 || info.yPixelsPerMeter != 0) {
        lines.add(
          'Resolution: ${info.xPixelsPerMeter} × ${info.yPixelsPerMeter} pixels/m',
        );
      }
      if (info.colorSpaceName != null) {
        lines.add('Color space: ${info.colorSpaceName}');
      }
      if (info.reserved1 != 0 || info.reserved2 != 0) {
        lines.add('Reserved fields: ${info.reserved1} / ${info.reserved2}');
      }
      details = lines.join('\n');
    }
    final report = '$summary\n\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('BMP Image Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect Windows BMP/DIB files from Base64: headers, dimensions, '
            'orientation, bit depth, compression, palette, bit masks, row '
            'stride, and pixel data layout.',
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
              labelText: 'BMP Base64',
              helperText: 'Base64 of a .bmp file (max 1 MB).',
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
                            'BMP summary',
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
                      'Bitmap layout',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      details,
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
