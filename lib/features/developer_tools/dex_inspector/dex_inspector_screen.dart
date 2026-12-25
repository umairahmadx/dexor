import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int dexMaxInputBytes = 1000000;
const int dexMaxBase64Characters = 2000000;
const int _dexMaxStrings = 200000;
const int _dexMaxTypes = 65536;
const int _dexMaxProtos = 65536;
const int _dexMaxFields = 65536;
const int _dexMaxMethods = 65536;
const int _dexMaxClasses = 65536;
const int _dexMaxMapItems = 4096;

const Map<int, String> _dexMapTypeNames = {
  0x0000: 'HEADER_ITEM',
  0x0001: 'STRING_ID_ITEM',
  0x0002: 'TYPE_ID_ITEM',
  0x0003: 'PROTO_ID_ITEM',
  0x0004: 'FIELD_ID_ITEM',
  0x0005: 'METHOD_ID_ITEM',
  0x0006: 'CLASS_DEF_ITEM',
  0x0007: 'CALL_SITE_ID_ITEM',
  0x0008: 'METHOD_HANDLE_ITEM',
  0x1000: 'MAP_LIST',
  0x1001: 'TYPE_LIST',
  0x1002: 'ANNOTATION_SET_REF_LIST',
  0x1003: 'ANNOTATION_SET_ITEM',
  0x2000: 'CLASS_DATA_ITEM',
  0x2001: 'CODE_ITEM',
  0x2002: 'STRING_DATA_ITEM',
  0x2003: 'DEBUG_INFO_ITEM',
  0x2004: 'ANNOTATION_ITEM',
  0x2005: 'ENCODED_ARRAY_ITEM',
  0x2006: 'ANNOTATIONS_DIRECTORY_ITEM',
};

class _DexCursor {
  _DexCursor(this.bytes, this.offset);

  final Uint8List bytes;
  int offset;

  void _check(int length) {
    if (length < 0 || offset + length > bytes.length) {
      throw const FormatException('DEX data is truncated or out of bounds.');
    }
  }

  int u8() {
    _check(1);
    return bytes[offset++];
  }

  int u16() {
    _check(2);
    final value = bytes[offset] | (bytes[offset + 1] << 8);
    offset += 2;
    return value;
  }

  int u32() {
    _check(4);
    final value =
        bytes[offset] |
        (bytes[offset + 1] << 8) |
        (bytes[offset + 2] << 16) |
        (bytes[offset + 3] << 24);
    offset += 4;
    return value;
  }

  int uleb128() {
    var value = 0;
    var shift = 0;
    for (var index = 0; index < 5; index++) {
      final byte = u8();
      value |= (byte & 0x7F) << shift;
      if (byte & 0x80 == 0) {
        if (shift == 28 && byte > 0x0F) {
          throw const FormatException('DEX uleb128 value is out of range.');
        }
        return value;
      }
      shift += 7;
    }
    throw const FormatException('DEX uleb128 value is too long.');
  }
}

int _dexU16(List<int> bytes, int offset, String context) {
  if (offset < 0 || offset + 2 > bytes.length) {
    throw FormatException('DEX $context is truncated.');
  }
  return bytes[offset] | (bytes[offset + 1] << 8);
}

int _dexU32(List<int> bytes, int offset, String context) {
  if (offset < 0 || offset + 4 > bytes.length) {
    throw FormatException('DEX $context is truncated.');
  }
  return bytes[offset] |
      (bytes[offset + 1] << 8) |
      (bytes[offset + 2] << 16) |
      (bytes[offset + 3] << 24);
}

String _dexHex(List<int> bytes) =>
    bytes.map((byte) => (byte & 0xFF).toRadixString(16).padLeft(2, '0')).join();

int _dexAdler32(List<int> bytes) {
  var a = 1;
  var b = 0;
  for (final byte in bytes) {
    a = (a + (byte & 0xFF)) % 65521;
    b = (b + a) % 65521;
  }
  return ((b << 16) | a) & 0xFFFFFFFF;
}

class _DexStringResult {
  const _DexStringResult(this.value, this.nextOffset);

  final String value;
  final int nextOffset;
}

