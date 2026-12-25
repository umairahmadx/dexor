import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int icnsMaxInputBytes = 1000000;
const int icnsMaxBase64Characters = 2000000;

const Map<int, String> _icnsPngColorTypes = {
  0: 'Grayscale',
  2: 'RGB',
  3: 'Indexed',
  4: 'Grayscale+Alpha',
  6: 'RGBA',
};

class _IcnsSpec {
  const _IcnsSpec({
    this.width,
    this.height,
    this.scale = 1,
    required this.format,
    this.bitDepth,
  });

  final int? width;
  final int? height;
  final int scale;
  final String format;
  final int? bitDepth;
}

const Map<String, _IcnsSpec> _icnsSpecs = {
  'icp4': _IcnsSpec(width: 16, height: 16, format: 'PNG'),
  'icp5': _IcnsSpec(width: 32, height: 32, format: 'PNG'),
  'icp6': _IcnsSpec(width: 64, height: 64, format: 'PNG'),
  'ic07': _IcnsSpec(width: 128, height: 128, format: 'PNG'),
  'ic08': _IcnsSpec(width: 256, height: 256, format: 'PNG'),
  'ic09': _IcnsSpec(width: 512, height: 512, format: 'PNG'),
  'ic10': _IcnsSpec(width: 1024, height: 1024, format: 'PNG'),
  'ic11': _IcnsSpec(width: 32, height: 32, scale: 2, format: 'PNG'),
  'ic12': _IcnsSpec(width: 64, height: 64, scale: 2, format: 'PNG'),
  'ic13': _IcnsSpec(width: 256, height: 256, scale: 2, format: 'PNG'),
  'ic14': _IcnsSpec(width: 512, height: 512, scale: 2, format: 'PNG'),
  'is32': _IcnsSpec(width: 16, height: 16, format: 'RLE 24-bit', bitDepth: 24),
  'il32': _IcnsSpec(width: 32, height: 32, format: 'RLE 24-bit', bitDepth: 24),
  'it32': _IcnsSpec(width: 48, height: 48, format: 'RLE 24-bit', bitDepth: 24),
  'ih32': _IcnsSpec(width: 48, height: 48, format: 'RLE 24-bit', bitDepth: 24),
  'ic04': _IcnsSpec(width: 16, height: 16, format: 'ARGB', bitDepth: 32),
  'ic05': _IcnsSpec(width: 32, height: 32, format: 'ARGB', bitDepth: 32),
  's8mk': _IcnsSpec(width: 16, height: 16, format: '8-bit mask', bitDepth: 8),
  'l8mk': _IcnsSpec(width: 32, height: 32, format: '8-bit mask', bitDepth: 8),
  'h8mk': _IcnsSpec(width: 48, height: 48, format: '8-bit mask', bitDepth: 8),
  't8mk': _IcnsSpec(width: 128, height: 128, format: '8-bit mask', bitDepth: 8),
  'ics#': _IcnsSpec(width: 16, height: 16, format: '1-bit mask', bitDepth: 1),
  'ich#': _IcnsSpec(width: 48, height: 48, format: '1-bit mask', bitDepth: 1),
};

int _icnsU32(List<int> bytes, int offset, String context) {
  if (offset < 0 || offset + 4 > bytes.length) {
    throw FormatException('ICNS $context is truncated.');
  }
  return (bytes[offset] << 24) |
      (bytes[offset + 1] << 16) |
      (bytes[offset + 2] << 8) |
      bytes[offset + 3];
}

