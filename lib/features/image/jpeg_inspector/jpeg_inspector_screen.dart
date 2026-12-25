import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int jpegMaxInputBytes = 1000000;
const int jpegMaxBase64Characters = 2000000;

const Map<int, String> _jpegMarkerNames = {
  0x01: 'TEM',
  0xC0: 'SOF0',
  0xC1: 'SOF1',
  0xC2: 'SOF2',
  0xC3: 'SOF3',
  0xC4: 'DHT',
  0xC5: 'SOF5',
  0xC6: 'SOF6',
  0xC7: 'SOF7',
  0xC8: 'JPG',
  0xC9: 'SOF9',
  0xCA: 'SOF10',
  0xCB: 'SOF11',
  0xCC: 'DAC',
  0xCD: 'SOF13',
  0xCE: 'SOF14',
  0xCF: 'SOF15',
  0xD0: 'RST0',
  0xD1: 'RST1',
  0xD2: 'RST2',
  0xD3: 'RST3',
  0xD4: 'RST4',
  0xD5: 'RST5',
  0xD6: 'RST6',
  0xD7: 'RST7',
  0xD8: 'SOI',
  0xD9: 'EOI',
  0xDA: 'SOS',
  0xDB: 'DQT',
  0xDC: 'DNL',
  0xDD: 'DRI',
  0xDE: 'DHP',
  0xDF: 'EXP',
  0xE0: 'APP0',
  0xE1: 'APP1',
  0xE2: 'APP2',
  0xE3: 'APP3',
  0xE4: 'APP4',
  0xE5: 'APP5',
  0xE6: 'APP6',
  0xE7: 'APP7',
  0xE8: 'APP8',
  0xE9: 'APP9',
  0xEA: 'APP10',
  0xEB: 'APP11',
  0xEC: 'APP12',
  0xED: 'APP13',
  0xEE: 'APP14',
  0xEF: 'APP15',
  0xFE: 'COM',
};

const Map<int, String> _jpegSofDescriptions = {
  0xC0: 'Baseline DCT',
  0xC1: 'Extended sequential DCT',
  0xC2: 'Progressive DCT',
  0xC3: 'Lossless',
  0xC5: 'Differential sequential DCT',
  0xC6: 'Differential progressive DCT',
  0xC7: 'Differential lossless',
  0xC9: 'Extended sequential DCT, arithmetic',
  0xCA: 'Progressive DCT, arithmetic',
  0xCB: 'Lossless, arithmetic',
  0xCD: 'Differential sequential DCT, arithmetic',
  0xCE: 'Differential progressive DCT, arithmetic',
  0xCF: 'Differential lossless, arithmetic',
};

int _jpegU16(List<int> bytes, int offset) =>
    (bytes[offset] << 8) | bytes[offset + 1];

String _jpegMarkerName(int marker) =>
    _jpegMarkerNames[marker] ??
    '0xFF${marker.toRadixString(16).padLeft(2, '0')}';

bool _jpegStartsWith(List<int> bytes, int offset, List<int> prefix) {
  if (offset < 0 || offset + prefix.length > bytes.length) return false;
  for (var index = 0; index < prefix.length; index++) {
    if (bytes[offset + index] != prefix[index]) return false;
  }
  return true;
}

class JpegComponent {
  const JpegComponent({
    required this.index,
    required this.id,
    required this.horizontalSampling,
    required this.verticalSampling,
    required this.quantizationTableId,
  });

  final int index;
  final int id;
  final int horizontalSampling;
  final int verticalSampling;
  final int quantizationTableId;

  String get samplingText => '${horizontalSampling}x$verticalSampling';
}

class JpegFrame {
  const JpegFrame({
    required this.marker,
    required this.name,
    required this.description,
    required this.precision,
    required this.width,
    required this.height,
    required this.components,
  });

  final int marker;
  final String name;
  final String description;
  final int precision;
  final int width;
  final int height;
  final List<JpegComponent> components;

