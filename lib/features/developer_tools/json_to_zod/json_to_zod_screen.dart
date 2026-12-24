import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../json_schema_generator/json_schema_generator_screen.dart';

String _zodFormatSuffix(Object? format) {
  return switch (format) {
    'email' => '.email()',
    'uri' || 'url' => '.url()',
    'uuid' => '.uuid()',
    'date-time' => '.datetime()',
    'date' => r'.regex(/^\d{4}-\d{2}-\d{2}$/)',
    'time' => r'.regex(/^\d{2}:\d{2}:\d{2}(?:\.\d+)?$/)',
    'ipv4' => r'.regex(/^(?:\d{1,3}\.){3}\d{1,3}$/)',
    _ => '',
  };
}

String _zodObject(
  Map<String, dynamic> schema, {
  required int indent,
  required int depth,
}) {
  final properties = schema['properties'];
  if (properties is! Map<String, dynamic> || properties.isEmpty) {
    return 'z.object({})';
  }
  final requiredRaw = schema['required'];
  final required = requiredRaw is List
      ? requiredRaw.map((key) => key.toString()).toSet()
      : <String>{};
  final pad = '  ' * indent;
  final childPad = '  ' * (indent + 1);
  final lines = <String>[];
  for (final entry in properties.entries) {
    var propertyType = _zodType(
      entry.value,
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
  return 'z.object({\n${lines.join('\n')}\n$pad})';
}

String _zodType(Object? rawSchema, {required int indent, required int depth}) {
  if (depth > 100) {
    throw const FormatException('Schema nesting is too deep.');
  }
  if (rawSchema is! Map<String, dynamic>) return 'z.unknown()';
  final anyOf = rawSchema['anyOf'];
  if (anyOf is List && anyOf.isNotEmpty) {
    final parts = <String>[];
    final seen = <String>{};
    for (final part in anyOf) {
      final rendered = _zodType(part, indent: indent, depth: depth + 1);
      if (seen.add(rendered)) parts.add(rendered);
    }
    if (parts.length == 1) return parts.first;
    return 'z.union([${parts.join(', ')}])';
  }
  final typeRaw = rawSchema['type'];
  if (typeRaw is List) {
    final parts = <String>[];
    final seen = <String>{};
    for (final item in typeRaw) {
      if (item is! String) continue;
      final rendered = _zodType(
        <String, dynamic>{'type': item},
        indent: indent,
        depth: depth + 1,
      );
      if (seen.add(rendered)) parts.add(rendered);
    }
    if (parts.isEmpty) return 'z.unknown()';
    if (parts.length == 1) return parts.first;
    return 'z.union([${parts.join(', ')}])';
  }
  final type = typeRaw is String ? typeRaw : null;
  switch (type) {
    case 'integer':
      return 'z.number().int()';
    case 'number':
      return 'z.number()';
    case 'boolean':
      return 'z.boolean()';
    case 'null':
      return 'z.null()';
    case 'string':
      return 'z.string()${_zodFormatSuffix(rawSchema['format'])}';
    case 'array':
      final items = rawSchema['items'];
      final itemType = items is Map<String, dynamic> && items.isNotEmpty
          ? _zodType(items, indent: indent, depth: depth + 1)
          : 'z.unknown()';
      return 'z.array($itemType)';
    case 'object':
      return _zodObject(rawSchema, indent: indent, depth: depth + 1);
    case null:
      if (rawSchema.containsKey('properties')) {
        return _zodObject(rawSchema, indent: indent, depth: depth + 1);
      }
      return 'z.unknown()';
    default:
      return 'z.unknown()';
  }
}

/// Generates a Zod schema from a JSON sample.
String jsonToZodSchema(
  String jsonText, {
  String schemaName = 'Root',
  bool allPropertiesRequired = true,
  bool detectFormats = true,
}) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JSON input must be at most 500000 characters.');
  }
  final name = schemaName.trim();
  if (!RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$').hasMatch(name)) {
    throw ArgumentError('Schema name must be a valid TypeScript identifier.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  final schema = generateJsonSchema(
    decoded,
    allPropertiesRequired: allPropertiesRequired,
    detectFormats: detectFormats,
  );
  final expression = _zodType(schema, indent: 0, depth: 0);
  final variable = name.endsWith('Schema') ? name : '${name}Schema';
  return 'import { z } from "zod";\n\n'
      'export const $variable = $expression;';
}

const String _defaultZodJson = r'''{
  "id": 1,
  "name": "Ada Lovelace",
  "email": "ada@example.com",
  "active": true,
  "tags": ["math", "computing"],
  "address": {
    "city": "London",
    "country": "UK"
  }
}''';

class JsonToZodScreen extends StatefulWidget {
  const JsonToZodScreen({super.key});

  @override
  State<JsonToZodScreen> createState() => _JsonToZodScreenState();
}

class _JsonToZodScreenState extends State<JsonToZodScreen> {
  final _controller = TextEditingController(text: _defaultZodJson);
  final _nameController = TextEditingController(text: 'Root');
  bool _allPropertiesRequired = true;
  bool _detectFormats = true;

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
    if (_controller.text.trim().isNotEmpty) {
      try {
        output = jsonToZodSchema(
          _controller.text,
          schemaName: _nameController.text,
          allPropertiesRequired: _allPropertiesRequired,
          detectFormats: _detectFormats,
        );
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to Zod Schema')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a Zod schema from a JSON sample with inferred types, '
            'nested objects, arrays, optional fields, and string formats.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Schema name',
              helperText: 'Exported constant name; "Schema" is appended.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                label: const Text('All properties required'),
                selected: _allPropertiesRequired,
                onSelected: (value) =>
                    setState(() => _allPropertiesRequired = value),
              ),
              FilterChip(
                label: const Text('Detect string formats'),
                selected: _detectFormats,
                onSelected: (value) => setState(() => _detectFormats = value),
              ),
            ],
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