int _icnsU32BEAt(List<int> bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

bool _icnsStartsWith(List<int> bytes, List<int> prefix) {
  if (bytes.length < prefix.length) return false;
  for (var index = 0; index < prefix.length; index++) {
    if (bytes[index] != prefix[index]) return false;
  }
  return true;
}

List<int>? _icnsJpegDimensions(List<int> bytes) {
  if (bytes.length < 4 || bytes[0] != 0xFF || bytes[1] != 0xD8) return null;
  var offset = 2;
  while (offset + 4 <= bytes.length) {
    if (bytes[offset] != 0xFF) {
      offset++;
      continue;
    }
    while (offset < bytes.length && bytes[offset] == 0xFF) {
      offset++;
    }
    if (offset >= bytes.length) return null;
    final marker = bytes[offset++];
    if (marker == 0xD9 || marker == 0xDA) return null;
    if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) continue;
    if (offset + 2 > bytes.length) return null;
    final length = (bytes[offset] << 8) | bytes[offset + 1];
    if (length < 2 || offset + length > bytes.length) return null;
    final isSof =
        marker >= 0xC0 &&
        marker <= 0xCF &&
        marker != 0xC4 &&
        marker != 0xC8 &&
        marker != 0xCC;
    if (isSof && length >= 7) {
      final height = (bytes[offset + 3] << 8) | bytes[offset + 4];
      final width = (bytes[offset + 5] << 8) | bytes[offset + 6];
      return [width, height];
    }
    offset += length;
  }
  return null;
}

class IcnsEntry {
  const IcnsEntry({
    required this.index,
    required this.type,
    required this.typeName,
    required this.width,
    required this.height,
    required this.scale,
    required this.format,
    required this.bitDepth,
    required this.colorTypeName,
    required this.dataLength,
    required this.dataOffset,
    required this.detail,
  });

  final int index;
  final String type;
  final String typeName;
  final int? width;
  final int? height;
  final int scale;
  final String format;
  final int? bitDepth;
  final String? colorTypeName;
  final int dataLength;
  final int dataOffset;
  final String detail;

  bool get isImage => width != null && height != null;
  int get pixelArea => (width ?? 0) * (height ?? 0);
  String get scaleText => '${scale}x';
}

class IcnsInfo {
  const IcnsInfo({
    required this.fileSize,
    required this.declaredLength,
    required this.entries,
    required this.warnings,
  });

  final int fileSize;
  final int declaredLength;
  final List<IcnsEntry> entries;
  final List<String> warnings;

  int get imageCount => entries.where((entry) => entry.isImage).length;
  int get pngCount => entries.where((entry) => entry.format == 'PNG').length;

  IcnsEntry? get largestImage {
    IcnsEntry? best;
    for (final entry in entries) {
      if (!entry.isImage) continue;
      if (best == null || entry.pixelArea > best.pixelArea) best = entry;
    }
    return best;
  }
}

void _validateIcnsBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('ICNS input is empty.');
  }
  if (bytes.length < 8) {
    throw const FormatException('ICNS input is too short for its header.');
  }
  if (bytes.length > icnsMaxInputBytes) {
    throw ArgumentError('ICNS input must be at most $icnsMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('ICNS bytes must be between 0 and 255.');
    }
  }
}

