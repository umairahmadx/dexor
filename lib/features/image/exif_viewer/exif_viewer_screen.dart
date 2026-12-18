import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';

class ExifEntry {
  const ExifEntry(this.section, this.label, this.value);

  final String section;
  final String label;
  final String value;
}

const Map<int, String> _tagLabels = {
  0x0100: 'Image width',
  0x0101: 'Image height',
  0x0102: 'Bits per sample',
  0x0103: 'Compression',
  0x0106: 'Photometric interpretation',
  0x010E: 'Image description',
  0x010F: 'Camera make',
  0x0110: 'Camera model',
  0x0112: 'Orientation',
  0x011A: 'X resolution',
  0x011B: 'Y resolution',
  0x0128: 'Resolution unit',
  0x0131: 'Software',
  0x0132: 'Modify date',
  0x013B: 'Artist',
  0x0213: 'YCbCr positioning',
  0x8298: 'Copyright',
  0x829A: 'Exposure time',
  0x829D: 'F number',
  0x8822: 'Exposure program',
  0x8827: 'ISO speed',
  0x9000: 'Exif version',
  0x9003: 'Date taken',
  0x9004: 'Date digitized',
  0x9010: 'Offset time',
  0x9011: 'Offset time original',
  0x9012: 'Offset time digitized',
  0x9201: 'Shutter speed',
  0x9202: 'Aperture',
  0x9204: 'Exposure bias',
  0x9205: 'Max aperture',
  0x9207: 'Metering mode',
  0x9208: 'Light source',
  0x9209: 'Flash',
  0x920A: 'Focal length',
  0x9291: 'Subsec time original',
  0x9292: 'Subsec time digitized',
  0xA001: 'Color space',
  0xA002: 'Pixel X dimension',
  0xA003: 'Pixel Y dimension',
  0xA402: 'Exposure mode',
  0xA403: 'White balance',
  0xA405: 'Focal length (35mm)',
  0xA406: 'Scene capture type',
  0xA408: 'Contrast',
  0xA409: 'Saturation',
  0xA40A: 'Sharpness',
  0xA433: 'Lens make',
  0xA434: 'Lens model',
  0xA435: 'Lens serial number',
  0x0000: 'GPS version',
  0x0001: 'GPS latitude ref',
  0x0002: 'GPS latitude',
  0x0003: 'GPS longitude ref',
  0x0004: 'GPS longitude',
  0x0005: 'GPS altitude ref',
  0x0006: 'GPS altitude',
  0x0007: 'GPS time (UTC)',
  0x0012: 'GPS map datum',
  0x001D: 'GPS date',
};

const Map<int, String> _orientationNames = {
  1: 'Normal',
  2: 'Mirrored horizontally',
  3: 'Rotated 180°',
  4: 'Mirrored vertically',
  5: 'Mirrored horizontally and rotated 270°',
  6: 'Rotated 90° clockwise',
  7: 'Mirrored horizontally and rotated 90°',
  8: 'Rotated 270° clockwise',
};

int _readUint16(Uint8List data, int offset, bool little) {
  if (offset + 2 > data.length) throw const FormatException('Unexpected EOF');
  return little
      ? data[offset] | (data[offset + 1] << 8)
      : (data[offset] << 8) | data[offset + 1];
}

int _readInt16(Uint8List data, int offset, bool little) {
  final value = _readUint16(data, offset, little);
  return value >= 0x8000 ? value - 0x10000 : value;
}

int _readUint32(Uint8List data, int offset, bool little) {
  if (offset + 4 > data.length) throw const FormatException('Unexpected EOF');
  return little
      ? data[offset] |
            (data[offset + 1] << 8) |
            (data[offset + 2] << 16) |
            (data[offset + 3] << 24)
      : (data[offset] << 24) |
            (data[offset + 1] << 16) |
            (data[offset + 2] << 8) |
            data[offset + 3];
}

