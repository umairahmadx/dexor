import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _GqlType {
  _GqlType(this.kind, {this.nullable = false, this.className, this.element});

  final String kind;
  final bool nullable;
  String? className;
  Map<String, _GqlType> fields = <String, _GqlType>{};
  _GqlType? element;

  _GqlType copy({bool? nullable, String? className, _GqlType? element}) {
    final copy = _GqlType(
      kind,
      nullable: nullable ?? this.nullable,
      className: className ?? this.className,
      element: element ?? this.element,
    );
    copy.fields = Map<String, _GqlType>.from(fields);
    return copy;
  }
}

_GqlType _inferGqlType(Object? value, {required int depth}) {
  if (depth > 100) {
    throw const FormatException('JSON nesting is too deep.');
  }
  if (value == null) return _GqlType('null', nullable: true);
  if (value is bool) return _GqlType('bool');
  if (value is int) return _GqlType('int');
  if (value is double) return _GqlType('double');
  if (value is String) return _GqlType('string');
  if (value is List) {
    var element = _GqlType('unknown');
    for (final item in value) {
      element = _mergeGqlTypes(element, _inferGqlType(item, depth: depth + 1));
    }
    return _GqlType('list', element: element);
  }
  if (value is Map<String, dynamic>) {
    final type = _GqlType('object');
    for (final entry in value.entries) {
      type.fields[entry.key] = _inferGqlType(entry.value, depth: depth + 1);
    }
    return type;
  }
  return _GqlType('any');
}

_GqlType _mergeGqlTypes(_GqlType first, _GqlType second) {
  if (first.kind == 'unknown') return second.copy();
  if (second.kind == 'unknown') return first.copy();
  final nullable = first.nullable || second.nullable;
  if (first.kind == 'null') {
    if (second.kind == 'null') return _GqlType('null', nullable: true);
    return second.copy(nullable: true);
  }
  if (second.kind == 'null') return first.copy(nullable: true);
  if (first.kind == 'any' || second.kind == 'any') {
    return _GqlType('any', nullable: nullable);
  }
  if (first.kind == 'object' && second.kind == 'object') {
    final merged = _GqlType('object', nullable: nullable);
    for (final key in {...first.fields.keys, ...second.fields.keys}) {
      final left = first.fields[key];
      final right = second.fields[key];
      if (left != null && right != null) {
        merged.fields[key] = _mergeGqlTypes(left, right);
      } else if (left != null) {
        merged.fields[key] = left.copy(nullable: true);
      } else if (right != null) {
        merged.fields[key] = right.copy(nullable: true);
      }
    }
    return merged;
  }
  if (first.kind == 'list' && second.kind == 'list') {
    return _GqlType(
      'list',
      nullable: nullable,
      element: _mergeGqlTypes(
        first.element ?? _GqlType('unknown'),
        second.element ?? _GqlType('unknown'),
      ),
    );
  }
  if ((first.kind == 'int' && second.kind == 'double') ||
      (first.kind == 'double' && second.kind == 'int')) {
    return _GqlType('double', nullable: nullable);
  }
  if (first.kind == second.kind) {
    return _GqlType(first.kind, nullable: nullable);
  }
  return _GqlType('any', nullable: nullable);
}

const Set<String> _gqlReservedTypeNames = {
  'Boolean',
  'Float',
  'ID',
  'Int',
  'JSON',
  'Mutation',
  'Query',
  'Schema',
  'String',
  'Subscription',
};

const Set<String> _gqlReservedWords = {
  'directive',
  'enum',
  'extend',
  'fragment',
  'implements',
  'input',
  'interface',
  'mutation',
  'on',
  'query',
  'scalar',
  'schema',
  'subscription',
  'type',
  'union',
};

List<String> _gqlWords(String input) {
  return input
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match.group(1)}_${match.group(2)}',
      )
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();
}

String _gqlPascal(String input) {
  final words = _gqlWords(input);
  final buffer = StringBuffer();
  for (final word in words) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (result.isEmpty) result = 'Root';
  if (RegExp(r'^\d').hasMatch(result)) result = 'T$result';
  if (result.startsWith('__')) result = 'Type${result.substring(2)}';
  if (_gqlReservedTypeNames.contains(result) ||
      _gqlReservedWords.contains(result.toLowerCase())) {
    result = '${result}Type';
  }
  return result;
}