_DexStringResult _dexReadStringData(Uint8List bytes, int offset, int index) {
  final cursor = _DexCursor(bytes, offset);
  final declaredUnits = cursor.uleb128();
  final units = <int>[];
  var position = cursor.offset;
  while (true) {
    if (position >= bytes.length) {
      throw FormatException('DEX string #$index is not NUL-terminated.');
    }
    final first = bytes[position++];
    if (first == 0) break;
    if (first < 0x80) {
      units.add(first);
    } else if (first & 0xE0 == 0xC0) {
      if (position >= bytes.length) {
        throw FormatException('DEX string #$index has invalid MUTF-8.');
      }
      final second = bytes[position++];
      if (second & 0xC0 != 0x80) {
        throw FormatException('DEX string #$index has invalid MUTF-8.');
      }
      units.add(((first & 0x1F) << 6) | (second & 0x3F));
    } else if (first & 0xF0 == 0xE0) {
      if (position + 1 >= bytes.length) {
        throw FormatException('DEX string #$index has invalid MUTF-8.');
      }
      final second = bytes[position++];
      final third = bytes[position++];
      if (second & 0xC0 != 0x80 || third & 0xC0 != 0x80) {
        throw FormatException('DEX string #$index has invalid MUTF-8.');
      }
      units.add(
        ((first & 0x0F) << 12) | ((second & 0x3F) << 6) | (third & 0x3F),
      );
    } else if (first & 0xF8 == 0xF0) {
      if (position + 2 >= bytes.length) {
        throw FormatException('DEX string #$index has invalid MUTF-8.');
      }
      final second = bytes[position++];
      final third = bytes[position++];
      final fourth = bytes[position++];
      if (second & 0xC0 != 0x80 ||
          third & 0xC0 != 0x80 ||
          fourth & 0xC0 != 0x80) {
        throw FormatException('DEX string #$index has invalid MUTF-8.');
      }
      var codePoint =
          ((first & 0x07) << 18) |
          ((second & 0x3F) << 12) |
          ((third & 0x3F) << 6) |
          (fourth & 0x3F);
      if (codePoint > 0x10FFFF) {
        throw FormatException('DEX string #$index has invalid MUTF-8.');
      }
      if (codePoint <= 0xFFFF) {
        units.add(codePoint);
      } else {
        codePoint -= 0x10000;
        units.add(0xD800 | (codePoint >> 10));
        units.add(0xDC00 | (codePoint & 0x3FF));
      }
    } else {
      throw FormatException('DEX string #$index has invalid MUTF-8.');
    }
  }
  if (units.length != declaredUnits) {
    throw FormatException(
      'DEX string #$index utf16 length mismatch '
      '(${units.length} decoded, $declaredUnits declared).',
    );
  }
  return _DexStringResult(String.fromCharCodes(units), position);
}

String _dexPrettyType(String descriptor) {
  switch (descriptor) {
    case 'V':
      return 'void';
    case 'Z':
      return 'boolean';
    case 'B':
      return 'byte';
    case 'S':
      return 'short';
    case 'C':
      return 'char';
    case 'I':
      return 'int';
    case 'J':
      return 'long';
    case 'F':
      return 'float';
    case 'D':
      return 'double';
  }
  if (descriptor.startsWith('[')) {
    return '${_dexPrettyType(descriptor.substring(1))}[]';
  }
  if (descriptor.startsWith('L') && descriptor.endsWith(';')) {
    return descriptor.substring(1, descriptor.length - 1).replaceAll('/', '.');
  }
  return descriptor;
}

List<String> _dexAccessLabels(int flags, String kind) {
  final labels = <String>[];
  if (flags & 0x0001 != 0) labels.add('public');
  if (flags & 0x0002 != 0) labels.add('private');
  if (flags & 0x0004 != 0) labels.add('protected');
  if (flags & 0x0008 != 0) labels.add('static');
  if (flags & 0x0010 != 0) labels.add('final');
  if (kind == 'class') {
    if (flags & 0x0200 != 0) labels.add('interface');
    if (flags & 0x0400 != 0) labels.add('abstract');
    if (flags & 0x1000 != 0) labels.add('synthetic');
    if (flags & 0x2000 != 0) labels.add('annotation');
    if (flags & 0x4000 != 0) labels.add('enum');
  } else if (kind == 'method') {
    if (flags & 0x0020 != 0) labels.add('synchronized');
    if (flags & 0x0040 != 0) labels.add('bridge');
    if (flags & 0x0080 != 0) labels.add('varargs');
    if (flags & 0x0100 != 0) labels.add('native');
    if (flags & 0x0400 != 0) labels.add('abstract');
    if (flags & 0x0800 != 0) labels.add('strict');
    if (flags & 0x1000 != 0) labels.add('synthetic');
    if (flags & 0x10000 != 0) labels.add('constructor');
    if (flags & 0x20000 != 0) labels.add('declared-synchronized');
  } else {
    if (flags & 0x0040 != 0) labels.add('volatile');
    if (flags & 0x0080 != 0) labels.add('transient');
    if (flags & 0x1000 != 0) labels.add('synthetic');
    if (flags & 0x4000 != 0) labels.add('enum');
  }
  return labels;
}

String _dexLabelsText(List<String> labels) =>
    labels.isEmpty ? 'none' : labels.join(' | ');

class DexType {
  const DexType({
    required this.index,
    required this.descriptor,
    required this.prettyName,
  });

  final int index;
  final String descriptor;
  final String prettyName;
}

class DexProto {
  const DexProto({
    required this.index,
    required this.shorty,
    required this.returnDescriptor,
    required this.parameters,
    required this.prototype,
  });

  final int index;
  final String shorty;
  final String returnDescriptor;
  final List<String> parameters;
  final String prototype;
}

class DexField {
  const DexField({
    required this.index,
    required this.classDescriptor,
    required this.typeDescriptor,
    required this.name,
  });

  final int index;
  final String classDescriptor;
  final String typeDescriptor;
  final String name;

  String get qualifiedName =>
      '${_dexPrettyType(classDescriptor)}.$name : ${_dexPrettyType(typeDescriptor)}';
}

class DexMethod {
  const DexMethod({
    required this.index,
    required this.classDescriptor,
    required this.name,
    required this.prototype,
  });

