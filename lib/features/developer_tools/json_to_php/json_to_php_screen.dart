import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _PhpType {
  _PhpType(this.kind, {this.nullable = false, this.className, this.element});

  final String kind;
  final bool nullable;
  String? className;
  Map<String, _PhpType> fields = <String, _PhpType>{};
  _PhpType? element;

  _PhpType copy({bool? nullable, String? className, _PhpType? element}) {
    final copy = _PhpType(
      kind,
      nullable: nullable ?? this.nullable,
      className: className ?? this.className,
      element: element ?? this.element,
    );
    copy.fields = Map<String, _PhpType>.from(fields);
    return copy;
  }
}

_PhpType _inferPhpType(Object? value, {required int depth}) {
  if (depth > 100) {
    throw const FormatException('JSON nesting is too deep.');
  }
  if (value == null) return _PhpType('null', nullable: true);
  if (value is bool) return _PhpType('bool');
  if (value is int) return _PhpType('int');
  if (value is double) return _PhpType('double');
  if (value is String) return _PhpType('string');
  if (value is List) {
    var element = _PhpType('unknown');
    for (final item in value) {
      element = _mergePhpTypes(element, _inferPhpType(item, depth: depth + 1));
    }
    return _PhpType('list', element: element);
  }
  if (value is Map<String, dynamic>) {
    final type = _PhpType('object');
    for (final entry in value.entries) {
      type.fields[entry.key] = _inferPhpType(entry.value, depth: depth + 1);
    }
    return type;
  }
  return _PhpType('any');
}

_PhpType _mergePhpTypes(_PhpType first, _PhpType second) {
  if (first.kind == 'unknown') return second.copy();
  if (second.kind == 'unknown') return first.copy();
  final nullable = first.nullable || second.nullable;
  if (first.kind == 'null') {
    if (second.kind == 'null') return _PhpType('null', nullable: true);
    return second.copy(nullable: true);
  }
  if (second.kind == 'null') return first.copy(nullable: true);
  if (first.kind == 'any' || second.kind == 'any') {
    return _PhpType('any', nullable: nullable);
  }
  if (first.kind == 'object' && second.kind == 'object') {
    final merged = _PhpType('object', nullable: nullable);
    for (final key in {...first.fields.keys, ...second.fields.keys}) {
      final left = first.fields[key];
      final right = second.fields[key];
      if (left != null && right != null) {
        merged.fields[key] = _mergePhpTypes(left, right);
      } else if (left != null) {
        merged.fields[key] = left.copy(nullable: true);
      } else if (right != null) {
        merged.fields[key] = right.copy(nullable: true);
      }
    }
    return merged;
  }
  if (first.kind == 'list' && second.kind == 'list') {
    return _PhpType(
      'list',
      nullable: nullable,
      element: _mergePhpTypes(
        first.element ?? _PhpType('unknown'),
        second.element ?? _PhpType('unknown'),
      ),
    );
  }
  if ((first.kind == 'int' && second.kind == 'double') ||
      (first.kind == 'double' && second.kind == 'int')) {
    return _PhpType('double', nullable: nullable);
  }
  if (first.kind == second.kind) {
    return _PhpType(first.kind, nullable: nullable);
  }
  return _PhpType('any', nullable: nullable);
}

const _phpKeywords = <String>{
  'abstract',
  'and',
  'array',
  'as',
  'bool',
  'break',
  'callable',
  'case',
  'catch',
  'class',
  'clone',
  'const',
  'continue',
  'declare',
  'default',
  'die',
  'do',
  'echo',
  'else',
  'elseif',
  'empty',
  'enddeclare',
  'endfor',
  'endforeach',
  'endif',
  'endswitch',
  'endwhile',
  'enum',
  'eval',
  'exit',
  'extends',
  'false',
  'final',
  'finally',
  'float',
  'fn',
  'for',
  'foreach',
  'function',
  'global',
  'goto',
  'if',
  'implements',
  'include',
  'include_once',
  'instanceof',
  'insteadof',
  'int',
  'interface',
  'isset',
  'iterable',
  'list',
  'match',
  'mixed',
  'namespace',
  'never',
  'new',
  'null',
  'object',
  'or',
  'parent',
  'print',
  'private',
  'protected',
  'public',
  'readonly',
  'require',
  'require_once',
  'return',
  'self',
  'static',
  'string',
  'switch',
  'throw',
  'trait',
  'true',
  'try',
  'unset',
  'use',
  'var',
  'void',
  'while',
  'xor',
  'yield',
};

List<String> _phpWords(String input) {
  return input
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match.group(1)}_${match.group(2)}',
      )
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();
}

String _phpPascal(String input) {
  final words = _phpWords(input);
  final buffer = StringBuffer();
  for (final word in words) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (result.isEmpty) result = 'Root';
  if (RegExp(r'^\d').hasMatch(result)) result = 'T$result';
  if (_phpKeywords.contains(result.toLowerCase())) {
    result = '${result}Model';
  }
  return result;
}

String _phpCamel(String input) {
  final words = _phpWords(input);
  if (words.isEmpty) return 'field';
  final buffer = StringBuffer(words.first.toLowerCase());
  for (final word in words.skip(1)) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (RegExp(r'^\d').hasMatch(result)) result = 'field$result';
  return result;
}