int _readInt32(Uint8List data, int offset, bool little) {
  final value = _readUint32(data, offset, little);
  return value >= 0x80000000 ? value - 0x100000000 : value;
}

int _typeSize(int type) {
  return switch (type) {
    1 || 2 || 6 || 7 => 1,
    3 || 8 => 2,
    4 || 9 || 11 => 4,
    5 || 10 || 12 => 8,
    _ => 0,
  };
}

Uint8List _valueBytes(
  Uint8List data,
  int tiffStart,
  bool little,
  int type,
  int count,
  int valueFieldOffset,
) {
  final unit = _typeSize(type);
  if (unit == 0) return Uint8List(0);
  if (count < 0 || count > 0x100000) {
    throw const FormatException('Invalid EXIF value count');
  }
  final size = unit * count;
  if (size <= 4) {
    return Uint8List.fromList(
      data.sublist(valueFieldOffset, valueFieldOffset + size),
    );
  }
  final offset = _readUint32(data, valueFieldOffset, little);
  final start = tiffStart + offset;
  if (start < 0 || start + size > data.length) {
    throw const FormatException('EXIF value offset out of range');
  }
  return Uint8List.fromList(data.sublist(start, start + size));
}

dynamic _readTypedValue(
  Uint8List data,
  int tiffStart,
  bool little,
  int type,
  int count,
  int valueFieldOffset,
) {
  final raw = _valueBytes(
    data,
    tiffStart,
    little,
    type,
    count,
    valueFieldOffset,
  );
  switch (type) {
    case 2:
      final end = raw.indexOf(0);
      final slice = end == -1 ? raw : raw.sublist(0, end);
      return utf8.decode(slice, allowMalformed: true).trim();
    case 1:
    case 6:
    case 7:
      return raw;
    case 3:
      return [
        for (var i = 0; i + 1 < raw.length; i += 2) _readUint16(raw, i, little),
      ];
    case 8:
      return [
        for (var i = 0; i + 1 < raw.length; i += 2) _readInt16(raw, i, little),
      ];
    case 4:
      return [
        for (var i = 0; i + 3 < raw.length; i += 4) _readUint32(raw, i, little),
      ];
    case 9:
      return [
        for (var i = 0; i + 3 < raw.length; i += 4) _readInt32(raw, i, little),
      ];
    case 5:
      return [
        for (var i = 0; i + 7 < raw.length; i += 8)
          _readUint32(raw, i, little) == 0 &&
                  _readUint32(raw, i + 4, little) == 0
              ? 0.0
              : _readUint32(raw, i, little) / _readUint32(raw, i + 4, little),
      ];
    case 10:
      return [
        for (var i = 0; i + 7 < raw.length; i += 8)
          _readInt32(raw, i + 4, little) == 0
              ? 0.0
              : _readInt32(raw, i, little) / _readInt32(raw, i + 4, little),
      ];
    case 11:
      final floatView = ByteData.sublistView(raw);
      final floatEndian = little ? Endian.little : Endian.big;
      return [
        for (var i = 0; i + 3 < raw.length; i += 4)
          floatView.getFloat32(i, floatEndian),
      ];
    case 12:
      final doubleView = ByteData.sublistView(raw);
      final doubleEndian = little ? Endian.little : Endian.big;
      return [
        for (var i = 0; i + 7 < raw.length; i += 8)
          doubleView.getFloat64(i, doubleEndian),
      ];
    default:
      return raw;
  }
}

String _formatDouble(double value) {
  if (value.isNaN || value.isInfinite) return value.toString();
  var text = value.toStringAsFixed(4);
  text = text.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  return text;
}

String _formatHexPreview(Uint8List bytes) {
  const maxBytes = 24;
  final slice = bytes.take(maxBytes);
  final hex = slice.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
  return bytes.length > maxBytes ? '$hex…' : hex;
}

