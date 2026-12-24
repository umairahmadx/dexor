import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _RubyType {
  _RubyType(this.kind, {this.nullable = false, this.className, this.element});

  final String kind;
  final bool nullable;
  String? className;
  Map<String, _RubyType> fields = <String, _RubyType>{};
  _RubyType? element;

  _RubyType copy({bool? nullable, String? className, _RubyType? element}) {
    final copy = _RubyType(
      kind,
      nullable: nullable ?? this.nullable,
      className: className ?? this.className,
      element: element ?? this.element,
    );
    copy.fields = Map<String, _RubyType>.from(fields);
    return copy;
  }
}

_RubyType _inferRubyType(Object? value, {required int depth}) {
  if (depth > 100) {
    throw const FormatException('JSON nesting is too deep.');
  }
  if (value == null) return _RubyType('null', nullable: true);
  if (value is bool) return _RubyType('bool');
  if (value is int) return _RubyType('int');
  if (value is double) return _RubyType('double');
  if (value is String) return _RubyType('string');
  if (value is List) {
    var element = _RubyType('unknown');
    for (final item in value) {
      element = _mergeRubyTypes(
        element,
        _inferRubyType(item, depth: depth + 1),
      );
    }
    return _RubyType('list', element: element);
  }
  if (value is Map<String, dynamic>) {
    final type = _RubyType('object');
    for (final entry in value.entries) {
      type.fields[entry.key] = _inferRubyType(entry.value, depth: depth + 1);
    }
    return type;
  }
  return _RubyType('any');
}

_RubyType _mergeRubyTypes(_RubyType first, _RubyType second) {
  if (first.kind == 'unknown') return second.copy();
  if (second.kind == 'unknown') return first.copy();
  final nullable = first.nullable || second.nullable;
  if (first.kind == 'null') {
    if (second.kind == 'null') return _RubyType('null', nullable: true);
    return second.copy(nullable: true);
  }
  if (second.kind == 'null') return first.copy(nullable: true);
  if (first.kind == 'any' || second.kind == 'any') {
    return _RubyType('any', nullable: nullable);
  }
  if (first.kind == 'object' && second.kind == 'object') {
    final merged = _RubyType('object', nullable: nullable);
    for (final key in {...first.fields.keys, ...second.fields.keys}) {
      final left = first.fields[key];
      final right = second.fields[key];
      if (left != null && right != null) {
        merged.fields[key] = _mergeRubyTypes(left, right);
      } else if (left != null) {
        merged.fields[key] = left.copy(nullable: true);
      } else if (right != null) {
        merged.fields[key] = right.copy(nullable: true);
      }
    }
    return merged;
  }
  if (first.kind == 'list' && second.kind == 'list') {
    return _RubyType(
      'list',
      nullable: nullable,
      element: _mergeRubyTypes(
        first.element ?? _RubyType('unknown'),
        second.element ?? _RubyType('unknown'),
      ),
    );
  }
  if ((first.kind == 'int' && second.kind == 'double') ||
      (first.kind == 'double' && second.kind == 'int')) {
    return _RubyType('double', nullable: nullable);
  }
  if (first.kind == second.kind) {
    return _RubyType(first.kind, nullable: nullable);
  }
  return _RubyType('any', nullable: nullable);
}

const Set<String> _rubyKeywords = {
  '__ENCODING__',
  '__FILE__',
  '__LINE__',
  'alias',
  'and',
  'begin',
  'break',
  'case',
  'class',
  'def',
  'defined?',
  'do',
  'else',
  'elsif',
  'end',
  'ensure',
  'false',
  'for',
  'if',
  'in',
  'module',
  'next',
  'nil',
  'not',
  'or',
  'redo',
  'rescue',
  'retry',
  'return',
  'self',
  'super',
  'then',
  'true',
  'undef',
  'unless',
  'until',
  'when',
  'while',
  'yield',
};

const Set<String> _rubyReservedClassNames = {
  'Array',
  'Boolean',
  'Class',
  'Date',
  'DateTime',
  'FalseClass',
  'File',
  'Float',
  'Hash',
  'Integer',
  'Kernel',
  'Module',
  'NilClass',
  'Numeric',
  'Object',
  'Range',
  'Regexp',
  'String',
  'Struct',
  'Symbol',
  'Time',
  'TrueClass',
};

List<String> _rubyWords(String input) {
  return input
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match.group(1)}_${match.group(2)}',
      )
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();
}

String _rubyPascal(String input) {
  final words = _rubyWords(input);
  final buffer = StringBuffer();
  for (final word in words) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (result.isEmpty) result = 'Root';
  if (RegExp(r'^\d').hasMatch(result)) result = 'T$result';
  if (result.startsWith('__')) result = 'Type${result.substring(2)}';
  if (_rubyReservedClassNames.contains(result)) {
    result = '${result}Model';
  }
  return result;
}