String _phpSingularize(String input) {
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

String _phpDocType(_PhpType type) {
  final String base;
  switch (type.kind) {
    case 'bool':
      base = 'bool';
    case 'int':
      base = 'int';
    case 'double':
      base = 'float';
    case 'string':
      base = 'string';
    case 'object':
      base = type.className ?? 'Root';
    case 'list':
      final inner = _phpDocType(type.element ?? _PhpType('unknown'));
      base = inner.contains('|') ? '($inner)[]' : '$inner[]';
    default:
      base = 'mixed';
  }
  if (type.nullable && base != 'mixed') return '$base|null';
  return base;
}

String _phpPropertyType(_PhpType type) {
  final String base;
  switch (type.kind) {
    case 'bool':
      base = 'bool';
    case 'int':
      base = 'int';
    case 'double':
      base = 'float';
    case 'string':
      base = 'string';
    case 'object':
      base = type.className ?? 'Root';
    case 'list':
      base = 'array';
    default:
      return 'mixed';
  }
  return type.nullable ? '?$base' : base;
}

class _PhpGenerator {
  _PhpGenerator(this.rootName);

  final String rootName;
  final List<_PhpType> _classes = [];
  final Set<String> _usedNames = {};

  String _uniqueName(String suggestion) {
    final base = _phpPascal(suggestion);
    var candidate = base;
    var suffix = 2;
    while (!_usedNames.add(candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    return candidate;
  }

  void _assignNested(_PhpType type, String suggestion) {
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
        _assignNested(element, _phpSingularize(suggestion));
      }
    }
  }

  List<String> _renderClass(_PhpType type) {
    final lines = <String>['class ${type.className}', '{'];
    final usedFields = <String>{};
    final fields = <({String name, _PhpType type})>[];
    for (final entry in type.fields.entries) {
      final baseName = _phpCamel(entry.key);
      var name = baseName;
      var suffix = 2;
      while (!usedFields.add(name)) {
        name = '$baseName$suffix';
        suffix++;
      }
      fields.add((name: name, type: entry.value));
      if (entry.value.kind == 'list') {
        lines.add('    /** @var ${_phpDocType(entry.value)} */');
      }
      lines.add('    public ${_phpPropertyType(entry.value)} \$$name;');
    }
    if (fields.isNotEmpty) {
      lines.add('');
      lines.add('    public function __construct(');
      for (var index = 0; index < fields.length; index++) {
        final field = fields[index];
        final comma = index == fields.length - 1 ? '' : ',';
        lines.add(
          '        ${_phpPropertyType(field.type)} \$${field.name}$comma',
        );
      }
      lines.add('    ) {');
      for (final field in fields) {
        lines.add('        \$this->${field.name} = \$${field.name};');
      }
      lines.add('    }');
    }
    lines.add('}');
    return lines;
  }

  String generate(_PhpType root) {
    if (root.kind == 'object') {
      root.className = _uniqueName(rootName);
      _classes.add(root);
      for (final entry in root.fields.entries) {
        _assignNested(entry.value, entry.key);
      }
    } else if (root.kind == 'list') {
      final rootType = _phpPascal(rootName);
      final element = root.element ?? _PhpType('unknown');
      _assignNested(element, '${rootType}Item');
      if (_classes.isEmpty) {
        return '<?php\n\n// Root JSON array item type: '
            '${_phpDocType(element)}\n';
      }
    } else {
      throw const FormatException(
        'Root JSON value must be an object or array.',
      );
    }
    final blocks = <String>[
      for (final type in _classes) _renderClass(type).join('\n'),
    ];
    return '<?php\n\n${blocks.join('\n\n')}\n';
  }
}

/// Generates PHP 8 typed DTO classes from a JSON object or array.
String buildPhpClasses(String jsonText, {String rootName = 'Root'}) {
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
  return _PhpGenerator(rootName).generate(_inferPhpType(decoded, depth: 0));
}

const String _defaultPhpJson =
    '{\n'
    '  "name": "Ada Lovelace",\n'
    '  "age": 36,\n'
    '  "height": 1.68,\n'
    '  "active": true,\n'
    '  "first-name": "Ada",\n'
    '  "address": {"city": "London", "zip": "SW1A"},\n'
    '  "tags": ["math", "computing"],\n'
    '  "contacts": [{"kind": "email", "value": "ada@example.com"}]\n'
    '}';

class JsonToPhpScreen extends StatefulWidget {
  const JsonToPhpScreen({super.key});

  @override
  State<JsonToPhpScreen> createState() => _JsonToPhpScreenState();
}

class _JsonToPhpScreenState extends State<JsonToPhpScreen> {
  final _controller = TextEditingController(text: _defaultPhpJson);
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
      output = buildPhpClasses(
        _controller.text,
        rootName: _nameController.text,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to PHP Class')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate PHP 8 typed DTO classes from a JSON object or array '
            'with nested class types, arrays, nullables, and constructors.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Root class name',
              helperText: 'Name for the root PHP class.',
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
                          'PHP classes',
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