String _formatValue(int tag, dynamic value) {
  if (value is String) return value;
  if (value is Uint8List) {
    if (tag == 0x9000) {
      // Exif version is four ASCII bytes (e.g. "0232").
      return String.fromCharCodes(value.where((b) => b != 0));
    }
    return value.isEmpty
        ? ''
        : 'binary (${value.length} bytes) ${_formatHexPreview(value)}';
  }
  if (value is List) {
    final nums = value.whereType<num>().toList(growable: false);
    if (nums.isEmpty) return value.join(', ');
    if (tag == 0x0112) {
      final code = nums.first.toInt();
      return '${_orientationNames[code] ?? 'Unknown'} ($code)';
    }
    if (tag == 0x829A) {
      final seconds = nums.first.toDouble();
      if (seconds > 0 && seconds < 1) {
        return '1/${(1 / seconds).round()} s';
      }
      return '${_formatDouble(seconds)} s';
    }
    if (tag == 0x829D) return 'f/${_formatDouble(nums.first.toDouble())}';
    if (tag == 0x920A) {
      return '${_formatDouble(nums.first.toDouble())} mm';
    }
    if (tag == 0xA405) return '${nums.first.toInt()} mm';
    if (tag == 0x9204) {
      final value = nums.first.toDouble();
      return '${value >= 0 ? '+' : ''}${_formatDouble(value)} EV';
    }
    if (tag == 0x9201 || tag == 0x9202) {
      return _formatDouble(nums.first.toDouble());
    }
    if (tag == 0xA001) {
      return nums.first.toInt() == 1 ? 'sRGB' : 'Uncalibrated';
    }
    if (tag == 0xA403) {
      return nums.first.toInt() == 0 ? 'Auto' : 'Manual';
    }
    if (tag == 0xA402) {
      final code = nums.first.toInt();
      return switch (code) {
        0 => 'Auto exposure',
        1 => 'Manual exposure',
        2 => 'Auto bracket',
        _ => '$code',
      };
    }
    if (tag == 0x9207) {
      final code = nums.first.toInt();
      return switch (code) {
        0 => 'Unknown',
        1 => 'Average',
        2 => 'Center-weighted',
        3 => 'Spot',
        4 => 'Multi-spot',
        5 => 'Pattern',
        6 => 'Partial',
        _ => '$code',
      };
    }
    if (tag == 0x9209) {
      final code = nums.first.toInt();
      if (code == 0) return 'No flash';
      return 'Flash fired (code $code)';
    }
    if (tag == 0x8822) {
      final code = nums.first.toInt();
      return switch (code) {
        0 => 'Not defined',
        1 => 'Manual',
        2 => 'Normal program',
        3 => 'Aperture priority',
        4 => 'Shutter priority',
        5 => 'Creative program',
        6 => 'Action program',
        7 => 'Portrait mode',
        8 => 'Landscape mode',
        _ => '$code',
      };
    }
    return nums.map((n) => _formatDouble(n.toDouble())).join(', ');
  }
  return value.toString();
}

