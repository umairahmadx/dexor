import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _PyType {
  _PyType(this.kind, {this.nullable = false, this.structName, this.element});

  final String kind;
  final bool nullable;
  String? structName;
  Map<String, _PyType> fields = <String, _PyType>{};
  _PyType? element;

  _PyType copy({bool? nullable, String? structName, _PyType? element}) {
    final copy = _PyType(
      kind,
      nullable: nullable ?? this.nullable,
      structName: structName ?? this.structName,
      element: element ?? this.element,
    );
    copy.fields = Map<String, _PyType>.from(fields);
    return copy;
  }
}

_PyType _inferPyType(Object? value) {
  if (value == null) return _PyType('null', nullable: true);
  if (value is bool) return _PyType('bool');
  if (value is int) return _PyType('int');
  if (value is double) return _PyType('float');
  if (value is String) return _PyType('str');
  if (value is List) {
    var element = _PyType('unknown');
    for (final item in value) {
      element = _mergePyTypes(element, _inferPyType(item));
    }
    return _PyType('list', element: element);
  }
  if (value is Map<String, dynamic>) {
    final type = _PyType('object');
    for (final entry in value.entries) {
      type.fields[entry.key] = _inferPyType(entry.value);
    }
    return type;
  }
  return _PyType('any');
}

