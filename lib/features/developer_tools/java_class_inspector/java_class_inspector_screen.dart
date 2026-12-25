import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int javaClassMaxInputBytes = 500000;
const int javaClassMaxBase64Characters = 1000000;
const int _javaMaxConstants = 20000;
const int _javaMaxMembers = 4096;
const int _javaMaxAttributes = 2048;

const Map<int, String> _javaCpTagNames = {
  1: 'Utf8',
  3: 'Integer',
  4: 'Float',
  5: 'Long',
  6: 'Double',
  7: 'Class',
  8: 'String',
  9: 'Fieldref',
  10: 'Methodref',
  11: 'InterfaceMethodref',
  12: 'NameAndType',
  15: 'MethodHandle',
  16: 'MethodType',
  17: 'Dynamic',
  18: 'InvokeDynamic',
  19: 'Module',
  20: 'Package',
};

const Map<int, String> _javaMethodHandleKinds = {
  1: 'REF_getField',
  2: 'REF_getStatic',
  3: 'REF_putField',
  4: 'REF_putStatic',
  5: 'REF_invokeVirtual',
  6: 'REF_invokeStatic',
  7: 'REF_invokeSpecial',
  8: 'REF_newInvokeSpecial',
  9: 'REF_invokeInterface',
};

class _JavaCursor {
  _JavaCursor(List<int> bytes)
    : bytes = Uint8List.fromList(bytes),
      data = ByteData.sublistView(Uint8List.fromList(bytes));

  final Uint8List bytes;
  final ByteData data;
  int offset = 0;

  void _check(int length) {
    if (length < 0 || offset + length > bytes.length) {
      throw const FormatException('Java class data is truncated.');
    }
  }

  int u8() {
    _check(1);
    return bytes[offset++];
  }

  int u16() {
    _check(2);
    final value = data.getUint16(offset, Endian.big);
    offset += 2;
    return value;
  }

  int u32() {
    _check(4);
    final value = data.getUint32(offset, Endian.big);
    offset += 4;
    return value;
  }

  int i32() {
    _check(4);
    final value = data.getInt32(offset, Endian.big);
    offset += 4;
    return value;
  }

  int i64() {
    _check(8);
    final value = data.getInt64(offset, Endian.big);
    offset += 8;
    return value;
  }

  double f32() {
    _check(4);
    final value = data.getFloat32(offset, Endian.big);
    offset += 4;
    return value;
  }

  double f64() {
    _check(8);
    final value = data.getFloat64(offset, Endian.big);
    offset += 8;
    return value;
  }

  List<int> slice(int length) {
    _check(length);
    final value = Uint8List.sublistView(bytes, offset, offset + length);
    offset += length;
    return value;
  }

  void skip(int length) {
    _check(length);
    offset += length;
  }

  String utf8(int length) {
    return _javaUtf8Decode(slice(length));
  }
}

String _javaUtf8Decode(List<int> bytes) =>
    utf8.decode(bytes, allowMalformed: true);

class _JavaCpRaw {
  const _JavaCpRaw({
    required this.index,
    required this.tag,
    this.ref1 = 0,
    this.ref2 = 0,
    this.literal,
  });

  final int index;
  final int tag;
  final int ref1;
  final int ref2;
  final Object? literal;
}

String _javaUtf8At(Map<int, _JavaCpRaw> pool, int index, String context) {
  final entry = pool[index];
  if (entry == null) {
    throw FormatException('$context references missing constant #$index.');
  }
  if (entry.tag != 1) {
    throw FormatException(
      '$context references constant #$index (${_javaCpTagNames[entry.tag] ?? 'tag ${entry.tag}'}), not Utf8.',
    );
  }
  return entry.literal as String;
}

String _javaClassNameAt(Map<int, _JavaCpRaw> pool, int index, String context) {
  final entry = pool[index];
  if (entry == null) {
    throw FormatException('$context references missing constant #$index.');
  }
  if (entry.tag != 7) {
    throw FormatException(
      '$context references constant #$index, which is not a Class entry.',
    );
  }
  return _javaUtf8At(pool, entry.ref1, '$context Class #$index');
}

String _javaNameAndType(Map<int, _JavaCpRaw> pool, int index, String context) {
  final entry = pool[index];
  if (entry == null) {
    throw FormatException('$context references missing constant #$index.');
  }
  if (entry.tag != 12) {
    throw FormatException(
      '$context references constant #$index, which is not a NameAndType entry.',
    );
  }
  final name = _javaUtf8At(pool, entry.ref1, '$context NameAndType #$index');
  final descriptor = _javaUtf8At(
    pool,
    entry.ref2,
    '$context NameAndType #$index',
  );
  return '$name:$descriptor';
}

