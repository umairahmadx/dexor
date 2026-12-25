import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int tiffMaxInputBytes = 500000;
const int tiffMaxBase64Characters = 1000000;
const int _tiffMaxIfds = 100;
const int _tiffMaxTagsPerIfd = 4096;

const Map<int, int> _tiffTypeSizes = {
  1: 1,
  2: 1,
  3: 2,
  4: 4,
  5: 8,
  6: 1,
  7: 1,
  8: 2,
  9: 4,
  10: 8,
  11: 4,
  12: 8,
  13: 4,
};

const Map<int, String> _tiffTypeNames = {
  1: 'BYTE',
  2: 'ASCII',
  3: 'SHORT',
  4: 'LONG',
  5: 'RATIONAL',
  6: 'SBYTE',
  7: 'UNDEFINED',
  8: 'SSHORT',
  9: 'SLONG',
  10: 'SRATIONAL',
  11: 'FLOAT',
  12: 'DOUBLE',
  13: 'IFD',
};

const Map<int, String> _tiffTagNames = {
  254: 'NewSubfileType',
  255: 'SubfileType',
  256: 'ImageWidth',
  257: 'ImageLength',
  258: 'BitsPerSample',
  259: 'Compression',
  262: 'PhotometricInterpretation',
  263: 'Threshholding',
  264: 'CellWidth',
  265: 'CellLength',
  266: 'FillOrder',
  269: 'DocumentName',
  270: 'ImageDescription',
  271: 'Make',
  272: 'Model',
  273: 'StripOffsets',
  274: 'Orientation',
  277: 'SamplesPerPixel',
  278: 'RowsPerStrip',
  279: 'StripByteCounts',
  282: 'XResolution',
  283: 'YResolution',
  284: 'PlanarConfiguration',
  285: 'PageName',
  286: 'XPosition',
  287: 'YPosition',
  296: 'ResolutionUnit',
  297: 'PageNumber',
  301: 'TransferFunction',
  305: 'Software',
  306: 'DateTime',
  315: 'Artist',
  316: 'HostComputer',
  317: 'Predictor',
  318: 'WhitePoint',
  319: 'PrimaryChromaticities',
  320: 'ColorMap',
  322: 'TileWidth',
  323: 'TileLength',
  324: 'TileOffsets',
  325: 'TileByteCounts',
  330: 'SubIFDs',
  338: 'ExtraSamples',
  339: 'SampleFormat',
  343: 'ClipPath',
  33432: 'Copyright',
  33723: 'IPTC',
  34665: 'ExifIFD',
  34853: 'GPSIFD',
  36867: 'DateTimeOriginal',
  36868: 'DateTimeDigitized',
  40961: 'ColorSpace',
  40962: 'PixelXDimension',
  40963: 'PixelYDimension',
  700: 'XMP',
};

const Map<int, String> _tiffCompressionNames = {
  1: 'Uncompressed',
  2: 'CCITT RLE',
  3: 'Group 3 fax',
  4: 'Group 4 fax',
  5: 'LZW',
  6: 'JPEG (old)',
  7: 'JPEG',
  8: 'Deflate',
  32773: 'PackBits',
  34925: 'LZMA',
  50000: 'Zstandard',
  50001: 'WebP',
};

const Map<int, String> _tiffPhotometricNames = {
  0: 'WhiteIsZero',
  1: 'BlackIsZero',
  2: 'RGB',
  3: 'Palette',
  4: 'Transparency mask',
  5: 'CMYK',
  6: 'YCbCr',
  8: 'CIELab',
  32803: 'CFA',
  34892: 'LinearRaw',
};

class TiffTag {
  const TiffTag({
    required this.id,
    required this.name,
    required this.type,
    required this.typeName,
    required this.count,
    required this.valueOffset,
    required this.values,
    required this.rawBytes,
  });

  final int id;
  final String name;
  final int type;
  final String typeName;
  final int count;
  final int? valueOffset;
  final List<Object> values;
  final List<int> rawBytes;