  final int index;
  final String classDescriptor;
  final String name;
  final String prototype;

  String get qualifiedName =>
      '${_dexPrettyType(classDescriptor)}.$name : $prototype';
}

class DexClassField {
  const DexClassField({
    required this.index,
    required this.fieldIndex,
    required this.name,
    required this.typeDescriptor,
    required this.accessFlags,
    required this.accessLabels,
    required this.isStatic,
  });

  final int index;
  final int fieldIndex;
  final String name;
  final String typeDescriptor;
  final int accessFlags;
  final List<String> accessLabels;
  final bool isStatic;

  String get accessText => _dexLabelsText(accessLabels);
}

class DexClassMethod {
  const DexClassMethod({
    required this.index,
    required this.methodIndex,
    required this.name,
    required this.prototype,
    required this.accessFlags,
    required this.accessLabels,
    required this.isDirect,
    required this.codeOffset,
    required this.registersSize,
    required this.insSize,
    required this.outsSize,
    required this.insnsSize,
  });

  final int index;
  final int methodIndex;
  final String name;
  final String prototype;
  final int accessFlags;
  final List<String> accessLabels;
  final bool isDirect;
  final int codeOffset;
  final int? registersSize;
  final int? insSize;
  final int? outsSize;
  final int? insnsSize;

  String get accessText => _dexLabelsText(accessLabels);
}

class DexClass {
  const DexClass({
    required this.index,
    required this.descriptor,
    required this.prettyName,
    required this.accessFlags,
    required this.accessLabels,
    required this.superclassDescriptor,
    required this.interfaces,
    required this.sourceFile,
    required this.classDataOffset,
    required this.staticFieldCount,
    required this.instanceFieldCount,
    required this.directMethodCount,
    required this.virtualMethodCount,
    required this.fields,
    required this.methods,
  });

  final int index;
  final String descriptor;
  final String prettyName;
  final int accessFlags;
  final List<String> accessLabels;
  final String? superclassDescriptor;
  final List<String> interfaces;
  final String? sourceFile;
  final int classDataOffset;
  final int staticFieldCount;
  final int instanceFieldCount;
  final int directMethodCount;
  final int virtualMethodCount;
  final List<DexClassField> fields;
  final List<DexClassMethod> methods;

  String get accessText => _dexLabelsText(accessLabels);
  String? get superclassPrettyName => superclassDescriptor == null
      ? null
      : _dexPrettyType(superclassDescriptor!);
}

class DexMapItem {
  const DexMapItem({
    required this.index,
    required this.type,
    required this.name,
    required this.size,
    required this.offset,
  });

  final int index;
  final int type;
  final String name;
  final int size;
  final int offset;
}

class DexFileInfo {
  const DexFileInfo({
    required this.fileSize,
    required this.declaredFileSize,
    required this.version,
    required this.checksum,
    required this.computedChecksum,
    required this.checksumValid,
    required this.signatureHex,
    required this.computedSignatureHex,
    required this.signatureValid,
    required this.headerSize,
    required this.endianTag,
    required this.mapOffset,
    required this.linkSize,
    required this.linkOffset,
    required this.dataSize,
    required this.dataOffset,
    required this.strings,
    required this.types,
    required this.protos,
    required this.fields,
    required this.methods,
    required this.classes,
    required this.mapItems,
    required this.warnings,
  });

  final int fileSize;
  final int declaredFileSize;
  final String version;
  final int checksum;
  final int computedChecksum;
  final bool checksumValid;
  final String signatureHex;
  final String computedSignatureHex;
  final bool signatureValid;
  final int headerSize;
  final int endianTag;
  final int mapOffset;
  final int linkSize;
  final int linkOffset;
  final int dataSize;
  final int dataOffset;
  final List<String> strings;
  final List<DexType> types;
  final List<DexProto> protos;
  final List<DexField> fields;
  final List<DexMethod> methods;
  final List<DexClass> classes;
  final List<DexMapItem> mapItems;
  final List<String> warnings;

  String get versionLabel => 'DEX $version';
}

void _validateDexBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('DEX input is empty.');
  }
  if (bytes.length < 0x70) {
    throw const FormatException('DEX input is too short for its header.');
  }
  if (bytes.length > dexMaxInputBytes) {
    throw ArgumentError('DEX input must be at most $dexMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('DEX bytes must be between 0 and 255.');
    }
  }
}

void _dexCheckTable(
  int offset,
  int count,
  int entrySize,
  int fileSize,
  String label,
) {
  if (count < 0) {
    throw FormatException('DEX $label count is negative.');
  }
  if (count == 0) return;
  if (offset < 0x70 || offset > fileSize) {
    throw FormatException('DEX $label offset is out of bounds.');
  }
  if (entrySize > 0 && count > (fileSize - offset) ~/ entrySize) {
    throw FormatException('DEX $label table exceeds file length.');
  }
}

