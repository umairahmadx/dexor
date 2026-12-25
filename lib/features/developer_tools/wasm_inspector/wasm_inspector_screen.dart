import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int wasmMaxInputBytes = 1000000;
const int wasmMaxBase64Characters = 2000000;
const int _wasmMaxItems = 10000;

const Map<int, String> _wasmValueTypeNames = {
  0x7F: 'i32',
  0x7E: 'i64',
  0x7D: 'f32',
  0x7C: 'f64',
  0x7B: 'v128',
  0x70: 'funcref',
  0x6F: 'externref',
};

const Map<int, String> _wasmExternalKinds = {
  0: 'func',
  1: 'table',
  2: 'memory',
  3: 'global',
};

const Map<int, String> _wasmSectionNames = {
  0: 'Custom',
  1: 'Type',
  2: 'Import',
  3: 'Function',
  4: 'Table',
  5: 'Memory',
  6: 'Global',
  7: 'Export',
  8: 'Start',
  9: 'Element',
  10: 'Code',
  11: 'Data',
  12: 'DataCount',
  13: 'Tag',
};

// DataCount (12) and Tag (13) appear between Element (9) and Code (10).
const Map<int, int> _wasmSectionOrder = {
  1: 1,
  2: 2,
  3: 3,
  4: 4,
  5: 5,
  13: 6,
  6: 7,
  7: 8,
  8: 9,
  9: 10,
  12: 11,
  10: 12,
  11: 13,
};

class _WasmCursor {
  _WasmCursor(this.bytes, this.offset, this.end);

  final Uint8List bytes;
  int offset;
  final int end;

  int get remaining => end - offset;

  void _check(int length, String context) {
    if (length < 0 || offset + length > end) {
      throw FormatException('WASM $context is truncated or out of bounds.');
    }
  }

  int u8(String context) {
    _check(1, context);
    return bytes[offset++];
  }

  void skip(int length, String context) {
    _check(length, context);
    offset += length;
  }

  List<int> slice(int length, String context) {
    _check(length, context);
    final value = Uint8List.sublistView(bytes, offset, offset + length);
    offset += length;
    return value;
  }

  int readU32(String context) {
    var value = 0;
    var shift = 0;
    for (var index = 0; index < 5; index++) {
      final byte = u8(context);
      value |= (byte & 0x7F) << shift;
      if (byte & 0x80 == 0) {
        if (shift == 28 && byte > 0x0F) {
          throw FormatException('WASM $context LEB128 is out of range.');
        }
        return value;
      }
      shift += 7;
    }
    throw FormatException('WASM $context LEB128 is too long.');
  }

  int readI32(String context) {
    var value = 0;
    var shift = 0;
    var byte = 0;
    for (var index = 0; index < 5; index++) {
      byte = u8(context);
      value |= (byte & 0x7F) << shift;
      shift += 7;
      if (byte & 0x80 == 0) {
        if (shift < 32 && byte & 0x40 != 0) {
          value -= 1 << shift;
        }
        return value;
      }
    }
    throw FormatException('WASM $context signed LEB128 is too long.');
  }

  void skipLeb(String context, {int maxBytes = 10}) {
    for (var index = 0; index < maxBytes; index++) {
      final byte = u8(context);
      if (byte & 0x80 == 0) return;
    }
    throw FormatException('WASM $context LEB128 is too long.');
  }
}

String _wasmReadName(_WasmCursor cursor, String context) {
  final length = cursor.readU32('$context length');
  if (length > cursor.remaining) {
    throw FormatException('WASM $context name exceeds section.');
  }
  return utf8.decode(cursor.slice(length, context), allowMalformed: true);
}

String _wasmValueType(int byte, String context) {
  final name = _wasmValueTypeNames[byte];
  if (name == null) {
    throw FormatException(
      'WASM $context uses unsupported value type 0x${byte.toRadixString(16)}.',
    );
  }
  return name;
}

class _WasmLimits {
  const _WasmLimits({
    required this.minimum,
    required this.maximum,
    required this.shared,
    required this.memory64,
  });

  final int minimum;
  final int? maximum;
  final bool shared;
  final bool memory64;

