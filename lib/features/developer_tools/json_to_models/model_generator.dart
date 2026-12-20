import 'dart:convert';

enum ModelTarget { typescript, dart }

extension ModelTargetX on ModelTarget {
  String get label => switch (this) {
    ModelTarget.typescript => 'TypeScript',
    ModelTarget.dart => 'Dart',
  };
}

class _FieldType {
  const _FieldType(
    this.kind, {
    this.className,
    this.element,
    this.nullable = false,
  });

  final String kind;
  final String? className;
  final _FieldType? element;
  final bool nullable;

  bool get isNullable => nullable || kind == 'null';

  _FieldType asNullable() {
    if (kind == 'null' || kind == 'dynamic' || nullable) return this;
    return _FieldType(
      kind,
      className: className,
      element: element,
      nullable: true,
    );
  }
}

_FieldType _mergeTypes(_FieldType a, _FieldType b) {
  if (a.kind == 'null' && b.kind == 'null') return a;
  if (a.kind == 'null') return b.asNullable();
  if (b.kind == 'null') return a.asNullable();
  final nullable = a.nullable || b.nullable;
  if (a.kind == 'dynamic' || b.kind == 'dynamic') {
    return const _FieldType('dynamic');
  }
  if (a.kind == b.kind) {
    if (a.kind == 'object') {
      if (a.className == b.className) {
        return _FieldType('object', className: a.className, nullable: nullable);
      }
      return const _FieldType('dynamic');
    }
    if (a.kind == 'list') {
      return _FieldType(
        'list',
        element: _mergeTypes(a.element!, b.element!),
        nullable: nullable,
      );
    }
    return _FieldType(a.kind, nullable: nullable);
  }
  final numeric = {'int', 'double', 'num'};
  if (a.kind != 'list' &&
      b.kind != 'list' &&
      a.kind != 'object' &&
      b.kind != 'object' &&
      numeric.contains(a.kind) &&
      numeric.contains(b.kind)) {
    return _FieldType('num', nullable: nullable);
  }
  return const _FieldType('dynamic');
}

class _ModelField {
  const _ModelField(this.jsonKey, this.type);

  final String jsonKey;
  final _FieldType type;
}

class _ModelClass {
  _ModelClass(this.name);

  final String name;
  final Map<String, _ModelField> fields = <String, _ModelField>{};

  void addField(String jsonKey, _FieldType type) {
    final existing = fields[jsonKey];
    if (existing == null) {
      fields[jsonKey] = _ModelField(jsonKey, type);
    } else {
      fields[jsonKey] = _ModelField(jsonKey, _mergeTypes(existing.type, type));
    }
  }
}

class _ModelGenerator {
  _ModelGenerator(this.target, this.rootName);

  final ModelTarget target;
  final String rootName;
  final Map<String, _ModelClass> classes = <String, _ModelClass>{};

  String generate(dynamic decoded) {
    if (decoded is Map) {
      _objectType(rootName, decoded);
    } else if (decoded is List) {
      if (decoded.isEmpty) {
        throw const FormatException(
          'Root JSON array is empty; cannot infer a model.',
        );
      }
      if (!decoded.every((item) => item is Map)) {
        throw const FormatException(
          'Root JSON array must contain objects to generate models.',
        );
      }
      _objectType(rootName, decoded.first as Map);
      final cls = classes[rootName]!;
      for (final item in decoded.skip(1)) {
        for (final entry in (item as Map).entries) {
          _addMapEntry(cls, entry.key.toString(), entry.value);
        }
      }
    } else {
      throw const FormatException(
        'Root JSON must be an object or an array of objects.',
      );
    }
    if (classes.isEmpty) {
      throw const FormatException('No object structure found in JSON.');
    }
    return target == ModelTarget.typescript
        ? _renderTypeScript()
        : _renderDart();
  }

  _FieldType _infer(dynamic value, String suggestedName) {
    if (value == null) return const _FieldType('null', nullable: true);
    if (value is String) return const _FieldType('string');
    if (value is bool) return const _FieldType('bool');
    if (value is int) return const _FieldType('int');
    if (value is double) return const _FieldType('double');
    if (value is num) return const _FieldType('num');
    if (value is Map) return _objectType(suggestedName, value);
    if (value is List) return _inferList(value, suggestedName);
    return const _FieldType('dynamic');
  }

  _FieldType _objectType(String suggestedName, Map map) {
    final name = _sanitizeClassName(suggestedName);
    final cls = classes.putIfAbsent(name, () => _ModelClass(name));
    for (final entry in map.entries) {
      _addMapEntry(cls, entry.key.toString(), entry.value);
    }
    return _FieldType('object', className: cls.name);
  }

  void _addMapEntry(_ModelClass cls, String key, dynamic value) {
    final isList = value is List;
    final childName = _childName(cls.name, key, isList: isList);
    final inferred = _infer(value, childName);
    cls.addField(key, inferred);
  }