List<ExifEntry> _parseTiff(Uint8List file, int tiffStart) {
  if (tiffStart + 8 > file.length) {
    throw const FormatException('Truncated TIFF header');
  }
  final order = String.fromCharCodes(file.sublist(tiffStart, tiffStart + 2));
  final little = order == 'II';
  if (!little && order != 'MM') {
    throw const FormatException('Invalid TIFF byte order');
  }
  final magic = _readUint16(file, tiffStart + 2, little);
  if (magic != 42) {
    throw const FormatException('Invalid TIFF magic number');
  }
  final ifd0 = _readUint32(file, tiffStart + 4, little);
  final entries = <ExifEntry>[];
  final visited = <int>{};
  final gpsRaw = <int, dynamic>{};
  final gpsEntries = <ExifEntry>[];

  void parseIfd(int offset, String section, int depth) {
    if (depth > 4 || offset < 0 || offset + 2 > file.length) return;
    if (!visited.add(offset)) return;
    final count = _readUint16(file, offset, little);
    for (var i = 0; i < count; i++) {
      final entryOffset = offset + 2 + i * 12;
      if (entryOffset + 12 > file.length) break;
      final tag = _readUint16(file, entryOffset, little);
      final type = _readUint16(file, entryOffset + 2, little);
      final valueCount = _readUint32(file, entryOffset + 4, little);
      final valueField = entryOffset + 8;
      if (tag == 0x8769 || tag == 0x8825) {
        final pointer = _readUint32(file, valueField, little);
        parseIfd(
          tiffStart + pointer,
          tag == 0x8769 ? 'EXIF' : 'GPS',
          depth + 1,
        );
        continue;
      }
      if (tag == 0x927C) continue; // Maker note
      dynamic value;
      try {
        value = _readTypedValue(
          file,
          tiffStart,
          little,
          type,
          valueCount,
          valueField,
        );
      } catch (_) {
        continue;
      }
      if (section == 'GPS') {
        gpsRaw[tag] = value;
        continue;
      }
      final label =
          _tagLabels[tag] ?? 'Tag 0x${tag.toRadixString(16).toUpperCase()}';
      final formatted = _formatValue(tag, value);
      if (formatted.isNotEmpty) {
        entries.add(ExifEntry(section, label, formatted));
      }
    }
  }

  parseIfd(tiffStart + ifd0, 'Image', 0);

  if (gpsRaw.isNotEmpty) {
    double? gpsCoord(int tag, String ref) {
      final value = gpsRaw[tag];
      if (value is! List || value.isEmpty) return null;
      final nums = value.whereType<num>().map((n) => n.toDouble()).toList();
      if (nums.isEmpty) return null;
      final degrees = nums[0];
      final minutes = nums.length > 1 ? nums[1] : 0.0;
      final seconds = nums.length > 2 ? nums[2] : 0.0;
      var decimal = degrees + minutes / 60 + seconds / 3600;
      if (ref.toUpperCase() == 'S' || ref.toUpperCase() == 'W') {
        decimal = -decimal;
      }
      return decimal;
    }

    final latRef = gpsRaw[0x0001]?.toString() ?? '';
    final lonRef = gpsRaw[0x0003]?.toString() ?? '';
    final latitude = gpsCoord(0x0002, latRef);
    final longitude = gpsCoord(0x0004, lonRef);
    if (latRef.isNotEmpty) {
      gpsEntries.add(ExifEntry('GPS', 'Latitude ref', latRef));
    }
    if (latitude != null) {
      gpsEntries.add(
        ExifEntry('GPS', 'Latitude', '${_formatDouble(latitude)}°'),
      );
    }
    if (lonRef.isNotEmpty) {
      gpsEntries.add(ExifEntry('GPS', 'Longitude ref', lonRef));
    }
    if (longitude != null) {
      gpsEntries.add(
        ExifEntry('GPS', 'Longitude', '${_formatDouble(longitude)}°'),
      );
    }
    final altitude = gpsRaw[0x0006];
    if (altitude is List && altitude.isNotEmpty) {
      final altRef = gpsRaw[0x0005];
      final below = altRef is Uint8List && altRef.isNotEmpty && altRef[0] == 1;
      gpsEntries.add(
        ExifEntry(
          'GPS',
          'Altitude',
          '${below ? '-' : ''}${_formatDouble((altitude.first as num).toDouble())} m',
        ),
      );
    }
    final time = gpsRaw[0x0007];
    if (time is List && time.length >= 3) {
      final h = (time[0] as num).toInt().toString().padLeft(2, '0');
      final m = (time[1] as num).toInt().toString().padLeft(2, '0');
      final s = (time[2] as num).round().toString().padLeft(2, '0');
      final date = gpsRaw[0x001D]?.toString() ?? '';
      gpsEntries.add(ExifEntry('GPS', 'UTC time', '$date $h:$m:$s'.trim()));
    }
    for (final entry in gpsRaw.entries) {
      if (const <int>[
        0x0000,
        0x0001,
        0x0002,
        0x0003,
        0x0004,
        0x0005,
        0x0006,
        0x0007,
        0x001D,
      ].contains(entry.key)) {
        continue;
      }
      final label =
          _tagLabels[entry.key] ??
          'GPS tag 0x${entry.key.toRadixString(16).toUpperCase()}';
      final formatted = _formatValue(entry.key, entry.value);
      if (formatted.isNotEmpty) {
        gpsEntries.add(ExifEntry('GPS', label, formatted));
      }
    }
  }

  entries.addAll(gpsEntries);
  return entries;
}

