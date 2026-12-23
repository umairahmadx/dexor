import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _RustType {
  _RustType(this.kind, {this.nullable = false, this.structName, this.element});

  final String kind;
  final bool nullable;
  String? structName;
  Map<String, _RustType> fields = <String, _RustType>{};
  _RustType? element;

  _RustType copy({bool? nullable, String? structName, _RustType? element}) {
    final copy = _RustType(
      kind,
      nullable: nullable ?? this.nullable,
      structName: structName ?? this.structName,
      element: element ?? this.element,
    );
    copy.fields = Map<String, _RustType>.from(fields);
    return copy;
  }
}

_RustType _inferRustType(Object? value) {
  if (value == null) {
    return _RustType('null', nullable: true);
  }
  if (value is bool) return _RustType('bool');
  if (value is int) return _RustType('int');
  if (value is double) return _RustType('double');
  if (value is String) return _RustType('string');
  if (value is List) {
    var element = _RustType('unknown');
    for (final item in value) {
      element = _mergeRustTypes(element, _inferRustType(item));
    }
    return _RustType('array', element: element);
  }
  if (value is Map<String, dynamic>) {
    final type = _RustType('object');
    for (final entry in value.entries) {
      type.fields[entry.key] = _inferRustType(entry.value);
    }
    return type;
  }
  return _RustType('any');
}

_RustType _mergeRustTypes(_RustType first, _RustType second) {
  if (first.kind == 'unknown') return second.copy();
  if (second.kind == 'unknown') return first.copy();
  final nullable = first.nullable || second.nullable;
  if (first.kind == 'null') {
    if (second.kind == 'null') return _RustType('null', nullable: true);
    return second.copy(nullable: true);
  }
  if (second.kind == 'null') return first.copy(nullable: true);
  if (first.kind == 'any' || second.kind == 'any') {
    return _RustType('any', nullable: nullable);
  }
  if (first.kind == 'object' && second.kind == 'object') {
    final merged = _RustType('object', nullable: nullable);
    for (final key in {...first.fields.keys, ...second.fields.keys}) {
      final left = first.fields[key];
      final right = second.fields[key];
      if (left != null && right != null) {
        merged.fields[key] = _mergeRustTypes(left, right);
      } else if (left != null) {
        merged.fields[key] = left.copy();
      } else if (right != null) {
        merged.fields[key] = right.copy();
      }
    }
    return merged;
  }
  if (first.kind == 'array' && second.kind == 'array') {
    return _RustType(
      'array',
      nullable: nullable,
      element: _mergeRustTypes(
        first.element ?? _RustType('unknown'),
        second.element ?? _RustType('unknown'),
      ),
    );
  }
  if (first.kind == 'int' && second.kind == 'double') {
    return _RustType('double', nullable: nullable);
  }
  if (first.kind == 'double' && second.kind == 'int') {
    return _RustType('double', nullable: nullable);
  }
  if (first.kind == second.kind) {
    return _RustType(first.kind, nullable: nullable);
  }
  return _RustType('any', nullable: nullable);
}

String _pascalCase(String input) {
  final words = input
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match.group(1)}_${match.group(2)}',
      )
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();
  final buffer = StringBuffer();
  for (final word in words) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (result.isEmpty) result = 'Root';
  if (RegExp(r'^\d').hasMatch(result)) result = 'T$result';
  return result;
}

String _singularize(String input) {
  final lower = input.toLowerCase();
  if (lower.endsWith('ies') && input.length > 3) {
    return '${input.substring(0, input.length - 3)}y';
  }
  if (lower.endsWith('sses') ||
      lower.endsWith('shes') ||
      lower.endsWith('ches') ||
      lower.endsWith('xes') ||
      lower.endsWith('zes')) {
    return input.substring(0, input.length - 2);
  }
  if (lower.endsWith('s') &&
      !lower.endsWith('ss') &&
      !lower.endsWith('us') &&
      input.length > 3) {
    return input.substring(0, input.length - 1);
  }
  return input;
}

String _toSnakeCase(String input) {
  var value = input.replaceAllMapped(
    RegExp(r'([a-z0-9])([A-Z])'),
    (match) => '${match.group(1)}_${match.group(2)}',
  );
  value = value.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
  value = value.replaceAll(RegExp(r'^_+|_+$'), '').toLowerCase();
  if (value.isEmpty) return 'field';
  if (RegExp(r'^\d').hasMatch(value)) return 'field_$value';
  return value;
}

const _rustKeywords = <String>{
  'as',
  'async',
  'await',
  'break',
  'const',
  'continue',
  'crate',
  'dyn',
  'else',
  'enum',
  'extern',
  'false',
  'fn',
  'for',
  'if',
  'impl',
  'in',
  'let',
  'loop',
  'match',
  'mod',
  'move',
  'mut',
  'pub',
  'ref',
  'return',
  'self',
  'static',
  'struct',
  'super',
  'trait',
  'true',
  'type',
  'unsafe',
  'use',
  'where',
  'while',
  'abstract',
  'become',
  'box',
  'do',
  'final',
  'macro',
  'override',
  'priv',
  'typeof',
  'unsized',
  'virtual',
  'yield',
  'try',
};

