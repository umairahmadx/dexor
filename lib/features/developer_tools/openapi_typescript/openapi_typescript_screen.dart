import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _tsTypeName(String raw) {
  var name = raw.replaceAll(RegExp(r'[^A-Za-z0-9_$]'), '_');
  if (name.isEmpty) name = 'Type';
  if (RegExp(r'^\d').hasMatch(name)) name = 'T$name';
  return name;
}

String _tsPropName(String raw) {
  return RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$').hasMatch(raw)
      ? raw
      : jsonEncode(raw);
}

String _tsLiteral(Object? value) {
  if (value == null) return 'null';
  if (value is String) return jsonEncode(value);
  if (value is bool) return value ? 'true' : 'false';
  if (value is num) return value.toString();
  throw const FormatException('Unsupported enum literal in schema.');
}

String? _schemaTypeName(Object? raw) {
  if (raw == null) return null;
  if (raw is String) return raw;
  if (raw is List) {
    final nonNull = raw.whereType<String>().where((type) => type != 'null');
    final all = raw.whereType<String>().toList();
    if (all.length != raw.length) {
      throw const FormatException('Schema type arrays must contain strings.');
    }
    if (nonNull.isEmpty) return 'null';
    if (nonNull.length == 1) return nonNull.first;
    throw const FormatException(
      'Schema type arrays with multiple non-null types are not supported.',
    );
  }
  throw const FormatException('Schema type must be a string or array.');
}

String _tsRefType(String ref, Map<String, String> names) {
  if (!ref.startsWith('#/')) {
    throw const FormatException(
      'Only local schema references are supported: \$ref',
    );
  }
  final parts = ref.substring(2).split('/');
  String? rawName;
  if (parts.length == 3 && parts[0] == 'components' && parts[1] == 'schemas') {
    rawName = parts[2];
  } else if (parts.length == 2 && parts[0] == 'definitions') {
    rawName = parts[1];
  } else {
    throw FormatException('Unsupported schema reference: $ref');
  }
  rawName = rawName.replaceAll('~1', '/').replaceAll('~0', '~');
  final tsName = names[rawName];
  if (tsName == null) {
    throw FormatException('Unknown schema reference: $ref');
  }
  return tsName;
}

String _wrapArrayElement(String itemType) {
  if (itemType.contains(' | ') ||
      itemType.contains(' & ') ||
      itemType.contains('\n')) {
    return '($itemType)[]';
  }
  return '$itemType[]';
}

String _tsObjectType(
  Map<String, dynamic> schema,
  Map<String, String> names, {
  required int indent,
  required int depth,
}) {
  final properties = schema['properties'];
  final hasProperties =
      properties is Map<String, dynamic> && properties.isNotEmpty;
  final additional = schema['additionalProperties'];
  if (!hasProperties) {
    if (additional is Map<String, dynamic>) {
      final valueType = _tsSchema(
        additional,
        names,
        indent: indent + 1,
        depth: depth + 1,
      );
      return '{ [key: string]: $valueType }';
    }
    if (additional == true) return '{ [key: string]: unknown }';
    return 'Record<string, unknown>';
  }
  final requiredRaw = schema['required'];
  final required = requiredRaw is List
      ? requiredRaw.whereType<String>().toSet()
      : <String>{};
  final lines = <String>[];
  final map = properties;
  for (final entry in map.entries) {
    final propType = _tsSchema(
      entry.value,
      names,
      indent: indent + 1,
      depth: depth + 1,
    );
    final optional = required.contains(entry.key) ? '' : '?';
    lines.add(
      '${'  ' * (indent + 1)}${_tsPropName(entry.key)}$optional: $propType;',
    );
  }
  if (additional is Map<String, dynamic>) {
    final valueType = _tsSchema(
      additional,
      names,
      indent: indent + 1,
      depth: depth + 1,
    );
    lines.add('${'  ' * (indent + 1)}[key: string]: $valueType;');
  } else if (additional == true) {
    lines.add('${'  ' * (indent + 1)}[key: string]: unknown;');
  }
  final closing = '  ' * indent;
  return '{\n${lines.join('\n')}\n$closing}';
}

