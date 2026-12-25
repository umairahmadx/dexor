import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int axmlMaxInputBytes = 2000000;
const int axmlMaxBase64Characters = 4000000;
const int _axmlNoIndex = 0xFFFFFFFF;
const int _axmlStringPoolUtf8Flag = 0x100;

const Map<int, String> _axmlChunkNames = {
  0x0003: 'XML',
  0x0001: 'String pool',
  0x0180: 'Resource map',
  0x0100: 'Namespace start',
  0x0101: 'Namespace end',
  0x0102: 'Start element',
  0x0103: 'End element',
  0x0104: 'CDATA',
};

const Map<int, String> _axmlValueTypeNames = {
  0x00: 'null',
  0x01: 'reference',
  0x02: 'attribute',
  0x03: 'string',
  0x04: 'float',
  0x05: 'dimension',
  0x06: 'fraction',
  0x07: 'dynamic reference',
  0x08: 'dynamic attribute',
  0x10: 'int dec',
  0x11: 'int hex',
  0x12: 'boolean',
  0x1C: 'color ARGB8',
  0x1D: 'color RGB8',
  0x1E: 'color ARGB4',
  0x1F: 'color RGB4',
};

int _axmlU16(List<int> bytes, int offset, String context) {
  if (offset < 0 || offset + 2 > bytes.length) {
    throw FormatException('AXML $context is truncated.');
  }
  return bytes[offset] | (bytes[offset + 1] << 8);
}

int _axmlU32(List<int> bytes, int offset, String context) {
  if (offset < 0 || offset + 4 > bytes.length) {
    throw FormatException('AXML $context is truncated.');
  }
  return bytes[offset] |
      (bytes[offset + 1] << 8) |
      (bytes[offset + 2] << 16) |
      (bytes[offset + 3] << 24);
}

String _axmlHex(int value, int width) {
  return '0x${value.toRadixString(16).padLeft(width, '0')}';
}

class AxmlAttribute {
  const AxmlAttribute({
    required this.namespaceUri,
    required this.namespacePrefix,
    required this.name,
    required this.resourceId,
    required this.rawValue,
    required this.value,
    required this.valueType,
    required this.valueTypeName,
  });

  final String? namespaceUri;
  final String? namespacePrefix;
  final String name;
  final int? resourceId;
  final String? rawValue;
  final String value;
  final int valueType;
  final String valueTypeName;

  String get qualifiedName {
    if (namespacePrefix != null) return '$namespacePrefix:$name';
    if (namespaceUri != null) return '{$namespaceUri}$name';
    return name;
  }

  String get displayValue => valueType == 0x03 ? '"$value"' : value;
}

class AxmlElement {
  const AxmlElement({
    required this.name,
    required this.namespaceUri,
    required this.namespacePrefix,
    required this.attributes,
    required this.children,
    required this.lineNumber,
    required this.depth,
    required this.textContent,
  });

  final String name;
  final String? namespaceUri;
  final String? namespacePrefix;
  final List<AxmlAttribute> attributes;
  final List<AxmlElement> children;
  final int? lineNumber;
  final int depth;
  final String textContent;

  String get qualifiedName {
    if (namespacePrefix != null) return '$namespacePrefix:$name';
    if (namespaceUri != null) return '{$namespaceUri}$name';
    return name;
  }
}

class AxmlNamespace {
  const AxmlNamespace({required this.prefix, required this.uri});

  final String prefix;
  final String uri;
}

class AxmlChunk {
  const AxmlChunk({
    required this.index,
    required this.type,
    required this.typeName,
    required this.offset,
    required this.headerSize,
    required this.size,
    required this.lineNumber,
  });

  final int index;
  final int type;
  final String typeName;
  final int offset;
  final int headerSize;
  final int size;
  final int? lineNumber;
}

class AxmlInfo {
  const AxmlInfo({
    required this.fileSize,
    required this.declaredSize,
    required this.strings,
    required this.resourceIds,
    required this.stringPoolFlags,
    required this.styleCount,
    required this.namespaces,
    required this.roots,
    required this.chunks,
    required this.elementCount,
    required this.attributeCount,
    required this.maxDepth,
    required this.warnings,
  });