  bool get isProgressive => marker == 0xC2 || marker == 0xCA || marker == 0xC6;
  String get label => '$name ($description)';
}

class JpegQuantTable {
  const JpegQuantTable({
    required this.index,
    required this.id,
    required this.precision,
    required this.minValue,
    required this.maxValue,
  });

  final int index;
  final int id;
  final int precision;
  final int minValue;
  final int maxValue;

  int get entryCount => 64;
}

class JpegHuffmanTable {
  const JpegHuffmanTable({
    required this.index,
    required this.classId,
    required this.tableClass,
    required this.id,
    required this.symbolCount,
  });

  final int index;
  final int classId;
  final String tableClass;
  final int id;
  final int symbolCount;

  String get label => '$tableClass#$id';
}

class JpegScanComponent {
  const JpegScanComponent({
    required this.id,
    required this.dcTable,
    required this.acTable,
  });

  final int id;
  final int dcTable;
  final int acTable;
}

class JpegScan {
  const JpegScan({
    required this.index,
    required this.components,
    required this.spectralStart,
    required this.spectralEnd,
    required this.successiveHigh,
    required this.successiveLow,
    required this.dataOffset,
    required this.dataLength,
  });

  final int index;
  final List<JpegScanComponent> components;
  final int spectralStart;
  final int spectralEnd;
  final int successiveHigh;
  final int successiveLow;
  final int dataOffset;
  final int dataLength;
}

class JpegSegment {
  const JpegSegment({
    required this.index,
    required this.marker,
    required this.name,
    required this.offset,
    required this.length,
    required this.dataLength,
    required this.dataOffset,
    required this.detail,
  });

  final int index;
  final int marker;
  final String name;
  final int offset;
  final int length;
  final int dataLength;
  final int dataOffset;
  final String detail;
}

class JpegInfo {
  const JpegInfo({
    required this.fileSize,
    required this.segments,
    required this.frame,
    required this.quantTables,
    required this.huffmanTables,
    required this.scans,
    required this.comments,
    required this.restartInterval,
    required this.hasJfif,
    required this.hasExif,
    required this.hasXmp,
    required this.hasIcc,
    required this.scanDataTotal,
    required this.eoiOffset,
    required this.warnings,
  });

  final int fileSize;
  final List<JpegSegment> segments;
  final JpegFrame frame;
  final List<JpegQuantTable> quantTables;
  final List<JpegHuffmanTable> huffmanTables;
  final List<JpegScan> scans;
  final List<String> comments;
  final int? restartInterval;
  final bool hasJfif;
  final bool hasExif;
  final bool hasXmp;
  final bool hasIcc;
  final int scanDataTotal;
  final int eoiOffset;
  final List<String> warnings;

  bool get isProgressive => frame.isProgressive;
  String get dimensionsText => '${frame.width}x${frame.height}';
  int get appSegmentCount => segments
      .where((segment) => segment.marker >= 0xE0 && segment.marker <= 0xEF)
      .length;
}

void _validateJpegBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('JPEG input is empty.');
  }
  if (bytes.length < 4) {
    throw const FormatException('JPEG input is too short.');
  }
  if (bytes.length > jpegMaxInputBytes) {
    throw ArgumentError('JPEG input must be at most $jpegMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('JPEG bytes must be between 0 and 255.');
    }
  }
}