String _tsSchema(
  Object? schema,
  Map<String, String> names, {
  required int indent,
  required int depth,
}) {
  if (depth > 100) {
    throw const FormatException('Schema nesting is too deep.');
  }
  if (schema is bool) return schema ? 'unknown' : 'never';
  if (schema is! Map<String, dynamic>) {
    throw const FormatException('Schema must be an object.');
  }
  if (schema.containsKey(r'$ref')) {
    final ref = schema[r'$ref'];
    if (ref is! String) {
      throw const FormatException(r'Schema $ref must be a string.');
    }
    return _tsRefType(ref, names);
  }
  final typeRaw = schema['type'];
  final nullable =
      schema['nullable'] == true ||
      (typeRaw is List && typeRaw.contains('null'));
  String? base;
  if (schema.containsKey('const')) {
    base = _tsLiteral(schema['const']);
  } else if (schema['enum'] is List && (schema['enum'] as List).isNotEmpty) {
    final literals = <String>[];
    final seen = <String>{};
    for (final value in schema['enum'] as List) {
      final literal = _tsLiteral(value);
      if (seen.add(literal)) literals.add(literal);
    }
    base = literals.join(' | ');
  }
  if (base == null) {
    final oneOf = schema['oneOf'];
    final anyOf = schema['anyOf'];
    final allOf = schema['allOf'];
    if ((oneOf is List && oneOf.isNotEmpty) ||
        (anyOf is List && anyOf.isNotEmpty)) {
      final parts = (oneOf is List && oneOf.isNotEmpty ? oneOf : anyOf) as List;
      final types = <String>[];
      final seen = <String>{};
      for (final part in parts) {
        final type = _tsSchema(part, names, indent: indent, depth: depth + 1);
        if (seen.add(type)) types.add(type);
      }
      base = types.join(' | ');
    } else if (allOf is List && allOf.isNotEmpty) {
      final parts = <String>[];
      for (final part in allOf) {
        parts.add(_tsSchema(part, names, indent: indent, depth: depth + 1));
      }
      if (schema.containsKey('properties') ||
          schema.containsKey('additionalProperties')) {
        parts.add(
          _tsObjectType(schema, names, indent: indent, depth: depth + 1),
        );
      }
      base = parts.join(' & ');
    } else {
      final typeName = _schemaTypeName(typeRaw);
      switch (typeName) {
        case 'string':
          base = 'string';
        case 'integer':
        case 'number':
          base = 'number';
        case 'boolean':
          base = 'boolean';
        case 'null':
          base = 'null';
        case 'array':
          final items = schema['items'];
          final itemType = items == null
              ? 'unknown'
              : _tsSchema(items, names, indent: indent, depth: depth + 1);
          base = _wrapArrayElement(itemType);
        case 'object':
          base = _tsObjectType(schema, names, indent: indent, depth: depth + 1);
        case null:
          if (schema.containsKey('properties') ||
              schema.containsKey('additionalProperties')) {
            base = _tsObjectType(
              schema,
              names,
              indent: indent,
              depth: depth + 1,
            );
          } else {
            base = 'unknown';
          }
        default:
          base = 'unknown';
      }
    }
  }
  if (nullable && base != 'null') {
    base = '$base | null';
  }
  return base;
}