String _gqlCamel(String input) {
  final words = _gqlWords(input);
  if (words.isEmpty) return 'field';
  final buffer = StringBuffer(words.first.toLowerCase());
  for (final word in words.skip(1)) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (RegExp(r'^\d').hasMatch(result)) result = 'field$result';
  if (result.startsWith('__')) result = 'field$result';
  return result;
}

String _gqlSingularize(String input) {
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

class _GqlGenerator {
  _GqlGenerator(this.rootName);

  final String rootName;
  final List<_GqlType> _types = [];
  final Set<String> _usedNames = {};
  bool _usesJsonScalar = false;

  String _uniqueName(String suggestion) {
    final base = _gqlPascal(suggestion);
    var candidate = base;
    var suffix = 2;
    while (!_usedNames.add(candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    return candidate;
  }

  void _assignNested(_GqlType type, String suggestion) {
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
        _assignNested(element, _gqlSingularize(suggestion));
      }
    }
  }

  String _typeBase(_GqlType type) {
    switch (type.kind) {
      case 'bool':
        return 'Boolean';
      case 'int':
        return 'Int';
      case 'double':
        return 'Float';
      case 'string':
        return 'String';
      case 'object':
        return type.className ?? 'Root';
      case 'list':
        final inner = _typeRef(type.element ?? _GqlType('unknown'));
        return '[$inner]';
      default:
        _usesJsonScalar = true;
        return 'JSON';
    }
  }

  String _typeRef(_GqlType type) {
    final base = _typeBase(type);
    return type.nullable ? base : '$base!';
  }

  List<String> _renderType(_GqlType type) {
    final lines = <String>['type ${type.className} {'];
    final usedFields = <String>{};
    for (final entry in type.fields.entries) {
      final baseName = _gqlCamel(entry.key);
      var name = baseName;
      var suffix = 2;
      while (!usedFields.add(name)) {
        name = '$baseName$suffix';
        suffix++;
      }
      lines.add('  $name: ${_typeRef(entry.value)}');
    }
    lines.add('}');
    return lines;
  }

  String _renderAll() {
    final blocks = <String>[
      for (final type in _types) _renderType(type).join('\n'),
    ];
    if (_usesJsonScalar) blocks.insert(0, 'scalar JSON');
    return '${blocks.join('\n\n')}\n';
  }

  String generateRootObject(Map<String, dynamic> root) {
    final type = _inferGqlType(root, depth: 0);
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
    final type = _inferGqlType(root, depth: 0);
    final element = type.element ?? _GqlType('unknown');
    if (element.kind != 'object') {
      throw const FormatException(
        'Root JSON array must contain objects to generate a GraphQL schema.',
      );
    }
    _assignNested(element, '${_gqlPascal(rootName)}Item');
    if (_types.isEmpty) {
      throw const FormatException(
        'Root JSON array must contain objects to generate a GraphQL schema.',
      );
    }
    return _renderAll();
  }
}

/// Generates GraphQL SDL types from a JSON object or an array of objects.
String buildGraphqlSchema(String jsonText, {String rootName = 'Root'}) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JSON input must be at most 500000 characters.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  final generator = _GqlGenerator(rootName);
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

const String _defaultGraphqlJson =
    '{\n'
    '  "id": 1,\n'
    '  "name": "Ada Lovelace",\n'
    '  "active": true,\n'
    '  "score": 98.5,\n'
    '  "tags": ["math", "computing"],\n'
    '  "address": {"city": "London", "zip": "SW1A"},\n'
    '  "contacts": [{"kind": "email", "value": "ada@example.com"}],\n'
    '  "nickname": null\n'
    '}';

class JsonToGraphqlScreen extends StatefulWidget {
  const JsonToGraphqlScreen({super.key});

  @override
  State<JsonToGraphqlScreen> createState() => _JsonToGraphqlScreenState();
}

class _JsonToGraphqlScreenState extends State<JsonToGraphqlScreen> {
  final _controller = TextEditingController(text: _defaultGraphqlJson);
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
      output = buildGraphqlSchema(
        _controller.text,
        rootName: _nameController.text,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to GraphQL Schema')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate GraphQL SDL object types from a JSON object or array of '
            'objects with nested types, lists, nullables, and a JSON scalar.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Root type name',
              helperText: 'Name for the root GraphQL object type.',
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
                          'GraphQL schema',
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