/// Parses an Apple ICNS icon container and its icon representations.
IcnsInfo parseIcnsBytes(List<int> input) {
  _validateIcnsBytes(input);
  final bytes = Uint8List.fromList(input);
  if (!_icnsStartsWith(bytes, latin1.encode('icns'))) {
    throw const FormatException('Invalid ICNS signature; expected icns.');
  }
  final declaredLength = _icnsU32(bytes, 4, 'file length');
  if (declaredLength < 8) {
    throw FormatException('Invalid ICNS length $declaredLength.');
  }
  if (declaredLength > bytes.length) {
    throw const FormatException('ICNS declared length exceeds input length.');
  }
  final warnings = <String>[];
  if (declaredLength < bytes.length) {
    warnings.add(
      '${bytes.length - declaredLength} trailing byte(s) after ICNS length.',
    );
  }
  final entries = <IcnsEntry>[];
  var offset = 8;
  while (offset < declaredLength) {
    if (offset + 8 > declaredLength) {
      throw const FormatException('ICNS entry header is truncated.');
    }
    final type = latin1.decode(bytes.sublist(offset, offset + 4));
    final length = _icnsU32(bytes, offset + 4, 'entry $type length');
    if (length < 8) {
      throw FormatException('ICNS entry $type has invalid length $length.');
    }
    final dataOffset = offset + 8;
    final dataLength = length - 8;
    final dataEnd = offset + length;
    if (dataEnd > declaredLength) {
      throw FormatException('ICNS entry $type exceeds declared file length.');
    }
    final data = bytes.sublist(dataOffset, dataEnd);
    final spec = _icnsSpecs[type];
    int? width;
    int? height;
    int? bitDepth;
    String? colorTypeName;
    var format = spec?.format ?? 'Data';
    var typeName = spec == null
        ? 'Unknown type'
        : '${spec.width}x${spec.height}'
              '${spec.scale == 2 ? '@2x' : ''} ${spec.format}';
    var detail = '$dataLength bytes';
    if (_icnsStartsWith(data, const [
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
    ])) {
      if (data.length < 33) {
        throw FormatException('ICNS entry $type has a truncated PNG header.');
      }
      final chunkType = latin1.decode(data.sublist(12, 16));
      if (chunkType != 'IHDR' || _icnsU32BEAt(data, 8) != 13) {
        throw FormatException('ICNS entry $type has a malformed PNG IHDR.');
      }
      final pngWidth = _icnsU32BEAt(data, 16);
      final pngHeight = _icnsU32BEAt(data, 20);
      bitDepth = data[24];
      final colorType = data[25];
      final interlace = data[28];
      colorTypeName = _icnsPngColorTypes[colorType] ?? 'Color type $colorType';
      final channels = switch (colorType) {
        0 => 1,
        2 => 3,
        3 => 1,
        4 => 2,
        6 => 4,
        _ => 0,
      };
      final bitsPerPixel = channels == 0 ? bitDepth : bitDepth * channels;
      if (spec?.width != null &&
          (spec!.width != pngWidth || spec.height != pngHeight)) {
        warnings.add(
          'Entry ${entries.length + 1} ($type) PNG is ${pngWidth}x$pngHeight, '
          'expected ${spec.width}x${spec.height}.',
        );
      }
      width = pngWidth;
      height = pngHeight;
      format = 'PNG';
      detail =
          '$pngWidth x $pngHeight · ${spec?.scale ?? 1}x · PNG · '
          '$bitDepth-bit $colorTypeName '
          '($bitsPerPixel bpp)'
          '${interlace == 1 ? ' · interlaced' : ''}';
    } else if (data.length >= 2 && data[0] == 0xFF && data[1] == 0xD8) {
      final dimensions = _icnsJpegDimensions(data);
      width = dimensions == null ? null : dimensions[0];
      height = dimensions == null ? null : dimensions[1];
      format = 'JPEG';
      detail = width == null
          ? 'JPEG thumbnail · $dataLength bytes'
          : '$width x $height · JPEG thumbnail';
    } else if (type == 'TOC ' && data.length % 8 == 0) {
      final names = <String>[];
      for (var index = 0; index + 8 <= data.length; index += 8) {
        names.add(latin1.decode(data.sublist(index, index + 4)));
      }
      format = 'TOC';
      detail = '${names.length} table entries: ${names.join(', ')}';
      typeName = 'Table of Contents';
      width = null;
      height = null;
    } else if (spec != null) {
      width = spec.width;
      height = spec.height;
      bitDepth = spec.bitDepth;
      if (spec.format.contains('mask')) {
        colorTypeName = 'Mask';
      }
      detail =
          '$width x $height · ${spec.scale}x · ${spec.format} · '
          '$dataLength bytes';
    } else {
      detail = 'Unknown entry type "$type" · $dataLength bytes';
    }
    entries.add(
      IcnsEntry(
        index: entries.length + 1,
        type: type,
        typeName: typeName,
        width: width,
        height: height,
        scale: spec?.scale ?? 1,
        format: format,
        bitDepth: bitDepth,
        colorTypeName: colorTypeName,
        dataLength: dataLength,
        dataOffset: dataOffset,
        detail: detail,
      ),
    );
    offset = dataEnd;
  }
  if (entries.isEmpty) {
    warnings.add('ICNS file contains no icon entries.');
  }
  return IcnsInfo(
    fileSize: bytes.length,
    declaredLength: declaredLength,
    entries: List<IcnsEntry>.unmodifiable(entries),
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanIcnsBase64(String input) {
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

/// Decodes Base64 ICNS bytes, accepting whitespace and data URLs.
Uint8List decodeIcnsBase64(String input) {
  if (input.length > icnsMaxBase64Characters) {
    throw ArgumentError(
      'ICNS Base64 input must be at most $icnsMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanIcnsBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('ICNS Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 ICNS data and inspects its icon entries.
IcnsInfo inspectIcnsBase64(String input) {
  return parseIcnsBytes(decodeIcnsBase64(input));
}

class IcnsInspectorScreen extends StatefulWidget {
  const IcnsInspectorScreen({super.key});

  @override
  State<IcnsInspectorScreen> createState() => _IcnsInspectorScreenState();
}

class _IcnsInspectorScreenState extends State<IcnsInspectorScreen> {
  static const String _sampleBase64 =
      'aWNucwAAAM1pY3A0AAAAWolQTkcNChoKAAAADUlIRFIAAAAQAAAAEAgGAAAAH/P/YQAAABlJREFUeNpj+M/A8J8SzDBqwKgBowYMFwMAMMT+EIrGTOUAAAAASUVORK5CYIJpY3A1AAAAa4lQTkcNChoKAAAADUlIRFIAAAAgAAAAIAgGAAAAc3p69AAAACpJREFUeNrtziEBAAAAAiD/n9YZFgKdJO2XgICAgICAgICAgICAgIDAOTBblfhqcAVISAAAAABJRU5ErkJggg==';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    IcnsInfo? info;
    var error = '';
    try {
      info = inspectIcnsBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var entryLines = '';
    if (info != null) {
      final largest = info.largestImage;
      final formats = <String>{for (final entry in info.entries) entry.format};
      summary =
          'Apple ICNS · ${info.imageCount} image entry(ies) · '
          '${info.entries.length} total entries · '
          'File: ${info.fileSize} bytes (declared ${info.declaredLength})\n'
          'Formats: ${formats.join(', ')} · PNG: ${info.pngCount}\n'
          'Largest: ${largest == null ? 'none' : '#${largest.index} ${largest.type} '
                    '${largest.width}x${largest.height} @${largest.scaleText} · '
                    '${largest.format}${largest.bitDepth == null ? '' : ' · ${largest.bitDepth}-bit'}'}'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      entryLines = info.entries
          .map(
            (entry) =>
                '#${entry.index} ${entry.type} · ${entry.typeName} · '
                '${entry.width == null ? 'no dimensions' : '${entry.width}x${entry.height} @${entry.scaleText}'} · '
                '${entry.format}'
                '${entry.bitDepth == null ? '' : ' · ${entry.bitDepth}-bit'}'
                '${entry.colorTypeName == null ? '' : ' · ${entry.colorTypeName}'} · '
                '${entry.dataLength} B @${entry.dataOffset}\n'
                '  ${entry.detail}',
          )
          .join('\n');
    }
    final report = '$summary\n\n$entryLines';
    return Scaffold(
      appBar: AppBar(title: const Text('ICNS Icon Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect Apple ICNS icon files from Base64: entry table, icon '
            'types, PNG/JPEG thumbnails, dimensions, scale factors, bit '
            'depth, and raw ARGB/mask layouts.',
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
              labelText: 'ICNS Base64',
              helperText: 'Base64 of an .icns icon file (max 1 MB).',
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
                            'ICNS summary',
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
                      'Entries (${info.entries.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      entryLines.isEmpty ? 'No entries.' : entryLines,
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