  String get displayValue {
    if (type == 2) {
      return values.isEmpty ? '' : values.first.toString();
    }
    if (type == 7) {
      final parts = rawBytes.map(
        (byte) => byte.toRadixString(16).padLeft(2, '0'),
      );
      final joined = parts.take(16).join(' ');
      return rawBytes.length > 16
          ? '$joined … (${rawBytes.length} bytes)'
          : joined;
    }
    if (values.isEmpty) return '';
    final parts = values.map((value) {
      if (value is double) {
        if (value.isNaN || value.isInfinite) return value.toString();
        return value == value.roundToDouble()
            ? value.toStringAsFixed(0)
            : value.toString();
      }
      return value.toString();
    }).toList();
    if (parts.length > 12) {
      return '${parts.take(12).join(', ')}, … (${parts.length} values)';
    }
    return parts.join(', ');
  }
}

class TiffIfd {
  const TiffIfd({
    required this.index,
    required this.offset,
    required this.nextOffset,
    required this.tags,
  });

  final int index;
  final int offset;
  final int nextOffset;
  final List<TiffTag> tags;

  TiffTag? findTag(int id) {
    for (final tag in tags) {
      if (tag.id == id) return tag;
    }
    return null;
  }
}

class TiffInfo {
  const TiffInfo({
    required this.littleEndian,
    required this.firstIfdOffset,
    required this.fileSize,
    required this.ifds,
    required this.warnings,
  });

  final bool littleEndian;
  final int firstIfdOffset;
  final int fileSize;
  final List<TiffIfd> ifds;
  final List<String> warnings;

  String get byteOrderLabel =>
      littleEndian ? 'Little-endian (II)' : 'Big-endian (MM)';

  TiffIfd? get primaryIfd => ifds.isEmpty ? null : ifds.first;

  TiffTag? primaryTag(int id) => primaryIfd?.findTag(id);

  int? _primaryInt(int id) {
    final tag = primaryTag(id);
    if (tag == null || tag.values.isEmpty) return null;
    final value = tag.values.first;
    return value is num ? value.toInt() : int.tryParse(value.toString());
  }

  String? _primaryText(int id) {
    final tag = primaryTag(id);
    if (tag == null || tag.values.isEmpty) return null;
    final text = tag.values.first.toString();
    return text.isEmpty ? null : text;
  }

  int? get width => _primaryInt(256);
  int? get height => _primaryInt(257);
  int? get compression => _primaryInt(259);
  int? get photometric => _primaryInt(262);
  int? get orientation => _primaryInt(274);
  int? get samplesPerPixel => _primaryInt(277);
  int? get resolutionUnit => _primaryInt(296);

  String get compressionLabel =>
      _tiffCompressionNames[compression] ?? 'Code ${compression ?? 'unknown'}';

  String get photometricLabel =>
      _tiffPhotometricNames[photometric] ?? 'Code ${photometric ?? 'unknown'}';

  double? get xResolution {
    final tag = primaryTag(282);
    if (tag == null || tag.values.isEmpty) return null;
    final value = tag.values.first;
    return value is num ? value.toDouble() : null;
  }

  double? get yResolution {
    final tag = primaryTag(283);
    if (tag == null || tag.values.isEmpty) return null;
    final value = tag.values.first;
    return value is num ? value.toDouble() : null;
  }

  String? get imageDescription => _primaryText(270);
  String? get make => _primaryText(271);
  String? get model => _primaryText(272);
  String? get software => _primaryText(305);
  String? get dateTime => _primaryText(306);
}

void _validateTiffBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('TIFF input is empty.');
  }
  if (bytes.length < 8) {
    throw const FormatException('TIFF input is too short to contain a header.');
  }
  if (bytes.length > tiffMaxInputBytes) {
    throw ArgumentError('TIFF input must be at most $tiffMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('TIFF bytes must be between 0 and 255.');
    }
  }
}

int _tiffReadUnsigned(
  List<int> data,
  int offset,
  int length,
  bool littleEndian,
) {
  var value = 0;
  if (littleEndian) {
    for (var index = length - 1; index >= 0; index--) {
      value = (value << 8) | (data[offset + index] & 0xFF);
    }
  } else {
    for (var index = 0; index < length; index++) {
      value = (value << 8) | (data[offset + index] & 0xFF);
    }
  }
  return value;
}

int _tiffReadSigned(List<int> data, int offset, int length, bool littleEndian) {
  final value = _tiffReadUnsigned(data, offset, length, littleEndian);
  final signBit = 1 << (length * 8 - 1);
  return (value & signBit) != 0 ? value - (1 << (length * 8)) : value;
}

