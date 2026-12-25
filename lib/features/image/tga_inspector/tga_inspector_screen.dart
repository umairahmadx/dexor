import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int tgaMaxInputBytes = 2000000;
const int tgaMaxBase64Characters = 4000000;
const int _tgaMaxPixels = 100000000;
const int _tgaExtensionSize = 495;
const String _tgaFooterSignature = 'TRUEVISION-XFILE';

const Map<int, String> _tgaTypeNames = {
  1: 'Uncompressed color-mapped',
  2: 'Uncompressed true-color',
  3: 'Uncompressed grayscale',
  9: 'RLE color-mapped',
  10: 'RLE true-color',
  11: 'RLE grayscale',
};

const Map<int, String> _tgaAlphaTypeNames = {
  0: 'No alpha',
  1: 'Undefined alpha, ignore',
  2: 'Undefined alpha, retain',
  3: 'Useful alpha channel',
  4: 'Premultiplied alpha',
};

class TgaExtensionInfo {
  const TgaExtensionInfo({
    required this.size,
    required this.authorName,
    required this.authorComments,
    required this.jobName,
    required this.softwareId,
    required this.softwareVersion,
    required this.dateTimeText,
    required this.jobTimeText,
    required this.attributesType,
    required this.pixelAspectWidth,
    required this.pixelAspectHeight,
    required this.gammaNumerator,
    required this.gammaDenominator,
  });

  final int size;
  final String authorName;
  final String authorComments;
  final String jobName;
  final String softwareId;
  final String? softwareVersion;
  final String? dateTimeText;
  final String? jobTimeText;
  final int attributesType;
  final int pixelAspectWidth;
  final int pixelAspectHeight;
  final int gammaNumerator;
  final int gammaDenominator;

  String get attributesTypeName =>
      _tgaAlphaTypeNames[attributesType] ?? 'Type $attributesType';
}

class TgaInfo {
  const TgaInfo({
    required this.fileSize,
    required this.idLength,
    required this.idText,
    required this.colorMapType,
    required this.colorMapOrigin,
    required this.colorMapLength,
    required this.colorMapDepth,
    required this.colorMapOffset,
    required this.colorMapBytes,
    required this.imageType,
    required this.xOrigin,
    required this.yOrigin,
    required this.width,
    required this.height,
    required this.pixelDepth,
    required this.imageDescriptor,
    required this.pixelDataOffset,
    required this.imageDataBytes,
    required this.bytesPerPixel,
    required this.expectedPixels,
    required this.pixelsDecoded,
    required this.rlePackets,
    required this.rawPackets,
    required this.footerPresent,
    required this.extensionOffset,
    required this.developerDirectoryOffset,
    required this.extension,
    required this.warnings,
  });

  final int fileSize;
  final int idLength;
  final String idText;
  final int colorMapType;
  final int colorMapOrigin;
  final int colorMapLength;
  final int colorMapDepth;
  final int colorMapOffset;
  final int colorMapBytes;
  final int imageType;
  final int xOrigin;
  final int yOrigin;
  final int width;
  final int height;
  final int pixelDepth;
  final int imageDescriptor;
  final int pixelDataOffset;
  final int imageDataBytes;
  final int bytesPerPixel;
  final int expectedPixels;
  final int pixelsDecoded;
  final int rlePackets;
  final int rawPackets;
  final bool footerPresent;
  final int extensionOffset;
  final int developerDirectoryOffset;
  final TgaExtensionInfo? extension;
  final List<String> warnings;

  bool get colorMapPresent => colorMapType == 1;
  bool get topOrigin => (imageDescriptor & 0x20) != 0;
  bool get rightOrigin => (imageDescriptor & 0x10) != 0;
  int get alphaBits => imageDescriptor & 0x0F;
  String get imageTypeName => _tgaTypeNames[imageType] ?? 'Type $imageType';
  String get originText =>
      '${topOrigin ? 'top' : 'bottom'}-${rightOrigin ? 'right' : 'left'}';
}

int _tgaU16Le(List<int> bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8);

String _tgaFixedString(List<int> bytes, int offset, int length) {
  var end = offset;
  while (end < offset + length && end < bytes.length && bytes[end] != 0) {
    end++;
  }
  return latin1.decode(bytes.sublist(offset, end));
}

