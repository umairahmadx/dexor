import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const Map<String, String> _zodSchemaFormatSuffixes = {
  'email': '.email()',
  'uri': '.url()',
  'url': '.url()',
  'uuid': '.uuid()',
  'date-time': '.datetime()',
  'date': r'.regex(/^\d{4}-\d{2}-\d{2}$/)',
  'time': r'.regex(/^\d{2}:\d{2}:\d{2}(?:\.\d+)?$/)',
  'ipv4': r'.regex(/^(?:\d{1,3}\.){3}\d{1,3}$/)',
};

class _JsonSchemaZodContext {
  const _JsonSchemaZodContext(this.definitionVariables);

  final Map<String, String> definitionVariables;
}

String _zodBaseIdentifier(String raw) {
  var cleaned = raw.replaceAll(RegExp(r'[^A-Za-z0-9_$]'), '_');
  if (cleaned.isEmpty) cleaned = '_';
  if (RegExp(r'^[0-9]').hasMatch(cleaned)) cleaned = '_$cleaned';
  return cleaned;
}

String _zodVariableName(String identifier) =>
    identifier.endsWith('Schema') ? identifier : '${identifier}Schema';

int _zodNonNegativeInt(Map<String, dynamic> schema, String key) {
  final value = schema[key];
  if (value is! num ||
      !value.isFinite ||
      value < 0 ||
      value != value.roundToDouble()) {
    throw FormatException('Schema "$key" must be a non-negative integer.');
  }
  return value.toInt();
}

num _zodNumberConstraint(Map<String, dynamic> schema, String key) {
  final value = schema[key];
  if (value is! num || !value.isFinite) {
    throw FormatException('Schema "$key" must be a number.');
  }
  return value;
}

String _zodNumberLiteral(num value) =>
    value is int ? '$value' : value.toString();

String _zodPrimitiveLiteral(Object? value) {
  if (value is String || value is num || value is bool) {
    return 'z.literal(${jsonEncode(value)})';
  }
  if (value == null) return 'z.null()';
  throw const FormatException(
    'Schema const and enum values must be strings, numbers, booleans, or null.',
  );
}

String _zodRef(String ref, _JsonSchemaZodContext context) {
  String rawName;
  if (ref.startsWith(r'#/$defs/')) {
    rawName = ref.substring(8);
  } else if (ref.startsWith('#/definitions/')) {
    rawName = ref.substring(14);
  } else {
    throw FormatException(
      'Unsupported \$ref "$ref". Only local #/\$defs or #/definitions '
      'references are supported.',
    );
  }
  if (rawName.isEmpty || rawName.contains('/')) {
    throw FormatException('Unsupported \$ref "$ref".');
  }
  final name = rawName.replaceAll('~1', '/').replaceAll('~0', '~');
  final variable = context.definitionVariables[name];
  if (variable == null) {
    throw FormatException('Unknown schema reference "$ref".');
  }
  return 'z.lazy(() => $variable)';
}

String _zodEnumValue(Object? raw) {
  if (raw is! List || raw.isEmpty) {
    throw const FormatException(
      'Schema "enum" must contain at least one value.',
    );
  }
  final values = <String>[];
  final seen = <String>{};
  for (final value in raw) {
    final rendered = _zodPrimitiveLiteral(value);
    if (seen.add(rendered)) values.add(rendered);
  }
  if (raw.every((value) => value is String)) {
    final strings = <String>[];
    final stringSeen = <String>{};
    for (final value in raw) {
      final encoded = jsonEncode(value);
      if (stringSeen.add(encoded)) strings.add(encoded);
    }
    return 'z.enum([${strings.join(', ')}])';
  }
  if (values.length == 1) return values.first;
  return 'z.union([${values.join(', ')}])';
}