List<ExifEntry> parseImageMetadata(Uint8List bytes) {
  final entries = <ExifEntry>[];
  if (bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
    var i = 2;
    while (i + 4 <= bytes.length) {
      if (bytes[i] != 0xFF) break;
      var marker = bytes[i + 1];
      while (marker == 0xFF && i + 2 < bytes.length) {
        i++;
        marker = bytes[i + 1];
      }
      if (marker == 0xD8 ||
          marker == 0x01 ||
          (marker >= 0xD0 && marker <= 0xD9)) {
        i += 2;
        continue;
      }
      if (marker == 0xDA) break; // Start of scan
      if (i + 4 > bytes.length) break;
      final length = (bytes[i + 2] << 8) | bytes[i + 3];
      if (length < 2) break;
      final segmentStart = i + 4;
      if (marker == 0xE1 &&
          segmentStart + 6 <= bytes.length &&
          String.fromCharCodes(bytes.sublist(segmentStart, segmentStart + 4)) ==
              'Exif' &&
          bytes[segmentStart + 4] == 0 &&
          bytes[segmentStart + 5] == 0) {
        try {
          entries.addAll(_parseTiff(bytes, segmentStart + 6));
        } catch (_) {
          // Ignore malformed EXIF blocks and continue scanning markers.
        }
      }
      i += 2 + length;
    }
  } else if (bytes.length > 8 &&
      bytes[0] == 0x89 &&
      String.fromCharCodes(bytes.sublist(1, 4)) == 'PNG') {
    var offset = 8;
    while (offset + 12 <= bytes.length) {
      final length =
          (bytes[offset] << 24) |
          (bytes[offset + 1] << 16) |
          (bytes[offset + 2] << 8) |
          bytes[offset + 3];
      if (length < 0 || offset + 12 + length > bytes.length) break;
      final type = String.fromCharCodes(bytes.sublist(offset + 4, offset + 8));
      final dataStart = offset + 8;
      final data = bytes.sublist(dataStart, dataStart + length);
      if (type == 'tEXt') {
        final zero = data.indexOf(0);
        if (zero > 0) {
          final keyword = String.fromCharCodes(data.sublist(0, zero));
          final text = utf8.decode(
            data.sublist(zero + 1),
            allowMalformed: true,
          );
          entries.add(ExifEntry('PNG text', keyword, text));
        }
      } else if (type == 'iTXt') {
        final zero = data.indexOf(0);
        if (zero > 0) {
          final keyword = String.fromCharCodes(data.sublist(0, zero));
          var pos = zero + 1;
          var compressed = false;
          if (pos + 2 <= data.length) {
            compressed = data[pos] == 1;
            pos += 2; // compression flag + method
          }
          final langEnd = data.indexOf(0, pos);
          final pos2 = langEnd == -1 ? pos : langEnd + 1;
          final transEnd = data.indexOf(0, pos2);
          final pos3 = transEnd == -1 ? pos2 : transEnd + 1;
          if (!compressed && pos3 <= data.length) {
            final text = utf8.decode(data.sublist(pos3), allowMalformed: true);
            entries.add(ExifEntry('PNG text', keyword, text));
          }
        }
      } else if (type == 'eXIf') {
        try {
          entries.addAll(_parseTiff(bytes, dataStart));
        } catch (_) {
          // Ignore malformed embedded EXIF.
        }
      }
      offset = dataStart + length + 4; // skip CRC
    }
  }

  // De-duplicate identical entries while preserving order.
  final seen = <String>{};
  final unique = <ExifEntry>[];
  for (final entry in entries) {
    final key = '${entry.section}|${entry.label}|${entry.value}';
    if (seen.add(key)) unique.add(entry);
  }
  return unique;
}