String _javaMemberRefValue(Map<int, _JavaCpRaw> pool, _JavaCpRaw entry) {
  final className = _javaClassNameAt(
    pool,
    entry.ref1,
    'Constant #${entry.index}',
  );
  final nameAndType = _javaNameAndType(
    pool,
    entry.ref2,
    'Constant #${entry.index}',
  );
  return '$className.$nameAndType';
}

String _javaConstantValue(Map<int, _JavaCpRaw> pool, _JavaCpRaw entry) {
  switch (entry.tag) {
    case 1:
      return entry.literal as String;
    case 3:
    case 5:
      return '${entry.literal}';
    case 4:
    case 6:
      return '${entry.literal}';
    case 7:
      return _javaUtf8At(pool, entry.ref1, 'Constant #${entry.index} Class');
    case 8:
      return _javaUtf8At(pool, entry.ref1, 'Constant #${entry.index} String');
    case 9:
    case 10:
    case 11:
      return _javaMemberRefValue(pool, entry);
    case 12:
      return _javaNameAndType(pool, entry.index, 'Constant #${entry.index}');
    case 15:
      final kind =
          _javaMethodHandleKinds[entry.ref1] ?? 'REF_kind_${entry.ref1}';
      return '$kind #${entry.ref2}';
    case 16:
      return _javaUtf8At(
        pool,
        entry.ref1,
        'Constant #${entry.index} MethodType',
      );
    case 17:
    case 18:
      final nameAndType = _javaNameAndType(
        pool,
        entry.ref2,
        'Constant #${entry.index}',
      );
      return 'bootstrap #${entry.ref1} $nameAndType';
    case 19:
    case 20:
      return _javaUtf8At(pool, entry.ref1, 'Constant #${entry.index}');
    default:
      return '<tag ${entry.tag}>';
  }
}

String _javaVersionName(int major, int minor) {
  if (major == 45) return minor == 0 ? 'Java 1.1' : 'Java 1.1.$minor';
  if (major >= 46 && major <= 48) {
    return minor == 0 ? 'Java 1.${major - 44}' : 'Java 1.${major - 44}.$minor';
  }
  if (major >= 49) {
    return minor == 0 ? 'Java ${major - 44}' : 'Java ${major - 44}.$minor';
  }
  return 'Java $major.$minor';
}

List<String> _javaAccessLabels(
  int flags, {
  required bool isClass,
  required bool isMethod,
}) {
  final labels = <String>[];
  if (flags & 0x0001 != 0) labels.add('public');
  if (flags & 0x0002 != 0) labels.add('private');
  if (flags & 0x0004 != 0) labels.add('protected');
  if (flags & 0x0008 != 0) labels.add('static');
  if (flags & 0x0010 != 0) labels.add('final');
  if (isClass) {
    if (flags & 0x0020 != 0) labels.add('super');
    if (flags & 0x0200 != 0) labels.add('interface');
    if (flags & 0x0400 != 0) labels.add('abstract');
    if (flags & 0x1000 != 0) labels.add('synthetic');
    if (flags & 0x2000 != 0) labels.add('annotation');
    if (flags & 0x4000 != 0) labels.add('enum');
    if (flags & 0x8000 != 0) labels.add('module');
  } else if (isMethod) {
    if (flags & 0x0020 != 0) labels.add('synchronized');
    if (flags & 0x0040 != 0) labels.add('bridge');
    if (flags & 0x0080 != 0) labels.add('varargs');
    if (flags & 0x0100 != 0) labels.add('native');
    if (flags & 0x0400 != 0) labels.add('abstract');
    if (flags & 0x0800 != 0) labels.add('strict');
    if (flags & 0x1000 != 0) labels.add('synthetic');
  } else {
    if (flags & 0x0040 != 0) labels.add('volatile');
    if (flags & 0x0080 != 0) labels.add('transient');
    if (flags & 0x1000 != 0) labels.add('synthetic');
    if (flags & 0x4000 != 0) labels.add('enum');
  }
  return labels;
}

class JavaConstant {
  const JavaConstant({
    required this.index,
    required this.tag,
    required this.tagName,
    required this.value,
  });

  final int index;
  final int tag;
  final String tagName;
  final String value;
}

class JavaAttribute {
  const JavaAttribute({
    required this.name,
    required this.length,
    required this.detail,
  });

  final String name;
  final int length;
  final String detail;
}

class JavaLineNumber {
  const JavaLineNumber({required this.line, required this.startPc});

  final int line;
  final int startPc;
}

