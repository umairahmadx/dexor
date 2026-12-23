import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _httpMethods = {
  'get',
  'post',
  'put',
  'delete',
  'patch',
  'head',
  'options',
  'trace',
};

String _cell(String value) =>
    value.replaceAll('|', r'\|').replaceAll(RegExp(r'\s+'), ' ').trim();

String _schemaTypeLabel(Object? schema) {
  if (schema is! Map<String, dynamic>) return 'any';
  final ref = schema[r'$ref'];
  if (ref is String && ref.isNotEmpty) {
    final parts = ref.split('/');
    return parts.isEmpty ? ref : parts.last;
  }
  final type = schema['type'];
  if (type == 'array') {
    return 'array<${_schemaTypeLabel(schema['items'])}>';
  }
  if (type is String && type.isNotEmpty) return type;
  if (schema['properties'] is Map) return 'object';
  return 'any';
}

String _describeSchema(Object? schema) {
  if (schema is! Map<String, dynamic>) return '';
  final description = schema['description'];
  if (description is String) return description;
  final title = schema['title'];
  if (title is String) return title;
  return '';
}

String _renderSchemaBlock(Object? schema) {
  const encoder = JsonEncoder.withIndent('  ');
  try {
    return encoder.convert(schema);
  } on Object {
    return '';
  }
}

Map<String, dynamic>? _asObject(Object? value) =>
    value is Map<String, dynamic> ? value : null;

List<Map<String, dynamic>> _parseParameters(
  Object? rawParameters,
  Map<String, dynamic> root,
) {
  if (rawParameters is! List) return const [];
  final parameters = <Map<String, dynamic>>[];
  for (final raw in rawParameters) {
    var parameter = _asObject(raw);
    if (parameter == null) continue;
    final ref = parameter[r'$ref'];
    if (ref is String && ref.startsWith('#/')) {
      var resolved = root;
      for (final part in ref.substring(2).split('/')) {
        final decoded = part.replaceAll('~1', '/').replaceAll('~0', '~');
        final next = _asObject(resolved[decoded]);
        if (next == null) break;
        resolved = next;
      }
      if (resolved.isNotEmpty) parameter = resolved;
    }
    parameters.add(parameter);
  }
  return parameters;
}