class ExifViewerScreen extends StatefulWidget {
  const ExifViewerScreen({super.key});

  @override
  State<ExifViewerScreen> createState() => _ExifViewerScreenState();
}

class _ExifViewerScreenState extends State<ExifViewerScreen> {
  Uint8List? _bytes;
  String? _fileName;
  List<ExifEntry> _entries = const [];
  String _error = '';
  bool _busy = false;

  Future<void> _openImage() async {
    try {
      final file = await FileService.pickImage();
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      await _loadBytes(bytes, file.uri.pathSegments.last);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not open image: $e');
    }
  }

  Future<void> _loadBytes(Uint8List bytes, String name) async {
    final entries = <ExifEntry>[];
    String error = '';
    try {
      entries.addAll(parseImageMetadata(bytes));
    } catch (e) {
      error = 'Metadata parse error: $e';
    }
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded != null) {
        entries.insert(
          0,
          ExifEntry(
            'File',
            'Dimensions',
            '${decoded.width} × ${decoded.height}',
          ),
        );
      }
    } catch (_) {}
    entries.insert(
      0,
      ExifEntry(
        'File',
        'Size',
        '${(bytes.length / 1024).toStringAsFixed(1)} KB',
      ),
    );
    if (!mounted) return;
    setState(() {
      _bytes = bytes;
      _fileName = name;
      _entries = entries;
      _error = error;
      _busy = false;
    });
  }

  Future<void> _stripMetadata() async {
    final bytes = _bytes;
    if (bytes == null || _busy) return;
    setState(() => _busy = true);
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw Exception('This image format cannot be re-encoded on device.');
      }
      final isPng =
          bytes.length > 8 &&
          bytes[0] == 0x89 &&
          String.fromCharCodes(bytes.sublist(1, 4)) == 'PNG';
      final output = isPng
          ? img.encodePng(decoded)
          : img.encodeJpg(decoded, quality: 92);
      await FileSaver.instance.saveFile(
        name: 'stripped.${isPng ? 'png' : 'jpg'}',
        bytes: Uint8List.fromList(output),
        mimeType: isPng ? MimeType.png : MimeType.jpeg,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Re-encoded copy saved without metadata.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not strip metadata: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _summary(List<ExifEntry> entries) {
    return entries
        .map((e) => '${e.section} · ${e.label}: ${e.value}')
        .join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sections = <String, List<ExifEntry>>{};
    for (final entry in _entries) {
      sections.putIfAbsent(entry.section, () => []).add(entry);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('EXIF Viewer'),
        actions: [
          IconButton(
            tooltip: 'Open image',
            onPressed: _openImage,
            icon: const Icon(Icons.photo_library_outlined),
          ),
          if (_entries.isNotEmpty)
            IconButton(
              tooltip: 'Strip metadata and save copy',
              onPressed: _busy ? null : _stripMetadata,
              icon: const Icon(Icons.cleaning_services_outlined),
            ),
          if (_entries.isNotEmpty)
            CopyButton(text: _summary(_entries), label: 'Copy metadata'),
        ],
      ),
      body: _entries.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.image_search,
                      size: 56,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _error.isNotEmpty
                          ? _error
                          : 'Select an image to inspect its EXIF metadata.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _openImage,
                      icon: const Icon(Icons.folder_open),
                      label: const Text('Select image'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_bytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      _bytes!,
                      height: 180,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                if (_fileName != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _fileName!,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (_error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _error,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.orange,
                      ),
                    ),
                  ),
                for (final section in sections.entries) ...[
                  const SizedBox(height: 16),
                  Text(
                    section.key,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          for (final entry in section.value)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 150,
                                    child: Text(
                                      entry.label,
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ),
                                  Expanded(
                                    child: SelectableText(
                                      entry.value,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ],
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