class JavaCodeAttribute {
  const JavaCodeAttribute({
    required this.maxStack,
    required this.maxLocals,
    required this.codeLength,
    required this.exceptionTableLength,
    required this.lineNumbers,
    required this.attributes,
  });

  final int maxStack;
  final int maxLocals;
  final int codeLength;
  final int exceptionTableLength;
  final List<JavaLineNumber> lineNumbers;
  final List<JavaAttribute> attributes;
}

class JavaField {
  const JavaField({
    required this.index,
    required this.accessFlags,
    required this.accessLabels,
    required this.name,
    required this.descriptor,
    required this.constantValue,
    required this.attributes,
  });

  final int index;
  final int accessFlags;
  final List<String> accessLabels;
  final String name;
  final String descriptor;
  final String? constantValue;
  final List<JavaAttribute> attributes;

  String get accessText =>
      accessLabels.isEmpty ? 'none' : accessLabels.join(' | ');
}

class JavaMethod {
  const JavaMethod({
    required this.index,
    required this.accessFlags,
    required this.accessLabels,
    required this.name,
    required this.descriptor,
    required this.code,
    required this.attributes,
  });

  final int index;
  final int accessFlags;
  final List<String> accessLabels;
  final String name;
  final String descriptor;
  final JavaCodeAttribute? code;
  final List<JavaAttribute> attributes;

  String get accessText =>
      accessLabels.isEmpty ? 'none' : accessLabels.join(' | ');
  bool get isConstructor => name == '<init>' || name == '<clinit>';
  bool get isBridge => accessFlags & 0x0040 != 0;
  bool get isSynthetic => accessFlags & 0x1000 != 0;
}

class JavaClassFile {
  const JavaClassFile({
    required this.fileSize,
    required this.minorVersion,
    required this.majorVersion,
    required this.versionName,
    required this.constantPool,
    required this.accessFlags,
    required this.accessLabels,
    required this.thisClass,
    required this.superClass,
    required this.interfaces,
    required this.fields,
    required this.methods,
    required this.attributes,
    required this.sourceFile,
    required this.warnings,
  });

  final int fileSize;
  final int minorVersion;
  final int majorVersion;
  final String versionName;
  final List<JavaConstant> constantPool;
  final int accessFlags;
  final List<String> accessLabels;
  final String thisClass;
  final String? superClass;
  final List<String> interfaces;
  final List<JavaField> fields;
  final List<JavaMethod> methods;
  final List<JavaAttribute> attributes;
  final String? sourceFile;
  final List<String> warnings;

  String get accessText =>
      accessLabels.isEmpty ? 'none' : accessLabels.join(' | ');
  String get simpleName {
    final index = thisClass.lastIndexOf('/');
    return index < 0 ? thisClass : thisClass.substring(index + 1);
  }
}

void _validateJavaClassBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('Java class input is empty.');
  }
  if (bytes.length < 10) {
    throw const FormatException('Java class input is too short.');
  }
  if (bytes.length > javaClassMaxInputBytes) {
    throw ArgumentError(
      'Java class input must be at most $javaClassMaxInputBytes bytes.',
    );
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Java class bytes must be between 0 and 255.');
    }
  }
}

String _readJavaAttributeName(_JavaCursor cursor, Map<int, _JavaCpRaw> pool) {
  return _javaUtf8At(pool, cursor.u16(), 'Attribute name');
}

JavaAttribute _skipJavaAttribute(
  _JavaCursor cursor,
  String name,
  int length,
  int end,
) {
  cursor.skip(end - cursor.offset);
  return JavaAttribute(name: name, length: length, detail: '$length bytes');
}

