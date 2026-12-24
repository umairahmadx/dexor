import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _CppType {
  _CppType(this.kind, {this.nullable = false, this.className, this.element});

  final String kind;
  final bool nullable;
  String? className;
  Map<String, _CppType> fields = <String, _CppType>{};
  _CppType? element;

  _CppType copy({bool? nullable, String? className, _CppType? element}) {
    final copy = _CppType(
      kind,
      nullable: nullable ?? this.nullable,
      className: className ?? this.className,
      element: element ?? this.element,
    );
    copy.fields = Map<String, _CppType>.from(fields);
    return copy;
  }
}

_CppType _inferCppType(Object? value, {required int depth}) {
  if (depth > 100) {
    throw const FormatException('JSON nesting is too deep.');
  }
  if (value == null) return _CppType('null', nullable: true);
  if (value is bool) return _CppType('bool');
  if (value is int) return _CppType('int');
  if (value is double) return _CppType('double');
  if (value is String) return _CppType('string');
  if (value is List) {
    var element = _CppType('unknown');
    for (final item in value) {
      element = _mergeCppTypes(element, _inferCppType(item, depth: depth + 1));
    }
    return _CppType('list', element: element);
  }
  if (value is Map<String, dynamic>) {
    final type = _CppType('object');
    for (final entry in value.entries) {
      type.fields[entry.key] = _inferCppType(entry.value, depth: depth + 1);
    }
    return type;
  }
  return _CppType('any');
}

_CppType _mergeCppTypes(_CppType first, _CppType second) {
  if (first.kind == 'unknown') return second.copy();
  if (second.kind == 'unknown') return first.copy();
  final nullable = first.nullable || second.nullable;
  if (first.kind == 'null') {
    if (second.kind == 'null') return _CppType('null', nullable: true);
    return second.copy(nullable: true);
  }
  if (second.kind == 'null') return first.copy(nullable: true);
  if (first.kind == 'any' || second.kind == 'any') {
    return _CppType('any', nullable: nullable);
  }
  if (first.kind == 'object' && second.kind == 'object') {
    final merged = _CppType('object', nullable: nullable);
    for (final key in {...first.fields.keys, ...second.fields.keys}) {
      final left = first.fields[key];
      final right = second.fields[key];
      if (left != null && right != null) {
        merged.fields[key] = _mergeCppTypes(left, right);
      } else if (left != null) {
        merged.fields[key] = left.copy(nullable: true);
      } else if (right != null) {
        merged.fields[key] = right.copy(nullable: true);
      }
    }
    return merged;
  }
  if (first.kind == 'list' && second.kind == 'list') {
    return _CppType(
      'list',
      nullable: nullable,
      element: _mergeCppTypes(
        first.element ?? _CppType('unknown'),
        second.element ?? _CppType('unknown'),
      ),
    );
  }
  if ((first.kind == 'int' && second.kind == 'double') ||
      (first.kind == 'double' && second.kind == 'int')) {
    return _CppType('double', nullable: nullable);
  }
  if (first.kind == second.kind) {
    return _CppType(first.kind, nullable: nullable);
  }
  return _CppType('any', nullable: nullable);
}

const Set<String> _cppKeywords = {
  'alignas',
  'alignof',
  'and',
  'and_eq',
  'asm',
  'auto',
  'bitand',
  'bitor',
  'bool',
  'break',
  'case',
  'catch',
  'char',
  'char16_t',
  'char32_t',
  'class',
  'compl',
  'const',
  'const_cast',
  'constexpr',
  'continue',
  'decltype',
  'default',
  'delete',
  'do',
  'double',
  'dynamic_cast',
  'else',
  'enum',
  'explicit',
  'export',
  'extern',
  'false',
  'float',
  'for',
  'friend',
  'goto',
  'if',
  'inline',
  'int',
  'long',
  'mutable',
  'namespace',
  'new',
  'noexcept',
  'not',
  'not_eq',
  'nullptr',
  'operator',
  'or',
  'or_eq',
  'private',
  'protected',
  'public',
  'register',
  'reinterpret_cast',
  'return',
  'short',
  'signed',
  'sizeof',
  'static',
  'static_assert',
  'static_cast',
  'struct',
  'switch',
  'template',
  'this',
  'thread_local',
  'throw',
  'true',
  'try',
  'typedef',
  'typeid',
  'typename',
  'union',
  'unsigned',
  'using',
  'virtual',
  'void',
  'volatile',
  'wchar_t',
  'while',
  'xor',
  'xor_eq',
};

List<String> _cppWords(String input) {
  return input
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match.group(1)}_${match.group(2)}',
      )
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();
}

String _cppPascal(String input) {
  final words = _cppWords(input);
  final buffer = StringBuffer();
  for (final word in words) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (result.isEmpty) result = 'Root';
  if (RegExp(r'^\d').hasMatch(result)) result = 'T$result';
  if (_cppKeywords.contains(result.toLowerCase())) {
    result = '${result}Model';
  }
  return result;
}

String _cppSnake(String input) {
  final words = _cppWords(input);
  if (words.isEmpty) return 'field';
  final joined = words.map((word) => word.toLowerCase()).join('_');
  var result = joined;
  if (RegExp(r'^\d').hasMatch(result)) result = 'field_$result';
  if (result.startsWith('__')) result = 'field$result';
  if (_cppKeywords.contains(result)) result = '${result}_';
  return result;
}