List<Object> _parseTiffValues(
  int type,
  int count,
  List<int> raw,
  bool littleEndian,
) {
  final values = <Object>[];
  switch (type) {
    case 1:
      for (var index = 0; index < count; index++) {
        values.add(raw[index] & 0xFF);
      }
      break;
    case 2:
      final text = utf8
          .decode(raw, allowMalformed: true)
          .split('\u0000')
          .where((part) => part.isNotEmpty)
          .join(' / ');
      values.add(text);
      break;
    case 3:
      for (var index = 0; index < count; index++) {
        values.add(_tiffReadUnsigned(raw, index * 2, 2, littleEndian));
      }
      break;
    case 4:
    case 13:
      for (var index = 0; index < count; index++) {
        values.add(_tiffReadUnsigned(raw, index * 4, 4, littleEndian));
      }
      break;
    case 5:
      for (var index = 0; index < count; index++) {
        final offset = index * 8;
        final numerator = _tiffReadUnsigned(raw, offset, 4, littleEndian);
        final denominator = _tiffReadUnsigned(raw, offset + 4, 4, littleEndian);
        if (denominator == 0) {
          throw const FormatException('TIFF RATIONAL denominator is zero.');
        }
        values.add(numerator / denominator);
      }
      break;
    case 6:
      for (var index = 0; index < count; index++) {
        final value = raw[index] & 0xFF;
        values.add(value >= 0x80 ? value - 0x100 : value);
      }
      break;
    case 7:
      for (var index = 0; index < count; index++) {
        values.add(raw[index] & 0xFF);
      }
      break;
    case 8:
      for (var index = 0; index < count; index++) {
        values.add(_tiffReadSigned(raw, index * 2, 2, littleEndian));
      }
      break;
    case 9:
      for (var index = 0; index < count; index++) {
        values.add(_tiffReadSigned(raw, index * 4, 4, littleEndian));
      }
      break;
    case 10:
      for (var index = 0; index < count; index++) {
        final offset = index * 8;
        final numerator = _tiffReadSigned(raw, offset, 4, littleEndian);
        final denominator = _tiffReadSigned(raw, offset + 4, 4, littleEndian);
        if (denominator == 0) {
          throw const FormatException('TIFF SRATIONAL denominator is zero.');
        }
        values.add(numerator / denominator);
      }
      break;
    case 11:
      final data = ByteData.sublistView(Uint8List.fromList(raw));
      for (var index = 0; index < count; index++) {
        values.add(
          data.getFloat32(index * 4, littleEndian ? Endian.little : Endian.big),
        );
      }
      break;
    case 12:
      final data = ByteData.sublistView(Uint8List.fromList(raw));
      for (var index = 0; index < count; index++) {
        values.add(
          data.getFloat64(index * 8, littleEndian ? Endian.little : Endian.big),
        );
      }
      break;
    default:
      throw FormatException('Unsupported TIFF field type $type.');
  }
  return values;
}