String _zodUnion(
  Object? raw,
  String keyword,
  _JsonSchemaZodContext context, {
  required int indent,
  required int depth,
}) {
  if (raw is! List || raw.isEmpty) {
    throw FormatException(
      'Schema "$keyword" must be a non-empty array of schemas.',
    );
  }
  final parts = <String>[];
  final seen = <String>{};
  for (final part in raw) {
    final rendered = _zodSchema(
      part,
      context: context,
      indent: indent,
      depth: depth + 1,
    );
    if (seen.add(rendered)) parts.add(rendered);
  }
  if (parts.length == 1) return parts.first;
  return 'z.union([${parts.join(', ')}])';
}

String _zodIntersection(
  Object? raw,
  _JsonSchemaZodContext context, {
  required int indent,
  required int depth,
}) {
  if (raw is! List || raw.isEmpty) {
    throw const FormatException(
      'Schema "allOf" must be a non-empty array of schemas.',
    );
  }
  final parts = <String>[];
  final seen = <String>{};
  for (final part in raw) {
    final rendered = _zodSchema(
      part,
      context: context,
      indent: indent,
      depth: depth + 1,
    );
    if (seen.add(rendered)) parts.add(rendered);
  }
  var result = parts.first;
  for (final part in parts.skip(1)) {
    result = 'z.intersection($result, $part)';
  }
  return result;
}

String _zodStringSchema(Map<String, dynamic> schema) {
  var expression = 'z.string()';
  final format = schema['format'];
  if (format is String) {
    expression += _zodSchemaFormatSuffixes[format] ?? '';
  } else if (format != null) {
    throw const FormatException('Schema "format" must be a string.');
  }
  if (schema.containsKey('minLength')) {
    expression += '.min(${_zodNonNegativeInt(schema, 'minLength')})';
  }
  if (schema.containsKey('maxLength')) {
    expression += '.max(${_zodNonNegativeInt(schema, 'maxLength')})';
  }
  if (schema.containsKey('pattern')) {
    final pattern = schema['pattern'];
    if (pattern is! String) {
      throw const FormatException('Schema "pattern" must be a string.');
    }
    expression += '.regex(new RegExp(${jsonEncode(pattern)}))';
  }
  return expression;
}

String _zodNumberSchema(Map<String, dynamic> schema, {required bool integer}) {
  var expression = integer ? 'z.number().int()' : 'z.number()';
  final minimum = schema.containsKey('minimum')
      ? _zodNumberConstraint(schema, 'minimum')
      : null;
  final maximum = schema.containsKey('maximum')
      ? _zodNumberConstraint(schema, 'maximum')
      : null;
  var exclusiveMinimum = false;
  if (schema.containsKey('exclusiveMinimum')) {
    final raw = schema['exclusiveMinimum'];
    if (raw is num) {
      expression += '.gt(${_zodNumberLiteral(raw)})';
    } else if (raw is bool) {
      exclusiveMinimum = raw;
    } else {
      throw const FormatException(
        'Schema "exclusiveMinimum" must be a number or boolean.',
      );
    }
  }
  if (minimum != null && !exclusiveMinimum) {
    expression += '.min(${_zodNumberLiteral(minimum)})';
  } else if (minimum != null && exclusiveMinimum) {
    expression += '.gt(${_zodNumberLiteral(minimum)})';
  }
  var exclusiveMaximum = false;
  if (schema.containsKey('exclusiveMaximum')) {
    final raw = schema['exclusiveMaximum'];
    if (raw is num) {
      expression += '.lt(${_zodNumberLiteral(raw)})';
    } else if (raw is bool) {
      exclusiveMaximum = raw;
    } else {
      throw const FormatException(
        'Schema "exclusiveMaximum" must be a number or boolean.',
      );
    }
  }
  if (maximum != null && !exclusiveMaximum) {
    expression += '.max(${_zodNumberLiteral(maximum)})';
  } else if (maximum != null && exclusiveMaximum) {
    expression += '.lt(${_zodNumberLiteral(maximum)})';
  }
  if (schema.containsKey('multipleOf')) {
    final multiple = _zodNumberConstraint(schema, 'multipleOf');
    if (multiple <= 0) {
      throw const FormatException('Schema "multipleOf" must be positive.');
    }
    expression += '.multipleOf(${_zodNumberLiteral(multiple)})';
  }
  return expression;
}