String _plainType(_RustType type) {
  switch (type.kind) {
    case 'bool':
      return 'bool';
    case 'int':
      return 'i64';
    case 'double':
      return 'f64';
    case 'string':
      return 'String';
    case 'object':
      return type.structName ?? 'Root';
    case 'array':
      return 'Vec<${_renderInnerType(type.element ?? _RustType('any'))}>';
    default:
      return 'serde_json::Value';
  }
}

String _renderInnerType(_RustType type) {
  final base = _plainType(type);
  if (type.kind == 'null' || type.kind == 'unknown') return base;
  return type.nullable ? 'Option<$base>' : base;
}

String _renderType(_RustType type) {
  final base = _plainType(type);
  if (type.kind == 'null') return 'Option<$base>';
  if (type.kind == 'unknown') return base;
  return type.nullable ? 'Option<$base>' : base;
}

String _rustStringLiteral(String value) => jsonEncode(value);

class _RustGenerator {
  _RustGenerator(this.rootName);

  final String rootName;
  final List<_RustType> _structs = [];
  final Set<String> _usedNames = {};

  String _uniqueName(String suggestion) {
    var base = _pascalCase(suggestion);
    var candidate = base;
    var suffix = 2;
    while (!_usedNames.add(candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    return candidate;
  }

  String assignRootObject(_RustType type) {
    final name = _uniqueName(rootName);
    type.structName = name;
    _structs.add(type);
    for (final entry in type.fields.entries) {
      _assignNested(entry.value, entry.key);
    }
    return name;
  }

  void _assignNested(_RustType type, String suggestion) {
    if (type.kind == 'object') {
      if (type.structName == null) {
        type.structName = _uniqueName(suggestion);
        _structs.add(type);
        for (final entry in type.fields.entries) {
          _assignNested(entry.value, entry.key);
        }
      }
    } else if (type.kind == 'array') {
      final element = type.element;
      if (element != null) {
        if (element.kind == 'object') {
          if (element.structName == null) {
            element.structName = _uniqueName(_singularize(suggestion));
            _structs.add(element);
            for (final entry in element.fields.entries) {
              _assignNested(entry.value, entry.key);
            }
          }
        } else if (element.kind == 'array') {
          _assignNested(element, suggestion);
        }
      }
    }
  }

  String assignRootArray(_RustType type) {
    final element = type.element ?? _RustType('unknown');
    if (element.kind == 'object') {
      element.structName = _uniqueName('${rootName}Item');
      _structs.add(element);
      for (final entry in element.fields.entries) {
        _assignNested(entry.value, entry.key);
      }
      return 'pub type ${_pascalCase(rootName)} = Vec<${element.structName}>;';
    }
    if (element.kind == 'array') {
      _assignNested(element, '${rootName}Item');
    }
    return 'pub type ${_pascalCase(rootName)} = Vec<${_renderInnerType(element)}>;';
  }

  String renderStruct(_RustType type) {
    // Assign names first (mutates nested types).
    String? aliasLine;
    if (type.kind == 'object') {
      assignRootObject(type);
    } else if (type.kind == 'array') {
      aliasLine = assignRootArray(type);
    } else {
      throw const FormatException(
        'Root JSON value must be an object or array.',
      );
    }
    final lines = <String>['use serde::{Deserialize, Serialize};'];
    lines.add('');
    if (aliasLine != null) {
      lines.add(aliasLine);
      lines.add('');
    }
    for (final struct in _structs) {
      lines.add('#[derive(Debug, Clone, Serialize, Deserialize)]');
      lines.add('pub struct ${struct.structName} {');
      final usedFieldNames = <String>{};
      for (final entry in struct.fields.entries) {
        final original = entry.key;
        var name = _toSnakeCase(original);
        if (_rustKeywords.contains(name)) name = '${name}_';
        var unique = name;
        var suffix = 2;
        while (!usedFieldNames.add(unique)) {
          unique = '${name}_$suffix';
          suffix++;
        }
        final renamed = unique != name || unique != original;
        if (renamed) {
          lines.add('    #[serde(rename = ${_rustStringLiteral(original)})]');
        }
        lines.add('    pub $unique: ${_renderType(entry.value)},');
      }
      lines.add('}');
      lines.add('');
    }
    return '${lines.join('\n').trimRight()}\n';
  }
}

/// Generates Rust structs with serde derives from a JSON object or array.
String buildRustStructs(String jsonText, {String rootName = 'Root'}) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JSON input must be at most 500000 characters.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  if (decoded is! Map<String, dynamic> && decoded is! List) {
    throw const FormatException('Root JSON value must be an object or array.');
  }
  final root = _inferRustType(decoded);
  return _RustGenerator(rootName).renderStruct(root);
}

class JsonToRustStructScreen extends StatefulWidget {
  const JsonToRustStructScreen({super.key});

  @override
  State<JsonToRustStructScreen> createState() => _JsonToRustStructScreenState();
}

class _JsonToRustStructScreenState extends State<JsonToRustStructScreen> {
  final _controller = TextEditingController(
    text:
        '{\n'
        '  "name": "Ada Lovelace",\n'
        '  "age": 36,\n'
        '  "active": true,\n'
        '  "address": {\n'
        '    "city": "London",\n'
        '    "zip": "SW1A"\n'
        '  },\n'
        '  "tags": ["math", "computing"]\n'
        '}',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildRustStructs(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to Rust Struct')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Rust structs with serde derives from a JSON object or '
            'array, including nested types, Options, Vecs, and field renames.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 20,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'JSON input',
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
                          'Rust structs',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 8,
                    maxLines: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