String? _tgaDateTimeText(List<int> bytes, int offset) {
  final month = _tgaU16Le(bytes, offset);
  final day = _tgaU16Le(bytes, offset + 2);
  final year = _tgaU16Le(bytes, offset + 4);
  final hour = _tgaU16Le(bytes, offset + 6);
  final minute = _tgaU16Le(bytes, offset + 8);
  final second = _tgaU16Le(bytes, offset + 10);
  if (month == 0 &&
      day == 0 &&
      year == 0 &&
      hour == 0 &&
      minute == 0 &&
      second == 0) {
    return null;
  }
  String two(int value) => value.toString().padLeft(2, '0');
  return '${year.toString().padLeft(4, '0')}-${two(month)}-${two(day)} '
      '${two(hour)}:${two(minute)}:${two(second)}';
}

String? _tgaJobTimeText(List<int> bytes, int offset) {
  final hour = _tgaU16Le(bytes, offset);
  final minute = _tgaU16Le(bytes, offset + 2);
  final second = _tgaU16Le(bytes, offset + 4);
  if (hour == 0 && minute == 0 && second == 0) return null;
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(hour)}:${two(minute)}:${two(second)}';
}

TgaExtensionInfo _tgaParseExtension(
  List<int> bytes,
  int offset,
  int footerStart,
) {
  if (offset < 18 || offset + 2 > footerStart) {
    throw const FormatException('TGA extension area offset is out of bounds.');
  }
  final size = _tgaU16Le(bytes, offset);
  if (size < _tgaExtensionSize) {
    throw FormatException(
      'TGA extension area size $size is smaller than $_tgaExtensionSize bytes.',
    );
  }
  if (offset + _tgaExtensionSize > footerStart) {
    throw const FormatException('TGA extension area is truncated.');
  }
  final versionNumber = _tgaU16Le(bytes, offset + 467);
  final versionLetter = bytes[offset + 469];
  String? softwareVersion;
  if (versionNumber != 0 || versionLetter != 0) {
    final letter = versionLetter >= 32 && versionLetter <= 126
        ? String.fromCharCode(versionLetter)
        : '';
    softwareVersion = '$versionNumber$letter';
  }
  return TgaExtensionInfo(
    size: size,
    authorName: _tgaFixedString(bytes, offset + 2, 41),
    authorComments: _tgaFixedString(bytes, offset + 43, 324),
    jobName: _tgaFixedString(bytes, offset + 379, 41),
    softwareId: _tgaFixedString(bytes, offset + 426, 41),
    softwareVersion: softwareVersion,
    dateTimeText: _tgaDateTimeText(bytes, offset + 367),
    jobTimeText: _tgaJobTimeText(bytes, offset + 420),
    attributesType: bytes[offset + 494],
    pixelAspectWidth: _tgaU16Le(bytes, offset + 474),
    pixelAspectHeight: _tgaU16Le(bytes, offset + 476),
    gammaNumerator: _tgaU16Le(bytes, offset + 478),
    gammaDenominator: _tgaU16Le(bytes, offset + 480),
  );
}

