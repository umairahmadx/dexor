import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../openapi_typescript/openapi_typescript_screen.dart';

String _rewriteSchemaRef(String ref) {
  if (ref.startsWith(r'#/$defs/')) {
    return '#/components/schemas/${ref.substring(8)}';
  }
  if (ref.startsWith('#/definitions/')) {
    return '#/components/schemas/${ref.substring(14)}';
  }
  return ref;
}

Object? _rewriteSchemaRefs(Object? value) {
  if (value is Map<String, dynamic>) {
    final result = <String, dynamic>{};
    for (final entry in value.entries) {
      final current = entry.value;
      if (entry.key == r'$ref' && current is String) {
        result[entry.key] = _rewriteSchemaRef(current);
      } else {
        result[entry.key] = _rewriteSchemaRefs(current);
      }
    }
    return result;
  }
  if (value is List) {
    return value.map(_rewriteSchemaRefs).toList();
  }
  return value;
}

/// Generates TypeScript types from a JSON Schema document, including `$defs`
/// and legacy `definitions` entries referenced through local `$ref` values.
String jsonSchemaToTypeScriptTypes(
  String jsonText, {
  String rootName = 'Root',
}) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JSON Schema input must be at most 500000 characters.');
  }
  final normalizedRoot = rootName.trim();
  if (!RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$').hasMatch(normalizedRoot)) {
    throw ArgumentError(
      'Root type name must be a valid TypeScript identifier.',
    );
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
      definitions[entry.key] = entry.value;
    }
  }

  collectDefinitions(decoded['definitions'], 'definitions');
  collectDefinitions(decoded[r'$defs'], r'$defs');
  if (definitions.containsKey(normalizedRoot)) {
    throw FormatException(
      'Root type name "$normalizedRoot" conflicts with a schema definition.',
    );
  }
  final rootSchema = Map<String, dynamic>.from(decoded)
    ..remove('definitions')
    ..remove(r'$defs');
  final schemas = <String, dynamic>{...definitions, normalizedRoot: rootSchema};
  final synthetic = <String, dynamic>{
    'openapi': '3.0.0',
    'info': <String, dynamic>{'title': 'JSON Schema', 'version': '1.0.0'},
    'components': <String, dynamic>{'schemas': schemas},
  };
  final rewritten = _rewriteSchemaRefs(synthetic);
  return openApiToTypeScriptTypes(jsonEncode(rewritten));
}

const String _defaultJsonSchema = r'''{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "User",
  "type": "object",
  "required": ["id", "name"],
  "properties": {
    "id": {"type": "integer"},
    "name": {"type": "string"},
    "address": {"$ref": "#/$defs/Address"}
  },
  "$defs": {
    "Address": {
      "type": "object",
      "required": ["city"],
      "properties": {
        "city": {"type": "string"},
        "zip": {"type": "string"}
      }
    }
  }
}''';

class JsonSchemaToTypescriptScreen extends StatefulWidget {
  const JsonSchemaToTypescriptScreen({super.key});

  @override
  State<JsonSchemaToTypescriptScreen> createState() =>
      _JsonSchemaToTypescriptScreenState();
}

class _JsonSchemaToTypescriptScreenState
    extends State<JsonSchemaToTypescriptScreen> {
  final _controller = TextEditingController(text: _defaultJsonSchema);
  final _rootNameController = TextEditingController(text: 'Root');

  @override
  void dispose() {
    _controller.dispose();
    _rootNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = jsonSchemaToTypeScriptTypes(
        _controller.text,
        rootName: _rootNameController.text,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON Schema to TypeScript')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate TypeScript interfaces and type aliases from a JSON '
            'Schema, resolving local \$defs and definitions references.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _rootNameController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Root type name',
              helperText: 'Interface or type alias name for the root schema.',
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