  _FieldType _inferList(List list, String suggestedName) {
    if (list.isEmpty) {
      return const _FieldType('list', element: _FieldType('dynamic'));
    }
    final nonNull = list.where((item) => item != null).toList();
    final hasNull = nonNull.length != list.length;
    if (nonNull.isEmpty) {
      return const _FieldType(
        'list',
        element: _FieldType('null', nullable: true),
      );
    }
    if (nonNull.every((item) => item is Map)) {
      final name = _sanitizeClassName(suggestedName);
      final cls = classes.putIfAbsent(name, () => _ModelClass(name));
      for (final item in nonNull) {
        for (final entry in (item as Map).entries) {
          _addMapEntry(cls, entry.key.toString(), entry.value);
        }
      }
      var element = _FieldType('object', className: cls.name);
      if (hasNull) element = element.asNullable();
      return _FieldType('list', element: element);
    }
    var element = _infer(nonNull.first, suggestedName);
    for (final item in nonNull.skip(1)) {
      element = _mergeTypes(element, _infer(item, suggestedName));
    }
    if (hasNull) element = element.asNullable();
    return _FieldType('list', element: element);
  }

  String _childName(String parent, String key, {required bool isList}) {
    final raw = isList ? _singularize(key) : key;
    final child = _pascalCase(raw);
    return '$parent${child.isEmpty ? 'Item' : child}';
  }

  String _singularize(String word) {
    final lower = word.toLowerCase();
    if (lower.endsWith('ies') && word.length > 3) {
      return '${word.substring(0, word.length - 3)}y';
    }
    if (lower.endsWith('sses') && word.length > 4) {
      return word.substring(0, word.length - 2);
    }
    if (lower.endsWith('s') &&
        !lower.endsWith('ss') &&
        !lower.endsWith('us') &&
        word.length > 2) {
      return word.substring(0, word.length - 1);
    }
    return word;
  }

  String _renderTypeScript() {
    final buffer = StringBuffer();
    var firstClass = true;
    for (final cls in classes.values) {
      if (!firstClass) buffer.writeln();
      firstClass = false;
      buffer.writeln('export interface ${cls.name} {');
      for (final field in cls.fields.values) {
        final key =
            RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$').hasMatch(field.jsonKey)
            ? field.jsonKey
            : jsonEncode(field.jsonKey);
        buffer.writeln('  $key: ${_tsType(field.type)};');
      }
      buffer.writeln('}');
    }
    return buffer.toString().trimRight();
  }

  String _tsType(_FieldType type) {
    if (type.kind == 'null') return 'unknown | null';
    if (type.kind == 'dynamic') return 'unknown';
    final String base;
    switch (type.kind) {
      case 'string':
        base = 'string';
      case 'int':
      case 'double':
      case 'num':
        base = 'number';
      case 'bool':
        base = 'boolean';
      case 'object':
        base = type.className ?? 'Record<string, unknown>';
      case 'list':
        final element = _tsType(type.element!);
        final needsWrap = type.element!.isNullable || element.contains(' | ');
        base = needsWrap ? '($element)[]' : '$element[]';
      default:
        base = 'unknown';
    }
    return type.nullable ? '$base | null' : base;
  }

  String _renderDart() {
    final buffer = StringBuffer();
    var firstClass = true;
    for (final cls in classes.values) {
      if (!firstClass) buffer.writeln();
      firstClass = false;
      final usedNames = <String>{};
      final fieldNames = <String, String>{
        for (final key in cls.fields.keys) key: _dartFieldName(key, usedNames),
      };
      buffer.writeln('class ${cls.name} {');
      if (cls.fields.isEmpty) {
        buffer.writeln('  const ${cls.name}();');
      } else {
        buffer.writeln('  const ${cls.name}({');
        for (final field in cls.fields.values) {
          final optional = field.type.isNullable;
          buffer.writeln(
            '    ${optional ? '' : 'required '}this.${fieldNames[field.jsonKey]},',
          );
        }
        buffer.writeln('  });');
        buffer.writeln();
        for (final field in cls.fields.values) {
          buffer.writeln(
            '  final ${_dartType(field.type)} ${fieldNames[field.jsonKey]};',
          );
        }
        buffer.writeln();
        buffer.writeln(
          '  factory ${cls.name}.fromJson(Map<String, dynamic> json) => ${cls.name}(',
        );
        for (final field in cls.fields.values) {
          buffer.writeln(
            '        ${fieldNames[field.jsonKey]}: ${_dartFromJson(field.type, field.jsonKey)},',
          );
        }
        buffer.writeln('      );');
        buffer.writeln();
        buffer.writeln('  Map<String, dynamic> toJson() => {');
        for (final field in cls.fields.values) {
          buffer.writeln(
            '        ${jsonEncode(field.jsonKey)}: ${_dartToJson(field.type, fieldNames[field.jsonKey]!)},',
          );
        }
        buffer.writeln('      };');
      }
      buffer.writeln('}');
    }
    return buffer.toString().trimRight();
  }

