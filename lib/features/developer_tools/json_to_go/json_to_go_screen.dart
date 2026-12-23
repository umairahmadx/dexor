import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _GoType {
  _GoType.scalar(this.kind) : fields = <String, _GoType>{}, element = null;
  _GoType.struct()
    : kind = 'struct',
      fields = <String, _GoType>{},
      element = null;
  _GoType.slice(this.element) : kind = 'slice', fields = <String, _GoType>{};

  final String kind;
  final Map<String, _GoType> fields;
  final _GoType? element;
  String? structName;
}

final _goTypeAny = _GoType.scalar('any');

_GoType _inferGoType(Object? value) {
  if (value == null) return _GoType.scalar('any');
  if (value is bool) return _GoType.scalar('bool');
  if (value is int) return _GoType.scalar('int64');
  if (value is double) return _GoType.scalar('float64');
  if (value is String) return _GoType.scalar('string');
  if (value is Map<String, dynamic>) {
    final node = _GoType.struct();
    for (final entry in value.entries) {
      node.fields[entry.key] = _inferGoType(entry.value);
    }
    return node;
  }
  if (value is List) {
    _GoType? element;
    for (final item in value) {
      final inferred = _inferGoType(item);
      element = element == null ? inferred : _mergeGoTypes(element, inferred);
    }
    return _GoType.slice(element ?? _GoType.scalar('any'));
  }
  return _GoType.scalar('any');
}

_GoType _mergeGoTypes(_GoType first, _GoType second) {
  if (first.kind == 'any') return second;
  if (second.kind == 'any') return first;
  if (first.kind != second.kind) {
    if ((first.kind == 'int64' && second.kind == 'float64') ||
        (first.kind == 'float64' && second.kind == 'int64')) {
      return _GoType.scalar('float64');
    }
    return _goTypeAny;
  }
  if (first.kind == 'struct') {
    final merged = _GoType.struct();
    for (final entry in first.fields.entries) {
      merged.fields[entry.key] = entry.value;
    }
    for (final entry in second.fields.entries) {
      final existing = merged.fields[entry.key];
      merged.fields[entry.key] = existing == null
          ? entry.value
          : _mergeGoTypes(existing, entry.value);
    }
    return merged;
  }
  if (first.kind == 'slice') {
    return _GoType.slice(
      _mergeGoTypes(first.element ?? _goTypeAny, second.element ?? _goTypeAny),
    );
  }
  return first;
}

String _goExportedName(String input, {String prefix = 'Field'}) {
  final parts = input
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '';
  final buffer = StringBuffer();
  for (final part in parts) {
    buffer.write(part[0].toUpperCase());
    if (part.length > 1) buffer.write(part.substring(1));
  }
  var result = buffer.toString();
  if (RegExp(r'^\d').hasMatch(result)) result = '$prefix$result';
  return result;
}

String _goTag(String jsonKey) {
  if (jsonKey.contains('`')) {
    throw const FormatException('JSON keys cannot contain backticks.');
  }
  final escaped = jsonKey.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
  return escaped;
}

/// Generates Go struct declarations inferred from a JSON object.
String buildGoStructs(
  String jsonInput, {
  String rootName = 'Root',
  String packageName = 'main',
  bool omitEmpty = true,
}) {
  if (jsonInput.length > 200000) {
    throw ArgumentError('JSON input must be at most 200000 characters.');
  }
  final package = packageName.trim();
  if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(package)) {
    throw const FormatException(
      'Package name must start with a lowercase letter and use letters, digits, or underscores.',
    );
  }
  final root = _goExportedName(rootName, prefix: 'Type');
  if (root.isEmpty) {
    throw ArgumentError('Root type name is required.');
  }
  final decoded = jsonDecode(jsonInput);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('JSON root must be an object.');
  }
  final rootType = _inferGoType(decoded);
  final usedTypeNames = <String>{};
  final declarations = <String>[];

  String uniqueTypeName(String suggested) {
    var candidate = suggested.isEmpty ? 'Nested' : suggested;
    var suffix = 2;
    while (usedTypeNames.contains(candidate)) {
      candidate = '$suggested$suffix';
      suffix++;
    }
    usedTypeNames.add(candidate);
    return candidate;
  }

  late String Function(_GoType node, String suggestion) typeReference;
  late String Function(_GoType node, String suggestion) structDeclaration;
  typeReference = (_GoType node, String suggestion) {
    switch (node.kind) {
      case 'string':
        return 'string';
      case 'bool':
        return 'bool';
      case 'int64':
        return 'int64';
      case 'float64':
        return 'float64';
      case 'slice':
        final element = node.element ?? _goTypeAny;
        return '[]${typeReference(element, '${suggestion}Item')}';
      case 'struct':
        return structDeclaration(node, suggestion);
      default:
        return 'interface{}';
    }
  };

  structDeclaration = (_GoType node, String suggestion) {
    final name = uniqueTypeName(_goExportedName(suggestion, prefix: 'Nested'));
    node.structName = name;
    final usedFieldNames = <String>{};
    final lines = <String>[];
    for (final entry in node.fields.entries) {
      var fieldName = _goExportedName(entry.key);
      if (fieldName.isEmpty) fieldName = 'Field';
      var uniqueField = fieldName;
      var suffix = 2;
      while (!usedFieldNames.add(uniqueField)) {
        uniqueField = '$fieldName$suffix';
        suffix++;
      }
      final typeName = typeReference(entry.value, '$name$uniqueField');
      final tag = _goTag(entry.key);
      final omit = omitEmpty ? ',omitempty' : '';
      lines.add('\t$uniqueField $typeName `json:"$tag$omit"`');
    }
    declarations.add('type $name struct {\n${lines.join('\n')}\n}');
    return name;
  };

  structDeclaration(rootType, root);
  declarations.sort();
  return 'package $package\n\n${declarations.join('\n\n')}\n';
}

class JsonToGoScreen extends StatefulWidget {
  const JsonToGoScreen({super.key});

  @override
  State<JsonToGoScreen> createState() => _JsonToGoScreenState();
}

class _JsonToGoScreenState extends State<JsonToGoScreen> {
  final _rootController = TextEditingController(text: 'Root');
  final _packageController = TextEditingController(text: 'main');
  final _jsonController = TextEditingController(
    text: '{"id": 1, "name": "Ada", "active": true, "score": 9.5}',
  );
  bool _omitEmpty = true;

  @override
  void dispose() {
    _rootController.dispose();
    _packageController.dispose();
    _jsonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildGoStructs(
        _jsonController.text,
        rootName: _rootController.text,
        packageName: _packageController.text,
        omitEmpty: _omitEmpty,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to Go Struct')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Go struct types from a JSON object, with nested struct '
            'discovery, merged array field types, and json tags.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _rootController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Root type name',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _packageController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Package name',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _jsonController,
            minLines: 7,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'JSON input',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Add omitempty to JSON tags'),
            value: _omitEmpty,
            onChanged: (value) => setState(() => _omitEmpty = value),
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
          const SizedBox(height: 12),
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
                          'Go structs',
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
                    maxLines: 24,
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