/// Parses JPEG markers, frame headers, tables, APP segments, and scans.
JpegInfo parseJpegBytes(List<int> input) {
  _validateJpegBytes(input);
  final bytes = Uint8List.fromList(input);
  if (bytes[0] != 0xFF || bytes[1] != 0xD8) {
    throw const FormatException('Invalid JPEG start marker; expected FF D8.');
  }
  final warnings = <String>[];
  final segments = <JpegSegment>[];
  final quantTables = <JpegQuantTable>[];
  final huffmanTables = <JpegHuffmanTable>[];
  final scans = <JpegScan>[];
  final comments = <String>[];
  JpegFrame? frame;
  int? restartInterval;
  var hasJfif = false;
  var hasExif = false;
  var hasXmp = false;
  var hasIcc = false;
  var scanDataTotal = 0;
  var eoiOffset = -1;
  segments.add(
    const JpegSegment(
      index: 0,
      marker: 0xD8,
      name: 'SOI',
      offset: 0,
      length: 0,
      dataLength: 0,
      dataOffset: 2,
      detail: 'Start of Image',
    ),
  );
  var offset = 2;
  while (offset < bytes.length) {
    if (bytes[offset] != 0xFF) {
      throw FormatException('JPEG marker expected at offset $offset.');
    }
    final markerStart = offset;
    while (offset < bytes.length && bytes[offset] == 0xFF) {
      offset++;
    }
    if (offset >= bytes.length) {
      throw const FormatException('JPEG marker is truncated.');
    }
    final marker = bytes[offset++];
    if (marker == 0x00) {
      throw const FormatException('Unexpected stuffed byte outside scan data.');
    }
    final name = _jpegMarkerName(marker);
    final standalone =
        marker == 0x01 ||
        marker == 0xD8 ||
        marker == 0xD9 ||
        (marker >= 0xD0 && marker <= 0xD7);
    if (standalone) {
      String detail;
      if (marker == 0xD9) {
        detail = 'End of Image';
        eoiOffset = markerStart;
      } else if (marker >= 0xD0 && marker <= 0xD7) {
        detail = 'Restart marker ${marker - 0xD0}';
      } else if (marker == 0xD8) {
        detail = 'Start of Image';
      } else {
        detail = 'Temporary private-use marker';
      }
      segments.add(
        JpegSegment(
          index: segments.length,
          marker: marker,
          name: name,
          offset: markerStart,
          length: 0,
          dataLength: 0,
          dataOffset: offset,
          detail: detail,
        ),
      );
      if (marker == 0xD9) break;
      continue;
    }
    if (offset + 2 > bytes.length) {
      throw FormatException('JPEG $name segment length is truncated.');
    }
    final length = _jpegU16(bytes, offset);
    if (length < 2) {
      throw FormatException('JPEG $name segment has invalid length $length.');
    }
    final dataOffset = offset + 2;
    final dataLength = length - 2;
    final dataEnd = offset + length;
    if (dataEnd > bytes.length) {
      throw FormatException('JPEG $name segment exceeds file length.');
    }
    var detail = '$dataLength bytes';
    if (_jpegSofDescriptions.containsKey(marker)) {
      if (dataLength < 6) {
        throw FormatException('JPEG $name segment is too short.');
      }
      final precision = bytes[dataOffset];
      final height = _jpegU16(bytes, dataOffset + 1);
      final width = _jpegU16(bytes, dataOffset + 3);
      final componentCount = bytes[dataOffset + 5];
      if (componentCount == 0 || dataLength < 6 + componentCount * 3) {
        throw FormatException('JPEG $name component data is truncated.');
      }
      if (width == 0 || height == 0) {
        warnings.add('JPEG $name declares zero dimensions.');
      }
      final components = <JpegComponent>[];
      for (var index = 0; index < componentCount; index++) {
        final base = dataOffset + 6 + index * 3;
        final sampling = bytes[base + 1];
        final horizontal = (sampling >> 4) & 0x0F;
        final vertical = sampling & 0x0F;
        if (horizontal == 0 || vertical == 0) {
          warnings.add('JPEG component #$index has zero sampling factors.');
        }
        components.add(
          JpegComponent(
            index: index + 1,
            id: bytes[base],
            horizontalSampling: horizontal,
            verticalSampling: vertical,
            quantizationTableId: bytes[base + 2],
          ),
        );
      }
      final description = _jpegSofDescriptions[marker]!;
      if (frame == null) {
        frame = JpegFrame(
          marker: marker,
          name: name,
          description: description,
          precision: precision,
          width: width,
          height: height,
          components: List<JpegComponent>.unmodifiable(components),
        );
      } else {
        warnings.add('JPEG contains multiple SOF segments; kept the first.');
      }
      detail =
          '${width}x$height · $precision-bit precision · '
          '$componentCount component(s) · $description';
    } else if (marker == 0xDB) {
      var position = dataOffset;
      final ids = <int>[];
      while (position < dataEnd) {
        final spec = bytes[position++];
        final precisionCode = (spec >> 4) & 0x0F;
        final id = spec & 0x0F;
        if (precisionCode > 1) {
          throw FormatException(
            'JPEG DQT has invalid precision $precisionCode.',
          );
        }
        final byteCount = precisionCode == 0 ? 64 : 128;
        if (position + byteCount > dataEnd) {
          throw const FormatException('JPEG DQT table is truncated.');
        }
        final values = <int>[];
        if (precisionCode == 0) {
          values.addAll(bytes.sublist(position, position + 64));
        } else {
          for (var index = 0; index < 64; index++) {
            values.add(_jpegU16(bytes, position + index * 2));
          }
        }
        position += byteCount;
        quantTables.add(
          JpegQuantTable(
            index: quantTables.length + 1,
            id: id,
            precision: precisionCode == 0 ? 8 : 16,
            minValue: values.reduce((a, b) => a < b ? a : b),
            maxValue: values.reduce((a, b) => a > b ? a : b),
          ),
        );
        ids.add(id);
      }
      if (ids.isEmpty || position != dataEnd) {
        throw const FormatException('JPEG DQT segment has malformed tables.');
      }
      detail = '${ids.length} table(s) · ids ${ids.join(', ')}';
    } else if (marker == 0xC4) {
      var position = dataOffset;
      final labels = <String>[];
      while (position < dataEnd) {
        if (position + 17 > dataEnd) {
          throw const FormatException('JPEG DHT table header is truncated.');
        }
        final spec = bytes[position++];
        final tableClassId = (spec >> 4) & 0x01;
        final id = spec & 0x0F;
        var symbolCount = 0;
        for (var index = 0; index < 16; index++) {
          symbolCount += bytes[position + index];
        }
        position += 16;
        if (symbolCount > 256 || position + symbolCount > dataEnd) {
          throw const FormatException('JPEG DHT table symbols are truncated.');
        }
        position += symbolCount;
        final tableClass = tableClassId == 0 ? 'DC' : 'AC';
        huffmanTables.add(
          JpegHuffmanTable(
            index: huffmanTables.length + 1,
            classId: tableClassId,
            tableClass: tableClass,
            id: id,
            symbolCount: symbolCount,
          ),
        );
        labels.add('$tableClass#$id');
      }
      if (labels.isEmpty || position != dataEnd) {
        throw const FormatException('JPEG DHT segment has malformed tables.');
      }
      detail = '${labels.length} table(s) · ${labels.join(', ')}';
    } else if (marker == 0xDA) {
      if (dataLength < 4) {
        throw const FormatException('JPEG SOS segment is too short.');
      }
      final componentCount = bytes[dataOffset];
      if (componentCount == 0 || dataLength < 1 + componentCount * 2 + 3) {
        throw const FormatException('JPEG SOS component data is truncated.');
      }
      final scanComponents = <JpegScanComponent>[];
      for (var index = 0; index < componentCount; index++) {
        final base = dataOffset + 1 + index * 2;
        final selector = bytes[base + 1];
        scanComponents.add(
          JpegScanComponent(
            id: bytes[base],
            dcTable: (selector >> 4) & 0x0F,
            acTable: selector & 0x0F,
          ),
        );
      }
      final spectralStart = bytes[dataOffset + 1 + componentCount * 2];
      final spectralEnd = bytes[dataOffset + 2 + componentCount * 2];
      final ahAl = bytes[dataOffset + 3 + componentCount * 2];
      final scanStart = dataEnd;
      var position = scanStart;
      while (position < bytes.length) {
        if (bytes[position] != 0xFF) {
          position++;
          continue;
        }
        var next = position + 1;
        while (next < bytes.length && bytes[next] == 0xFF) {
          next++;
        }
        if (next >= bytes.length) {
          throw const FormatException(
            'JPEG scan data ends with a partial marker.',
          );
        }
        final nextMarker = bytes[next];
        if (nextMarker == 0x00 || (nextMarker >= 0xD0 && nextMarker <= 0xD7)) {
          position = next + 1;
          continue;
        }
        break;
      }
      final scanDataLength = position - scanStart;
      scans.add(
        JpegScan(
          index: scans.length + 1,
          components: List<JpegScanComponent>.unmodifiable(scanComponents),
          spectralStart: spectralStart,
          spectralEnd: spectralEnd,
          successiveHigh: (ahAl >> 4) & 0x0F,
          successiveLow: ahAl & 0x0F,
          dataOffset: scanStart,
          dataLength: scanDataLength,
        ),
      );
      scanDataTotal += scanDataLength;
      detail =
          '$componentCount component(s) · Ss $spectralStart · '
          'Se $spectralEnd · Ah ${(ahAl >> 4) & 0x0F} · '
          'Al ${ahAl & 0x0F} · scan data $scanDataLength B';
      segments.add(
        JpegSegment(
          index: segments.length,
          marker: marker,
          name: name,
          offset: markerStart,
          length: length,
          dataLength: dataLength,
          dataOffset: dataOffset,
          detail: detail,
        ),
      );
      offset = position;
      continue;
    } else if (marker == 0xE0) {
      if (_jpegStartsWith(bytes, dataOffset, const [
        0x4A,
        0x46,
        0x49,
        0x46,
        0x00,
      ])) {
        hasJfif = true;
        if (dataLength >= 12) {
          final major = bytes[dataOffset + 5];
          final minor = bytes[dataOffset + 6];
          final units = bytes[dataOffset + 7];
          final xDensity = _jpegU16(bytes, dataOffset + 8);
          final yDensity = _jpegU16(bytes, dataOffset + 10);
          detail =
              'JFIF $major.${minor.toString().padLeft(2, '0')} · '
              'density ${xDensity}x$yDensity · units $units';
        } else {
          detail = 'JFIF';
        }
      } else {
        detail = 'APP0 ($dataLength B)';
      }
    } else if (marker == 0xE1) {
      if (_jpegStartsWith(bytes, dataOffset, const [
        0x45,
        0x78,
        0x69,
        0x66,
        0,
        0,
      ])) {
        hasExif = true;
        detail = 'Exif';
      } else if (_jpegStartsWith(
        bytes,
        dataOffset,
        latin1.encode('http://ns.adobe.com/xap/1.0/\u0000'),
      )) {
        hasXmp = true;
        detail = 'XMP';
      } else {
        detail = 'APP1 ($dataLength B)';
      }
    } else if (marker == 0xE2) {
      if (_jpegStartsWith(
        bytes,
        dataOffset,
        latin1.encode('ICC_PROFILE\u0000'),
      )) {
        hasIcc = true;
        detail = 'ICC profile';
      } else {
        detail = 'APP2 ($dataLength B)';
      }
    } else if (marker >= 0xE3 && marker <= 0xEF) {
      detail = '$name ($dataLength B)';
    } else if (marker == 0xFE) {
      final comment = utf8.decode(
        bytes.sublist(dataOffset, dataEnd),
        allowMalformed: true,
      );
      comments.add(comment);
      detail = comment.isEmpty ? '(empty comment)' : comment;
    } else if (marker == 0xDD) {
      if (dataLength != 2) {
        throw const FormatException('JPEG DRI segment must be 2 bytes.');
      }
      restartInterval = _jpegU16(bytes, dataOffset);
      detail = 'restart interval $restartInterval MCU(s)';
    } else if (marker == 0xDC) {
      detail = 'DNL ($dataLength B)';
    }
    segments.add(
      JpegSegment(
        index: segments.length,
        marker: marker,
        name: name,
        offset: markerStart,
        length: length,
        dataLength: dataLength,
        dataOffset: dataOffset,
        detail: detail,
      ),
    );
    offset = dataEnd;
  }
  if (eoiOffset < 0) {
    throw const FormatException('JPEG is missing its EOI marker.');
  }
  final parsedFrame = frame;
  if (parsedFrame == null) {
    throw const FormatException('JPEG contains no SOF frame header.');
  }
  if (scans.isEmpty) {
    throw const FormatException('JPEG contains no SOS scan segment.');
  }
  if (offset < bytes.length) {
    warnings.add('${bytes.length - offset} trailing byte(s) after EOI.');
  }
  if (quantTables.isEmpty) {
    warnings.add('JPEG contains no quantization tables.');
  }
  if (huffmanTables.isEmpty) {
    warnings.add('JPEG contains no Huffman tables.');
  }
  return JpegInfo(
    fileSize: bytes.length,
    segments: List<JpegSegment>.unmodifiable(segments),
    frame: parsedFrame,
    quantTables: List<JpegQuantTable>.unmodifiable(quantTables),
    huffmanTables: List<JpegHuffmanTable>.unmodifiable(huffmanTables),
    scans: List<JpegScan>.unmodifiable(scans),
    comments: List<String>.unmodifiable(comments),
    restartInterval: restartInterval,
    hasJfif: hasJfif,
    hasExif: hasExif,
    hasXmp: hasXmp,
    hasIcc: hasIcc,
    scanDataTotal: scanDataTotal,
    eoiOffset: eoiOffset,
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanJpegBase64(String input) {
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

/// Decodes Base64 JPEG bytes, accepting whitespace and data URLs.
Uint8List decodeJpegBase64(String input) {
  if (input.length > jpegMaxBase64Characters) {
    throw ArgumentError(
      'JPEG Base64 input must be at most $jpegMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanJpegBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('JPEG Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 JPEG data and inspects its segments, frame, and scans.
JpegInfo inspectJpegBase64(String input) {
  return parseJpegBytes(decodeJpegBase64(input));
}

class JpegInspectorScreen extends StatefulWidget {
  const JpegInspectorScreen({super.key});

  @override
  State<JpegInspectorScreen> createState() => _JpegInspectorScreenState();
}

class _JpegInspectorScreenState extends State<JpegInspectorScreen> {
  static const String _sampleBase64 =
      '/9j/4AAQSkZJRgABAQAAAQABAAD/2wCEAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcUFhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSgBBwcHCggKEwoKEygaFhooKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKP/AABEIAAgAEAMBEQACEQEDEQH/xAGiAAABBQEBAQEBAQAAAAAAAAAAAQIDBAUGBwgJCgsQAAIBAwMCBAMFBQQEAAABfQECAwAEEQUSITFBBhNRYQcicRQygZGhCCNCscEVUtHwJDNicoIJChYXGBkaJSYnKCkqNDU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6g4SFhoeIiYqSk5SVlpeYmZqio6Slpqeoqaqys7S1tre4ubrCw8TFxsfIycrS09TV1tfY2drh4uPk5ebn6Onq8fLz9PX29/j5+gEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoLEQACAQIEBAMEBwUEBAABAncAAQIDEQQFITEGEkFRB2FxEyIygQgUQpGhscEJIzNS8BVictEKFiQ04SXxFxgZGiYnKCkqNTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqCg4SFhoeIiYqSk5SVlpeYmZqio6Slpqeoqaqys7S1tre4ubrCw8TFxsfIycrS09TV1tfY2dri4+Tl5ufo6ery8/T19vf4+fr/4QAURXhpZgAASUkqAAgAAAAAAAAA//4AE0RleG9yIEpQRUcgc2FtcGxl/9oADAMBAAIRAxEAPwDntJ+Hf3f3P6V9lXzzzPmcq4j21Oz0n4d/d/c/pXjV888z9JyriPbU/wD/2Q==';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    JpegInfo? info;
    var error = '';
    try {
      info = inspectJpegBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var detailLines = '';
    var segmentLines = '';
    if (info != null) {
      final frame = info.frame;
      summary =
          'JPEG · ${info.dimensionsText} · ${frame.precision}-bit · '
          '${frame.components.length} component(s) · ${frame.label} · '
          '${info.isProgressive ? 'progressive' : 'sequential'}\n'
          'Segments: ${info.segments.length} · APP segments: '
          '${info.appSegmentCount} · Scans: ${info.scans.length} · '
          'Scan data: ${info.scanDataTotal} B · File: ${info.fileSize} bytes\n'
          'JFIF: ${info.hasJfif ? 'yes' : 'no'} · '
          'Exif: ${info.hasExif ? 'yes' : 'no'} · '
          'XMP: ${info.hasXmp ? 'yes' : 'no'} · '
          'ICC: ${info.hasIcc ? 'yes' : 'no'} · '
          'Restart interval: ${info.restartInterval ?? 'none'} · '
          'Comments: ${info.comments.length}'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      final details = <String>[
        'Frame: ${frame.label} · ${frame.width}x${frame.height} · '
            'precision ${frame.precision} · ${frame.components.length} component(s)',
        'Components: ${frame.components.map((component) => '#${component.index} id ${component.id} ${component.samplingText} q${component.quantizationTableId}').join(', ')}',
        'Quantization tables: ${info.quantTables.length}'
            '${info.quantTables.isEmpty ? '' : ' · ${info.quantTables.map((table) => 'id ${table.id} ${table.precision}-bit (${table.minValue}..${table.maxValue})').join(', ')}'}',
        'Huffman tables: ${info.huffmanTables.length}'
            '${info.huffmanTables.isEmpty ? '' : ' · ${info.huffmanTables.map((table) => '${table.label} (${table.symbolCount} symbols)').join(', ')}'}',
        'Scans: ${info.scans.length}'
            '${info.scans.isEmpty ? '' : ' · ${info.scans.map((scan) => '#${scan.index} components ${scan.components.map((component) => '${component.id} (DC${component.dcTable}/AC${component.acTable})').join(', ')} · Ss ${scan.spectralStart} Se ${scan.spectralEnd} Ah ${scan.successiveHigh} Al ${scan.successiveLow} · ${scan.dataLength} B @${scan.dataOffset}').join('; ')}'}',
        'EOI offset: ${info.eoiOffset} · Comments: '
            '${info.comments.isEmpty ? 'none' : info.comments.join(' | ')}',
      ];
      detailLines = details.join('\n');
      segmentLines = info.segments
          .map(
            (segment) =>
                '#${segment.index} ${segment.name} @${segment.offset} · '
                'length ${segment.length} · data ${segment.dataLength} B'
                '${segment.detail.isEmpty ? '' : ' · ${segment.detail}'}',
          )
          .join('\n');
    }
    final report = '$summary\n\n$detailLines\n\nSegments\n$segmentLines';
    return Scaffold(
      appBar: AppBar(title: const Text('JPEG Segment Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect JPEG files from Base64: markers, JFIF/Exif/XMP/ICC APP '
            'segments, comments, quantization and Huffman tables, frame '
            'components, scan headers, and scan data.',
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
              labelText: 'JPEG Base64',
              helperText: 'Base64 of a .jpg or .jpeg file (max 1 MB).',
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
                            'JPEG summary',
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
                      'JPEG details',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      detailLines,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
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
                      'Segments (${info.segments.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      segmentLines,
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