String generateOpenApiMarkdown(String jsonInput) {
  if (jsonInput.length > 500000) {
    throw ArgumentError('OpenAPI JSON must be at most 500000 characters.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonInput);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  final root = _asObject(decoded);
  if (root == null) {
    throw const FormatException('OpenAPI document must be a JSON object.');
  }
  final paths = _asObject(root['paths']);
  if (paths == null) {
    throw const FormatException(
      'OpenAPI document must contain a "paths" object.',
    );
  }
  final info = _asObject(root['info']) ?? const <String, dynamic>{};
  final title =
      info['title'] is String && (info['title'] as String).trim().isNotEmpty
      ? (info['title'] as String).trim()
      : 'API Documentation';
  final version = info['version'] is String
      ? (info['version'] as String).trim()
      : '';
  final description = info['description'] is String
      ? (info['description'] as String).trim()
      : '';
  final lines = <String>['# $title', ''];
  if (version.isNotEmpty) {
    lines
      ..add('**Version:** $version')
      ..add('');
  }
  if (description.isNotEmpty) {
    lines
      ..add(description)
      ..add('');
  }
  final servers = root['servers'];
  final serverLines = <String>[];
  if (servers is List) {
    for (final rawServer in servers) {
      final server = _asObject(rawServer);
      if (server == null) continue;
      final url = server['url'] is String
          ? (server['url'] as String).trim()
          : '';
      if (url.isEmpty) continue;
      final label = server['description'] is String
          ? (server['description'] as String).trim()
          : '';
      serverLines.add(label.isEmpty ? '- $url' : '- $url — $label');
    }
  } else if (root['host'] is String && (root['host'] as String).isNotEmpty) {
    final schemes = root['schemes'];
    final scheme =
        schemes is List && schemes.isNotEmpty && schemes.first is String
        ? schemes.first as String
        : 'https';
    final basePath = root['basePath'] is String
        ? root['basePath'] as String
        : '';
    serverLines.add('- $scheme://${root['host']}$basePath');
  }
  if (serverLines.isNotEmpty) {
    lines
      ..add('## Servers')
      ..add('')
      ..addAll(serverLines)
      ..add('');
  }
  final endpoints = <String>[];
  final sortedPaths = paths.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  for (final pathEntry in sortedPaths) {
    final path = pathEntry.key;
    if (!path.startsWith('/')) {
      throw FormatException('Path "$path" must start with "/".');
    }
    final pathItem = _asObject(pathEntry.value);
    if (pathItem == null) {
      throw FormatException('Path "$path" must map to an object.');
    }
    final pathParameters = _parseParameters(pathItem['parameters'], root);
    final operationEntries =
        pathItem.entries
            .where((entry) => _httpMethods.contains(entry.key.toLowerCase()))
            .toList()
          ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
    for (final operationEntry in operationEntries) {
      final method = operationEntry.key.toUpperCase();
      final operation = _asObject(operationEntry.value);
      if (operation == null) {
        throw FormatException('Operation $method $path must map to an object.');
      }
      final opLines = <String>[];
      final summary = operation['summary'] is String
          ? (operation['summary'] as String).trim()
          : '';
      final opDescription = operation['description'] is String
          ? (operation['description'] as String).trim()
          : '';
      opLines.add('### $method $path');
      opLines.add('');
      if (summary.isNotEmpty) {
        opLines
          ..add(summary)
          ..add('');
      }
      if (opDescription.isNotEmpty) {
        opLines
          ..add(opDescription)
          ..add('');
      }
      final meta = <String>[];
      if (operation['operationId'] is String &&
          (operation['operationId'] as String).trim().isNotEmpty) {
        meta.add(
          '**Operation ID:** `${(operation['operationId'] as String).trim()}`',
        );
      }
      final tags = operation['tags'];
      if (tags is List) {
        final strings = [
          for (final tag in tags)
            if (tag is String && tag.trim().isNotEmpty) tag.trim(),
        ];
        if (strings.isNotEmpty) meta.add('**Tags:** ${strings.join(', ')}');
      }
      if (operation['deprecated'] == true) meta.add('**Deprecated:** Yes');
      if (meta.isNotEmpty) {
        opLines
          ..addAll(meta)
          ..add('');
      }
      final operationParameters = _parseParameters(
        operation['parameters'],
        root,
      );
      final allParameters = [...pathParameters, ...operationParameters];
      if (allParameters.isNotEmpty) {
        opLines
          ..add('#### Parameters')
          ..add('')
          ..add('| Name | In | Required | Type | Description |')
          ..add('| --- | --- | --- | --- | --- |');
        for (final parameter in allParameters) {
          final name = parameter['name'] is String
              ? (parameter['name'] as String).trim()
              : '';
          final location = parameter['in'] is String
              ? (parameter['in'] as String).trim()
              : '';
          final required = parameter['required'] == true ? 'Yes' : 'No';
          final schema = parameter['schema'] ?? parameter;
          final type = _schemaTypeLabel(schema);
          final paramDescription = parameter['description'] is String
              ? (parameter['description'] as String).trim()
              : '';
          opLines.add(
            '| ${_cell(name)} | ${_cell(location)} | $required | '
            '${_cell(type)} | ${_cell(paramDescription)} |',
          );
        }
        opLines.add('');
      }
      var requestBody = _asObject(operation['requestBody']);
      final requestRef = requestBody?[r'$ref'];
      if (requestBody != null &&
          requestRef is String &&
          requestRef.startsWith('#/')) {
        var resolved = root;
        for (final part in requestRef.substring(2).split('/')) {
          final decoded = part.replaceAll('~1', '/').replaceAll('~0', '~');
          final next = _asObject(resolved[decoded]);
          if (next == null) break;
          resolved = next;
        }
        if (resolved.isNotEmpty) requestBody = resolved;
      }
      if (requestBody != null) {
        final content = _asObject(requestBody['content']);
        if (content != null && content.isNotEmpty) {
          opLines
            ..add('#### Request Body')
            ..add('');
          if (requestBody['required'] == true) {
            opLines
              ..add('Required: Yes')
              ..add('');
          }
          final mediaEntry = content.entries.first;
          final media = _asObject(mediaEntry.value);
          opLines
            ..add('Content type: `${mediaEntry.key}`')
            ..add('');
          final schema = media?['schema'];
          if (schema != null) {
            opLines
              ..add('```json')
              ..add(_renderSchemaBlock(schema))
              ..add('```')
              ..add('');
          }
        }
      }
      final responses = _asObject(operation['responses']);
      if (responses != null && responses.isNotEmpty) {
        opLines
          ..add('#### Responses')
          ..add('');
        final sortedResponses = responses.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));
        for (final responseEntry in sortedResponses) {
          final response =
              _asObject(responseEntry.value) ?? const <String, dynamic>{};
          final responseDescription = response['description'] is String
              ? (response['description'] as String).trim()
              : '';
          final content = _asObject(response['content']);
          final contentTypes = content == null
              ? const <String>[]
              : content.keys.toList();
          final suffix = contentTypes.isEmpty
              ? ''
              : ' (`${contentTypes.join(', ')}`)';
          opLines.add(
            '- **${responseEntry.key}** — '
            '${responseDescription.isEmpty ? 'Response' : responseDescription}$suffix',
          );
        }
        opLines.add('');
      }
      endpoints.add(opLines.join('\n').trimRight());
    }
  }
  lines
    ..add('## Endpoints')
    ..add('');
  if (endpoints.isEmpty) {
    lines
      ..add('No endpoints were found in the `paths` object.')
      ..add('');
  } else {
    lines.add(endpoints.join('\n\n'));
    lines.add('');
  }
  final schemas =
      _asObject(_asObject(root['components'])?['schemas']) ??
      _asObject(root['definitions']);
  if (schemas != null && schemas.isNotEmpty) {
    lines
      ..add('## Schemas')
      ..add('');
    final sortedSchemas = schemas.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    for (final schemaEntry in sortedSchemas) {
      final schema = _asObject(schemaEntry.value);
      lines
        ..add('### ${schemaEntry.key}')
        ..add('');
      if (schema == null) continue;
      final schemaDescription = schema['description'] is String
          ? (schema['description'] as String).trim()
          : '';
      if (schemaDescription.isNotEmpty) {
        lines
          ..add(schemaDescription)
          ..add('');
      }
      lines
        ..add('Type: `${_schemaTypeLabel(schema)}`')
        ..add('');
      final properties = _asObject(schema['properties']);
      if (properties != null && properties.isNotEmpty) {
        final requiredValues = schema['required'] is List
            ? (schema['required'] as List).whereType<String>().toSet()
            : const <String>{};
        lines
          ..add('| Property | Type | Required | Description |')
          ..add('| --- | --- | --- | --- |');
        for (final propertyEntry in properties.entries) {
          final propertySchema = _asObject(propertyEntry.value);
          final typeLabel = propertySchema == null
              ? 'any'
              : _schemaTypeLabel(propertySchema);
          final required = requiredValues.contains(propertyEntry.key)
              ? 'Yes'
              : 'No';
          final propertyDescription = propertySchema == null
              ? ''
              : _describeSchema(propertySchema);
          lines.add(
            '| ${_cell(propertyEntry.key)} | ${_cell(typeLabel)} | '
            '$required | ${_cell(propertyDescription)} |',
          );
        }
        lines.add('');
      }
    }
  }
  return '${lines.join('\n').trimRight()}\n';
}