  final int fileSize;
  final int declaredSize;
  final List<String> strings;
  final List<int> resourceIds;
  final int stringPoolFlags;
  final int styleCount;
  final List<AxmlNamespace> namespaces;
  final List<AxmlElement> roots;
  final List<AxmlChunk> chunks;
  final int elementCount;
  final int attributeCount;
  final int maxDepth;
  final List<String> warnings;

  bool get isUtf8 => (stringPoolFlags & _axmlStringPoolUtf8Flag) != 0;
  String get stringEncoding => isUtf8 ? 'UTF-8' : 'UTF-16';

  Iterable<AxmlElement> get allElements sync* {
    Iterable<AxmlElement> walk(List<AxmlElement> elements) sync* {
      for (final element in elements) {
        yield element;
        yield* walk(element.children);
      }
    }

    yield* walk(roots);
  }
}

class _ParsedStringPool {
  _ParsedStringPool({
    required this.strings,
    required this.flags,
    required this.styleCount,
  });

  final List<String> strings;
  final int flags;
  final int styleCount;
}

_ParsedStringPool _axmlParseStringPool(
  List<int> bytes,
  int offset,
  int headerSize,
  int size,
) {
  if (headerSize < 28 || size < 28) {
    throw const FormatException('AXML string pool header is too short.');
  }
  final chunkEnd = offset + size;
  final stringCount = _axmlU32(bytes, offset + 8, 'string count');
  final styleCount = _axmlU32(bytes, offset + 12, 'style count');
  final flags = _axmlU32(bytes, offset + 16, 'string pool flags');
  final stringsStart = _axmlU32(bytes, offset + 20, 'strings start');
  if (stringCount > 200000) {
    throw FormatException('Unreasonable AXML string count $stringCount.');
  }
  if (headerSize + stringCount * 4 > size) {
    throw const FormatException('AXML string offset table is truncated.');
  }
  final isUtf8 = (flags & _axmlStringPoolUtf8Flag) != 0;
  final strings = <String>[];
  for (var index = 0; index < stringCount; index++) {
    final stringOffset = _axmlU32(
      bytes,
      offset + headerSize + index * 4,
      'string offset $index',
    );
    if (stringsStart == 0 && stringCount > 0) {
      throw const FormatException('AXML string data offset is zero.');
    }
    final dataStart = offset + stringsStart + stringOffset;
    if (dataStart < offset + headerSize ||
        dataStart >= chunkEnd ||
        dataStart >= bytes.length) {
      throw FormatException('AXML string $index offset is out of bounds.');
    }
    if (isUtf8) {
      var cursor = dataStart;
      int readLength8() {
        if (cursor >= chunkEnd) {
          throw const FormatException('AXML UTF-8 string length is truncated.');
        }
        final first = bytes[cursor++];
        if ((first & 0x80) == 0) return first;
        if (cursor >= chunkEnd) {
          throw const FormatException(
            'AXML UTF-8 string extended length is truncated.',
          );
        }
        final second = bytes[cursor++];
        return ((first & 0x7F) << 8) | second;
      }

      readLength8();
      final byteLength = readLength8();
      if (cursor + byteLength > chunkEnd) {
        throw FormatException('AXML UTF-8 string $index is truncated.');
      }
      final data = bytes.sublist(cursor, cursor + byteLength);
      try {
        strings.add(utf8.decode(data));
      } on FormatException {
        throw FormatException('AXML string $index is not valid UTF-8.');
      }
    } else {
      var cursor = dataStart;
      var unitLength = _axmlU16(bytes, cursor, 'UTF-16 string $index length');
      cursor += 2;
      if ((unitLength & 0x8000) != 0) {
        final low = _axmlU16(
          bytes,
          cursor,
          'UTF-16 string $index extended length',
        );
        cursor += 2;
        unitLength = ((unitLength & 0x7FFF) << 16) | low;
      }
      if (cursor + unitLength * 2 > chunkEnd) {
        throw FormatException('AXML UTF-16 string $index is truncated.');
      }
      final codeUnits = <int>[];
      for (var pos = 0; pos < unitLength; pos++) {
        codeUnits.add(
          bytes[cursor + pos * 2] | (bytes[cursor + pos * 2 + 1] << 8),
        );
      }
      strings.add(String.fromCharCodes(codeUnits));
    }
  }
  return _ParsedStringPool(
    strings: List<String>.unmodifiable(strings),
    flags: flags,
    styleCount: styleCount,
  );
}