/// Parses a JVM class file including constant pool, members, and Code data.
JavaClassFile parseJavaClassBytes(List<int> input) {
  _validateJavaClassBytes(input);
  final cursor = _JavaCursor(input);
  if (cursor.u32() != 0xCAFEBABE) {
    throw const FormatException('Invalid Java class magic; expected CAFEBABE.');
  }
  final minorVersion = cursor.u16();
  final majorVersion = cursor.u16();
  if (majorVersion < 45) {
    throw FormatException('Unsupported Java class version $majorVersion.');
  }
  final constantPoolCount = cursor.u16();
  if (constantPoolCount < 1) {
    throw const FormatException('Java constant pool count is invalid.');
  }
  if (constantPoolCount > _javaMaxConstants) {
    throw const FormatException('Java constant pool is too large.');
  }
  final rawPool = <int, _JavaCpRaw>{};
  for (var index = 1; index < constantPoolCount; index++) {
    final tag = cursor.u8();
    switch (tag) {
      case 1:
        final length = cursor.u16();
        rawPool[index] = _JavaCpRaw(
          index: index,
          tag: tag,
          literal: cursor.utf8(length),
        );
      case 3:
        rawPool[index] = _JavaCpRaw(
          index: index,
          tag: tag,
          literal: cursor.i32(),
        );
      case 4:
        rawPool[index] = _JavaCpRaw(
          index: index,
          tag: tag,
          literal: cursor.f32(),
        );
      case 5:
        if (index + 1 >= constantPoolCount) {
          throw const FormatException('Java long constant overflows pool.');
        }
        rawPool[index] = _JavaCpRaw(
          index: index,
          tag: tag,
          literal: cursor.i64(),
        );
        index++;
      case 6:
        if (index + 1 >= constantPoolCount) {
          throw const FormatException('Java double constant overflows pool.');
        }
        rawPool[index] = _JavaCpRaw(
          index: index,
          tag: tag,
          literal: cursor.f64(),
        );
        index++;
      case 7:
      case 8:
      case 16:
      case 19:
      case 20:
        rawPool[index] = _JavaCpRaw(index: index, tag: tag, ref1: cursor.u16());
      case 9:
      case 10:
      case 11:
      case 12:
      case 17:
      case 18:
        final first = cursor.u16();
        final second = cursor.u16();
        rawPool[index] = _JavaCpRaw(
          index: index,
          tag: tag,
          ref1: first,
          ref2: second,
        );
      case 15:
        final kind = cursor.u8();
        final reference = cursor.u16();
        rawPool[index] = _JavaCpRaw(
          index: index,
          tag: tag,
          ref1: kind,
          ref2: reference,
        );
      default:
        throw FormatException(
          'Unsupported constant pool tag $tag at entry #$index.',
        );
    }
  }
  final constantPool = <JavaConstant>[];
  for (final entry in rawPool.values) {
    constantPool.add(
      JavaConstant(
        index: entry.index,
        tag: entry.tag,
        tagName: _javaCpTagNames[entry.tag] ?? 'Tag ${entry.tag}',
        value: _javaConstantValue(rawPool, entry),
      ),
    );
  }
  final constantValues = <int, String>{
    for (final constant in constantPool) constant.index: constant.value,
  };
  final accessFlags = cursor.u16();
  final accessLabels = _javaAccessLabels(
    accessFlags,
    isClass: true,
    isMethod: false,
  );
  final thisClass = _javaClassNameAt(rawPool, cursor.u16(), 'this_class');
  final superIndex = cursor.u16();
  final superClass = superIndex == 0
      ? null
      : _javaClassNameAt(rawPool, superIndex, 'super_class');
  final interfaceCount = cursor.u16();
  if (interfaceCount > _javaMaxMembers) {
    throw const FormatException('Java class declares too many interfaces.');
  }
  final interfaces = <String>[];
  for (var index = 0; index < interfaceCount; index++) {
    interfaces.add(
      _javaClassNameAt(rawPool, cursor.u16(), 'interfaces[$index]'),
    );
  }
  final warnings = <String>[];
  final fieldCount = cursor.u16();
  if (fieldCount > _javaMaxMembers) {
    throw const FormatException('Java class declares too many fields.');
  }
  final fields = <JavaField>[];
  for (var fieldIndex = 0; fieldIndex < fieldCount; fieldIndex++) {
    final flags = cursor.u16();
    final name = _javaUtf8At(rawPool, cursor.u16(), 'Field #$fieldIndex name');
    final descriptor = _javaUtf8At(
      rawPool,
      cursor.u16(),
      'Field #$fieldIndex descriptor',
    );
    final attributeCount = cursor.u16();
    if (attributeCount > _javaMaxAttributes) {
      throw const FormatException('Java field has too many attributes.');
    }
    var constantValue = '';
    final attributes = <JavaAttribute>[];
    for (var attrIndex = 0; attrIndex < attributeCount; attrIndex++) {
      final attributeName = _readJavaAttributeName(cursor, rawPool);
      final length = cursor.u32();
      final start = cursor.offset;
      final end = start + length;
      if (end > cursor.bytes.length) {
        throw FormatException(
          'Field attribute $attributeName exceeds file length.',
        );
      }
      if (attributeName == 'ConstantValue') {
        if (length != 2) {
          throw const FormatException('Malformed ConstantValue attribute.');
        }
        final constantIndex = cursor.u16();
        final constantTag = rawPool[constantIndex]?.tag;
        if (constantTag == null ||
            (constantTag != 3 &&
                constantTag != 4 &&
                constantTag != 5 &&
                constantTag != 6 &&
                constantTag != 8)) {
          throw FormatException(
            'ConstantValue references invalid constant #$constantIndex.',
          );
        }
        constantValue = constantValues[constantIndex]!;
        attributes.add(
          JavaAttribute(
            name: attributeName,
            length: length,
            detail: 'constant #$constantIndex = $constantValue',
          ),
        );
      } else if (attributeName == 'Signature') {
        if (length != 2) {
          throw const FormatException('Malformed Signature attribute.');
        }
        final signature = _javaUtf8At(rawPool, cursor.u16(), 'Field Signature');
        attributes.add(
          JavaAttribute(name: attributeName, length: length, detail: signature),
        );
      } else {
        attributes.add(_skipJavaAttribute(cursor, attributeName, length, end));
      }
      if (cursor.offset != end) {
        throw FormatException('Malformed $attributeName attribute.');
      }
    }
    fields.add(
      JavaField(
        index: fieldIndex + 1,
        accessFlags: flags,
        accessLabels: List<String>.unmodifiable(
          _javaAccessLabels(flags, isClass: false, isMethod: false),
        ),
        name: name,
        descriptor: descriptor,
        constantValue: constantValue.isEmpty ? null : constantValue,
        attributes: List<JavaAttribute>.unmodifiable(attributes),
      ),
    );
  }
  final methodCount = cursor.u16();
  if (methodCount > _javaMaxMembers) {
    throw const FormatException('Java class declares too many methods.');
  }
  final methods = <JavaMethod>[];
  for (var methodIndex = 0; methodIndex < methodCount; methodIndex++) {
    final flags = cursor.u16();
    final name = _javaUtf8At(
      rawPool,
      cursor.u16(),
      'Method #$methodIndex name',
    );
    final descriptor = _javaUtf8At(
      rawPool,
      cursor.u16(),
      'Method #$methodIndex descriptor',
    );
    final attributeCount = cursor.u16();
    if (attributeCount > _javaMaxAttributes) {
      throw const FormatException('Java method has too many attributes.');
    }
    JavaCodeAttribute? code;
    final attributes = <JavaAttribute>[];
    for (var attrIndex = 0; attrIndex < attributeCount; attrIndex++) {
      final attributeName = _readJavaAttributeName(cursor, rawPool);
      final length = cursor.u32();
      final start = cursor.offset;
      final end = start + length;
      if (end > cursor.bytes.length) {
        throw FormatException(
          'Method attribute $attributeName exceeds file length.',
        );
      }
      if (attributeName == 'Code') {
        final maxStack = cursor.u16();
        final maxLocals = cursor.u16();
        final codeLength = cursor.u32();
        if (codeLength > end - cursor.offset) {
          throw const FormatException(
            'Code attribute bytecode exceeds bounds.',
          );
        }
        cursor.skip(codeLength);
        final exceptionTableLength = cursor.u16();
        if (exceptionTableLength > 4096 ||
            exceptionTableLength * 8 > end - cursor.offset) {
          throw const FormatException('Code exception table exceeds bounds.');
        }
        cursor.skip(exceptionTableLength * 8);
        final nestedCount = cursor.u16();
        if (nestedCount > _javaMaxAttributes) {
          throw const FormatException(
            'Code attribute has too many attributes.',
          );
        }
        final nestedAttributes = <JavaAttribute>[];
        final lineNumbers = <JavaLineNumber>[];
        for (var nestedIndex = 0; nestedIndex < nestedCount; nestedIndex++) {
          final nestedName = _readJavaAttributeName(cursor, rawPool);
          final nestedLength = cursor.u32();
          final nestedStart = cursor.offset;
          final nestedEnd = nestedStart + nestedLength;
          if (nestedEnd > end) {
            throw FormatException(
              'Nested attribute $nestedName exceeds Code attribute.',
            );
          }
          if (nestedName == 'LineNumberTable') {
            final count = cursor.u16();
            final table = <JavaLineNumber>[];
            if (count * 4 > nestedEnd - cursor.offset) {
              throw const FormatException('LineNumberTable exceeds bounds.');
            }
            for (var lineIndex = 0; lineIndex < count; lineIndex++) {
              final startPc = cursor.u16();
              final line = cursor.u16();
              table.add(JavaLineNumber(line: line, startPc: startPc));
            }
            lineNumbers.addAll(table);
            nestedAttributes.add(
              JavaAttribute(
                name: nestedName,
                length: nestedLength,
                detail: table.isEmpty
                    ? 'no line entries'
                    : table
                          .take(12)
                          .map(
                            (entry) => 'line ${entry.line} @${entry.startPc}',
                          )
                          .join(', '),
              ),
            );
          } else if (nestedName == 'LocalVariableTable' ||
              nestedName == 'LocalVariableTypeTable') {
            final count = cursor.u16();
            if (count * 10 > nestedEnd - cursor.offset) {
              throw FormatException('$nestedName exceeds bounds.');
            }
            cursor.skip(count * 10);
            nestedAttributes.add(
              JavaAttribute(
                name: nestedName,
                length: nestedLength,
                detail: '$count variable(s)',
              ),
            );
          } else {
            nestedAttributes.add(
              _skipJavaAttribute(cursor, nestedName, nestedLength, nestedEnd),
            );
          }
          if (cursor.offset != nestedEnd) {
            throw FormatException('Malformed $nestedName attribute.');
          }
        }
        if (cursor.offset != end) {
          throw const FormatException('Trailing bytes in Code attribute.');
        }
        code = JavaCodeAttribute(
          maxStack: maxStack,
          maxLocals: maxLocals,
          codeLength: codeLength,
          exceptionTableLength: exceptionTableLength,
          lineNumbers: List<JavaLineNumber>.unmodifiable(lineNumbers),
          attributes: List<JavaAttribute>.unmodifiable(nestedAttributes),
        );
        attributes.add(
          JavaAttribute(
            name: attributeName,
            length: length,
            detail:
                'stack $maxStack, locals $maxLocals, '
                '$codeLength byte(s) of bytecode, '
                '${lineNumbers.length} line number(s)',
          ),
        );
      } else if (attributeName == 'Exceptions') {
        final count = cursor.u16();
        if (count * 2 > end - cursor.offset) {
          throw const FormatException('Exceptions attribute exceeds bounds.');
        }
        final names = <String>[];
        for (var exceptionIndex = 0; exceptionIndex < count; exceptionIndex++) {
          names.add(
            _javaClassNameAt(
              rawPool,
              cursor.u16(),
              'Exceptions[$exceptionIndex]',
            ),
          );
        }
        attributes.add(
          JavaAttribute(
            name: attributeName,
            length: length,
            detail: names.isEmpty ? 'none' : names.join(', '),
          ),
        );
      } else if (attributeName == 'Signature') {
        if (length != 2) {
          throw const FormatException('Malformed Signature attribute.');
        }
        final signature = _javaUtf8At(
          rawPool,
          cursor.u16(),
          'Method Signature',
        );
        attributes.add(
          JavaAttribute(name: attributeName, length: length, detail: signature),
        );
      } else {
        attributes.add(_skipJavaAttribute(cursor, attributeName, length, end));
      }
      if (cursor.offset != end) {
        throw FormatException('Malformed $attributeName attribute.');
      }
    }
    methods.add(
      JavaMethod(
        index: methodIndex + 1,
        accessFlags: flags,
        accessLabels: List<String>.unmodifiable(
          _javaAccessLabels(flags, isClass: false, isMethod: true),
        ),
        name: name,
        descriptor: descriptor,
        code: code,
        attributes: List<JavaAttribute>.unmodifiable(attributes),
      ),
    );
  }
  final classAttributeCount = cursor.u16();
  if (classAttributeCount > _javaMaxAttributes) {
    throw const FormatException('Java class has too many attributes.');
  }
  final classAttributes = <JavaAttribute>[];
  String? sourceFile;
  for (var attrIndex = 0; attrIndex < classAttributeCount; attrIndex++) {
    final attributeName = _readJavaAttributeName(cursor, rawPool);
    final length = cursor.u32();
    final start = cursor.offset;
    final end = start + length;
    if (end > cursor.bytes.length) {
      throw FormatException(
        'Class attribute $attributeName exceeds file length.',
      );
    }
    if (attributeName == 'SourceFile') {
      if (length != 2) {
        throw const FormatException('Malformed SourceFile attribute.');
      }
      sourceFile = _javaUtf8At(rawPool, cursor.u16(), 'SourceFile');
      classAttributes.add(
        JavaAttribute(name: attributeName, length: length, detail: sourceFile),
      );
    } else if (attributeName == 'Signature') {
      if (length != 2) {
        throw const FormatException('Malformed Signature attribute.');
      }
      final signature = _javaUtf8At(rawPool, cursor.u16(), 'Class Signature');
      classAttributes.add(
        JavaAttribute(name: attributeName, length: length, detail: signature),
      );
    } else {
      classAttributes.add(
        _skipJavaAttribute(cursor, attributeName, length, end),
      );
    }
    if (cursor.offset != end) {
      throw FormatException('Malformed $attributeName attribute.');
    }
  }
  if (cursor.offset < cursor.bytes.length) {
    warnings.add(
      '${cursor.bytes.length - cursor.offset} trailing byte(s) after class '
      'structure.',
    );
  }
  return JavaClassFile(
    fileSize: cursor.bytes.length,
    minorVersion: minorVersion,
    majorVersion: majorVersion,
    versionName: _javaVersionName(majorVersion, minorVersion),
    constantPool: List<JavaConstant>.unmodifiable(constantPool),
    accessFlags: accessFlags,
    accessLabels: List<String>.unmodifiable(accessLabels),
    thisClass: thisClass,
    superClass: superClass,
    interfaces: List<String>.unmodifiable(interfaces),
    fields: List<JavaField>.unmodifiable(fields),
    methods: List<JavaMethod>.unmodifiable(methods),
    attributes: List<JavaAttribute>.unmodifiable(classAttributes),
    sourceFile: sourceFile,
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanJavaClassBase64(String input) {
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

/// Decodes Base64 Java class bytes, accepting whitespace and data URLs.
Uint8List decodeJavaClassBase64(String input) {
  if (input.length > javaClassMaxBase64Characters) {
    throw ArgumentError(
      'Java class Base64 input must be at most '
      '$javaClassMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanJavaClassBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('Java class Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 Java class data and inspects its constant pool and members.
JavaClassFile inspectJavaClassBase64(String input) {
  return parseJavaClassBytes(decodeJavaClassBase64(input));
}

class JavaClassInspectorScreen extends StatefulWidget {
  const JavaClassInspectorScreen({super.key});

  @override
  State<JavaClassInspectorScreen> createState() =>
      _JavaClassInspectorScreenState();
}

class _JavaClassInspectorScreenState extends State<JavaClassInspectorScreen> {
  static const String _sampleBase64 =
      'yv66vgAAAD0ANwoAAgADBwAEDAAFAAYBABBqYXZhL2xhbmcvT2JqZWN0AQAGPGluaXQ+AQADKClWCQAIAAkHAAoMAAsADAEAC2RlbW8vU2FtcGxlAQAEbmFtZQEAEkxqYXZhL2xhbmcvU3RyaW5nOwcADgEAF2phdmEvbGFuZy9TdHJpbmdCdWlsZGVyCgANAAMKAA0AEQwAEgATAQAGYXBwZW5kAQAtKExqYXZhL2xhbmcvU3RyaW5nOylMamF2YS9sYW5nL1N0cmluZ0J1aWxkZXI7CgANABUMABIAFgEAHChDKUxqYXZhL2xhbmcvU3RyaW5nQnVpbGRlcjsKAA0AGAwAGQAaAQAIdG9TdHJpbmcBABQoKUxqYXZhL2xhbmcvU3RyaW5nOwoAHAAdBwAeDAAfACABABBqYXZhL2xhbmcvU3RyaW5nAQAJY29tcGFyZVRvAQAVKExqYXZhL2xhbmcvU3RyaW5nOylJCgAIACIMAB8AIwEAEChMZGVtby9TYW1wbGU7KUkHACUBABRqYXZhL2lvL1NlcmlhbGl6YWJsZQcAJwEAFGphdmEvbGFuZy9Db21wYXJhYmxlAQAGQU5TV0VSAQABSQEADUNvbnN0YW50VmFsdWUDAAAAKgEAFShMamF2YS9sYW5nL1N0cmluZzspVgEABENvZGUBAA9MaW5lTnVtYmVyVGFibGUBAAVncmVldAEAFShJKUxqYXZhL2xhbmcvU3RyaW5nOwEADVN0YWNrTWFwVGFibGUBABUoTGphdmEvbGFuZy9PYmplY3Q7KUkBAAlTaWduYXR1cmUBAE1MamF2YS9sYW5nL09iamVjdDtMamF2YS9pby9TZXJpYWxpemFibGU7TGphdmEvbGFuZy9Db21wYXJhYmxlPExkZW1vL1NhbXBsZTs+OwEAClNvdXJjZUZpbGUBAAtTYW1wbGUuamF2YQAhAAgAAgACACQAJgACABkAKAApAAEAKgAAAAIAKwASAAsADAAAAAQAAQAFACwAAQAtAAAAKgACAAIAAAAKKrcAASortQAHsQAAAAEALgAAAA4AAwAAAAcABAAIAAkACQABAC8AMAABAC0AAABiAAIABAAAACi7AA1ZtwAPTQM+HRuiABcsKrQAB7YAEBAhtgAUV4QDAaf/6iy2ABewAAAAAgAuAAAAFgAFAAAADAAIAA0ADwAOAB0ADQAjABAAMQAAAAwAAv0ACgcADQH6ABgAAQAfACMAAQAtAAAAJAACAAIAAAAMKrQAByu0AAe2ABusAAAAAQAuAAAABgABAAAAFBBBAB8AMgABAC0AAAAhAAIAAgAAAAkqK8AACLYAIawAAAABAC4AAAAGAAEAAAADAAIAMwAAAAIANAA1AAAAAgA2';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    JavaClassFile? info;
    var error = '';
    try {
      info = inspectJavaClassBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var constantLines = '';
    var fieldLines = '';
    var methodLines = '';
    var attributeLines = '';
    if (info != null) {
      summary =
          '${info.versionName} (major ${info.majorVersion}, minor '
          '${info.minorVersion}) · ${info.simpleName}\n'
          'Class: ${info.thisClass} · Super: '
          '${info.superClass ?? '(none)'}\n'
          'Interfaces (${info.interfaces.length}): '
          '${info.interfaces.isEmpty ? 'none' : info.interfaces.join(', ')}\n'
          'Access: 0x${info.accessFlags.toRadixString(16).padLeft(4, '0')} '
          '(${info.accessText}) · '
          'Constant pool: ${info.constantPool.length} entries · '
          'Source: ${info.sourceFile ?? 'unknown'}\n'
          'Fields: ${info.fields.length} · Methods: ${info.methods.length} · '
          'Attributes: ${info.attributes.length} · '
          'File: ${info.fileSize} bytes'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      final constants = <String>[];
      final constantLimit = info.constantPool.length > 300
          ? 300
          : info.constantPool.length;
      for (var index = 0; index < constantLimit; index++) {
        final constant = info.constantPool[index];
        constants.add(
          '#${constant.index} ${constant.tagName} · ${constant.value}',
        );
      }
      if (info.constantPool.length > constantLimit) {
        constants.add(
          '… ${info.constantPool.length - constantLimit} additional constant(s) omitted.',
        );
      }
      constantLines = constants.join('\n');
      final fields = <String>[];
      for (final field in info.fields) {
        final attributesText = field.attributes.isEmpty
            ? ''
            : ' · attrs ${field.attributes.map((attribute) => attribute.name).join(', ')}';
        fields.add(
          '#${field.index} ${field.name} : ${field.descriptor} · '
          '${field.accessText} · flags '
          '0x${field.accessFlags.toRadixString(16).padLeft(4, '0')}'
          '${field.constantValue == null ? '' : ' · ConstantValue ${field.constantValue}'}'
          '$attributesText',
        );
      }
      fieldLines = fields.join('\n');
      final methods = <String>[];
      for (final method in info.methods) {
        final code = method.code;
        final codeText = code == null
            ? ''
            : ' · stack ${code.maxStack}, locals ${code.maxLocals}, '
                  '${code.codeLength} code bytes, '
                  '${code.exceptionTableLength} handlers, '
                  '${code.lineNumbers.length} lines';
        final tags = <String>[
          if (method.isConstructor) 'constructor',
          if (method.isBridge) 'bridge',
          if (method.isSynthetic) 'synthetic',
        ];
        methods.add(
          '#${method.index} ${method.name} : ${method.descriptor} · '
          '${method.accessText} · flags '
          '0x${method.accessFlags.toRadixString(16).padLeft(4, '0')}'
          '${tags.isEmpty ? '' : ' · ${tags.join(', ')}'}'
          '$codeText',
        );
      }
      methodLines = methods.join('\n');
      attributeLines = info.attributes
          .map(
            (attribute) =>
                '${attribute.name} (${attribute.length} B) · ${attribute.detail}',
          )
          .join('\n');
    }
    final report = [
      summary,
      if (constantLines.isNotEmpty) 'Constant pool\n$constantLines',
      if (fieldLines.isNotEmpty) 'Fields\n$fieldLines',
      if (methodLines.isNotEmpty) 'Methods\n$methodLines',
      if (attributeLines.isNotEmpty) 'Class attributes\n$attributeLines',
    ].join('\n\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Java Class File Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect JVM .class files from Base64: class version, constant '
            'pool entries, access flags, interfaces, fields, methods, '
            'bytecode size, line numbers, and class attributes.',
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
              labelText: 'Java class Base64',
              helperText: 'Base64 of a .class file (max 500 KB).',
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
                            'Java class summary',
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
                      'Fields (${info.fields.length})',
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
                      'Methods (${info.methods.length})',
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
                      'Constant pool (${info.constantPool.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      constantLines,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (info.attributes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Class attributes (${info.attributes.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        attributeLines,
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