String _zodArraySchema(
  Map<String, dynamic> schema,
  _JsonSchemaZodContext context, {
  required int indent,
  required int depth,
}) {
  final prefixRaw = schema['prefixItems'];
  final items = schema['items'];
  String expression;
  var isTuple = false;
  if (prefixRaw is List || items is List) {
    final tupleItems = prefixRaw is List ? prefixRaw : items! as List;
    isTuple = true;
    final renderedItems = <String>[
      for (final item in tupleItems)
        _zodSchema(item, context: context, indent: indent, depth: depth + 1),
    ];
    expression = 'z.tuple([${renderedItems.join(', ')}])';
    if (prefixRaw is List && items != null) {
      if (items is bool || items is Map<String, dynamic>) {
        final rest = _zodSchema(
          items,
          context: context,
          indent: indent,
          depth: depth + 1,
        );
        expression += '.rest($rest)';
      } else {
        throw const FormatException(
          'Schema "items" must be a schema or array of schemas.',
        );
      }
    }
  } else {
    final String itemType;
    if (items == null) {
      itemType = 'z.unknown()';
    } else if (items is bool || items is Map<String, dynamic>) {
      itemType = _zodSchema(
        items,
        context: context,
        indent: indent,
        depth: depth + 1,
      );
    } else {
      throw const FormatException(
        'Schema "items" must be a schema or array of schemas.',
      );
    }
    expression = 'z.array($itemType)';
  }
  if (!isTuple) {
    if (schema.containsKey('minItems')) {
      expression += '.min(${_zodNonNegativeInt(schema, 'minItems')})';
    }
    if (schema.containsKey('maxItems')) {
      expression += '.max(${_zodNonNegativeInt(schema, 'maxItems')})';
    }
  }
  if (schema.containsKey('uniqueItems')) {
    final unique = schema['uniqueItems'];
    if (unique is! bool) {
      throw const FormatException('Schema "uniqueItems" must be a boolean.');
    }
    if (unique) {
      expression +=
          '.refine((items) => '
          'new Set(items.map((item) => JSON.stringify(item))).size === '
          'items.length, { message: "Items must be unique" })';
    }
  }
  return expression;
}

String _zodObjectSchema(
  Map<String, dynamic> schema,
  _JsonSchemaZodContext context, {
  required int indent,
  required int depth,
}) {
  Map<String, dynamic> properties = const {};
  if (schema.containsKey('properties')) {
    final raw = schema['properties'];
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Schema "properties" must be a JSON object.');
    }
    properties = raw;
  }
  final required = <String>{};
  if (schema.containsKey('required')) {
    final raw = schema['required'];
    if (raw is! List) {
      throw const FormatException('Schema "required" must be an array.');
    }
    for (final item in raw) {
      if (item is! String) {
        throw const FormatException(
          'Schema "required" entries must be strings.',
        );
      }
      required.add(item);
    }
  }
  String expression;
  if (properties.isEmpty) {
    expression = 'z.object({})';
  } else {
    final pad = '  ' * indent;
    final childPad = '  ' * (indent + 1);
    final lines = <String>[];
    for (final entry in properties.entries) {
      var propertyType = _zodSchema(
        entry.value,
        context: context,
        indent: indent + 1,
        depth: depth + 1,
      );
      if (!required.contains(entry.key)) {
        propertyType = '$propertyType.optional()';
      }
      final key = RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$').hasMatch(entry.key)
          ? entry.key
          : jsonEncode(entry.key);
      lines.add('$childPad$key: $propertyType,');
    }
    expression = 'z.object({\n${lines.join('\n')}\n$pad})';
  }
  if (schema.containsKey('additionalProperties')) {
    final additional = schema['additionalProperties'];
    if (additional is bool) {
      if (!additional) expression += '.strict()';
    } else if (additional is Map<String, dynamic>) {
      final catchall = _zodSchema(
        additional,
        context: context,
        indent: indent,
        depth: depth + 1,
      );
      expression += '.catchall($catchall)';
    } else if (additional != null) {
      throw const FormatException(
        'Schema "additionalProperties" must be a boolean or schema.',
      );
    }
  }
  return expression;
}