int _axmlSigned32(int value) {
  if (value >= 0x80000000) return value - 0x100000000;
  return value;
}

String _axmlFormatTypedValue(List<String> strings, int dataType, int data) {
  switch (dataType) {
    case 0x00:
      return 'null';
    case 0x01:
      return '@${_axmlHex(data, 8)}';
    case 0x02:
      return '?${_axmlHex(data, 8)}';
    case 0x03:
      if (data < 0 || data >= strings.length) {
        throw FormatException('AXML string value index $data is out of range.');
      }
      return strings[data];
    case 0x04:
      final dataBytes = ByteData(4)..setUint32(0, data, Endian.little);
      return dataBytes.getFloat32(0, Endian.little).toString();
    case 0x05:
    case 0x06:
      return _axmlHex(data, 8);
    case 0x07:
      return '@${_axmlHex(data, 8)} (dynamic)';
    case 0x08:
      return '?${_axmlHex(data, 8)} (dynamic)';
    case 0x10:
      return _axmlSigned32(data).toString();
    case 0x11:
      return _axmlHex(data, 8);
    case 0x12:
      return data == 0 ? 'false' : 'true';
    case 0x1C:
      return '#${data.toRadixString(16).padLeft(8, '0')}';
    case 0x1D:
      return '#ff${data.toRadixString(16).padLeft(6, '0')}';
    case 0x1E:
      return '#${(data & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0')}';
    case 0x1F:
      return '#ff${(data & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    default:
      return _axmlHex(data, 8);
  }
}

class _AxmlElementFrame {
  _AxmlElementFrame({
    required this.name,
    required this.nameIndex,
    required this.namespaceUri,
    required this.namespacePrefix,
    required this.attributes,
    required this.lineNumber,
    required this.depth,
  });

  final String name;
  final int nameIndex;
  final String? namespaceUri;
  final String? namespacePrefix;
  final List<AxmlAttribute> attributes;
  final int? lineNumber;
  final int depth;
  final List<AxmlElement> children = [];
  final StringBuffer text = StringBuffer();

  AxmlElement build() {
    return AxmlElement(
      name: name,
      namespaceUri: namespaceUri,
      namespacePrefix: namespacePrefix,
      attributes: List<AxmlAttribute>.unmodifiable(attributes),
      children: List<AxmlElement>.unmodifiable(children),
      lineNumber: lineNumber,
      depth: depth,
      textContent: text.toString(),
    );
  }
}

void _validateAxmlBytes(List<int> input) {
  if (input.isEmpty) {
    throw const FormatException('AXML input is empty.');
  }
  if (input.length < 8) {
    throw const FormatException('AXML input is too short for its header.');
  }
  if (input.length > axmlMaxInputBytes) {
    throw ArgumentError('AXML input must be at most $axmlMaxInputBytes bytes.');
  }
  for (final byte in input) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('AXML bytes must be between 0 and 255.');
    }
  }
}

String _axmlStringIndex(List<String> strings, int index, String context) {
  if (index < 0 || index >= strings.length) {
    throw FormatException('AXML $context string index $index is out of range.');
  }
  return strings[index];
}