  String get text {
    final buffer = StringBuffer('min $minimum');
    if (maximum != null) buffer.write(', max $maximum');
    if (shared) buffer.write(', shared');
    if (memory64) buffer.write(', memory64');
    return buffer.toString();
  }
}

_WasmLimits _wasmLimits(
  _WasmCursor cursor,
  String context, {
  required bool memory,
}) {
  final flags = cursor.u8('$context limits flags');
  if (memory) {
    if (flags & ~0x07 != 0) {
      throw FormatException(
        'WASM $context uses unsupported memory flags $flags.',
      );
    }
  } else if (flags > 1) {
    throw FormatException('WASM $context uses unsupported table flags $flags.');
  }
  final minimum = cursor.readU32('$context minimum');
  final hasMaximum = flags & 1 != 0;
  final maximum = hasMaximum ? cursor.readU32('$context maximum') : null;
  if (maximum != null && maximum < minimum) {
    throw FormatException('WASM $context maximum is smaller than minimum.');
  }
  return _WasmLimits(
    minimum: minimum,
    maximum: maximum,
    shared: memory && flags & 2 != 0,
    memory64: memory && flags & 4 != 0,
  );
}

String _wasmInitExpression(_WasmCursor cursor) {
  final parts = <String>[];
  var ended = false;
  for (var step = 0; step < 100; step++) {
    final opcode = cursor.u8('init expression');
    if (opcode == 0x0B) {
      ended = true;
      break;
    }
    if (opcode == 0x41) {
      parts.add('i32.const ${cursor.readI32('i32.const')}');
    } else if (opcode == 0x42) {
      cursor.skipLeb('i64.const');
      parts.add('i64.const');
    } else if (opcode == 0x43) {
      cursor.skip(4, 'f32.const');
      parts.add('f32.const');
    } else if (opcode == 0x44) {
      cursor.skip(8, 'f64.const');
      parts.add('f64.const');
    } else if (opcode == 0x23) {
      parts.add('global.get ${cursor.readU32('global.get')}');
    } else if (opcode == 0x6A) {
      parts.add('i32.add');
    } else {
      parts.add('op 0x${opcode.toRadixString(16)}');
    }
  }
  if (!ended) {
    throw const FormatException('WASM init expression is missing end opcode.');
  }
  return parts.isEmpty ? 'empty expression' : parts.join(' · ');
}

String _wasmDataPreview(List<int> bytes) {
  if (bytes.isEmpty) return '';
  final printable = bytes.every((byte) => byte >= 0x20 && byte <= 0x7E);
  if (printable) return '"${String.fromCharCodes(bytes)}"';
  return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join(' ');
}

class WasmFuncType {
  const WasmFuncType({
    required this.index,
    required this.parameters,
    required this.results,
  });

  final int index;
  final List<String> parameters;
  final List<String> results;

  String get signature =>
      '(${parameters.join(', ')}) -> ${results.isEmpty ? '()' : results.join(', ')}';
}

class WasmImport {
  const WasmImport({
    required this.index,
    required this.module,
    required this.field,
    required this.kind,
    required this.detail,
  });

  final int index;
  final String module;
  final String field;
  final int kind;
  final String detail;

  String get kindName => _wasmExternalKinds[kind] ?? 'kind $kind';
}

class WasmTable {
  const WasmTable({
    required this.index,
    required this.elementType,
    required this.minimum,
    required this.maximum,
  });

  final int index;
  final String elementType;
  final int minimum;
  final int? maximum;

  String get limitsText =>
      maximum == null ? 'min $minimum' : 'min $minimum, max $maximum';
}

class WasmMemory {
  const WasmMemory({
    required this.index,
    required this.minimum,
    required this.maximum,
    required this.shared,
    required this.memory64,
    required this.flagCount,
  });

  final int index;
  final int minimum;
  final int? maximum;
  final bool shared;
  final bool memory64;
  final int flagCount;

  String get limitsText {
    final buffer = StringBuffer('min $minimum');
    if (maximum != null) buffer.write(', max $maximum');
    if (shared) buffer.write(', shared');
    if (memory64) buffer.write(', memory64');
    return buffer.toString();
  }
}

