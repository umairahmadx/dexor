import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int icoMaxInputBytes = 500000;
const int icoMaxBase64Characters = 1000000;
const int _icoMaxImages = 1024;

const Map<int, String> _icoPngColorTypes = {
  0: 'Grayscale',
  2: 'RGB',
  3: 'Indexed',
  4: 'Grayscale+Alpha',
  6: 'RGBA',
};

const Map<int, String> _icoDibCompressions = {
  0: 'BI_RGB',
  1: 'BI_RLE8',
  2: 'BI_RLE4',
  3: 'BI_BITFIELDS',
  4: 'BI_JPEG',
  5: 'BI_PNG',
  6: 'BI_ALPHABITFIELDS',
};

int _icoU16(List<int> bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8);

int _icoU32(List<int> bytes, int offset) =>
    bytes[offset] |
    (bytes[offset + 1] << 8) |
    (bytes[offset + 2] << 16) |
    (bytes[offset + 3] << 24);

int _icoI32(List<int> bytes, int offset) {
  final value = _icoU32(bytes, offset);
  return value >= 0x80000000 ? value - 0x100000000 : value;
}

int _icoU32BE(List<int> bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

bool _icoPngSignature(List<int> bytes, int offset) {
  const signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (offset + signature.length > bytes.length) return false;
  for (var index = 0; index < signature.length; index++) {
    if (bytes[offset + index] != signature[index]) return false;
  }
  return true;
}

class IcoImageEntry {
  const IcoImageEntry({
    required this.index,
    required this.width,
    required this.height,
    required this.colorCount,
    required this.directoryField1,
    required this.directoryField2,
    required this.bytesInRes,
    required this.imageOffset,
    required this.isCursor,
    required this.format,
    required this.bitCount,
    required this.planes,
    required this.pngBitDepth,
    required this.pngColorType,
    required this.pngInterlace,
    required this.dibHeaderSize,
    required this.dibCompression,
    required this.dibSizeImage,
    required this.paletteColors,
    required this.pixelDataOffset,
    required this.expectedPixelSize,
    required this.warnings,
  });

  final int index;
  final int width;
  final int height;
  final int colorCount;
  final int directoryField1;
  final int directoryField2;
  final int bytesInRes;
  final int imageOffset;
  final bool isCursor;
  final String format;
  final int? bitCount;
  final int? planes;
  final int? pngBitDepth;
  final int? pngColorType;
  final int? pngInterlace;
  final int? dibHeaderSize;
  final int? dibCompression;
  final int? dibSizeImage;
  final int? paletteColors;
  final int? pixelDataOffset;
  final int? expectedPixelSize;
  final List<String> warnings;

  int? get hotspotX => isCursor ? directoryField1 : null;
  int? get hotspotY => isCursor ? directoryField2 : null;
  String? get pngColorTypeName => pngColorType == null
      ? null
      : _icoPngColorTypes[pngColorType] ?? 'Color type $pngColorType';
  String? get dibCompressionName => dibCompression == null
      ? null
      : _icoDibCompressions[dibCompression] ?? 'Compression $dibCompression';
  int get pixelArea => width * height;
}

class IcoInfo {
  const IcoInfo({
    required this.fileSize,
    required this.type,
    required this.imageCount,
    required this.images,
    required this.warnings,
  });

  final int fileSize;
  final int type;
  final int imageCount;
  final List<IcoImageEntry> images;
  final List<String> warnings;

  bool get isCursor => type == 2;
  String get typeName => isCursor ? 'Cursor (CUR)' : 'Icon (ICO)';

  IcoImageEntry? get largestImage {
    if (images.isEmpty) return null;
    var best = images.first;
    for (final image in images.skip(1)) {
      if (image.pixelArea > best.pixelArea) best = image;
    }
    return best;
  }
}

void _validateIcoBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('ICO input is empty.');
  }
  if (bytes.length < 6) {
    throw const FormatException('ICO input is too short for its header.');
  }
  if (bytes.length > icoMaxInputBytes) {
    throw ArgumentError('ICO input must be at most $icoMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('ICO bytes must be between 0 and 255.');
    }
  }
}