/// Parses a Truevision TGA / TARGA image file.
TgaInfo parseTgaBytes(List<int> input) {
  if (input.isEmpty) {
    throw const FormatException('TGA input is empty.');
  }
  if (input.length < 18) {
    throw const FormatException(
      'TGA input is too short for its 18-byte header.',
    );
  }
  if (input.length > tgaMaxInputBytes) {
    throw ArgumentError('TGA input must be at most $tgaMaxInputBytes bytes.');
  }
  for (final byte in input) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('TGA bytes must be between 0 and 255.');
    }
  }
  final bytes = Uint8List.fromList(input);
  final idLength = bytes[0];
  final colorMapType = bytes[1];
  final imageType = bytes[2];
  final colorMapOrigin = _tgaU16Le(bytes, 3);
  final colorMapLength = _tgaU16Le(bytes, 5);
  final colorMapDepth = bytes[7];
  final xOrigin = _tgaU16Le(bytes, 8);
  final yOrigin = _tgaU16Le(bytes, 10);
  final width = _tgaU16Le(bytes, 12);
  final height = _tgaU16Le(bytes, 14);
  final pixelDepth = bytes[16];
  final imageDescriptor = bytes[17];
  if (!_tgaTypeNames.containsKey(imageType)) {
    throw FormatException('Unsupported TGA image type $imageType.');
  }
  if (width == 0 || height == 0) {
    throw FormatException(
      'TGA dimensions must be non-zero ($width x $height).',
    );
  }
  final totalPixels = width * height;
  if (totalPixels > _tgaMaxPixels) {
    throw FormatException(
      'TGA dimensions $width x $height exceed the inspection limit of '
      '$_tgaMaxPixels pixels.',
    );
  }
  if (colorMapType != 0 && colorMapType != 1) {
    throw FormatException('Unsupported TGA color map type $colorMapType.');
  }
  if (colorMapType == 1) {
    if (colorMapLength == 0) {
      throw const FormatException('TGA color map is present but empty.');
    }
    if (!const {8, 15, 16, 24, 32}.contains(colorMapDepth)) {
      throw FormatException('Unsupported TGA color map depth $colorMapDepth.');
    }
  }
  final colorMapped = imageType == 1 || imageType == 9;
  final trueColor = imageType == 2 || imageType == 10;
  final grayscale = imageType == 3 || imageType == 11;
  if (colorMapped) {
    if (colorMapType != 1 || colorMapLength == 0) {
      throw const FormatException('Color-mapped TGA requires a color map.');
    }
    if (pixelDepth != 8 && pixelDepth != 16) {
      throw FormatException(
        'Color-mapped TGA pixel depth $pixelDepth is unsupported.',
      );
    }
  } else if (trueColor) {
    if (!const {15, 16, 24, 32}.contains(pixelDepth)) {
      throw FormatException(
        'True-color TGA pixel depth $pixelDepth is unsupported.',
      );
    }
  } else if (grayscale) {
    if (pixelDepth != 8 && pixelDepth != 16) {
      throw FormatException(
        'Grayscale TGA pixel depth $pixelDepth is unsupported.',
      );
    }
  }
  final warnings = <String>[];
  if ((imageDescriptor & 0xC0) != 0) {
    warnings.add(
      'TGA descriptor has reserved bits set (0x${imageDescriptor.toRadixString(16).padLeft(2, '0')}).',
    );
  }
  var footerPresent = false;
  var extensionOffset = 0;
  var developerDirectoryOffset = 0;
  TgaExtensionInfo? extension;
  var footerStart = bytes.length;
  if (bytes.length >= 26) {
    final candidate = bytes.length - 26;
    final signature = latin1.decode(
      bytes.sublist(candidate + 8, candidate + 24),
    );
    if (signature == _tgaFooterSignature &&
        bytes[candidate + 24] == 0x2E &&
        bytes[candidate + 25] == 0) {
      footerPresent = true;
      footerStart = candidate;
      extensionOffset =
          _tgaU16Le(bytes, candidate) | (_tgaU16Le(bytes, candidate + 2) << 16);
      developerDirectoryOffset =
          _tgaU16Le(bytes, candidate + 4) |
          (_tgaU16Le(bytes, candidate + 6) << 16);
      if (extensionOffset != 0) {
        extension = _tgaParseExtension(bytes, extensionOffset, footerStart);
      }
      if (developerDirectoryOffset != 0 &&
          (developerDirectoryOffset < 18 ||
              developerDirectoryOffset >= footerStart)) {
        throw const FormatException(
          'TGA developer directory offset is out of bounds.',
        );
      }
    }
  }
  final limit = footerPresent ? footerStart : bytes.length;
  final colorMapBytesPerEntry = colorMapType == 1
      ? (colorMapDepth + 7) ~/ 8
      : 0;
  final colorMapBytes = colorMapType == 1
      ? colorMapLength * colorMapBytesPerEntry
      : 0;
  final colorMapOffset = 18 + idLength;
  final pixelDataOffset = colorMapOffset + colorMapBytes;
  if (pixelDataOffset > limit) {
    throw const FormatException(
      'TGA header, ID field, and color map exceed the image data area.',
    );
  }
  final idText = idLength == 0
      ? ''
      : latin1.decode(bytes.sublist(18, 18 + idLength));
  final bytesPerPixel = (pixelDepth + 7) ~/ 8;
  var imageDataBytes = 0;
  var pixelsDecoded = 0;
  var rlePackets = 0;
  var rawPackets = 0;
  final isRle = imageType == 9 || imageType == 10 || imageType == 11;
  if (!isRle) {
    final expectedBytes = totalPixels * bytesPerPixel;
    if (pixelDataOffset + expectedBytes > limit) {
      throw const FormatException('TGA pixel data is truncated.');
    }
    imageDataBytes = expectedBytes;
    pixelsDecoded = totalPixels;
    final trailingStart = pixelDataOffset + imageDataBytes;
    if (!footerPresent && trailingStart < bytes.length) {
      warnings.add(
        '${bytes.length - trailingStart} trailing byte(s) after TGA image data.',
      );
    } else if (footerPresent &&
        extensionOffset == 0 &&
        developerDirectoryOffset == 0 &&
        trailingStart < footerStart) {
      warnings.add(
        '${footerStart - trailingStart} trailing byte(s) before TGA footer.',
      );
    }
  } else {
    var offset = pixelDataOffset;
    while (pixelsDecoded < totalPixels) {
      if (offset >= limit) {
        throw FormatException(
          'TGA RLE data ended after $pixelsDecoded of $totalPixels pixels.',
        );
      }
      final packetHeader = bytes[offset++];
      final count = (packetHeader & 0x7F) + 1;
      if (pixelsDecoded + count > totalPixels) {
        throw const FormatException(
          'TGA RLE packet exceeds the image pixel count.',
        );
      }
      if ((packetHeader & 0x80) != 0) {
        if (offset + bytesPerPixel > limit) {
          throw const FormatException('TGA RLE packet is truncated.');
        }
        offset += bytesPerPixel;
        rlePackets++;
      } else {
        final rawBytes = count * bytesPerPixel;
        if (offset + rawBytes > limit) {
          throw const FormatException('TGA raw RLE packet is truncated.');
        }
        offset += rawBytes;
        rawPackets++;
      }
      pixelsDecoded += count;
    }
    imageDataBytes = offset - pixelDataOffset;
    if (!footerPresent && offset < bytes.length) {
      warnings.add(
        '${bytes.length - offset} trailing byte(s) after TGA image data.',
      );
    } else if (footerPresent &&
        extensionOffset == 0 &&
        developerDirectoryOffset == 0 &&
        offset < footerStart) {
      warnings.add(
        '${footerStart - offset} trailing byte(s) before TGA footer.',
      );
    }
  }
  return TgaInfo(
    fileSize: bytes.length,
    idLength: idLength,
    idText: idText,
    colorMapType: colorMapType,
    colorMapOrigin: colorMapOrigin,
    colorMapLength: colorMapLength,
    colorMapDepth: colorMapDepth,
    colorMapOffset: colorMapOffset,
    colorMapBytes: colorMapBytes,
    imageType: imageType,
    xOrigin: xOrigin,
    yOrigin: yOrigin,
    width: width,
    height: height,
    pixelDepth: pixelDepth,
    imageDescriptor: imageDescriptor,
    pixelDataOffset: pixelDataOffset,
    imageDataBytes: imageDataBytes,
    bytesPerPixel: bytesPerPixel,
    expectedPixels: totalPixels,
    pixelsDecoded: pixelsDecoded,
    rlePackets: rlePackets,
    rawPackets: rawPackets,
    footerPresent: footerPresent,
    extensionOffset: extensionOffset,
    developerDirectoryOffset: developerDirectoryOffset,
    extension: extension,
    warnings: List<String>.unmodifiable(warnings),
  );
}