class WasmGlobal {
  const WasmGlobal({
    required this.index,
    required this.valueType,
    required this.mutable,
    required this.initExpression,
  });

  final int index;
  final String valueType;
  final bool mutable;
  final String initExpression;
}

class WasmExport {
  const WasmExport({
    required this.index,
    required this.name,
    required this.kind,
    required this.itemIndex,
  });

  final int index;
  final String name;
  final int kind;
  final int itemIndex;

  String get kindName => _wasmExternalKinds[kind] ?? 'kind $kind';
}

class WasmFunctionBody {
  const WasmFunctionBody({
    required this.index,
    required this.bodySize,
    required this.localGroups,
    required this.localCount,
    required this.instructionBytes,
  });

  final int index;
  final int bodySize;
  final int localGroups;
  final int localCount;
  final int instructionBytes;
}

class WasmDataSegment {
  const WasmDataSegment({
    required this.index,
    required this.memoryIndex,
    required this.offsetExpression,
    required this.dataLength,
    required this.preview,
  });

  final int index;
  final int? memoryIndex;
  final String offsetExpression;
  final int dataLength;
  final String preview;

  bool get isPassive => memoryIndex == null;
}

class WasmSection {
  const WasmSection({
    required this.index,
    required this.id,
    required this.name,
    required this.size,
    required this.payloadOffset,
    required this.summary,
  });

  final int index;
  final int id;
  final String name;
  final int size;
  final int payloadOffset;
  final String summary;
}

class WasmModuleInfo {
  const WasmModuleInfo({
    required this.fileSize,
    required this.version,
    required this.sections,
    required this.types,
    required this.imports,
    required this.functionTypeIndices,
    required this.tables,
    required this.memories,
    required this.globals,
    required this.exports,
    required this.codeBodies,
    required this.dataSegments,
    required this.startFunction,
    required this.declaredDataCount,
    required this.warnings,
  });

  final int fileSize;
  final int version;
  final List<WasmSection> sections;
  final List<WasmFuncType> types;
  final List<WasmImport> imports;
  final List<int> functionTypeIndices;
  final List<WasmTable> tables;
  final List<WasmMemory> memories;
  final List<WasmGlobal> globals;
  final List<WasmExport> exports;
  final List<WasmFunctionBody> codeBodies;
  final List<WasmDataSegment> dataSegments;
  final int? startFunction;
  final int? declaredDataCount;
  final List<String> warnings;

  int get functionCount => functionTypeIndices.length;
  int get importedFunctionCount =>
      imports.where((entry) => entry.kind == 0).length;
  int get totalFunctionCount =>
      importedFunctionCount + functionTypeIndices.length;
  int get customSectionCount =>
      sections.where((section) => section.id == 0).length;
}

void _validateWasmBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('WASM input is empty.');
  }
  if (bytes.length < 8) {
    throw const FormatException('WASM input is too short for its header.');
  }
  if (bytes.length > wasmMaxInputBytes) {
    throw ArgumentError('WASM input must be at most $wasmMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('WASM bytes must be between 0 and 255.');
    }
  }
}

