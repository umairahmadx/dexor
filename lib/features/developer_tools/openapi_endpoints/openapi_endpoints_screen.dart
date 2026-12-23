import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class OpenApiEndpoint {
  const OpenApiEndpoint({
    required this.method,
    required this.path,
    required this.summary,
    required this.operationId,
    required this.tags,
  });

  final String method;
  final String path;
  final String summary;
  final String operationId;
  final List<String> tags;

  String get reportLine {
    final methodLabel = method.padRight(7);
    final details = <String>[];
    if (summary.isNotEmpty) details.add(summary);
    if (operationId.isNotEmpty) details.add('id: $operationId');
    if (tags.isNotEmpty) details.add('tags: ${tags.join(', ')}');
    final suffix = details.isEmpty ? '' : ' — ${details.join(' · ')}';
    return '$methodLabel$path$suffix';
  }
}

const _openApiMethods = {
  'GET',
  'POST',
  'PUT',
  'DELETE',
  'PATCH',
  'HEAD',
  'OPTIONS',
  'TRACE',
};

/// Extracts HTTP endpoints from an OpenAPI/Swagger JSON document's `paths`.
List<OpenApiEndpoint> extractOpenApiEndpoints(String jsonInput) {
  if (jsonInput.length > 500000) {
    throw ArgumentError('OpenAPI JSON must be at most 500000 characters.');
  }
  final decoded = jsonDecode(jsonInput);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('OpenAPI document must be a JSON object.');
  }
  final paths = decoded['paths'];
  if (paths is! Map<String, dynamic>) {
    throw const FormatException(
      'OpenAPI document must contain a "paths" object.',
    );
  }
  final endpoints = <OpenApiEndpoint>[];
  for (final pathEntry in paths.entries) {
    final path = pathEntry.key;
    if (!path.startsWith('/')) {
      throw FormatException('Path "$path" must start with "/".');
    }
    final pathItem = pathEntry.value;
    if (pathItem is! Map<String, dynamic>) {
      throw FormatException('Path "$path" must map to an object.');
    }
    for (final operationEntry in pathItem.entries) {
      final method = operationEntry.key.toUpperCase();
      if (!_openApiMethods.contains(method)) continue;
      final operation = operationEntry.value;
      if (operation is! Map<String, dynamic>) {
        throw FormatException(
          'Operation ${method.toUpperCase()} $path must be an object.',
        );
      }
      final summary = operation['summary'] is String
          ? (operation['summary'] as String).trim()
          : '';
      final operationId = operation['operationId'] is String
          ? (operation['operationId'] as String).trim()
          : '';
      final tags = <String>[];
      final rawTags = operation['tags'];
      if (rawTags is List) {
        for (final tag in rawTags) {
          if (tag is String && tag.trim().isNotEmpty) tags.add(tag.trim());
        }
      }
      endpoints.add(
        OpenApiEndpoint(
          method: method,
          path: path,
          summary: summary,
          operationId: operationId,
          tags: List<String>.unmodifiable(tags),
        ),
      );
    }
  }
  return List<OpenApiEndpoint>.unmodifiable(endpoints);
}

class OpenApiEndpointsScreen extends StatefulWidget {
  const OpenApiEndpointsScreen({super.key});

  @override
  State<OpenApiEndpointsScreen> createState() => _OpenApiEndpointsScreenState();
}

class _OpenApiEndpointsScreenState extends State<OpenApiEndpointsScreen> {
  final _controller = TextEditingController(
    text:
        '{\n'
        '  "openapi": "3.0.0",\n'
        '  "paths": {\n'
        '    "/users": {\n'
        '      "get": {"summary": "List users", "tags": ["users"]},\n'
        '      "post": {"summary": "Create user"}\n'
        '    },\n'
        '    "/users/{id}": {\n'
        '      "get": {"summary": "Get user", "operationId": "getUser"}\n'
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
    var endpoints = const <OpenApiEndpoint>[];
    var error = '';
    try {
      endpoints = extractOpenApiEndpoints(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = endpoints.map((endpoint) => endpoint.reportLine).join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('OpenAPI Endpoint Extractor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect an OpenAPI or Swagger JSON document and list every path '
            'and HTTP method with summaries, operation IDs, and tags.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 20,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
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
                          'Extracted endpoints',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (endpoints.isEmpty)
                    Text(
                      'No endpoints found.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    SelectableText(
                      report,
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(info: ['${endpoints.length} endpoint(s)']),
        ],
      ),
    );
  }
}