/// Parses classic TIFF header and IFD chains without decoding image pixels.
TiffInfo parseTiffBytes(List<int> bytes) {
  _validateTiffBytes(bytes);
  final zero = bytes[0] & 0xFF;
  final one = bytes[1] & 0xFF;
  final bool littleEndian;
  if (zero == 0x49 && one == 0x49) {
    littleEndian = true;
  } else if (zero == 0x4D && one == 0x4D) {
    littleEndian = false;
  } else {
    throw const FormatException(
      'Invalid TIFF byte order marker (expected II or MM).',
    );
  }
  final magic = _tiffReadUnsigned(bytes, 2, 2, littleEndian);
  if (magic == 43) {
    throw const FormatException('BigTIFF (magic 43) is not supported.');
  }
  if (magic != 42) {
    throw FormatException('Invalid TIFF magic number $magic (expected 42).');
  }
  final firstIfdOffset = _tiffReadUnsigned(bytes, 4, 4, littleEndian);
  if (firstIfdOffset < 8 || firstIfdOffset + 2 > bytes.length) {
    throw FormatException('Invalid TIFF first IFD offset $firstIfdOffset.');
  }
  final warnings = <String>[];
  final ifds = <TiffIfd>[];
  final visited = <int>{};
  var currentOffset = firstIfdOffset;
  while (currentOffset != 0) {
    if (ifds.length >= _tiffMaxIfds) {
      throw ArgumentError('TIFF contains more than $_tiffMaxIfds IFDs.');
    }
    if (!visited.add(currentOffset)) {
      throw FormatException(
        'TIFF IFD chain contains a cycle at offset $currentOffset.',
      );
    }
    if (currentOffset + 2 > bytes.length) {
      throw FormatException(
        'TIFF IFD at offset $currentOffset exceeds file length.',
      );
    }
    final tagCount = _tiffReadUnsigned(bytes, currentOffset, 2, littleEndian);
    if (tagCount > _tiffMaxTagsPerIfd) {
      throw FormatException(
        'TIFF IFD at offset $currentOffset has too many tags ($tagCount).',
      );
    }
    final entriesOffset = currentOffset + 2;
    final nextOffsetPosition = entriesOffset + tagCount * 12;
    if (nextOffsetPosition + 4 > bytes.length) {
      throw FormatException('Truncated TIFF IFD at offset $currentOffset.');
    }
    final tags = <TiffTag>[];
    for (var index = 0; index < tagCount; index++) {
      final entryOffset = entriesOffset + index * 12;
      final tagId = _tiffReadUnsigned(bytes, entryOffset, 2, littleEndian);
      final type = _tiffReadUnsigned(bytes, entryOffset + 2, 2, littleEndian);
      final count = _tiffReadUnsigned(bytes, entryOffset + 4, 4, littleEndian);
      final typeSize = _tiffTypeSizes[type];
      if (typeSize == null) {
        throw FormatException(
          'Unsupported TIFF field type $type for tag $tagId.',
        );
      }
      final totalBytes = typeSize * count;
      if (totalBytes < 0) {
        throw FormatException('Invalid TIFF value size for tag $tagId.');
      }
      List<int> rawBytes;
      int? valueOffset;
      if (totalBytes <= 4) {
        rawBytes = bytes.sublist(entryOffset + 8, entryOffset + 8 + totalBytes);
      } else {
        valueOffset = _tiffReadUnsigned(
          bytes,
          entryOffset + 8,
          4,
          littleEndian,
        );
        if (valueOffset < 0 ||
            valueOffset > bytes.length ||
            totalBytes > bytes.length - valueOffset) {
          throw FormatException(
            'TIFF tag $tagId value data exceeds file length.',
          );
        }
        rawBytes = bytes.sublist(valueOffset, valueOffset + totalBytes);
      }
      final values = _parseTiffValues(type, count, rawBytes, littleEndian);
      tags.add(
        TiffTag(
          id: tagId,
          name: _tiffTagNames[tagId] ?? 'Tag $tagId',
          type: type,
          typeName: _tiffTypeNames[type] ?? 'Type $type',
          count: count,
          valueOffset: valueOffset,
          values: List<Object>.unmodifiable(values),
          rawBytes: List<int>.unmodifiable(rawBytes),
        ),
      );
    }
    final nextOffset = _tiffReadUnsigned(
      bytes,
      nextOffsetPosition,
      4,
      littleEndian,
    );
    ifds.add(
      TiffIfd(
        index: ifds.length + 1,
        offset: currentOffset,
        nextOffset: nextOffset,
        tags: List<TiffTag>.unmodifiable(tags),
      ),
    );
    if (nextOffset != 0 && (nextOffset < 8 || nextOffset + 2 > bytes.length)) {
      throw FormatException(
        'TIFF next IFD offset $nextOffset is out of bounds.',
      );
    }
    currentOffset = nextOffset;
  }
  return TiffInfo(
    littleEndian: littleEndian,
    firstIfdOffset: firstIfdOffset,
    fileSize: bytes.length,
    ifds: List<TiffIfd>.unmodifiable(ifds),
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanTiffBase64(String input) {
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

/// Decodes Base64 TIFF bytes, accepting whitespace and data URLs.
Uint8List decodeTiffBase64(String input) {
  if (input.length > tiffMaxBase64Characters) {
    throw ArgumentError(
      'TIFF Base64 input must be at most $tiffMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanTiffBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('TIFF Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 TIFF data and inspects its IFDs and tags.
TiffInfo inspectTiffBase64(String input) {
  return parseTiffBytes(decodeTiffBase64(input));
}

class TiffInspectorScreen extends StatefulWidget {
  const TiffInspectorScreen({super.key});

  @override
  State<TiffInspectorScreen> createState() => _TiffInspectorScreenState();
}

class _TiffInspectorScreenState extends State<TiffInspectorScreen> {
  static const String _sampleBase64 =
      'SUkqAAgAAAARAAABBAABAAAAgAIAAAEBBAABAAAA4AEAAAIBAwADAAAA2gAAAAMBAwABAAAAAQAAAAYBAwABAAAAAgAAAA4BAgASAAAA4AAAAA8BAgAJAAAA8gAAABABAgAFAAAA/AAAABEBBAABAAAAwgEAABIBAwABAAAAAQAAABUBAwABAAAAAwAAABcBBAABAAAAGAAAABoBBQABAAAAAgEAABsBBQABAAAACgEAACgBAwABAAAAAgAAADEBAgAGAAAAEgEAADIBAgAUAAAAGAEAACwBAAAIAAgACABEZXhvciBUSUZGIHNhbXBsZQBEZXhvckNhbQAARFgtMQAASAAAAAEAAABIAAAAAQAAAERleG9yADIwMjU6MDY6MTAgMTI6MDA6MDAACwD+AAQAAQAAAAEAAAAAAQQAAQAAAEABAAABAQQAAQAAAPAAAAACAQMAAwAAALYBAAADAQMAAQAAAAEAAAAGAQMAAQAAAAIAAAARAQQAAQAAAMIBAAASAQMAAQAAAAEAAAAVAQMAAQAAAAMAAAAXAQQAAQAAABgAAAAxAQIABgAAALwBAAAAAAAACAAIAAgARGV4b3IAAAECAwQFBgcICQoLDA0ODxAREhMUFRYX';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    TiffInfo? info;
    var error = '';
    try {
      info = inspectTiffBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var ifdLines = '';
    if (info != null) {
      final bitsTag = info.primaryTag(258);
      final bits = bitsTag == null ? 'unknown' : bitsTag.displayValue;
      final resolution = info.xResolution != null && info.yResolution != null
          ? '${info.xResolution} x ${info.yResolution}'
          : 'unknown';
      summary =
          'Byte order: ${info.byteOrderLabel} · IFDs: ${info.ifds.length} · '
          '${info.fileSize} bytes\n'
          'Primary: ${info.width ?? '?'}x${info.height ?? '?'} · '
          '${info.photometricLabel} · bits [$bits] · '
          '${info.compressionLabel} · ${info.samplesPerPixel ?? '?'} sample(s)/pixel'
          '${info.orientation == null ? '' : ' · orientation ${info.orientation}'}\n'
          'Resolution: $resolution · unit ${info.resolutionUnit ?? 'unknown'}\n'
          '${info.make == null && info.model == null ? '' : 'Make/Model: ${info.make ?? '?'} / ${info.model ?? '?'}\n'}'
          '${info.software == null ? '' : 'Software: ${info.software}\n'}'
          '${info.dateTime == null ? '' : 'DateTime: ${info.dateTime}\n'}'
          '${info.imageDescription == null ? '' : 'Description: ${info.imageDescription}\n'}'
          '${info.warnings.isEmpty ? '' : 'Warnings: ${info.warnings.join(' ')}'}';
      final lines = <String>[];
      for (final ifd in info.ifds) {
        lines.add(
          'IFD #${ifd.index} @${ifd.offset} · ${ifd.tags.length} tag(s) · '
          'next @${ifd.nextOffset}',
        );
        for (final tag in ifd.tags) {
          lines.add(
            '  Tag ${tag.id} ${tag.name} · ${tag.typeName} ×${tag.count} · '
            '${tag.displayValue}',
          );
          if (lines.length > 1000) {
            lines.add('  … additional tags omitted.');
            break;
          }
        }
      }
      ifdLines = lines.join('\n');
    }
    final report = '$summary\n$ifdLines';
    return Scaffold(
      appBar: AppBar(title: const Text('TIFF IFD Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect classic TIFF files from Base64: byte order, IFD chains, '
            'tag IDs, field types, rational and ASCII values, dimensions, '
            'compression, resolution, and EXIF-style metadata.',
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
              labelText: 'TIFF Base64',
              helperText: 'Base64 of a classic .tif / .tiff file (max 500 KB).',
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
                            'TIFF summary',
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
                      'IFDs (${info.ifds.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      ifdLines,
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