IcoImageEntry _parseIcoImage(
  List<int> bytes,
  int index, {
  required int width,
  required int height,
  required int colorCount,
  required int directoryField1,
  required int directoryField2,
  required int bytesInRes,
  required int imageOffset,
  required bool isCursor,
  required List<String> warnings,
}) {
  final image = bytes.sublist(imageOffset, imageOffset + bytesInRes);
  if (_icoPngSignature(image, 0)) {
    if (image.length < 33) {
      throw FormatException('ICO image #$index has a truncated PNG header.');
    }
    final chunkLength = _icoU32BE(image, 8);
    final chunkType = String.fromCharCodes(image.sublist(12, 16));
    if (chunkLength != 13 || chunkType != 'IHDR') {
      throw FormatException(
        'ICO image #$index has a malformed PNG IHDR chunk.',
      );
    }
    final pngWidth = _icoU32BE(image, 16);
    final pngHeight = _icoU32BE(image, 20);
    final bitDepth = image[24];
    final colorType = image[25];
    final interlace = image[28];
    if (pngWidth == 0 || pngHeight == 0) {
      throw FormatException('ICO image #$index has zero PNG dimensions.');
    }
    final channels = switch (colorType) {
      0 => 1,
      2 => 3,
      3 => 1,
      4 => 2,
      6 => 4,
      _ => 0,
    };
    if (channels == 0) {
      warnings.add('Image #$index uses unknown PNG color type $colorType.');
    }
    final computedBitCount = channels == 0 ? bitDepth : bitDepth * channels;
    if (width != pngWidth || height != pngHeight) {
      warnings.add(
        'Image #$index directory size ${width}x$height differs from PNG '
        '${pngWidth}x$pngHeight.',
      );
    }
    return IcoImageEntry(
      index: index,
      width: width,
      height: height,
      colorCount: colorCount,
      directoryField1: directoryField1,
      directoryField2: directoryField2,
      bytesInRes: bytesInRes,
      imageOffset: imageOffset,
      isCursor: isCursor,
      format: 'PNG',
      bitCount: computedBitCount,
      planes: null,
      pngBitDepth: bitDepth,
      pngColorType: colorType,
      pngInterlace: interlace,
      dibHeaderSize: null,
      dibCompression: null,
      dibSizeImage: null,
      paletteColors: null,
      pixelDataOffset: null,
      expectedPixelSize: null,
      warnings: const [],
    );
  }
  if (image.length < 4) {
    throw FormatException('ICO image #$index has a truncated DIB header.');
  }
  final headerSize = _icoU32(image, 0);
  if (headerSize != 12 && headerSize < 40) {
    throw FormatException(
      'ICO image #$index uses unsupported DIB header size $headerSize.',
    );
  }
  if (headerSize > image.length) {
    throw FormatException('ICO image #$index DIB header exceeds image size.');
  }
  int dibWidth;
  int rawHeight;
  int dibPlanes;
  int dibBitCount;
  int compression = 0;
  int sizeImage = 0;
  int colorsUsed = 0;
  int paletteEntrySize;
  if (headerSize == 12) {
    dibWidth = _icoU16(image, 4);
    rawHeight = _icoU16(image, 6);
    dibPlanes = _icoU16(image, 8);
    dibBitCount = _icoU16(image, 10);
    paletteEntrySize = 3;
  } else {
    dibWidth = _icoI32(image, 4).abs();
    rawHeight = _icoI32(image, 8);
    dibPlanes = _icoU16(image, 12);
    dibBitCount = _icoU16(image, 14);
    compression = _icoU32(image, 16);
    sizeImage = _icoU32(image, 20);
    colorsUsed = _icoU32(image, 32);
    paletteEntrySize = 4;
  }
  final absHeight = rawHeight.abs();
  final dibHeight = absHeight.isEven && absHeight > 0
      ? absHeight ~/ 2
      : absHeight;
  if (dibWidth == 0 || dibHeight == 0) {
    throw FormatException('ICO image #$index has zero DIB dimensions.');
  }
  if (dibBitCount != 1 &&
      dibBitCount != 4 &&
      dibBitCount != 8 &&
      dibBitCount != 16 &&
      dibBitCount != 24 &&
      dibBitCount != 32) {
    throw FormatException(
      'ICO image #$index uses invalid bit count $dibBitCount.',
    );
  }
  var paletteColors = 0;
  if (dibBitCount <= 8) {
    paletteColors = colorsUsed != 0 ? colorsUsed : 1 << dibBitCount;
  } else if (colorsUsed != 0) {
    paletteColors = colorsUsed;
  }
  if (paletteColors < 0 || paletteColors > 256) {
    throw FormatException('ICO image #$index has an invalid palette size.');
  }
  final pixelDataOffset = headerSize + paletteColors * paletteEntrySize;
  final xorStride = ((dibWidth * dibBitCount + 31) ~/ 32) * 4;
  final xorSize = xorStride * dibHeight;
  final maskStride = ((dibWidth + 31) ~/ 32) * 4;
  final maskSize = maskStride * dibHeight;
  final expectedPixelSize = pixelDataOffset + xorSize + maskSize;
  final imageWarnings = <String>[];
  if (expectedPixelSize > image.length) {
    imageWarnings.add(
      'Image #$index DIB pixels need $expectedPixelSize bytes but only '
      '${image.length} are present.',
    );
  }
  if (width != dibWidth || height != dibHeight) {
    imageWarnings.add(
      'Image #$index directory size ${width}x$height differs from DIB '
      '${dibWidth}x$dibHeight.',
    );
  }
  warnings.addAll(imageWarnings);
  return IcoImageEntry(
    index: index,
    width: width,
    height: height,
    colorCount: colorCount,
    directoryField1: directoryField1,
    directoryField2: directoryField2,
    bytesInRes: bytesInRes,
    imageOffset: imageOffset,
    isCursor: isCursor,
    format: 'DIB',
    bitCount: dibBitCount,
    planes: dibPlanes,
    pngBitDepth: null,
    pngColorType: null,
    pngInterlace: null,
    dibHeaderSize: headerSize,
    dibCompression: compression,
    dibSizeImage: sizeImage,
    paletteColors: paletteColors,
    pixelDataOffset: pixelDataOffset,
    expectedPixelSize: expectedPixelSize,
    warnings: List<String>.unmodifiable(imageWarnings),
  );
}