_PyType _mergePyTypes(_PyType first, _PyType second) {
  if (first.kind == 'unknown') return second.copy();
  if (second.kind == 'unknown') return first.copy();
  final nullable = first.nullable || second.nullable;
  if (first.kind == 'null') {
    if (second.kind == 'null') return _PyType('null', nullable: true);
    return second.copy(nullable: true);
  }
  if (second.kind == 'null') return first.copy(nullable: true);
  if (first.kind == 'any' || second.kind == 'any') {
    return _PyType('any', nullable: nullable);
  }
  if (first.kind == 'object' && second.kind == 'object') {
    final merged = _PyType('object', nullable: nullable);
    for (final key in {...first.fields.keys, ...second.fields.keys}) {
      final left = first.fields[key];
      final right = second.fields[key];
      if (left != null && right != null) {
        merged.fields[key] = _mergePyTypes(left, right);
      } else if (left != null) {
        merged.fields[key] = left.copy();
      } else if (right != null) {
        merged.fields[key] = right.copy();
      }
    }
    return merged;
  }
  if (first.kind == 'list' && second.kind == 'list') {
    return _PyType(
      'list',
      nullable: nullable,
      element: _mergePyTypes(
        first.element ?? _PyType('unknown'),
        second.element ?? _PyType('unknown'),
      ),
    );
  }
  if ((first.kind == 'int' && second.kind == 'float') ||
      (first.kind == 'float' && second.kind == 'int')) {
    return _PyType('float', nullable: nullable);
  }
  if (first.kind == second.kind) {
    return _PyType(first.kind, nullable: nullable);
  }
  return _PyType('any', nullable: nullable);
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

const _pythonKeywords = <String>{
  'False',
  'None',
  'True',
  'and',
  'as',
  'assert',
  'async',
  'await',
  'break',
  'class',
  'continue',
  'def',
  'del',
  'elif',
  'else',
  'except',
  'finally',
  'for',
  'from',
  'global',
  'if',
  'import',
  'in',
  'is',
  'lambda',
  'nonlocal',
  'not',
  'or',
  'pass',
  'raise',
  'return',
  'try',
  'while',
  'with',
  'yield',
};

String _plainType(_PyType type) {
  switch (type.kind) {
    case 'bool':
      return 'bool';
    case 'int':
      return 'int';
    case 'float':
      return 'float';
    case 'str':
      return 'str';
    case 'object':
      return type.structName ?? 'Root';
    case 'list':
      return 'List[${_renderInnerType(type.element ?? _PyType('any'))}]';
    default:
      return 'Any';
  }
}

String _renderInnerType(_PyType type) {
  final base = _plainType(type);
  if (type.kind == 'null' || type.kind == 'unknown') return base;
  return type.nullable ? 'Optional[$base]' : base;
}

String _renderType(_PyType type) {
  final base = _plainType(type);
  if (type.kind == 'null') return 'Optional[$base]';
  if (type.kind == 'unknown') return base;
  return type.nullable ? 'Optional[$base]' : base;
}

class _PyGenerator {
  _PyGenerator(this.rootName);

  final String rootName;
  final List<_PyType> _classes = [];
  final Set<String> _usedNames = {};

  String _uniqueName(String suggestion) {
    final base = _pascalCase(suggestion);
    var candidate = base;
    var suffix = 2;
    while (!_usedNames.add(candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    return candidate;
  }

  void _assignNested(_PyType type, String suggestion) {
    if (type.kind == 'object') {
      if (type.structName == null) {
        type.structName = _uniqueName(suggestion);
        _classes.add(type);
        for (final entry in type.fields.entries) {
          _assignNested(entry.value, entry.key);
        }
      }
    } else if (type.kind == 'list') {
      final element = type.element;
      if (element != null) {
        if (element.kind == 'object') {
          if (element.structName == null) {
            element.structName = _uniqueName(_singularize(suggestion));
            _classes.add(element);
            for (final entry in element.fields.entries) {
              _assignNested(entry.value, entry.key);
            }
          }
        } else if (element.kind == 'list') {
          _assignNested(element, suggestion);
        }
      }
    }
  }

  String generate(_PyType root) {
    final lines = <String>[
      'from __future__ import annotations',
      '',
      'from dataclasses import dataclass, field',
      'from typing import Any, List, Optional',
      '',
      '',
    ];
    String? aliasLine;
    if (root.kind == 'object') {
      root.structName = _uniqueName(rootName);
      _classes.add(root);
      for (final entry in root.fields.entries) {
        _assignNested(entry.value, entry.key);
      }
    } else if (root.kind == 'list') {
      final element = root.element ?? _PyType('unknown');
      if (element.kind == 'object') {
        element.structName = _uniqueName('${rootName}Item');
        _classes.add(element);
        for (final entry in element.fields.entries) {
          _assignNested(entry.value, entry.key);
        }
        aliasLine = '${_pascalCase(rootName)} = List[${element.structName}]';
      } else {
        if (element.kind == 'list') {
          _assignNested(element, '${rootName}Item');
        }
        aliasLine =
            '${_pascalCase(rootName)} = List[${_renderInnerType(element)}]';
      }
    } else {
      throw const FormatException(
        'Root JSON value must be an object or array.',
      );
    }
    for (final type in _classes) {
      lines.add('@dataclass');
      lines.add('class ${type.structName}:');
      if (type.fields.isEmpty) {
        lines.add('    pass');
      } else {
        final usedFieldNames = <String>{};
        for (final entry in type.fields.entries) {
          final original = entry.key;
          var name = _toSnakeCase(original);
          if (_pythonKeywords.contains(name)) name = '${name}_';
          var unique = name;
          var suffix = 2;
          while (!usedFieldNames.add(unique)) {
            unique = '${name}_$suffix';
            suffix++;
          }
          final renamed = unique != name || unique != original;
          final annotation = _renderType(entry.value);
          if (renamed) {
            lines.add(
              '    $unique: $annotation = field('
              'metadata={"json_key": ${jsonEncode(original)}})',
            );
          } else {
            lines.add('    $unique: $annotation');
          }
        }
      }
      lines.add('');
      lines.add('');
    }
    if (aliasLine != null) {
      lines.add(aliasLine);
      lines.add('');
    }
    return '${lines.join('\n').trimRight()}\n';
  }
}

/// Generates Python dataclasses from a JSON object or array.
String buildPythonDataclasses(String jsonText, {String rootName = 'Root'}) {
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
  return _PyGenerator(rootName).generate(_inferPyType(decoded));
}

class JsonToPythonScreen extends StatefulWidget {
  const JsonToPythonScreen({super.key});

  @override
  State<JsonToPythonScreen> createState() => _JsonToPythonScreenState();
}

class _JsonToPythonScreenState extends State<JsonToPythonScreen> {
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
      output = buildPythonDataclasses(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to Python Dataclass')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Python dataclasses from a JSON object or array, with '
            'nested types, lists, Optional fields, and JSON key metadata.',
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
                          'Python dataclasses',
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