String _cppSingularize(String input) {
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

class _CppGenerator {
  _CppGenerator(this.rootName);

  final String rootName;
  final List<_CppType> _types = [];
  final Set<String> _usedNames = {};
  bool _usesJsonValue = false;

  String _uniqueName(String suggestion) {
    final base = _cppPascal(suggestion);
    var candidate = base;
    var suffix = 2;
    while (!_usedNames.add(candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    return candidate;
  }

  void _assignNested(_CppType type, String suggestion) {
    if (type.kind == 'object') {
      if (type.className == null) {
        type.className = _uniqueName(suggestion);
        _types.add(type);
        for (final entry in type.fields.entries) {
          _assignNested(entry.value, entry.key);
        }
      }
    } else if (type.kind == 'list') {
      final element = type.element;
      if (element != null) {
        _assignNested(element, _cppSingularize(suggestion));
      }
    }
  }

  String _cppBase(_CppType type) {
    switch (type.kind) {
      case 'bool':
        return 'bool';
      case 'int':
        return 'std::int64_t';
      case 'double':
        return 'double';
      case 'string':
        return 'std::string';
      case 'object':
        return type.className ?? 'Root';
      case 'list':
        final element = type.element ?? _CppType('unknown');
        return 'std::vector<${_cppTypeRef(element)}>';
      default:
        _usesJsonValue = true;
        return 'JsonValue';
    }
  }

  String _cppTypeRef(_CppType type) {
    final base = _cppBase(type);
    return type.nullable ? 'std::optional<$base>' : base;
  }

  void _collectOrder(_CppType type, List<_CppType> ordered, Set<String> seen) {
    if (type.kind == 'list') {
      final element = type.element;
      if (element != null) _collectOrder(element, ordered, seen);
      return;
    }
    if (type.kind != 'object' || type.className == null) return;
    final name = type.className!;
    if (!seen.add(name)) return;
    for (final field in type.fields.values) {
      _collectOrder(field, ordered, seen);
    }
    ordered.add(type);
  }

  List<String> _renderStruct(_CppType type) {
    final lines = <String>['struct ${type.className} {'];
    final usedFields = <String>{};
    for (final entry in type.fields.entries) {
      final baseName = _cppSnake(entry.key);
      var name = baseName;
      var suffix = 2;
      while (!usedFields.add(name)) {
        name = '${baseName}_$suffix';
        suffix++;
      }
      lines.add('    ${_cppTypeRef(entry.value)} $name{};');
    }
    lines.add('};');
    return lines;
  }

  String _renderAll() {
    final ordered = <_CppType>[];
    final seen = <String>{};
    for (final type in _types) {
      _collectOrder(type, ordered, seen);
    }
    final blocks = <String>[
      for (final type in ordered) _renderStruct(type).join('\n'),
    ];
    if (_usesJsonValue && blocks.isEmpty) return '';
    final includes = <String>[
      if (_usesJsonValue) '#include <any>',
      '#include <cstdint>',
      '#include <optional>',
      '#include <string>',
      '#include <vector>',
    ];
    final parts = <String>[
      '#pragma once',
      includes.join('\n'),
      if (_usesJsonValue) 'using JsonValue = std::any;',
      blocks.join('\n\n'),
    ];
    return '${parts.join('\n\n')}\n';
  }

  String generateRootObject(Map<String, dynamic> root) {
    final type = _inferCppType(root, depth: 0);
    type.className = _uniqueName(rootName);
    _types.add(type);
    for (final entry in type.fields.entries) {
      _assignNested(entry.value, entry.key);
    }
    return _renderAll();
  }

  String generateRootArray(List<dynamic> root) {
    if (root.isEmpty) {
      throw const FormatException(
        'Root JSON array must contain at least one object.',
      );
    }
    final type = _inferCppType(root, depth: 0);
    final element = type.element ?? _CppType('unknown');
    if (element.kind != 'object') {
      throw const FormatException(
        'Root JSON array must contain objects to generate C++ structs.',
      );
    }
    _assignNested(element, '${_cppPascal(rootName)}Item');
    if (_types.isEmpty) {
      throw const FormatException(
        'Root JSON array must contain objects to generate C++ structs.',
      );
    }
    return _renderAll();
  }
}

/// Generates C++ structs from a JSON object or an array of objects.
String buildCppStructs(String jsonText, {String rootName = 'Root'}) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JSON input must be at most 500000 characters.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  final generator = _CppGenerator(rootName);
  if (decoded is Map<String, dynamic>) {
    return generator.generateRootObject(decoded);
  }
  if (decoded is List) {
    return generator.generateRootArray(decoded);
  }
  throw const FormatException(
    'Root JSON value must be an object or array of objects.',
  );
}

const String _defaultCppJson =
    '{\n'
    '  "id": 1,\n'
    '  "name": "Ada Lovelace",\n'
    '  "active": true,\n'
    '  "score": 98.5,\n'
    '  "nickname": null,\n'
    '  "tags": ["math", "computing"],\n'
    '  "address": {"city": "London", "zip": "SW1A"},\n'
    '  "contacts": [{"kind": "email", "value": "ada@example.com"}]\n'
    '}';

class JsonToCppScreen extends StatefulWidget {
  const JsonToCppScreen({super.key});

  @override
  State<JsonToCppScreen> createState() => _JsonToCppScreenState();
}

class _JsonToCppScreenState extends State<JsonToCppScreen> {
  final _controller = TextEditingController(text: _defaultCppJson);
  final _nameController = TextEditingController(text: 'Root');

  @override
  void dispose() {
    _controller.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildCppStructs(
        _controller.text,
        rootName: _nameController.text,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to C++ Struct')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate C++17 structs with nested types, vectors, optionals, '
            'and includes from a JSON object or array of objects.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Root struct name',
              helperText: 'Name for the root C++ struct.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 16,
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
                          'C++ structs',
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