/// Parses a WebAssembly binary module including sections, imports, and code.
WasmModuleInfo parseWasmBytes(List<int> input) {
  _validateWasmBytes(input);
  final bytes = Uint8List.fromList(input);
  const magic = [0x00, 0x61, 0x73, 0x6D];
  for (var index = 0; index < magic.length; index++) {
    if (bytes[index] != magic[index]) {
      throw const FormatException(
        'Invalid WebAssembly magic; expected 00 61 73 6D.',
      );
    }
  }
  final data = ByteData.sublistView(bytes);
  final version = data.getUint32(4, Endian.little);
  if (version != 1) {
    throw FormatException('Unsupported WebAssembly version $version.');
  }
  final warnings = <String>[];
  final sections = <WasmSection>[];
  final types = <WasmFuncType>[];
  final imports = <WasmImport>[];
  final functionTypeIndices = <int>[];
  final tables = <WasmTable>[];
  final memories = <WasmMemory>[];
  final globals = <WasmGlobal>[];
  final exports = <WasmExport>[];
  final codeBodies = <WasmFunctionBody>[];
  final dataSegments = <WasmDataSegment>[];
  int? startFunction;
  int? declaredDataCount;
  final seenSections = <int, int>{};
  var lastStandardRank = 0;
  var offset = 8;
  while (offset < bytes.length) {
    final sectionId = bytes[offset++];
    final sectionName = _wasmSectionNames[sectionId];
    if (sectionName == null) {
      throw FormatException('Unsupported WASM section id $sectionId.');
    }
    if (sectionId != 0) {
      if (seenSections.containsKey(sectionId)) {
        throw FormatException('Duplicate WASM section "$sectionName".');
      }
      final rank = _wasmSectionOrder[sectionId] ?? 100 + sectionId;
      if (rank < lastStandardRank) {
        throw FormatException('WASM section "$sectionName" is out of order.');
      }
      lastStandardRank = rank;
    }
    seenSections[sectionId] = (seenSections[sectionId] ?? 0) + 1;
    final cursor = _WasmCursor(bytes, offset, bytes.length);
    final sectionSize = cursor.readU32('section size');
    offset = cursor.offset;
    final sectionEnd = offset + sectionSize;
    if (sectionSize < 0 || sectionEnd > bytes.length) {
      throw FormatException('WASM "$sectionName" section exceeds file length.');
    }
    final payloadOffset = offset;
    final sectionCursor = _WasmCursor(bytes, offset, sectionEnd);
    var summary = '';
    switch (sectionId) {
      case 0:
        final name = _wasmReadName(sectionCursor, 'custom section');
        final dataLength = sectionCursor.remaining;
        sectionCursor.skip(dataLength, 'custom section data');
        summary = 'name "$name" · $dataLength data byte(s)';
      case 1:
        final count = sectionCursor.readU32('type count');
        if (count > _wasmMaxItems) {
          throw const FormatException(
            'WASM type section has too many entries.',
          );
        }
        for (var index = 0; index < count; index++) {
          final form = sectionCursor.u8('function type');
          if (form != 0x60) {
            throw FormatException(
              'WASM type #$index uses unsupported form 0x${form.toRadixString(16)}.',
            );
          }
          final paramCount = sectionCursor.readU32('parameter count');
          if (paramCount > _wasmMaxItems) {
            throw const FormatException(
              'WASM function type has too many parameters.',
            );
          }
          final parameters = <String>[];
          for (var parameter = 0; parameter < paramCount; parameter++) {
            parameters.add(
              _wasmValueType(sectionCursor.u8('parameter type'), 'parameter'),
            );
          }
          final resultCount = sectionCursor.readU32('result count');
          if (resultCount > _wasmMaxItems) {
            throw const FormatException(
              'WASM function type has too many results.',
            );
          }
          final results = <String>[];
          for (var result = 0; result < resultCount; result++) {
            results.add(
              _wasmValueType(sectionCursor.u8('result type'), 'result'),
            );
          }
          types.add(
            WasmFuncType(
              index: types.length,
              parameters: List<String>.unmodifiable(parameters),
              results: List<String>.unmodifiable(results),
            ),
          );
        }
        summary = '$count type(s)';
      case 2:
        final count = sectionCursor.readU32('import count');
        if (count > _wasmMaxItems) {
          throw const FormatException(
            'WASM import section has too many entries.',
          );
        }
        for (var index = 0; index < count; index++) {
          final module = _wasmReadName(sectionCursor, 'import module');
          final field = _wasmReadName(sectionCursor, 'import field');
          final kind = sectionCursor.u8('import kind');
          late String detail;
          if (kind == 0) {
            final typeIndex = sectionCursor.readU32('import type index');
            if (typeIndex >= types.length) {
              throw FormatException(
                'WASM import "$module.$field" references missing type $typeIndex.',
              );
            }
            detail = 'func type[$typeIndex]';
          } else if (kind == 1) {
            final elementType = _wasmValueType(
              sectionCursor.u8('import table type'),
              'import table',
            );
            final limits = _wasmLimits(
              sectionCursor,
              'import table',
              memory: false,
            );
            detail = 'table $elementType ${limits.text}';
          } else if (kind == 2) {
            final limits = _wasmLimits(
              sectionCursor,
              'import memory',
              memory: true,
            );
            detail = 'memory ${limits.text}';
          } else if (kind == 3) {
            final valueType = _wasmValueType(
              sectionCursor.u8('import global type'),
              'import global',
            );
            final mutable = sectionCursor.u8('import global mutability');
            if (mutable > 1) {
              throw const FormatException(
                'WASM global mutability must be 0 or 1.',
              );
            }
            detail =
                'global $valueType ${mutable == 1 ? 'mutable' : 'immutable'}';
          } else {
            throw FormatException('WASM import kind $kind is unsupported.');
          }
          imports.add(
            WasmImport(
              index: imports.length,
              module: module,
              field: field,
              kind: kind,
              detail: detail,
            ),
          );
        }
        summary = '$count import(s)';
      case 3:
        final count = sectionCursor.readU32('function count');
        if (count > _wasmMaxItems) {
          throw const FormatException(
            'WASM function section has too many entries.',
          );
        }
        for (var index = 0; index < count; index++) {
          final typeIndex = sectionCursor.readU32('function type index');
          if (typeIndex >= types.length) {
            throw FormatException(
              'WASM function #$index references missing type $typeIndex.',
            );
          }
          functionTypeIndices.add(typeIndex);
        }
        summary = '$count function(s)';
      case 4:
        final count = sectionCursor.readU32('table count');
        if (count > _wasmMaxItems) {
          throw const FormatException(
            'WASM table section has too many entries.',
          );
        }
        for (var index = 0; index < count; index++) {
          final elementType = _wasmValueType(
            sectionCursor.u8('table element type'),
            'table',
          );
          final limits = _wasmLimits(sectionCursor, 'table', memory: false);
          tables.add(
            WasmTable(
              index: tables.length,
              elementType: elementType,
              minimum: limits.minimum,
              maximum: limits.maximum,
            ),
          );
        }
        summary = '$count table(s)';
      case 5:
        final count = sectionCursor.readU32('memory count');
        if (count > _wasmMaxItems) {
          throw const FormatException(
            'WASM memory section has too many entries.',
          );
        }
        for (var index = 0; index < count; index++) {
          final flags = sectionCursor.u8('memory limits flags');
          if (flags & ~0x07 != 0) {
            throw FormatException('WASM memory uses unsupported flags $flags.');
          }
          final minimum = sectionCursor.readU32('memory minimum');
          final maximum = flags & 1 != 0
              ? sectionCursor.readU32('memory maximum')
              : null;
          if (maximum != null && maximum < minimum) {
            throw const FormatException(
              'WASM memory maximum is smaller than minimum.',
            );
          }
          memories.add(
            WasmMemory(
              index: memories.length,
              minimum: minimum,
              maximum: maximum,
              shared: flags & 2 != 0,
              memory64: flags & 4 != 0,
              flagCount: flags,
            ),
          );
        }
        summary = '$count memory(ies)';
      case 6:
        final count = sectionCursor.readU32('global count');
        if (count > _wasmMaxItems) {
          throw const FormatException(
            'WASM global section has too many entries.',
          );
        }
        for (var index = 0; index < count; index++) {
          final valueType = _wasmValueType(
            sectionCursor.u8('global type'),
            'global',
          );
          final mutable = sectionCursor.u8('global mutability');
          if (mutable > 1) {
            throw const FormatException(
              'WASM global mutability must be 0 or 1.',
            );
          }
          final init = _wasmInitExpression(sectionCursor);
          globals.add(
            WasmGlobal(
              index: globals.length,
              valueType: valueType,
              mutable: mutable == 1,
              initExpression: init,
            ),
          );
        }
        summary = '$count global(s)';
      case 7:
        final count = sectionCursor.readU32('export count');
        if (count > _wasmMaxItems) {
          throw const FormatException(
            'WASM export section has too many entries.',
          );
        }
        for (var index = 0; index < count; index++) {
          final name = _wasmReadName(sectionCursor, 'export name');
          final kind = sectionCursor.u8('export kind');
          if (!_wasmExternalKinds.containsKey(kind)) {
            throw FormatException('WASM export kind $kind is unsupported.');
          }
          final itemIndex = sectionCursor.readU32('export index');
          exports.add(
            WasmExport(
              index: exports.length,
              name: name,
              kind: kind,
              itemIndex: itemIndex,
            ),
          );
        }
        summary = '$count export(s)';
      case 8:
        startFunction = sectionCursor.readU32('start function');
        summary = 'start func $startFunction';
      case 9:
        final count = sectionCursor.readU32('element count');
        final skipped = sectionCursor.remaining;
        sectionCursor.skip(skipped, 'element segments');
        summary = '$count element segment(s) · $skipped bytes';
      case 10:
        final count = sectionCursor.readU32('code count');
        if (count > _wasmMaxItems) {
          throw const FormatException(
            'WASM code section has too many entries.',
          );
        }
        if (count != functionTypeIndices.length) {
          throw FormatException(
            'WASM code section has $count bod(ies) for ${functionTypeIndices.length} function(s).',
          );
        }
        for (var index = 0; index < count; index++) {
          final bodySize = sectionCursor.readU32('function body size');
          if (bodySize > sectionCursor.remaining) {
            throw FormatException(
              'WASM function body #$index exceeds section.',
            );
          }
          final bodyEnd = sectionCursor.offset + bodySize;
          final bodyCursor = _WasmCursor(bytes, sectionCursor.offset, bodyEnd);
          final localGroups = bodyCursor.readU32('local group count');
          if (localGroups > _wasmMaxItems) {
            throw const FormatException(
              'WASM function body has too many local groups.',
            );
          }
          var localCount = 0;
          for (var group = 0; group < localGroups; group++) {
            final amount = bodyCursor.readU32('local count');
            localCount += amount;
            if (localCount > 1000000) {
              throw const FormatException(
                'WASM function body has too many locals.',
              );
            }
            _wasmValueType(bodyCursor.u8('local type'), 'local');
          }
          final instructionBytes = bodyCursor.remaining;
          if (instructionBytes == 0) {
            throw FormatException(
              'WASM function body #$index has no instructions.',
            );
          }
          bodyCursor.skip(instructionBytes, 'function instructions');
          codeBodies.add(
            WasmFunctionBody(
              index: codeBodies.length,
              bodySize: bodySize,
              localGroups: localGroups,
              localCount: localCount,
              instructionBytes: instructionBytes,
            ),
          );
          sectionCursor.offset = bodyEnd;
        }
        summary = '$count code body(ies)';
      case 11:
        final count = sectionCursor.readU32('data segment count');
        if (count > _wasmMaxItems) {
          throw const FormatException(
            'WASM data section has too many entries.',
          );
        }
        for (var index = 0; index < count; index++) {
          final flags = sectionCursor.readU32('data segment flags');
          int? memoryIndex;
          var offsetExpression = '';
          if (flags == 0) {
            memoryIndex = 0;
            offsetExpression = _wasmInitExpression(sectionCursor);
          } else if (flags == 1) {
            memoryIndex = null;
            offsetExpression = 'passive';
          } else if (flags == 2) {
            memoryIndex = sectionCursor.readU32('data memory index');
            offsetExpression = _wasmInitExpression(sectionCursor);
          } else {
            throw FormatException(
              'WASM data segment flags $flags are unsupported.',
            );
          }
          final dataLength = sectionCursor.readU32('data length');
          if (dataLength > sectionCursor.remaining) {
            throw FormatException('WASM data segment #$index exceeds section.');
          }
          final dataBytes = sectionCursor.slice(dataLength, 'data bytes');
          dataSegments.add(
            WasmDataSegment(
              index: dataSegments.length,
              memoryIndex: memoryIndex,
              offsetExpression: offsetExpression,
              dataLength: dataLength,
              preview: _wasmDataPreview(
                dataBytes.length > 24 ? dataBytes.sublist(0, 24) : dataBytes,
              ),
            ),
          );
        }
        summary = '$count data segment(s)';
      case 12:
        declaredDataCount = sectionCursor.readU32('data count');
        summary = '$declaredDataCount segment(s) declared';
      case 13:
        final count = sectionCursor.readU32('tag count');
        final skipped = sectionCursor.remaining;
        sectionCursor.skip(skipped, 'tag section');
        summary = '$count tag(s) · $skipped bytes';
    }
    if (sectionCursor.offset != sectionEnd) {
      throw FormatException(
        'WASM "$sectionName" section has ${sectionEnd - sectionCursor.offset} trailing byte(s).',
      );
    }
    sections.add(
      WasmSection(
        index: sections.length,
        id: sectionId,
        name: sectionName,
        size: sectionSize,
        payloadOffset: payloadOffset,
        summary: summary,
      ),
    );
    offset = sectionEnd;
  }
  if (declaredDataCount != null && declaredDataCount != dataSegments.length) {
    throw FormatException(
      'WASM data count $declaredDataCount differs from ${dataSegments.length} data segment(s).',
    );
  }
  final importedFuncs = imports.where((entry) => entry.kind == 0).length;
  final importedTables = imports.where((entry) => entry.kind == 1).length;
  final importedMemories = imports.where((entry) => entry.kind == 2).length;
  final importedGlobals = imports.where((entry) => entry.kind == 3).length;
  final totalFuncs = importedFuncs + functionTypeIndices.length;
  final totalTables = importedTables + tables.length;
  final totalMemories = importedMemories + memories.length;
  final totalGlobals = importedGlobals + globals.length;
  for (final export in exports) {
    final limit = switch (export.kind) {
      0 => totalFuncs,
      1 => totalTables,
      2 => totalMemories,
      3 => totalGlobals,
      _ => 0,
    };
    if (export.itemIndex >= limit) {
      throw FormatException(
        'WASM export "${export.name}" references out-of-range ${export.kindName} ${export.itemIndex}.',
      );
    }
  }
  final start = startFunction;
  if (start != null && start >= totalFuncs) {
    throw FormatException('WASM start function $start is out of range.');
  }
  return WasmModuleInfo(
    fileSize: bytes.length,
    version: version,
    sections: List<WasmSection>.unmodifiable(sections),
    types: List<WasmFuncType>.unmodifiable(types),
    imports: List<WasmImport>.unmodifiable(imports),
    functionTypeIndices: List<int>.unmodifiable(functionTypeIndices),
    tables: List<WasmTable>.unmodifiable(tables),
    memories: List<WasmMemory>.unmodifiable(memories),
    globals: List<WasmGlobal>.unmodifiable(globals),
    exports: List<WasmExport>.unmodifiable(exports),
    codeBodies: List<WasmFunctionBody>.unmodifiable(codeBodies),
    dataSegments: List<WasmDataSegment>.unmodifiable(dataSegments),
    startFunction: startFunction,
    declaredDataCount: declaredDataCount,
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanWasmBase64(String input) {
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

/// Decodes Base64 WASM bytes, accepting whitespace and data URLs.
Uint8List decodeWasmBase64(String input) {
  if (input.length > wasmMaxBase64Characters) {
    throw ArgumentError(
      'WASM Base64 input must be at most $wasmMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanWasmBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('WASM Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 WASM data and parses the module sections.
WasmModuleInfo inspectWasmBase64(String input) {
  return parseWasmBytes(decodeWasmBase64(input));
}

class WasmInspectorScreen extends StatefulWidget {
  const WasmInspectorScreen({super.key});

  @override
  State<WasmInspectorScreen> createState() => _WasmInspectorScreenState();
}

class _WasmInspectorScreenState extends State<WasmInspectorScreen> {
  static const String _sampleBase64 =
      'AGFzbQEAAAABCgJgAn9/AX9gAAACCwEDZW52A2xvZwABAwMCAAEEBAFwAAIFBAEBAQQGBgF/AUEqCwcQAgNhZGQAAQZtZW1vcnkCAAoMAgcAIAAgAWoLAgALCwsBAEEQCwVoZWxsbwAKBWRleG9ybWV0YQ==';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    WasmModuleInfo? info;
    var error = '';
    try {
      info = inspectWasmBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var typeLines = '';
    var importLines = '';
    var exportLines = '';
    var sectionLines = '';
    var codeLines = '';
    var dataLines = '';
    if (info != null) {
      final tableText = info.tables.isEmpty
          ? 'none'
          : info.tables
                .map((table) => '${table.elementType} ${table.limitsText}')
                .join(', ');
      final memoryText = info.memories.isEmpty
          ? 'none'
          : info.memories.map((memory) => memory.limitsText).join(', ');
      final globalText = info.globals.isEmpty
          ? 'none'
          : info.globals
                .map(
                  (global) =>
                      '${global.valueType} ${global.mutable ? 'mutable' : 'immutable'} = ${global.initExpression}',
                )
                .join(', ');
      summary =
          'WebAssembly binary version ${info.version} · '
          '${info.sections.length} section(s) · '
          '${info.customSectionCount} custom · File: ${info.fileSize} bytes\n'
          'Types: ${info.types.length} · Imports: ${info.imports.length} · '
          'Functions: ${info.functionCount} defined '
          '(${info.totalFunctionCount} total) · '
          'Tables: ${info.tables.length} · Memories: ${info.memories.length} · '
          'Globals: ${info.globals.length}\n'
          'Exports: ${info.exports.length} · Code bodies: '
          '${info.codeBodies.length} · Data segments: '
          '${info.dataSegments.length} · Start: '
          '${info.startFunction == null ? 'none' : 'func ${info.startFunction}'} · '
          'Declared data count: ${info.declaredDataCount ?? 'n/a'}\n'
          'Tables: $tableText · Memories: $memoryText · Globals: $globalText'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      typeLines = info.types
          .map((type) => '#${type.index} ${type.signature}')
          .join('\n');
      importLines = info.imports
          .map(
            (entry) =>
                '#${entry.index} ${entry.module}.${entry.field} · '
                '${entry.kindName} · ${entry.detail}',
          )
          .join('\n');
      exportLines = info.exports
          .map(
            (entry) =>
                '#${entry.index} ${entry.name} · ${entry.kindName} '
                '[${entry.itemIndex}]',
          )
          .join('\n');
      sectionLines = info.sections
          .map(
            (section) =>
                '#${section.index} ${section.name} (id ${section.id}) · '
                '${section.size} B @${section.payloadOffset} · '
                '${section.summary}',
          )
          .join('\n');
      codeLines = info.codeBodies
          .map(
            (body) =>
                '#${body.index} · ${body.bodySize} B body · '
                '${body.localGroups} local group(s), ${body.localCount} local(s) · '
                '${body.instructionBytes} instruction byte(s)',
          )
          .join('\n');
      dataLines = info.dataSegments
          .map(
            (segment) =>
                '#${segment.index} · '
                '${segment.memoryIndex == null ? 'passive' : 'memory ${segment.memoryIndex}'} · '
                'offset ${segment.offsetExpression} · '
                '${segment.dataLength} B${segment.preview.isEmpty ? '' : ' · ${segment.preview}'}',
          )
          .join('\n');
    }
    final report = [
      summary,
      if (typeLines.isNotEmpty) 'Types\n$typeLines',
      if (importLines.isNotEmpty) 'Imports\n$importLines',
      if (exportLines.isNotEmpty) 'Exports\n$exportLines',
      if (sectionLines.isNotEmpty) 'Sections\n$sectionLines',
      if (codeLines.isNotEmpty) 'Code\n$codeLines',
      if (dataLines.isNotEmpty) 'Data\n$dataLines',
    ].join('\n\n');
    return Scaffold(
      appBar: AppBar(title: const Text('WebAssembly Module Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect WebAssembly .wasm modules from Base64: section order, '
            'type signatures, imports, exports, tables, memories, globals, '
            'code bodies, data segments, and custom sections.',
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
              labelText: 'WASM Base64',
              helperText: 'Base64 of a .wasm module (max 1 MB).',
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
                            'WASM summary',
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
                      'Imports (${info.imports.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      importLines.isEmpty ? 'No imports.' : importLines,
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
                      'Exports (${info.exports.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      exportLines.isEmpty ? 'No exports.' : exportLines,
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
                      'Sections (${info.sections.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      sectionLines,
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
                      'Code (${info.codeBodies.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      codeLines.isEmpty ? 'No code bodies.' : codeLines,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (dataLines.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Data (${info.dataSegments.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        dataLines,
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
        ],
      ),
    );
  }
}