class OpenApiMarkdownScreen extends StatefulWidget {
  const OpenApiMarkdownScreen({super.key});

  @override
  State<OpenApiMarkdownScreen> createState() => _OpenApiMarkdownScreenState();
}

class _OpenApiMarkdownScreenState extends State<OpenApiMarkdownScreen> {
  final _controller = TextEditingController(
    text:
        '{\n'
        '  "openapi": "3.0.0",\n'
        '  "info": {\n'
        '    "title": "Pets API",\n'
        '    "version": "1.0.0",\n'
        '    "description": "Manage pets."\n'
        '  },\n'
        '  "servers": [{"url": "https://api.example.com", "description": "Production"}],\n'
        '  "paths": {\n'
        '    "/pets": {\n'
        '      "get": {\n'
        '        "summary": "List pets",\n'
        '        "operationId": "listPets",\n'
        '        "parameters": [\n'
        '          {"name": "limit", "in": "query", "required": false, '
        '"description": "Maximum items", "schema": {"type": "integer"}}\n'
        '        ],\n'
        '        "responses": {"200": {"description": "OK"}}\n'
        '      }\n'
        '    }\n'
        '  }\n'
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
      output = generateOpenApiMarkdown(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('OpenAPI Markdown Docs')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Markdown API documentation from an OpenAPI 3 or Swagger '
            '2 JSON document, including endpoints, parameters, bodies, and schemas.',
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
              labelText: 'OpenAPI JSON',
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
                          'Markdown documentation',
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