List<String> _dexReadTypeList(
  Uint8List bytes,
  int offset,
  List<DexType> types,
  int fileSize,
  String context,
) {
  if (offset == 0) return const [];
  if (offset < 0 || offset + 4 > fileSize) {
    throw FormatException('DEX $context type list offset is out of bounds.');
  }
  final count = _dexU32(bytes, offset, '$context type list size');
  if (count > _dexMaxTypes || offset + 4 + count * 2 > fileSize) {
    throw FormatException('DEX $context type list exceeds file length.');
  }
  final result = <String>[];
  for (var index = 0; index < count; index++) {
    final typeIndex = _dexU16(bytes, offset + 4 + index * 2, context);
    if (typeIndex >= types.length) {
      throw FormatException('DEX $context references missing type $typeIndex.');
    }
    result.add(types[typeIndex].descriptor);
  }
  return result;
}

/// Parses a DEX file header, identifier tables, classes, and class data.
DexFileInfo parseDexBytes(List<int> input) {
  _validateDexBytes(input);
  final bytes = Uint8List.fromList(input);
  if (bytes[0] != 0x64 ||
      bytes[1] != 0x65 ||
      bytes[2] != 0x78 ||
      bytes[3] != 0x0A ||
      bytes[7] != 0) {
    throw const FormatException('Invalid DEX magic; expected dex\\nNNN\\0.');
  }
  final version = String.fromCharCodes(bytes.sublist(4, 7));
  if (!RegExp(r'^\d{3}$').hasMatch(version)) {
    throw FormatException('Invalid DEX version "$version".');
  }
  final declaredFileSize = _dexU32(bytes, 32, 'file size');
  if (declaredFileSize < 0x70) {
    throw const FormatException('DEX header file_size is too small.');
  }
  if (declaredFileSize > bytes.length) {
    throw const FormatException('DEX file_size exceeds input length.');
  }
  final warnings = <String>[];
  if (declaredFileSize < bytes.length) {
    warnings.add(
      '${bytes.length - declaredFileSize} trailing byte(s) after DEX file_size.',
    );
  }
  final working = Uint8List.sublistView(bytes, 0, declaredFileSize);
  final headerSize = _dexU32(working, 36, 'header size');
  if (headerSize < 0x70 || headerSize > declaredFileSize) {
    throw FormatException('DEX header_size $headerSize is invalid.');
  }
  final endianTag = _dexU32(working, 40, 'endian tag');
  if (endianTag == 0x78563412) {
    throw const FormatException('Big-endian DEX files are not supported.');
  }
  if (endianTag != 0x12345678) {
    throw FormatException(
      'Invalid DEX endian tag 0x${endianTag.toRadixString(16)}.',
    );
  }
  final checksum = _dexU32(working, 8, 'checksum');
  final computedChecksum = _dexAdler32(working.sublist(12));
  final checksumValid = checksum == computedChecksum;
  final signatureHex = _dexHex(working.sublist(12, 32));
  final computedSignatureHex = _dexHex(
    crypto.sha1.convert(working.sublist(32)).bytes,
  );
  final signatureValid = signatureHex == computedSignatureHex;
  if (!checksumValid) warnings.add('DEX Adler-32 checksum does not match.');
  if (!signatureValid) warnings.add('DEX SHA-1 signature does not match.');
  final linkSize = _dexU32(working, 44, 'link size');
  final linkOffset = _dexU32(working, 48, 'link offset');
  if (linkSize > 0 &&
      (linkOffset > declaredFileSize ||
          linkSize > declaredFileSize - linkOffset)) {
    throw const FormatException('DEX link section exceeds file length.');
  }
  final mapOffset = _dexU32(working, 52, 'map offset');
  final stringCount = _dexU32(working, 56, 'string count');
  final stringOffset = _dexU32(working, 60, 'string offset');
  final typeCount = _dexU32(working, 64, 'type count');
  final typeOffset = _dexU32(working, 68, 'type offset');
  final protoCount = _dexU32(working, 72, 'proto count');
  final protoOffset = _dexU32(working, 76, 'proto offset');
  final fieldCount = _dexU32(working, 80, 'field count');
  final fieldOffset = _dexU32(working, 84, 'field offset');
  final methodCount = _dexU32(working, 88, 'method count');
  final methodOffset = _dexU32(working, 92, 'method offset');
  final classCount = _dexU32(working, 96, 'class count');
  final classOffset = _dexU32(working, 100, 'class offset');
  final dataSize = _dexU32(working, 104, 'data size');
  final dataOffset = _dexU32(working, 108, 'data offset');
  if (dataSize > 0 &&
      (dataOffset > declaredFileSize ||
          dataSize > declaredFileSize - dataOffset)) {
    throw const FormatException('DEX data section exceeds file length.');
  }
  if (stringCount > _dexMaxStrings ||
      typeCount > _dexMaxTypes ||
      protoCount > _dexMaxProtos ||
      fieldCount > _dexMaxFields ||
      methodCount > _dexMaxMethods ||
      classCount > _dexMaxClasses) {
    throw const FormatException('DEX contains too many table entries.');
  }
  _dexCheckTable(stringOffset, stringCount, 4, declaredFileSize, 'string');
  _dexCheckTable(typeOffset, typeCount, 4, declaredFileSize, 'type');
  _dexCheckTable(protoOffset, protoCount, 12, declaredFileSize, 'proto');
  _dexCheckTable(fieldOffset, fieldCount, 8, declaredFileSize, 'field');
  _dexCheckTable(methodOffset, methodCount, 8, declaredFileSize, 'method');
  _dexCheckTable(classOffset, classCount, 32, declaredFileSize, 'class');
  final strings = <String>[];
  for (var index = 0; index < stringCount; index++) {
    final dataItemOffset = _dexU32(
      working,
      stringOffset + index * 4,
      'string #$index offset',
    );
    if (dataItemOffset < 0x70 || dataItemOffset >= declaredFileSize) {
      throw FormatException('DEX string #$index offset is out of bounds.');
    }
    strings.add(_dexReadStringData(working, dataItemOffset, index).value);
  }
  final types = <DexType>[];
  for (var index = 0; index < typeCount; index++) {
    final descriptorIndex = _dexU32(
      working,
      typeOffset + index * 4,
      'type #$index descriptor',
    );
    if (descriptorIndex >= strings.length) {
      throw FormatException(
        'DEX type #$index references missing string $descriptorIndex.',
      );
    }
    final descriptor = strings[descriptorIndex];
    types.add(
      DexType(
        index: index,
        descriptor: descriptor,
        prettyName: _dexPrettyType(descriptor),
      ),
    );
  }
  final protos = <DexProto>[];
  for (var index = 0; index < protoCount; index++) {
    final base = protoOffset + index * 12;
    final shortyIndex = _dexU32(working, base, 'proto #$index shorty');
    final returnTypeIndex = _dexU32(working, base + 4, 'proto #$index return');
    final parametersOffset = _dexU32(working, base + 8, 'proto #$index params');
    if (shortyIndex >= strings.length) {
      throw FormatException(
        'DEX proto #$index references missing shorty $shortyIndex.',
      );
    }
    if (returnTypeIndex >= types.length) {
      throw FormatException(
        'DEX proto #$index references missing return type $returnTypeIndex.',
      );
    }
    final parameters = _dexReadTypeList(
      working,
      parametersOffset,
      types,
      declaredFileSize,
      'proto #$index',
    );
    final returnDescriptor = types[returnTypeIndex].descriptor;
    protos.add(
      DexProto(
        index: index,
        shorty: strings[shortyIndex],
        returnDescriptor: returnDescriptor,
        parameters: List<String>.unmodifiable(parameters),
        prototype: '(${parameters.join()})$returnDescriptor',
      ),
    );
  }
  final fields = <DexField>[];
  for (var index = 0; index < fieldCount; index++) {
    final base = fieldOffset + index * 8;
    final classIndex = _dexU16(working, base, 'field #$index class');
    final typeIndex = _dexU16(working, base + 2, 'field #$index type');
    final nameIndex = _dexU32(working, base + 4, 'field #$index name');
    if (classIndex >= types.length ||
        typeIndex >= types.length ||
        nameIndex >= strings.length) {
      throw FormatException('DEX field #$index references an invalid entry.');
    }
    fields.add(
      DexField(
        index: index,
        classDescriptor: types[classIndex].descriptor,
        typeDescriptor: types[typeIndex].descriptor,
        name: strings[nameIndex],
      ),
    );
  }
  final methods = <DexMethod>[];
  for (var index = 0; index < methodCount; index++) {
    final base = methodOffset + index * 8;
    final classIndex = _dexU16(working, base, 'method #$index class');
    final protoIndex = _dexU16(working, base + 2, 'method #$index proto');
    final nameIndex = _dexU32(working, base + 4, 'method #$index name');
    if (classIndex >= types.length ||
        protoIndex >= protos.length ||
        nameIndex >= strings.length) {
      throw FormatException('DEX method #$index references an invalid entry.');
    }
    methods.add(
      DexMethod(
        index: index,
        classDescriptor: types[classIndex].descriptor,
        name: strings[nameIndex],
        prototype: protos[protoIndex].prototype,
      ),
    );
  }
  final classes = <DexClass>[];
  for (var index = 0; index < classCount; index++) {
    final base = classOffset + index * 32;
    final classIndex = _dexU32(working, base, 'class #$index type');
    final accessFlags = _dexU32(working, base + 4, 'class #$index access');
    final superclassIndex = _dexU32(working, base + 8, 'class #$index super');
    final interfacesOffset = _dexU32(
      working,
      base + 12,
      'class #$index interfaces',
    );
    final sourceFileIndex = _dexU32(working, base + 16, 'class #$index source');
    final classDataOffset = _dexU32(working, base + 24, 'class #$index data');
    if (classIndex >= types.length) {
      throw FormatException(
        'DEX class #$index references missing type $classIndex.',
      );
    }
    if (superclassIndex != 0xFFFFFFFF && superclassIndex >= types.length) {
      throw FormatException(
        'DEX class #$index references missing superclass $superclassIndex.',
      );
    }
    if (sourceFileIndex != 0xFFFFFFFF && sourceFileIndex >= strings.length) {
      throw FormatException(
        'DEX class #$index references missing source file $sourceFileIndex.',
      );
    }
    final interfaces = _dexReadTypeList(
      working,
      interfacesOffset,
      types,
      declaredFileSize,
      'class #$index',
    );
    var staticFieldCount = 0;
    var instanceFieldCount = 0;
    var directMethodCount = 0;
    var virtualMethodCount = 0;
    final classFields = <DexClassField>[];
    final classMethods = <DexClassMethod>[];
    if (classDataOffset != 0) {
      if (classDataOffset < 0x70 || classDataOffset >= declaredFileSize) {
        throw FormatException(
          'DEX class #$index data offset is out of bounds.',
        );
      }
      final cursor = _DexCursor(working, classDataOffset);
      staticFieldCount = cursor.uleb128();
      instanceFieldCount = cursor.uleb128();
      directMethodCount = cursor.uleb128();
      virtualMethodCount = cursor.uleb128();
      if (staticFieldCount + instanceFieldCount > _dexMaxFields ||
          directMethodCount + virtualMethodCount > _dexMaxMethods) {
        throw const FormatException('DEX class data lists too many members.');
      }
      void readFields(int count, bool isStatic) {
        var fieldIndex = 0;
        for (var fieldPosition = 0; fieldPosition < count; fieldPosition++) {
          fieldIndex += cursor.uleb128();
          final encodedAccess = cursor.uleb128();
          if (fieldIndex >= fields.length) {
            throw FormatException(
              'DEX class #$index references missing field $fieldIndex.',
            );
          }
          final field = fields[fieldIndex];
          classFields.add(
            DexClassField(
              index: classFields.length + 1,
              fieldIndex: fieldIndex,
              name: field.name,
              typeDescriptor: field.typeDescriptor,
              accessFlags: encodedAccess,
              accessLabels: List<String>.unmodifiable(
                _dexAccessLabels(encodedAccess, 'field'),
              ),
              isStatic: isStatic,
            ),
          );
        }
      }

      void readMethods(int count, bool isDirect) {
        var methodIndex = 0;
        for (var methodPosition = 0; methodPosition < count; methodPosition++) {
          methodIndex += cursor.uleb128();
          final encodedAccess = cursor.uleb128();
          final codeOffset = cursor.uleb128();
          if (methodIndex >= methods.length) {
            throw FormatException(
              'DEX class #$index references missing method $methodIndex.',
            );
          }
          int? registersSize;
          int? insSize;
          int? outsSize;
          int? insnsSize;
          if (codeOffset != 0) {
            if (codeOffset < 0x70 || codeOffset + 16 > declaredFileSize) {
              throw FormatException(
                'DEX method #$methodIndex code offset is out of bounds.',
              );
            }
            registersSize = _dexU16(working, codeOffset, 'code registers');
            insSize = _dexU16(working, codeOffset + 2, 'code ins size');
            outsSize = _dexU16(working, codeOffset + 4, 'code outs size');
            insnsSize = _dexU32(working, codeOffset + 12, 'code insns size');
            if (insnsSize > (declaredFileSize - codeOffset - 16) ~/ 2) {
              throw FormatException(
                'DEX method #$methodIndex code instructions exceed file length.',
              );
            }
          }
          final method = methods[methodIndex];
          classMethods.add(
            DexClassMethod(
              index: classMethods.length + 1,
              methodIndex: methodIndex,
              name: method.name,
              prototype: method.prototype,
              accessFlags: encodedAccess,
              accessLabels: List<String>.unmodifiable(
                _dexAccessLabels(encodedAccess, 'method'),
              ),
              isDirect: isDirect,
              codeOffset: codeOffset,
              registersSize: registersSize,
              insSize: insSize,
              outsSize: outsSize,
              insnsSize: insnsSize,
            ),
          );
        }
      }

      readFields(staticFieldCount, true);
      readFields(instanceFieldCount, false);
      readMethods(directMethodCount, true);
      readMethods(virtualMethodCount, false);
    }
    classes.add(
      DexClass(
        index: index + 1,
        descriptor: types[classIndex].descriptor,
        prettyName: types[classIndex].prettyName,
        accessFlags: accessFlags,
        accessLabels: List<String>.unmodifiable(
          _dexAccessLabels(accessFlags, 'class'),
        ),
        superclassDescriptor: superclassIndex == 0xFFFFFFFF
            ? null
            : types[superclassIndex].descriptor,
        interfaces: List<String>.unmodifiable(interfaces),
        sourceFile: sourceFileIndex == 0xFFFFFFFF
            ? null
            : strings[sourceFileIndex],
        classDataOffset: classDataOffset,
        staticFieldCount: staticFieldCount,
        instanceFieldCount: instanceFieldCount,
        directMethodCount: directMethodCount,
        virtualMethodCount: virtualMethodCount,
        fields: List<DexClassField>.unmodifiable(classFields),
        methods: List<DexClassMethod>.unmodifiable(classMethods),
      ),
    );
  }
  final mapItems = <DexMapItem>[];
  if (mapOffset != 0) {
    if (mapOffset < 0x70 || mapOffset + 4 > declaredFileSize) {
      throw const FormatException('DEX map offset is out of bounds.');
    }
    final mapCount = _dexU32(working, mapOffset, 'map size');
    if (mapCount > _dexMaxMapItems ||
        mapOffset + 4 + mapCount * 12 > declaredFileSize) {
      throw const FormatException('DEX map list exceeds file length.');
    }
    for (var index = 0; index < mapCount; index++) {
      final base = mapOffset + 4 + index * 12;
      final type = _dexU16(working, base, 'map item type');
      final size = _dexU32(working, base + 4, 'map item size');
      final offset = _dexU32(working, base + 8, 'map item offset');
      mapItems.add(
        DexMapItem(
          index: index,
          type: type,
          name: _dexMapTypeNames[type] ?? '0x${type.toRadixString(16)}',
          size: size,
          offset: offset,
        ),
      );
    }
  }
  final computedChecksumValue = computedChecksum & 0xFFFFFFFF;
  return DexFileInfo(
    fileSize: bytes.length,
    declaredFileSize: declaredFileSize,
    version: version,
    checksum: checksum,
    computedChecksum: computedChecksumValue,
    checksumValid: checksumValid,
    signatureHex: signatureHex,
    computedSignatureHex: computedSignatureHex,
    signatureValid: signatureValid,
    headerSize: headerSize,
    endianTag: endianTag,
    mapOffset: mapOffset,
    linkSize: linkSize,
    linkOffset: linkOffset,
    dataSize: dataSize,
    dataOffset: dataOffset,
    strings: List<String>.unmodifiable(strings),
    types: List<DexType>.unmodifiable(types),
    protos: List<DexProto>.unmodifiable(protos),
    fields: List<DexField>.unmodifiable(fields),
    methods: List<DexMethod>.unmodifiable(methods),
    classes: List<DexClass>.unmodifiable(classes),
    mapItems: List<DexMapItem>.unmodifiable(mapItems),
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanDexBase64(String input) {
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

/// Decodes Base64 DEX bytes, accepting whitespace and data URLs.
Uint8List decodeDexBase64(String input) {
  if (input.length > dexMaxBase64Characters) {
    throw ArgumentError(
      'DEX Base64 input must be at most $dexMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanDexBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('DEX Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 DEX data and inspects its tables and classes.
DexFileInfo inspectDexBase64(String input) {
  return parseDexBytes(decodeDexBase64(input));
}

class DexInspectorScreen extends StatefulWidget {
  const DexInspectorScreen({super.key});

  @override
  State<DexInspectorScreen> createState() => _DexInspectorScreenState();
}

class _DexInspectorScreenState extends State<DexInspectorScreen> {
  static const String _sampleBase64 =
      'ZGV4CjAzNQCClxmtqYXCGZiUvvVNuPYAazwr8L+NqItUBAAAcAAAAHhWNBIAAAAAAAAAAKgDAAAVAAAAcAAAAAYAAADEAAAABwAAANwAAAACAAAAMAEAAAgAAABAAQAAAQAAAIABAAC0AgAAoAEAAD4CAABCAgAASgIAAFICAABVAgAAWgIAAF0CAABhAgAAZQIAAHQCAACIAgAAnAIAALcCAADEAgAAxwIAAMsCAADQAgAA2AIAAN8CAADlAgAA7wIAAAMAAAAIAAAACQAAAAoAAAALAAAADQAAAAQAAAAAAAAAKAIAAAUAAAADAAAAAAAAAAYAAAADAAAAMAIAAAYAAAAEAAAAMAIAAAcAAAAEAAAAOAIAAA0AAAAFAAAAAAAAAA4AAAAFAAAAOAIAAAEAAAACAAAAAQADABIAAAABAAYAAQAAAAEAAAAPAAAAAQACABEAAAACAAUAAQAAAAQABQABAAAABAADABAAAAAEAAQAEAAAAAQAAQATAAAAAQAAAAEAAAACAAAAAAAAAAwAAAAAAAAAjwMAAKUDAAACAAIAAAAAABQCAAACAAAAsBAPAAQAAgACAAAAGgIAABoAAAAiAAQAcBAEAAAAVCEBAG4gBgAQAAwAGgEAAG4gBgAQAAwAbiAFADAADANuEAcAAwAMAxEDAgACAAEAAAAfAgAABgAAAHAQAwAAAFsBAQAOABACAAAOAAwBAA4ABwEADjwtAAAAAgAAAAAAAAABAAAAAAAAAAEAAAADAAIgeAAGPGluaXQ+AAZBTlNXRVIAAUkAA0lJSQABTAACTEkAAkxMAA1MZGVtby9TYW1wbGU7ABJMamF2YS9sYW5nL09iamVjdDsAEkxqYXZhL2xhbmcvU3RyaW5nOwAZTGphdmEvbGFuZy9TdHJpbmdCdWlsZGVyOwALU2FtcGxlLmphdmEAAVYAAlZMAANhZGQABmFwcGVuZAAFZ3JlZXQABG5hbWUACHRvU3RyaW5nAJ0Bfn5EOHsiYmFja2VuZCI6ImRleCIsImNvbXBpbGF0aW9uLW1vZGUiOiJkZWJ1ZyIsImhhcy1jaGVja3N1bXMiOmZhbHNlLCJtaW4tYXBpIjoyMSwic2hhLTEiOiJhN2FkMThhNzA0NjBiNzk5ZDA0ODJlNDk3YzEwOWE3NWJmN2Y5MWRlIiwidmVyc2lvbiI6IjguMTAuOS1kZXYifQABAQIBABkBEgCBgAT4AwEJoAMCAbQDAQQqDgAAAAAAAAABAAAAAAAAAAEAAAAVAAAAcAAAAAIAAAAGAAAAxAAAAAMAAAAHAAAA3AAAAAQAAAACAAAAMAEAAAUAAAAIAAAAQAEAAAYAAAABAAAAgAEAAAEgAAADAAAAoAEAAAMgAAADAAAAFAIAAAEQAAADAAAAKAIAAAIgAAAVAAAAPgIAAAAgAAABAAAAjwMAAAUgAAABAAAApQMAAAAQAAABAAAAqAMAAA==';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    DexFileInfo? info;
    var error = '';
    try {
      info = inspectDexBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var classLines = '';
    var methodLines = '';
    var fieldLines = '';
    var typeLines = '';
    var mapLines = '';
    if (info != null) {
      summary =
          '${info.versionLabel} · checksum 0x${info.checksum.toRadixString(16).padLeft(8, '0')} '
          '(${info.checksumValid ? 'valid' : 'invalid'}) · '
          'signature ${info.signatureValid ? 'valid' : 'mismatch'}\n'
          'File: ${info.declaredFileSize} B · Header: ${info.headerSize} B · '
          'Endian tag 0x${info.endianTag.toRadixString(16)} · '
          'Data: ${info.dataSize} B @${info.dataOffset} · Map @${info.mapOffset}\n'
          'Strings: ${info.strings.length} · Types: ${info.types.length} · '
          'Protos: ${info.protos.length} · Fields: ${info.fields.length} · '
          'Methods: ${info.methods.length} · Classes: ${info.classes.length}\n'
          'Link: ${info.linkSize == 0 ? 'none' : '${info.linkSize} B @${info.linkOffset}'} · '
          'Signature: ${info.signatureHex}'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      classLines = info.classes
          .map((cls) {
            final lines = <String>[
              '#${cls.index} ${cls.prettyName} (${cls.descriptor}) · '
                  '${cls.accessText} · super ${cls.superclassPrettyName ?? '(none)'} · '
                  'interfaces ${cls.interfaces.isEmpty ? 'none' : cls.interfaces.map(_dexPrettyType).join(', ')} · '
                  'source ${cls.sourceFile ?? 'unknown'}',
              '  Fields: ${cls.fields.length} (static ${cls.staticFieldCount}, '
                  'instance ${cls.instanceFieldCount}) · Methods: ${cls.methods.length} '
                  '(direct ${cls.directMethodCount}, virtual ${cls.virtualMethodCount}) · '
                  'class data @${cls.classDataOffset}',
            ];
            for (final field in cls.fields) {
              lines.add(
                '  Field ${field.name} : ${field.typeDescriptor} · '
                '${field.accessText}${field.isStatic ? ' [static]' : ''}',
              );
            }
            for (final method in cls.methods) {
              final code = method.codeOffset == 0
                  ? 'no code'
                  : 'code @${method.codeOffset} · regs ${method.registersSize}, '
                        'ins ${method.insSize}, outs ${method.outsSize}, '
                        'insns ${method.insnsSize}';
              lines.add(
                '  Method ${method.name} : ${method.prototype} · '
                '${method.accessText}${method.isDirect ? ' [direct]' : ' [virtual]'} · '
                '$code',
              );
            }
            return lines.join('\n');
          })
          .join('\n');
      methodLines = info.methods
          .map((method) => '#${method.index} ${method.qualifiedName}')
          .join('\n');
      fieldLines = info.fields
          .map((field) => '#${field.index} ${field.qualifiedName}')
          .join('\n');
      typeLines = info.types
          .map(
            (type) => '#${type.index} ${type.descriptor} → ${type.prettyName}',
          )
          .join('\n');
      mapLines = info.mapItems
          .map(
            (item) =>
                '#${item.index} 0x${item.type.toRadixString(16).padLeft(4, '0')} '
                '${item.name} · ${item.size} item(s) @${item.offset}',
          )
          .join('\n');
    }
    final report = [
      summary,
      if (classLines.isNotEmpty) 'Classes\n$classLines',
      if (methodLines.isNotEmpty) 'Methods\n$methodLines',
      if (fieldLines.isNotEmpty) 'Fields\n$fieldLines',
      if (typeLines.isNotEmpty) 'Types\n$typeLines',
      if (mapLines.isNotEmpty) 'Map items\n$mapLines',
    ].join('\n\n');
    return Scaffold(
      appBar: AppBar(title: const Text('DEX File Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect Android DEX files from Base64: header, Adler-32 checksum, '
            'SHA-1 signature, string/type/proto/field/method tables, class '
            'definitions, class data, code items, and map list.',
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
              labelText: 'DEX Base64',
              helperText: 'Base64 of a classes.dex file (max 1 MB).',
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
                            'DEX summary',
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
                      'Classes (${info.classes.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      classLines.isEmpty ? 'No classes.' : classLines,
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
                      'Method IDs (${info.methods.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      methodLines.isEmpty ? 'No methods.' : methodLines,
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
                      'Field IDs (${info.fields.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      fieldLines.isEmpty ? 'No fields.' : fieldLines,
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
                      'Types (${info.types.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      typeLines.isEmpty ? 'No types.' : typeLines,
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
                      'Map items (${info.mapItems.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      mapLines.isEmpty ? 'No map list.' : mapLines,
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