String _renderNamedType(
  String tsName,
  String rawName,
  Object? rawSchema,
  Map<String, String> names,
) {
  if (rawSchema is! Map<String, dynamic>) {
    throw FormatException('Schema "$rawName" must be an object.');
  }
  final schema = rawSchema;
  final typeRaw = schema['type'];
  final nullable =
      schema['nullable'] == true ||
      (typeRaw is List && typeRaw.contains('null'));
  final hasComplex =
      schema.containsKey(r'$ref') ||
      schema.containsKey('const') ||
      schema['enum'] is List ||
      schema['oneOf'] is List ||
      schema['anyOf'] is List ||
      schema['allOf'] is List ||
      nullable;
  String? typeName;
  if (!hasComplex) typeName = _schemaTypeName(typeRaw);
  final isObject =
      !hasComplex &&
      (typeName == 'object' ||
          (typeName == null &&
              (schema.containsKey('properties') ||
                  schema.containsKey('additionalProperties'))));
  if (isObject) {
    final properties = schema['properties'];
    final requiredRaw = schema['required'];
    final required = requiredRaw is List
        ? requiredRaw.whereType<String>().toSet()
        : <String>{};
    final additional = schema['additionalProperties'];
    final lines = <String>['export interface $tsName {'];
    if (properties is Map<String, dynamic>) {
      for (final entry in properties.entries) {
        final propType = _tsSchema(entry.value, names, indent: 1, depth: 1);
        final optional = required.contains(entry.key) ? '' : '?';
        lines.add('  ${_tsPropName(entry.key)}$optional: $propType;');
      }
    }
    if (additional is Map<String, dynamic>) {
      final valueType = _tsSchema(additional, names, indent: 1, depth: 1);
      lines.add('  [key: string]: $valueType;');
    } else if (additional == true) {
      lines.add('  [key: string]: unknown;');
    }
    lines.add('}');
    return lines.join('\n');
  }
  final typeExpr = _tsSchema(schema, names, indent: 0, depth: 0);
  return 'export type $tsName = $typeExpr;';
}

/// Generates TypeScript interfaces and type aliases from OpenAPI schemas.
String openApiToTypeScriptTypes(String jsonText) {
  if (jsonText.length > 500000) {
    throw ArgumentError(
      'OpenAPI JSON input must be at most 500000 characters.',
    );
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('OpenAPI document must be a JSON object.');
  }
  Map<String, dynamic>? schemas;
  final components = decoded['components'];
  if (components is Map<String, dynamic>) {
    final candidate = components['schemas'];
    if (candidate is Map<String, dynamic> && candidate.isNotEmpty) {
      schemas = candidate;
    }
  }
  if (schemas == null) {
    final definitions = decoded['definitions'];
    if (definitions is Map<String, dynamic> && definitions.isNotEmpty) {
      schemas = definitions;
    }
  }
  if (schemas == null || schemas.isEmpty) {
    throw const FormatException(
      'No OpenAPI component schemas or Swagger definitions were found.',
    );
  }
  final names = <String, String>{};
  final usedNames = <String>{};
  final rawNames = schemas.keys.toList()..sort();
  for (final rawName in rawNames) {
    final base = _tsTypeName(rawName);
    var candidate = base;
    var suffix = 2;
    while (!usedNames.add(candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    names[rawName] = candidate;
  }
  final blocks = <String>[];
  for (final rawName in rawNames) {
    blocks.add(
      _renderNamedType(names[rawName]!, rawName, schemas[rawName], names),
    );
  }
  return '${blocks.join('\n\n')}\n';
}

const String _defaultOpenApiJson = r'''{
  "openapi": "3.0.0",
  "info": {"title": "Example API", "version": "1.0.0"},
  "components": {
    "schemas": {
      "Pet": {
        "type": "object",
        "required": ["id", "name"],
        "properties": {
          "id": {"type": "integer"},
          "name": {"type": "string"},
          "tag": {"type": "string"},
          "status": {"$ref": "#/components/schemas/PetStatus"}
        }
      },
      "PetStatus": {
        "type": "string",
        "enum": ["available", "pending", "sold"]
      }
    }
  }
}''';

class OpenApiTypescriptScreen extends StatefulWidget {
  const OpenApiTypescriptScreen({super.key});

  @override
  State<OpenApiTypescriptScreen> createState() =>
      _OpenApiTypescriptScreenState();
}

class _OpenApiTypescriptScreenState extends State<OpenApiTypescriptScreen> {
  final _controller = TextEditingController(text: _defaultOpenApiJson);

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
      output = openApiToTypeScriptTypes(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('OpenAPI to TypeScript Types')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate TypeScript interfaces and type aliases from OpenAPI 3 '
            'components schemas or Swagger 2 definitions.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 18,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'OpenAPI JSON input',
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
                          'TypeScript types',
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