  String _dartType(_FieldType type) {
    if (type.kind == 'null' || type.kind == 'dynamic') return 'dynamic';
    final String base;
    switch (type.kind) {
      case 'string':
        base = 'String';
      case 'int':
        base = 'int';
      case 'double':
        base = 'double';
      case 'num':
        base = 'num';
      case 'bool':
        base = 'bool';
      case 'object':
        base = type.className ?? 'Map<String, dynamic>';
      case 'list':
        base = 'List<${_dartType(type.element!)}>';
      default:
        base = 'dynamic';
    }
    if (type.nullable && base != 'dynamic') return '$base?';
    return base;
  }

  String _dartFromJson(_FieldType type, String jsonKey) {
    final access = 'json[${jsonEncode(jsonKey)}]';
    if (type.kind == 'null' || type.kind == 'dynamic') return access;
    final String raw;
    switch (type.kind) {
      case 'string':
        raw = '$access as String';
      case 'int':
        raw = '($access as num).toInt()';
      case 'double':
        raw = '($access as num).toDouble()';
      case 'num':
        raw = '$access as num';
      case 'bool':
        raw = '$access as bool';
      case 'object':
        raw = '${type.className}.fromJson($access as Map<String, dynamic>)';
      case 'list':
        final element = type.element!;
        if (element.kind == 'dynamic' || element.kind == 'null') {
          raw = '$access as List<dynamic>';
        } else if (element.kind == 'object') {
          final item = element.isNullable
              ? 'e == null ? null : ${element.className}.fromJson(e as Map<String, dynamic>)'
              : '${element.className}.fromJson(e as Map<String, dynamic>)';
          raw = '($access as List<dynamic>).map((e) => $item).toList()';
        } else {
          raw = '($access as List<dynamic>).cast<${_dartType(element)}>()';
        }
      default:
        raw = access;
    }
    if (type.nullable) {
      return '$access == null ? null : $raw';
    }
    return raw;
  }

  String _dartToJson(_FieldType type, String fieldName) {
    if (type.kind == 'object') {
      return type.nullable ? '$fieldName?.toJson()' : '$fieldName.toJson()';
    }
    if (type.kind == 'list' && type.element?.kind == 'object') {
      final element = type.element!;
      final item = element.isNullable ? 'e?.toJson()' : 'e.toJson()';
      final mapped = '$fieldName.map((e) => $item).toList()';
      return type.nullable ? '$fieldName?.map((e) => $item).toList()' : mapped;
    }
    return fieldName;
  }

  String _dartFieldName(String jsonKey, Set<String> used) {
    var base = _camelCase(jsonKey);
    if (base.isEmpty) base = 'field';
    if (_dartKeywords.contains(base)) base = '${base}Value';
    var name = base;
    var suffix = 2;
    while (!used.add(name)) {
      name = '$base${suffix++}';
    }
    return name;
  }
}

const _dartKeywords = <String>{
  'abstract',
  'as',
  'assert',
  'async',
  'await',
  'break',
  'case',
  'catch',
  'class',
  'const',
  'continue',
  'covariant',
  'default',
  'deferred',
  'do',
  'dynamic',
  'else',
  'enum',
  'export',
  'extends',
  'extension',
  'external',
  'factory',
  'false',
  'final',
  'finally',
  'for',
  'Function',
  'get',
  'hide',
  'if',
  'implements',
  'import',
  'in',
  'interface',
  'is',
  'late',
  'library',
  'mixin',
  'new',
  'null',
  'on',
  'operator',
  'part',
  'required',
  'rethrow',
  'return',
  'set',
  'show',
  'static',
  'super',
  'switch',
  'sync',
  'this',
  'throw',
  'true',
  'try',
  'typedef',
  'var',
  'void',
  'while',
  'with',
  'yield',
};

String _splitWords(String input) {
  final spaced = input
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), ' ')
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match.group(1)} ${match.group(2)}',
      );
  return spaced
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .join(' ');
}

String _pascalCase(String input) {
  final words = _splitWords(input).split(' ').where((part) => part.isNotEmpty);
  final result = words
      .map(
        (word) => '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
      )
      .join();
  if (result.isEmpty) return '';
  if (RegExp(r'^[0-9]').hasMatch(result)) return 'Model$result';
  return result;
}

String _camelCase(String input) {
  final words = _splitWords(
    input,
  ).split(' ').where((part) => part.isNotEmpty).toList();
  if (words.isEmpty) return '';
  final first = words.first.toLowerCase();
  final rest = words
      .skip(1)
      .map(
        (word) => '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
      )
      .join();
  var result = '$first$rest';
  if (RegExp(r'^[0-9]').hasMatch(result)) result = 'field$result';
  return result;
}

String _sanitizeClassName(String input) {
  final name = _pascalCase(input);
  if (name.isEmpty) return 'Model';
  return name;
}

/// Generates TypeScript interfaces or Dart data classes from JSON text.
String generateModelsFromJson(
  String input, {
  ModelTarget target = ModelTarget.typescript,
  String rootName = 'Root',
}) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return '';
  final decoded = jsonDecode(trimmed);
  final generator = _ModelGenerator(
    target,
    _sanitizeClassName(rootName.trim().isEmpty ? 'Root' : rootName),
  );
  return generator.generate(decoded);
}