/// Parses ICO and CUR icon containers, including embedded PNG and DIB images.
IcoInfo parseIcoBytes(List<int> input) {
  _validateIcoBytes(input);
  final bytes = Uint8List.fromList(input);
  final reserved = _icoU16(bytes, 0);
  if (reserved != 0) {
    throw const FormatException('ICO reserved header field must be zero.');
  }
  final type = _icoU16(bytes, 2);
  if (type != 1 && type != 2) {
    throw FormatException(
      'Unsupported icon type $type; expected 1 (ICO) or 2 (CUR).',
    );
  }
  final imageCount = _icoU16(bytes, 4);
  if (imageCount == 0) {
    throw const FormatException('ICO directory contains no images.');
  }
  if (imageCount > _icoMaxImages) {
    throw const FormatException('ICO directory contains too many images.');
  }
  final directoryEnd = 6 + imageCount * 16;
  if (directoryEnd > bytes.length) {
    throw const FormatException('ICO directory exceeds file length.');
  }
  final isCursor = type == 2;
  final warnings = <String>[];
  final images = <IcoImageEntry>[];
  for (var index = 0; index < imageCount; index++) {
    final base = 6 + index * 16;
    final widthByte = bytes[base];
    final heightByte = bytes[base + 1];
    final colorCount = bytes[base + 2];
    final entryReserved = bytes[base + 3];
    if (entryReserved != 0) {
      warnings.add(
        'Directory entry #${index + 1} reserved byte is $entryReserved.',
      );
    }
    final width = widthByte == 0 ? 256 : widthByte;
    final height = heightByte == 0 ? 256 : heightByte;
    final field1 = _icoU16(bytes, base + 4);
    final field2 = _icoU16(bytes, base + 6);
    final bytesInRes = _icoU32(bytes, base + 8);
    final imageOffset = _icoU32(bytes, base + 12);
    if (bytesInRes == 0) {
      throw FormatException('ICO image #${index + 1} has zero size.');
    }
    final imageEnd = imageOffset + bytesInRes;
    if (imageOffset > bytes.length ||
        bytesInRes > bytes.length - imageOffset ||
        imageEnd > bytes.length) {
      throw FormatException(
        'ICO image #${index + 1} data exceeds file length.',
      );
    }
    if (imageOffset < directoryEnd) {
      warnings.add('Image #${index + 1} data overlaps the icon directory.');
    }
    images.add(
      _parseIcoImage(
        bytes,
        index + 1,
        width: width,
        height: height,
        colorCount: colorCount,
        directoryField1: field1,
        directoryField2: field2,
        bytesInRes: bytesInRes,
        imageOffset: imageOffset,
        isCursor: isCursor,
        warnings: warnings,
      ),
    );
  }
  return IcoInfo(
    fileSize: bytes.length,
    type: type,
    imageCount: imageCount,
    images: List<IcoImageEntry>.unmodifiable(images),
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanIcoBase64(String input) {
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

/// Decodes Base64 ICO/CUR bytes, accepting whitespace and data URLs.
Uint8List decodeIcoBase64(String input) {
  if (input.length > icoMaxBase64Characters) {
    throw ArgumentError(
      'ICO Base64 input must be at most $icoMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanIcoBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('ICO Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 icon data and inspects its image directory.
IcoInfo inspectIcoBase64(String input) {
  return parseIcoBytes(decodeIcoBase64(input));
}

class IcoInspectorScreen extends StatefulWidget {
  const IcoInspectorScreen({super.key});

  @override
  State<IcoInspectorScreen> createState() => _IcoInspectorScreenState();
}

class _IcoInspectorScreenState extends State<IcoInspectorScreen> {
  static const String _sampleBase64 =
      'AAABAAIAEBAAAAEAIAC0AQAAJgAAAAgIAAABACAASAEAANoBAACJUE5HDQoaCgAAAA1JSERSAAAAEAAAABAIBgAAAB/z/2EAAAF7SURBVHjaFdAxkQUhFEXBkfAljAQkIAEJSEACEpCABCQQbogEJOBgtgm6Tt2Eot7zPH/f70nfSyDaSTOFajftDKa9dHN4nl/6fryE398XNZEpdtVGZ9hTF5tjP8/rAd737wsaSWS7aKXR7aGTxbbPe38QPBD+vlcDkWRnLVSa3XUwWfbWE+4D0Q2iHxCIdtJModpNO4NpL92ceB9IfsBLSG6giUyxqzY6w5662Jx0b5A9wJvdQCOJbBetNLo9dLLY9sn3B8UDxQ00EEl21kKl2V0Hk2VvPeU+UN2g+gGBaCfNFKrdtDOY9tLNqfeB5ge8hOYGmsgUu2qjM+ypi81p9wbdA7zdDTSSyHbRSqPbQyeLbZ9+fzA8MNxAA5FkZy1Umt11MFn21jPuA9MNph8QiHbSTKHaTTuDaS/dnHkfWH7AS1huoIlMsas2OsOeuticdW+wPcC73UAjiWwXrTS6PXSy2PbZ9wfHA8cNNBBJdtZCpdldB5Nlbz38A8UgXR9AetUZAAAAAElFTkSuQmCCKAAAAAgAAAAQAAAAAQAgAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAAAAADgoP8g4KD/QOCg/2DgoP+A4KD/oOCg/8DgoP/g4KD/AMCg/yDAoP9AwKD/YMCg/4DAoP+gwKD/wMCg/+DAoP8AoKD/IKCg/0CgoP9goKD/gKCg/6CgoP/AoKD/4KCg/wCAoP8ggKD/QICg/2CAoP+AgKD/oICg/8CAoP/ggKD/AGCg/yBgoP9AYKD/YGCg/4BgoP+gYKD/wGCg/+BgoP8AQKD/IECg/0BAoP9gQKD/gECg/6BAoP/AQKD/4ECg/wAgoP8gIKD/QCCg/2AgoP+AIKD/oCCg/8AgoP/gIKD/AACg/yAAoP9AAKD/YACg/4AAoP+gAKD/wACg/+AAoP8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA==';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    IcoInfo? info;
    var error = '';
    try {
      info = inspectIcoBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var imageLines = '';
    if (info != null) {
      final largest = info.largestImage;
      summary =
          '${info.typeName} · ${info.imageCount} image(s) · '
          'File: ${info.fileSize} bytes\n'
          'Largest: ${largest == null ? 'none' : '#${largest.index} '
                    '${largest.width}x${largest.height} · '
                    '${largest.bitCount ?? '?'} bpp · ${largest.format}'}'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      imageLines = info.images
          .map((image) {
            final parts = <String>[
              '#${image.index} ${image.width}x${image.height}',
              image.format,
              '${image.bitCount ?? '?'} bpp',
              '${image.bytesInRes} B @${image.imageOffset}',
            ];
            if (image.isCursor) {
              parts.add('hotspot (${image.hotspotX}, ${image.hotspotY})');
            } else if (image.directoryField1 != 0 ||
                image.directoryField2 != 0) {
              parts.add(
                'dir fields ${image.directoryField1}/${image.directoryField2}',
              );
            }
            if (image.format == 'PNG') {
              parts.add(
                'bit depth ${image.pngBitDepth}, '
                '${image.pngColorTypeName}'
                '${image.pngInterlace == 1 ? ', interlaced' : ''}',
              );
            } else {
              parts.add(
                'DIB header ${image.dibHeaderSize} B · '
                '${image.dibCompressionName} · '
                'planes ${image.planes} · '
                'palette ${image.paletteColors} · '
                'pixels @${image.pixelDataOffset} '
                '(expected ${image.expectedPixelSize} B)',
              );
              if (image.dibSizeImage != null && image.dibSizeImage != 0) {
                parts.add('sizeImage ${image.dibSizeImage} B');
              }
            }
            return parts.join(' · ');
          })
          .join('\n');
    }
    final report = '$summary\n$imageLines';
    return Scaffold(
      appBar: AppBar(title: const Text('ICO / CUR Icon Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect Windows ICO and CUR files from Base64: directory entries, '
            'dimensions, cursor hotspots, embedded PNG headers, and DIB '
            'headers, palettes, and pixel layout.',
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
              labelText: 'ICO / CUR Base64',
              helperText: 'Base64 of a .ico or .cur file (max 500 KB).',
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
                            'Icon summary',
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
                      'Images (${info.images.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      imageLines,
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