String _zodSchema(
  Object? raw, {
  required _JsonSchemaZodContext context,
  required int indent,
  required int depth,
}) {
  if (depth > 100) {
    throw const FormatException('Schema nesting is too deep.');
  }
  if (raw is bool) return raw ? 'z.unknown()' : 'z.never()';
  if (raw is! Map<String, dynamic>) {
    throw const FormatException('Schema must be a JSON object or boolean.');
  }
  String expression;
  if (raw.containsKey(r'$ref')) {
    final ref = raw[r'$ref'];
    if (ref is! String) {
      throw const FormatException('Schema "\$ref" must be a string.');
    }
    expression = _zodRef(ref, context);
  } else if (raw.containsKey('const')) {
    expression = _zodPrimitiveLiteral(raw['const']);
  } else if (raw.containsKey('enum')) {
    expression = _zodEnumValue(raw['enum']);
  } else if (raw.containsKey('anyOf')) {
    expression = _zodUnion(
      raw['anyOf'],
      'anyOf',
      context,
      indent: indent,
      depth: depth,
    );
  } else if (raw.containsKey('oneOf')) {
    expression = _zodUnion(
      raw['oneOf'],
      'oneOf',
      context,
      indent: indent,
      depth: depth,
    );
  } else if (raw.containsKey('allOf')) {
    expression = _zodIntersection(
      raw['allOf'],
      context,
      indent: indent,
      depth: depth,
    );
  } else {
    final type = raw['type'];
    if (type is List) {
      if (type.isEmpty) {
        throw const FormatException('Schema "type" array must not be empty.');
      }
      final parts = <String>[];
      final seen = <String>{};
      for (final item in type) {
        if (item is! String) {
          throw const FormatException('Schema "type" entries must be strings.');
        }
        final branch = Map<String, dynamic>.from(raw)
          ..remove('nullable')
          ..['type'] = item;
        final rendered = _zodSchema(
          branch,
          context: context,
          indent: indent,
          depth: depth + 1,
        );
        if (seen.add(rendered)) parts.add(rendered);
      }
      expression = parts.length == 1
          ? parts.first
          : 'z.union([${parts.join(', ')}])';
    } else if (type is String) {
      switch (type) {
        case 'string':
          expression = _zodStringSchema(raw);
        case 'number':
          expression = _zodNumberSchema(raw, integer: false);
        case 'integer':
          expression = _zodNumberSchema(raw, integer: true);
        case 'boolean':
          expression = 'z.boolean()';
        case 'null':
          expression = 'z.null()';
        case 'array':
          expression = _zodArraySchema(
            raw,
            context,
            indent: indent,
            depth: depth,
          );
        case 'object':
          expression = _zodObjectSchema(
            raw,
            context,
            indent: indent,
            depth: depth,
          );
        default:
          throw FormatException('Unsupported JSON Schema type "$type".');
      }
    } else if (type == null) {
      if (raw.containsKey('properties') ||
          raw.containsKey('additionalProperties')) {
        expression = _zodObjectSchema(
          raw,
          context,
          indent: indent,
          depth: depth,
        );
      } else if (raw.containsKey('items') || raw.containsKey('prefixItems')) {
        expression = _zodArraySchema(
          raw,
          context,
          indent: indent,
          depth: depth,
        );
      } else {
        expression = 'z.unknown()';
      }
    } else {
      throw const FormatException(
        'Schema "type" must be a string or array of strings.',
      );
    }
  }
  if (raw['nullable'] == true) {
    expression = '$expression.nullable()';
  }
  return expression;
}