/// Decodes Base64 TGA data and inspects its header and pixel stream.
TgaInfo inspectTgaBase64(String input) {
  return parseTgaBytes(decodeTgaBase64(input));
}

String _cleanTgaBase64(String input) {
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

/// Decodes Base64 TGA bytes, accepting whitespace and data URLs.
Uint8List decodeTgaBase64(String input) {
  if (input.length > tgaMaxBase64Characters) {
    throw ArgumentError(
      'TGA Base64 input must be at most $tgaMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanTgaBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('TGA Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

class TgaInspectorScreen extends StatefulWidget {
  const TgaInspectorScreen({super.key});

  @override
  State<TgaInspectorScreen> createState() => _TgaInspectorScreenState();
}

class _TgaInspectorScreenState extends State<TgaInspectorScreen> {
  static const String _sampleBase64 =
      'AAEJAAAEABgAAAAABAACAAgAAAAA/wAAAP8AAAD/ggECAAECgQM=';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    TgaInfo? info;
    var error = '';
    try {
      info = inspectTgaBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var details = '';
    if (info != null) {
      final extension = info.extension;
      final colorMapLine = info.colorMapPresent
          ? 'present · ${info.colorMapLength} entries · '
                '${info.colorMapDepth}-bit · origin ${info.colorMapOrigin} · '
                '${info.colorMapBytes} B @${info.colorMapOffset}'
          : 'absent';
      final footerLine = info.footerPresent
          ? 'present · extension @${info.extensionOffset}'
                '${info.developerDirectoryOffset == 0 ? '' : ' · developer dir @${info.developerDirectoryOffset}'}'
          : 'none';
      summary =
          'Truevision TGA · ${info.fileSize} bytes\n'
          'Dimensions: ${info.width} x ${info.height} '
          '(${info.expectedPixels} pixels) · ${info.pixelDepth}-bit '
          '${info.imageTypeName}\n'
          'Color map: $colorMapLine\n'
          'Origin: ${info.originText} · descriptor '
          '0x${info.imageDescriptor.toRadixString(16).padLeft(2, '0')} · '
          'alpha bits ${info.alphaBits} · ID field ${info.idLength} B'
          '${info.idText.isEmpty ? '' : ' ("${info.idText}")'}\n'
          'Image data: @${info.pixelDataOffset} · ${info.imageDataBytes} B · '
          '${info.pixelsDecoded} decoded pixels · RLE ${info.rlePackets} / '
          'raw ${info.rawPackets}\n'
          'Footer: $footerLine'
          '${extension == null ? '' : '\nExtension: author "${extension.authorName}" · job "${extension.jobName}" · software "${extension.softwareId}" ${extension.softwareVersion ?? ''} · ${extension.attributesTypeName}${extension.dateTimeText == null ? '' : ' · ${extension.dateTimeText}'}'}'
          '${info.warnings.isEmpty ? '' : '\nWarnings:\n${info.warnings.join('\n')}'}';
      details =
          'Image type: ${info.imageType} (${info.imageTypeName})\n'
          'Descriptor: 0x${info.imageDescriptor.toRadixString(16).padLeft(2, '0')} '
          '(top=${info.topOrigin}, right=${info.rightOrigin}, alpha bits ${info.alphaBits})\n'
          'X/Y origin: ${info.xOrigin}, ${info.yOrigin}\n'
          'Pixel depth: ${info.pixelDepth}-bit (${info.bytesPerPixel} B/pixel)\n'
          'ID field: ${info.idLength} B${info.idText.isEmpty ? '' : ' · "${info.idText}"'}\n'
          'Color map: type ${info.colorMapType} · origin ${info.colorMapOrigin} · '
          '${info.colorMapLength} entries · ${info.colorMapDepth}-bit · '
          '${info.colorMapBytes} B @${info.colorMapOffset}\n'
          'Pixel data: @${info.pixelDataOffset} · ${info.imageDataBytes} B · '
          'decoded ${info.pixelsDecoded}/${info.expectedPixels} pixels · '
          'RLE packets ${info.rlePackets} · raw packets ${info.rawPackets}\n'
          'Footer: ${info.footerPresent ? 'present' : 'none'} · '
          'extension offset ${info.extensionOffset} · developer offset '
          '${info.developerDirectoryOffset}'
          '${extension == null ? '' : '\nExtension size: ${extension.size} · author "${extension.authorName}" · comments "${extension.authorComments}" · job "${extension.jobName}" (${extension.jobTimeText ?? 'no time'})\nSoftware: "${extension.softwareId}" ${extension.softwareVersion ?? ''} · date ${extension.dateTimeText ?? 'none'} · ${extension.attributesTypeName} · aspect ${extension.pixelAspectWidth}:${extension.pixelAspectHeight} · gamma ${extension.gammaNumerator}/${extension.gammaDenominator}'}';
    }
    final report = '$summary\n\nTGA details\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('TGA Image Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect Truevision TGA/TARGA images from Base64: header, ID '
            'field, color map, pixel depth, origin and alpha descriptor, RLE '
            'packet stream, and TGA 2.0 footer/extension metadata.',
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
              labelText: 'TGA Base64',
              helperText: 'Base64 of a .tga image file (max 2 MB).',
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
                            'TGA summary',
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
                      'TGA details',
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