String _rubySnake(String input) {
  final words = _rubyWords(input);
  if (words.isEmpty) return 'field';
  final joined = words.map((word) => word.toLowerCase()).join('_');
  var result = joined;
  if (RegExp(r'^\d').hasMatch(result)) result = 'field_$result';
  if (result.startsWith('__')) result = 'field$result';
  if (_rubyKeywords.contains(result)) result = '${result}_';
  return result;
}

String _rubySingularize(String input) {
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

class _RubyGenerator {
  _RubyGenerator(this.rootName);

  final String rootName;
  final List<_RubyType> _classes = [];
  final Set<String> _usedNames = {};

  String _uniqueName(String suggestion) {
    final base = _rubyPascal(suggestion);
    var candidate = base;
    var suffix = 2;
    while (!_usedNames.add(candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    return candidate;
  }

  void _assignNested(_RubyType type, String suggestion) {
    if (type.kind == 'object') {
      if (type.className == null) {
        type.className = _uniqueName(suggestion);
        _classes.add(type);
        for (final entry in type.fields.entries) {
          _assignNested(entry.value, entry.key);
        }
      }
    } else if (type.kind == 'list') {
      final element = type.element;
      if (element != null) {
        _assignNested(element, _rubySingularize(suggestion));
      }
    }
  }

  List<String> _renderClass(_RubyType type) {
    final fields = <({String name, bool list})>[];
    final usedFields = <String>{};
    for (final entry in type.fields.entries) {
      final baseName = _rubySnake(entry.key);
      var name = baseName;
      var suffix = 2;
      while (!usedFields.add(name)) {
        name = '${baseName}_$suffix';
        suffix++;
      }
      fields.add((
        name: name,
        list: entry.value.kind == 'list' && !entry.value.nullable,
      ));
    }
    if (fields.isEmpty) {
      return ['class ${type.className}', 'end'];
    }
    final lines = <String>[
      'class ${type.className}',
      '  attr_accessor ${fields.map((field) => ':${field.name}').join(', ')}',
      '',
      '  def initialize(',
    ];
    for (var index = 0; index < fields.length; index++) {
      final field = fields[index];
      final comma = index == fields.length - 1 ? '' : ',';
      final defaultValue = field.list ? '[]' : 'nil';
      lines.add('    ${field.name}: $defaultValue$comma');
    }
    lines.add('  )');
    for (final field in fields) {
      lines.add('    @${field.name} = ${field.name}');
    }
    lines.add('  end');
    lines.add('end');
    return lines;
  }

  String _renderAll() {
    final blocks = <String>[
      for (final type in _classes) _renderClass(type).join('\n'),
    ];
    return '# frozen_string_literal: true\n\n${blocks.join('\n\n')}\n';
  }

  String generateRootObject(Map<String, dynamic> root) {
    final type = _inferRubyType(root, depth: 0);
    type.className = _uniqueName(rootName);
    _classes.add(type);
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
    final type = _inferRubyType(root, depth: 0);
    final element = type.element ?? _RubyType('unknown');
    if (element.kind != 'object') {
      throw const FormatException(
        'Root JSON array must contain objects to generate Ruby classes.',
      );
    }
    _assignNested(element, '${_rubyPascal(rootName)}Item');
    if (_classes.isEmpty) {
      throw const FormatException(
        'Root JSON array must contain objects to generate Ruby classes.',
      );
    }
    return _renderAll();
  }
}

/// Generates Ruby classes with attr_accessor and keyword initializers.
String buildRubyClasses(String jsonText, {String rootName = 'Root'}) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JSON input must be at most 500000 characters.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  final generator = _RubyGenerator(rootName);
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

const String _defaultRubyJson =
    '{\n'
    '  "id": 1,\n'
    '  "name": "Ada Lovelace",\n'
    '  "active": true,\n'
    '  "score": 98.5,\n'
    '  "tags": ["math", "computing"],\n'
    '  "address": {"city": "London", "zip": "SW1A"},\n'
    '  "contacts": [{"kind": "email", "value": "ada@example.com"}]\n'
    '}';

class JsonToRubyScreen extends StatefulWidget {
  const JsonToRubyScreen({super.key});

  @override
  State<JsonToRubyScreen> createState() => _JsonToRubyScreenState();
}

class _JsonToRubyScreenState extends State<JsonToRubyScreen> {
  final _controller = TextEditingController(text: _defaultRubyJson);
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
      output = buildRubyClasses(
        _controller.text,
        rootName: _nameController.text,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to Ruby Class')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Ruby classes with attr_accessor and keyword initializers '
            'from a JSON object or array of objects.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Root class name',
              helperText: 'Name for the root Ruby class.',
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
                          'Ruby classes',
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