/// Generates Zod schemas from a JSON Schema document, including local `$defs`
/// and `definitions` references.
String jsonSchemaToZod(String jsonText, {String schemaName = 'Root'}) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JSON Schema input must be at most 500000 characters.');
  }
  final normalizedRoot = schemaName.trim();
  if (!RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$').hasMatch(normalizedRoot)) {
    throw ArgumentError('Schema name must be a valid TypeScript identifier.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('JSON Schema must be a JSON object.');
  }
  final definitions = <String, dynamic>{};
  void collectDefinitions(Object? raw, String label) {
    if (raw == null) return;
    if (raw is! Map<String, dynamic>) {
      throw FormatException('Schema "$label" must be a JSON object.');
    }
    for (final entry in raw.entries) {
      if (definitions.containsKey(entry.key)) {
        throw FormatException('Duplicate schema definition "${entry.key}".');
      }
      final value = entry.value;
      if (value is! Map<String, dynamic> && value is! bool) {
        throw FormatException(
          'Schema definition "${entry.key}" must be a JSON object or boolean.',
        );
      }
      definitions[entry.key] = value;
    }
  }

  collectDefinitions(decoded['definitions'], 'definitions');
  collectDefinitions(decoded[r'$defs'], r'$defs');
  if (definitions.containsKey(normalizedRoot)) {
    throw FormatException(
      'Schema name "$normalizedRoot" conflicts with a schema definition.',
    );
  }
  final rootVariable = _zodVariableName(normalizedRoot);
  final usedVariables = <String>{rootVariable};
  final definitionVariables = <String, String>{};
  for (final name in definitions.keys) {
    final candidate = _zodVariableName(_zodBaseIdentifier(name));
    if (!usedVariables.add(candidate)) {
      throw FormatException(
        'Schema definition "$name" produces a duplicate identifier '
        '"$candidate".',
      );
    }
    definitionVariables[name] = candidate;
  }
  final context = _JsonSchemaZodContext(definitionVariables);
  final rootSchema = Map<String, dynamic>.from(decoded)
    ..remove('definitions')
    ..remove(r'$defs');
  final blocks = <String>[
    'export const $rootVariable = '
        '${_zodSchema(rootSchema, context: context, indent: 0, depth: 0)};',
  ];
  for (final entry in definitions.entries) {
    final variable = definitionVariables[entry.key]!;
    final expression = _zodSchema(
      entry.value,
      context: context,
      indent: 0,
      depth: 0,
    );
    blocks.add('export const $variable = $expression;');
  }
  return 'import { z } from "zod";\n\n${blocks.join('\n\n')}';
}

const String _defaultJsonSchemaForZod = r'''{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "User",
  "type": "object",
  "required": ["id", "name"],
  "properties": {
    "id": {"type": "integer", "minimum": 1},
    "name": {"type": "string", "minLength": 1},
    "email": {"type": "string", "format": "email"},
    "role": {"type": "string", "enum": ["admin", "user"]},
    "tags": {"type": "array", "items": {"type": "string"}},
    "address": {"$ref": "#/$defs/Address"}
  },
  "$defs": {
    "Address": {
      "type": "object",
      "required": ["city"],
      "properties": {
        "city": {"type": "string"},
        "zip": {"type": "string", "pattern": "^[0-9]{5}$"}
      }
    }
  }
}''';

class JsonSchemaZodScreen extends StatefulWidget {
  const JsonSchemaZodScreen({super.key});

  @override
  State<JsonSchemaZodScreen> createState() => _JsonSchemaZodScreenState();
}

class _JsonSchemaZodScreenState extends State<JsonSchemaZodScreen> {
  final _controller = TextEditingController(text: _defaultJsonSchemaForZod);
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
      output = jsonSchemaToZod(
        _controller.text,
        schemaName: _nameController.text,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON Schema to Zod')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a Zod schema from a JSON Schema document with required '
            'fields, constraints, formats, unions, and local definitions.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Root schema name',
              helperText: 'Exported constant name; "Schema" is appended.',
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
              labelText: 'JSON Schema input',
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
                          'Zod schema',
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