/// Parses Android Binary XML (AXML) bytes into a chunk and element tree model.
AxmlInfo parseAxmlBytes(List<int> input) {
  _validateAxmlBytes(input);
  final bytes = Uint8List.fromList(input);
  final rootType = _axmlU16(bytes, 0, 'XML chunk type');
  if (rootType != 0x0003) {
    throw FormatException(
      'Invalid AXML root chunk type ${_axmlHex(rootType, 4)}; expected 0x0003.',
    );
  }
  final rootHeaderSize = _axmlU16(bytes, 2, 'XML chunk header size');
  if (rootHeaderSize < 8) {
    throw const FormatException('AXML root chunk header size is too small.');
  }
  final declaredSize = _axmlU32(bytes, 4, 'XML chunk size');
  if (declaredSize < rootHeaderSize) {
    throw FormatException('AXML declared size $declaredSize is too small.');
  }
  if (declaredSize > bytes.length) {
    throw const FormatException('AXML declared size exceeds input length.');
  }
  final warnings = <String>[];
  if (declaredSize < bytes.length) {
    warnings.add(
      '${bytes.length - declaredSize} trailing byte(s) after AXML size.',
    );
  }
  final rootChunks = <AxmlChunk>[
    AxmlChunk(
      index: 0,
      type: rootType,
      typeName: _axmlChunkNames[rootType]!,
      offset: 0,
      headerSize: rootHeaderSize,
      size: declaredSize,
      lineNumber: null,
    ),
  ];
  List<String>? strings;
  var stringPoolFlags = 0;
  var styleCount = 0;
  var resourceIds = const <int>[];
  var offset = rootHeaderSize;
  while (offset < declaredSize) {
    if (offset + 8 > declaredSize) {
      throw const FormatException('AXML chunk header is truncated.');
    }
    final type = _axmlU16(bytes, offset, 'chunk type');
    final headerSize = _axmlU16(bytes, offset + 2, 'chunk header size');
    final size = _axmlU32(bytes, offset + 4, 'chunk size');
    if (size < 8 || headerSize < 8 || headerSize > size) {
      throw FormatException(
        'Invalid AXML chunk at offset $offset (type ${_axmlHex(type, 4)}, '
        'header $headerSize, size $size).',
      );
    }
    if (offset + size > declaredSize) {
      throw FormatException(
        'AXML chunk at offset $offset exceeds declared XML size.',
      );
    }
    int? lineNumber;
    final isNodeChunk = type >= 0x0100 && type <= 0x0104;
    if (isNodeChunk && headerSize >= 12 && size >= 12) {
      lineNumber = _axmlU32(bytes, offset + 8, 'chunk line number');
    }
    final chunkIndex = rootChunks.length;
    rootChunks.add(
      AxmlChunk(
        index: chunkIndex,
        type: type,
        typeName: _axmlChunkNames[type] ?? 'Unknown (${_axmlHex(type, 4)})',
        offset: offset,
        headerSize: headerSize,
        size: size,
        lineNumber: lineNumber,
      ),
    );
    if (type == 0x0001) {
      if (strings != null) {
        warnings.add('Additional AXML string pool at offset $offset ignored.');
      } else {
        final pool = _axmlParseStringPool(bytes, offset, headerSize, size);
        strings = pool.strings;
        stringPoolFlags = pool.flags;
        styleCount = pool.styleCount;
      }
    } else if (type == 0x0180) {
      if (resourceIds.isNotEmpty) {
        warnings.add('Additional AXML resource map at offset $offset ignored.');
      } else {
        final count = (size - headerSize) ~/ 4;
        final ids = <int>[];
        for (var index = 0; index < count; index++) {
          ids.add(
            _axmlU32(
              bytes,
              offset + headerSize + index * 4,
              'resource map entry $index',
            ),
          );
        }
        resourceIds = List<int>.unmodifiable(ids);
      }
    }
    offset += size;
  }
  if (strings == null) {
    throw const FormatException('AXML is missing a string pool chunk.');
  }
  final stringPool = strings;
  final activePrefixByUri = <String, String>{};
  final namespaces = <AxmlNamespace>[];
  final stack = <_AxmlElementFrame>[];
  final roots = <AxmlElement>[];
  var elementCount = 0;
  var attributeCount = 0;
  var maxDepth = 0;

  for (var index = 1; index < rootChunks.length; index++) {
    final chunk = rootChunks[index];
    final chunkOffset = chunk.offset;
    final chunkEnd = chunkOffset + chunk.size;
    final headerSize = chunk.headerSize;
    if (chunk.type == 0x0100 || chunk.type == 0x0101) {
      final ext = chunkOffset + headerSize;
      if (ext + 8 > chunkEnd) {
        throw const FormatException('AXML namespace chunk is truncated.');
      }
      final prefixIndex = _axmlU32(bytes, ext, 'namespace prefix');
      final uriIndex = _axmlU32(bytes, ext + 4, 'namespace URI');
      final prefix = _axmlStringIndex(
        stringPool,
        prefixIndex,
        'namespace prefix',
      );
      final uri = _axmlStringIndex(stringPool, uriIndex, 'namespace URI');
      if (chunk.type == 0x0100) {
        activePrefixByUri[uri] = prefix;
        namespaces.add(AxmlNamespace(prefix: prefix, uri: uri));
      } else {
        if (activePrefixByUri[uri] != prefix) {
          warnings.add(
            'Namespace end for "$prefix" did not match an active URI.',
          );
        }
        activePrefixByUri.remove(uri);
      }
    } else if (chunk.type == 0x0102) {
      final ext = chunkOffset + headerSize;
      if (ext + 20 > chunkEnd) {
        throw const FormatException('AXML start element chunk is truncated.');
      }
      final nsIndex = _axmlU32(bytes, ext, 'element namespace');
      final nameIndex = _axmlU32(bytes, ext + 4, 'element name');
      final attributeStart = _axmlU16(bytes, ext + 8, 'attribute start');
      final attributeSize = _axmlU16(bytes, ext + 10, 'attribute size');
      final attributeCountInChunk = _axmlU16(
        bytes,
        ext + 12,
        'attribute count',
      );
      final name = _axmlStringIndex(stringPool, nameIndex, 'element name');
      String? nsUri;
      if (nsIndex != _axmlNoIndex) {
        nsUri = _axmlStringIndex(stringPool, nsIndex, 'element namespace');
      }
      final nsPrefix = nsUri == null ? null : activePrefixByUri[nsUri];
      if (nsUri != null && nsPrefix == null) {
        warnings.add('Unresolved namespace URI "$nsUri" on element <$name>.');
      }
      if (attributeSize < 20 || attributeStart < 20) {
        throw FormatException(
          'Invalid AXML attribute layout on <$name> '
          '(start $attributeStart, size $attributeSize).',
        );
      }
      final attributesBase = ext + attributeStart;
      if (attributeCountInChunk > 100000 ||
          attributesBase + attributeCountInChunk * attributeSize > chunkEnd) {
        throw FormatException('AXML attributes on <$name> are out of bounds.');
      }
      final attributes = <AxmlAttribute>[];
      for (var attrIndex = 0; attrIndex < attributeCountInChunk; attrIndex++) {
        final attrOffset = attributesBase + attrIndex * attributeSize;
        final attrNsIndex = _axmlU32(bytes, attrOffset, 'attribute namespace');
        final attrNameIndex = _axmlU32(bytes, attrOffset + 4, 'attribute name');
        final rawValueIndex = _axmlU32(
          bytes,
          attrOffset + 8,
          'attribute raw value',
        );
        final valueSize = _axmlU16(
          bytes,
          attrOffset + 12,
          'attribute value size',
        );
        final valueType = bytes[attrOffset + 15];
        final valueData = _axmlU32(
          bytes,
          attrOffset + 16,
          'attribute value data',
        );
        if (valueSize < 8) {
          warnings.add(
            'Attribute "${_axmlStringIndex(stringPool, attrNameIndex, 'attribute name')}" '
            'on <$name> has unusual Res_value size $valueSize.',
          );
        }
        final attrName = _axmlStringIndex(
          stringPool,
          attrNameIndex,
          'attribute name',
        );
        String? attrNsUri;
        if (attrNsIndex != _axmlNoIndex) {
          attrNsUri = _axmlStringIndex(
            stringPool,
            attrNsIndex,
            'attribute namespace',
          );
        }
        final attrPrefix = attrNsUri == null
            ? null
            : activePrefixByUri[attrNsUri];
        String? rawValue;
        if (rawValueIndex != _axmlNoIndex) {
          rawValue = _axmlStringIndex(
            stringPool,
            rawValueIndex,
            'attribute raw value',
          );
        }
        final value = _axmlFormatTypedValue(stringPool, valueType, valueData);
        int? resourceId;
        if (attrNameIndex < resourceIds.length) {
          final candidate = resourceIds[attrNameIndex];
          if (candidate != 0) resourceId = candidate;
        }
        attributes.add(
          AxmlAttribute(
            namespaceUri: attrNsUri,
            namespacePrefix: attrPrefix,
            name: attrName,
            resourceId: resourceId,
            rawValue: rawValue,
            value: value,
            valueType: valueType,
            valueTypeName:
                _axmlValueTypeNames[valueType] ??
                'type ${_axmlHex(valueType, 2)}',
          ),
        );
      }
      final depth = stack.length;
      if (depth > maxDepth) maxDepth = depth;
      final frame = _AxmlElementFrame(
        name: name,
        nameIndex: nameIndex,
        namespaceUri: nsUri,
        namespacePrefix: nsPrefix,
        attributes: attributes,
        lineNumber: chunk.lineNumber,
        depth: depth,
      );
      stack.add(frame);
      elementCount++;
      attributeCount += attributes.length;
    } else if (chunk.type == 0x0103) {
      final ext = chunkOffset + headerSize;
      if (ext + 8 > chunkEnd) {
        throw const FormatException('AXML end element chunk is truncated.');
      }
      final nsIndex = _axmlU32(bytes, ext, 'end element namespace');
      final nameIndex = _axmlU32(bytes, ext + 4, 'end element name');
      final name = _axmlStringIndex(stringPool, nameIndex, 'end element name');
      if (nsIndex != _axmlNoIndex) {
        _axmlStringIndex(stringPool, nsIndex, 'end element namespace');
      }
      if (stack.isEmpty) {
        throw FormatException('Unexpected AXML end element </$name>.');
      }
      final frame = stack.removeLast();
      if (frame.nameIndex != nameIndex || frame.name != name) {
        throw FormatException(
          'Mismatched AXML end element </$name> for <${frame.name}>.',
        );
      }
      final element = frame.build();
      if (stack.isEmpty) {
        roots.add(element);
      } else {
        stack.last.children.add(element);
      }
    } else if (chunk.type == 0x0104) {
      final ext = chunkOffset + headerSize;
      if (ext + 4 > chunkEnd) {
        throw const FormatException('AXML CDATA chunk is truncated.');
      }
      final dataIndex = _axmlU32(bytes, ext, 'CDATA string');
      if (dataIndex != _axmlNoIndex) {
        final text = _axmlStringIndex(stringPool, dataIndex, 'CDATA string');
        if (stack.isEmpty) {
          warnings.add('AXML CDATA outside an element was ignored.');
        } else {
          stack.last.text.write(text);
        }
      }
    } else if (chunk.type != 0x0003) {
      if (chunk.type != 0x0001 && chunk.type != 0x0180) {
        warnings.add(
          'Unsupported AXML chunk ${_axmlHex(chunk.type, 4)} at offset '
          '${chunk.offset} was skipped.',
        );
      }
    }
  }
  if (stack.isNotEmpty) {
    throw FormatException(
      'AXML ended with unclosed element <${stack.last.name}>.',
    );
  }
  if (roots.isEmpty) {
    throw const FormatException('AXML contains no root element.');
  }
  return AxmlInfo(
    fileSize: bytes.length,
    declaredSize: declaredSize,
    strings: List<String>.unmodifiable(stringPool),
    resourceIds: resourceIds,
    stringPoolFlags: stringPoolFlags,
    styleCount: styleCount,
    namespaces: List<AxmlNamespace>.unmodifiable(namespaces),
    roots: List<AxmlElement>.unmodifiable(roots),
    chunks: List<AxmlChunk>.unmodifiable(rootChunks),
    elementCount: elementCount,
    attributeCount: attributeCount,
    maxDepth: maxDepth,
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _axmlAttributeText(AxmlAttribute attribute) {
  final resource = attribute.resourceId == null
      ? ''
      : '(${_axmlHex(attribute.resourceId!, 8)})';
  return '${attribute.qualifiedName}$resource=${attribute.displayValue}';
}

void _axmlRenderElement(AxmlElement element, int indent, List<String> lines) {
  final prefix = '  ' * indent;
  final attrs = element.attributes.map(_axmlAttributeText).join(' ');
  final line = element.lineNumber == null ? '' : ' [L${element.lineNumber}]';
  lines.add(
    '$prefix${element.qualifiedName}$line'
    '${attrs.isEmpty ? '' : ' $attrs'}',
  );
  if (element.textContent.isNotEmpty) {
    lines.add('$prefix  text: ${element.textContent}');
  }
  for (final child in element.children) {
    _axmlRenderElement(child, indent + 1, lines);
  }
}

/// Renders the parsed AXML element tree as indented human-readable lines.
String renderAxmlTree(AxmlInfo info) {
  final lines = <String>[];
  for (final root in info.roots) {
    _axmlRenderElement(root, 0, lines);
  }
  return lines.join('\n');
}

/// Decodes Base64 AXML bytes and inspects the binary XML tree.
AxmlInfo inspectAxmlBase64(String input) {
  return parseAxmlBytes(decodeAxmlBase64(input));
}

String _cleanAxmlBase64(String input) {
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

/// Decodes Base64 AXML data, accepting whitespace and data URLs.
Uint8List decodeAxmlBase64(String input) {
  if (input.length > axmlMaxBase64Characters) {
    throw ArgumentError(
      'AXML Base64 input must be at most $axmlMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanAxmlBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('AXML Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

class AxmlInspectorScreen extends StatefulWidget {
  const AxmlInspectorScreen({super.key});

  @override
  State<AxmlInspectorScreen> createState() => _AxmlInspectorScreenState();
}

class _AxmlInspectorScreenState extends State<AxmlInspectorScreen> {
  static const String _sampleBase64 =
      'AwAIADQHAAABABwAGAQAABwAAAAAAAAAAAAAAIwAAAAAAAAAAAAAAA4AAAAaAAAAMgAAAEYAAABgAAAAegAAAKAAAADWAAAA9AAAAAIBAAAKAQAAJgEAADYBAABKAQAAXAEAAJQBAADYAQAAEgIAACwCAABAAgAAZAIAALwCAADaAgAA7gIAAAADAAA0AwAAaAMAAAUAbABhAGIAZQBsAAAABABuAGEAbQBlAAAACgBkAGUAYgB1AGcAZwBhAGIAbABlAAAACABlAHgAcABvAHIAdABlAGQAAAALAHYAZQByAHMAaQBvAG4AQwBvAGQAZQAAAAsAdgBlAHIAcwBpAG8AbgBOAGEAbQBlAAAAEQBjAG8AbQBwAGkAbABlAFMAZABrAFYAZQByAHMAaQBvAG4AAAAZAGMAbwBtAHAAaQBsAGUAUwBkAGsAVgBlAHIAcwBpAG8AbgBDAG8AZABlAG4AYQBtAGUAAAANAC4ATQBhAGkAbgBBAGMAdABpAHYAaQB0AHkAAAAFADEALgAyAC4AMwAAAAIAMQA2AAAADABEAGUAeABvAHIAIABTAGEAbQBwAGwAZQAAAAYAYQBjAHQAaQBvAG4AAAAIAGEAYwB0AGkAdgBpAHQAeQAAAAcAYQBuAGQAcgBvAGkAZAAAABoAYQBuAGQAcgBvAGkAZAAuAGkAbgB0AGUAbgB0AC4AYQBjAHQAaQBvAG4ALgBNAEEASQBOAAAAIABhAG4AZAByAG8AaQBkAC4AaQBuAHQAZQBuAHQALgBjAGEAdABlAGcAbwByAHkALgBMAEEAVQBOAEMASABFAFIAAAAbAGEAbgBkAHIAbwBpAGQALgBwAGUAcgBtAGkAcwBzAGkAbwBuAC4ASQBOAFQARQBSAE4ARQBUAAAACwBhAHAAcABsAGkAYwBhAHQAaQBvAG4AAAAIAGMAYQB0AGUAZwBvAHIAeQAAABAAYwBvAG0ALgBkAGUAeABvAHIALgBzAGEAbQBwAGwAZQAAACoAaAB0AHQAcAA6AC8ALwBzAGMAaABlAG0AYQBzAC4AYQBuAGQAcgBvAGkAZAAuAGMAbwBtAC8AYQBwAGsALwByAGUAcwAvAGEAbgBkAHIAbwBpAGQAAAANAGkAbgB0AGUAbgB0AC0AZgBpAGwAdABlAHIAAAAIAG0AYQBuAGkAZgBlAHMAdAAAAAcAcABhAGMAawBhAGcAZQAAABgAcABsAGEAdABmAG8AcgBtAEIAdQBpAGwAZABWAGUAcgBzAGkAbwBuAEMAbwBkAGUAAAAYAHAAbABhAHQAZgBvAHIAbQBCAHUAaQBsAGQAVgBlAHIAcwBpAG8AbgBOAGEAbQBlAAAADwB1AHMAZQBzAC0AcABlAHIAbQBpAHMAcwBpAG8AbgAAAAAAgAEIACgAAAABAAEBAwABAQ8AAQEQAAEBGwIBARwCAQFyBQEBcwUBAQABEAAYAAAAAQAAAP////8OAAAAFQAAAAIBEACwAAAAAQAAAP//////////FwAAABQAFAAHAAAAAAAAABUAAAAEAAAA/////wgAABAHAAAAFQAAAAUAAAAJAAAACAAAAwkAAAAVAAAABgAAAP////8IAAAQJAAAABUAAAAHAAAACgAAAAgAAAMKAAAA/////xgAAAAUAAAACAAAAxQAAAD/////GQAAAP////8IAAAQJAAAAP////8aAAAA/////wgAABAQAAAAAgEQADgAAAAFAAAA//////////8bAAAAFAAUAAEAAAAAAAAAFQAAAAEAAAARAAAACAAAAxEAAAADARAAGAAAAAUAAAD//////////xsAAAACARAATAAAAAYAAAD//////////xIAAAAUABQAAgAAAAAAAAAVAAAAAAAAAAsAAAAIAAADCwAAABUAAAACAAAA/////wgAABL/////AgEQAEwAAAAHAAAA//////////8NAAAAFAAUAAIAAAAAAAAAFQAAAAEAAAAIAAAACAAAAwgAAAAVAAAAAwAAAP////8IAAAS/////wIBEAAkAAAACAAAAP//////////FgAAABQAFAAAAAAAAAAAAAIBEAA4AAAACQAAAP//////////DAAAABQAFAABAAAAAAAAABUAAAABAAAADwAAAAgAAAMPAAAAAwEQABgAAAAJAAAA//////////8MAAAAAgEQADgAAAAKAAAA//////////8TAAAAFAAUAAEAAAAAAAAAFQAAAAEAAAAQAAAACAAAAxAAAAADARAAGAAAAAoAAAD//////////xMAAAADARAAGAAAAAgAAAD//////////xYAAAADARAAGAAAAAcAAAD//////////w0AAAADARAAGAAAAAYAAAD//////////xIAAAADARAAGAAAAAEAAAD//////////xcAAAABARAAGAAAAAEAAAD/////DgAAABUAAAA=';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    AxmlInfo? info;
    var error = '';
    try {
      info = inspectAxmlBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var tree = '';
    var poolLines = '';
    var chunkLines = '';
    if (info != null) {
      final rootsText = info.roots.map((root) => root.qualifiedName).join(', ');
      summary =
          'Android Binary XML (AXML) · ${info.fileSize} bytes '
          '(declared ${info.declaredSize}) · ${info.chunks.length} chunks\n'
          'Elements: ${info.elementCount} · Attributes: ${info.attributeCount} · '
          'Max depth: ${info.maxDepth} · Namespaces: ${info.namespaces.length}\n'
          'String pool: ${info.strings.length} strings (${info.stringEncoding}, '
          'flags ${_axmlHex(info.stringPoolFlags, 4)}, '
          'styles ${info.styleCount}) · Resource IDs: ${info.resourceIds.length}\n'
          'Roots: $rootsText'
          '${info.warnings.isEmpty ? '' : '\nWarnings:\n${info.warnings.join('\n')}'}';
      tree = renderAxmlTree(info);
      poolLines = info.strings
          .asMap()
          .entries
          .map((entry) {
            final index = entry.key;
            final resource =
                index < info!.resourceIds.length && info.resourceIds[index] != 0
                ? ' · ${_axmlHex(info.resourceIds[index], 8)}'
                : '';
            return '[$index] "${entry.value}"$resource';
          })
          .join('\n');
      chunkLines = info.chunks
          .map(
            (chunk) =>
                '#${chunk.index} ${chunk.typeName} '
                '(${_axmlHex(chunk.type, 4)}) @${chunk.offset} · '
                'header ${chunk.headerSize} B · ${chunk.size} B'
                '${chunk.lineNumber == null ? '' : ' · line ${chunk.lineNumber}'}',
          )
          .join('\n');
    }
    final report =
        '$summary\n\nElements (${info?.elementCount ?? 0})\n$tree\n\n'
        'String pool (${info?.strings.length ?? 0})\n$poolLines\n\n'
        'Chunks (${info?.chunks.length ?? 0})\n$chunkLines';
    return Scaffold(
      appBar: AppBar(title: const Text('AXML Binary XML Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Decode Android binary XML (AXML) from Base64: string pool, '
            'resource IDs, namespaces, element tree, typed attributes, '
            'line numbers, and chunk layout (AndroidManifest.xml and other '
            'compiled resources).',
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
              labelText: 'AXML Base64',
              helperText: 'Base64 of compiled Android binary XML (max 2 MB).',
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
                            'AXML summary',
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
                      'Elements (${info.elementCount})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      tree,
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
                      'String pool (${info.strings.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      poolLines,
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
