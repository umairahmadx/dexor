import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _curlHttpMethods = {
  'get',
  'post',
  'put',
  'delete',
  'patch',
  'head',
  'options',
  'trace',
};

Map<String, dynamic>? _asCurlMap(Object? value) =>
    value is Map<String, dynamic> ? value : null;

Object? _resolveOpenApiRef(Object? value, Map<String, dynamic> root) {
  var current = value;
  var guard = 0;
  while (current is Map<String, dynamic> &&
      current[r'$ref'] is String &&
      guard < 32) {
    final ref = current[r'$ref'] as String;
    if (!ref.startsWith('#/')) break;
    Object? target = root;
    for (final part in ref.substring(2).split('/')) {
      if (target is! Map<String, dynamic>) {
        target = null;
        break;
      }
      final decoded = part.replaceAll('~1', '/').replaceAll('~0', '~');
      target = target[decoded];
    }
    if (target == null) break;
    current = target;
    guard++;
  }
  return current;
}

List<Map<String, dynamic>> _resolveCurlParameters(
  Object? rawParameters,
  Map<String, dynamic> root,
) {
  if (rawParameters is! List) return const [];
  final parameters = <Map<String, dynamic>>[];
  for (final raw in rawParameters) {
    final resolved = _resolveOpenApiRef(raw, root);
    final map = _asCurlMap(resolved);
    if (map != null) parameters.add(map);
  }
  return parameters;
}

Object? _sampleFromOpenApiSchema(
  Object? rawSchema,
  Map<String, dynamic> root, {
  Set<String> refs = const {},
  int depth = 0,
}) {
  if (depth > 16) return null;
  final schema = _asCurlMap(_resolveOpenApiRef(rawSchema, root));
  if (schema == null) return null;
  final directRef = rawSchema is Map<String, dynamic>
      ? rawSchema[r'$ref']
      : null;
  if (directRef is String) {
    if (refs.contains(directRef)) return null;
    return _sampleFromOpenApiSchema(
      schema,
      root,
      refs: {...refs, directRef},
      depth: depth + 1,
    );
  }
  if (schema.containsKey('example')) return schema['example'];
  if (schema.containsKey('default')) return schema['default'];
  if (schema.containsKey('const')) return schema['const'];
  final enumValues = schema['enum'];
  if (enumValues is List && enumValues.isNotEmpty) return enumValues.first;
  for (final key in ['oneOf', 'anyOf']) {
    final variants = schema[key];
    if (variants is List && variants.isNotEmpty) {
      return _sampleFromOpenApiSchema(
        variants.first,
        root,
        refs: refs,
        depth: depth + 1,
      );
    }
  }
  final allOf = schema['allOf'];
  if (allOf is List && allOf.isNotEmpty) {
    final merged = <String, dynamic>{};
    var anyObject = false;
    for (final part in allOf) {
      final sample = _sampleFromOpenApiSchema(
        part,
        root,
        refs: refs,
        depth: depth + 1,
      );
      if (sample is Map) {
        anyObject = true;
        for (final entry in sample.entries) {
          merged[entry.key.toString()] = entry.value;
        }
      }
    }
    if (anyObject) return merged;
    return _sampleFromOpenApiSchema(
      allOf.first,
      root,
      refs: refs,
      depth: depth + 1,
    );
  }
  final type = schema['type'];
  if (type == 'object' || (type == null && schema['properties'] is Map)) {
    final properties = schema['properties'];
    final result = <String, dynamic>{};
    if (properties is Map) {
      for (final entry in properties.entries) {
        result[entry.key.toString()] = _sampleFromOpenApiSchema(
          entry.value,
          root,
          refs: refs,
          depth: depth + 1,
        );
      }
    }
    return result;
  }
  if (type == 'array') {
    return [
      _sampleFromOpenApiSchema(
        schema['items'],
        root,
        refs: refs,
        depth: depth + 1,
      ),
    ];
  }
  if (type == 'string') {
    final format = schema['format'];
    switch (format) {
      case 'date':
        return '2024-01-01';
      case 'date-time':
        return '2024-01-01T00:00:00Z';
      case 'email':
        return 'user@example.com';
      case 'uri':
      case 'url':
        return 'https://example.com';
      case 'uuid':
        return '00000000-0000-0000-0000-000000000000';
      default:
        return 'string';
    }
  }
  if (type == 'integer') return 1;
  if (type == 'number') return 1.5;
  if (type == 'boolean') return true;
  if (type == 'null') return null;
  return {};
}

Object? _parameterSample(
  Map<String, dynamic> parameter,
  Map<String, dynamic> root,
) {
  if (parameter.containsKey('example')) return parameter['example'];
  if (parameter.containsKey('default')) return parameter['default'];
  final schema = parameter['schema'];
  if (schema != null) {
    final sample = _sampleFromOpenApiSchema(schema, root);
    if (sample != null) return sample;
  }
  if (parameter.containsKey('enum')) {
    final values = parameter['enum'];
    if (values is List && values.isNotEmpty) return values.first;
  }
  if (parameter['type'] is String) {
    return _sampleFromOpenApiSchema(parameter, root);
  }
  return null;
}

String _sampleToString(Object? value, {String fallback = 'value'}) {
  if (value == null) return fallback;
  if (value is String) return value;
  if (value is num || value is bool) return value.toString();
  if (value is List) {
    if (value.isEmpty) return fallback;
    return value
        .map((item) => _sampleToString(item, fallback: fallback))
        .join(',');
  }
  if (value is Map) return jsonEncode(value);
  return fallback;
}

String _shellSingleQuote(String value) => "'${value.replaceAll("'", r"'\''")}'";

String _serverFromOpenApiDocument(Map<String, dynamic> root) {
  final servers = root['servers'];
  if (servers is List) {
    for (final rawServer in servers) {
      final server = _asCurlMap(rawServer);
      final url = server?['url'];
      if (url is String && url.trim().isNotEmpty) {
        return url.trim();
      }
    }
  }
  final host = root['host'];
  if (host is String && host.trim().isNotEmpty) {
    final schemes = root['schemes'];
    final scheme =
        schemes is List && schemes.isNotEmpty && schemes.first is String
        ? schemes.first as String
        : 'https';
    final basePath = root['basePath'] is String
        ? root['basePath'] as String
        : '';
    return '$scheme://${host.trim()}$basePath';
  }
  return '';
}

class OpenApiCurlCommand {
  const OpenApiCurlCommand({
    required this.method,
    required this.path,
    required this.url,
    required this.operationId,
    required this.summary,
    required this.headers,
    required this.body,
    required this.command,
  });

  final String method;
  final String path;
  final String url;
  final String operationId;
  final String summary;
  final List<String> headers;
  final String? body;
  final String command;
}

List<String> _sortedParameterNames(
  List<Map<String, dynamic>> parameters,
  String location,
) {
  final filtered =
      parameters
          .where((parameter) => parameter['in'] == location)
          .where((parameter) => parameter['name'] is String)
          .map((parameter) => (parameter['name'] as String).trim())
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
  return filtered;
}

Map<String, Map<String, dynamic>> _uniqueParameters(
  List<Map<String, dynamic>> pathLevel,
  List<Map<String, dynamic>> operationLevel,
) {
  final result = <String, Map<String, dynamic>>{};
  for (final parameter in [...pathLevel, ...operationLevel]) {
    final name = parameter['name'];
    final location = parameter['in'];
    if (name is! String || location is! String) continue;
    result['$location:${name.trim()}'] = parameter;
  }
  return result;
}

/// Builds cURL examples for every operation in an OpenAPI 3 or Swagger 2 doc.
List<OpenApiCurlCommand> buildOpenApiCurlCommands(
  String jsonInput, {
  String? serverUrl,
}) {
  if (jsonInput.length > 500000) {
    throw ArgumentError('OpenAPI JSON must be at most 500000 characters.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonInput);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  final root = _asCurlMap(decoded);
  if (root == null) {
    throw const FormatException('OpenAPI document must be a JSON object.');
  }
  final paths = _asCurlMap(root['paths']);
  if (paths == null) {
    throw const FormatException(
      'OpenAPI document must contain a "paths" object.',
    );
  }
  var baseUrl = serverUrl?.trim() ?? '';
  if (baseUrl.isEmpty) baseUrl = _serverFromOpenApiDocument(root);
  if (baseUrl.endsWith('/')) {
    baseUrl = baseUrl.substring(0, baseUrl.length - 1);
  }

  final commands = <OpenApiCurlCommand>[];
  final sortedPaths = paths.entries.toList()
    ..sort((first, second) => first.key.compareTo(second.key));
  for (final pathEntry in sortedPaths) {
    final path = pathEntry.key;
    if (!path.startsWith('/')) {
      throw FormatException('Path "$path" must start with "/".');
    }
    final pathItem = _asCurlMap(_resolveOpenApiRef(pathEntry.value, root));
    if (pathItem == null) {
      throw FormatException('Path "$path" must map to an object.');
    }
    final pathLevelParameters = _resolveCurlParameters(
      pathItem['parameters'],
      root,
    );
    final operations =
        pathItem.entries
            .where(
              (entry) => _curlHttpMethods.contains(entry.key.toLowerCase()),
            )
            .toList()
          ..sort(
            (first, second) =>
                first.key.toLowerCase().compareTo(second.key.toLowerCase()),
          );
    for (final operationEntry in operations) {
      final method = operationEntry.key.toUpperCase();
      final operation = _asCurlMap(operationEntry.value);
      if (operation == null) {
        throw FormatException('Operation $method $path must map to an object.');
      }
      final operationLevelParameters = _resolveCurlParameters(
        operation['parameters'],
        root,
      );
      final uniqueParameters = _uniqueParameters(
        pathLevelParameters,
        operationLevelParameters,
      );
      final pathParameterNames = _sortedParameterNames(
        uniqueParameters.values.toList(),
        'path',
      );
      var resolvedPath = path;
      for (final name in pathParameterNames) {
        final parameter = uniqueParameters['path:$name'];
        if (parameter == null) continue;
        final sample = _parameterSample(parameter, root);
        if (sample != null) {
          resolvedPath = resolvedPath.replaceAll(
            '{$name}',
            Uri.encodeComponent(_sampleToString(sample, fallback: name)),
          );
        }
      }
      final queryNames = _sortedParameterNames(
        uniqueParameters.values.toList(),
        'query',
      );
      final queryParts = <String>[];
      for (final name in queryNames) {
        final parameter = uniqueParameters['query:$name'];
        if (parameter == null) continue;
        final sample = _parameterSample(parameter, root);
        queryParts.add(
          '${Uri.encodeQueryComponent(name)}='
          '${Uri.encodeQueryComponent(_sampleToString(sample, fallback: 'value'))}',
        );
      }
      final url =
          '$baseUrl$resolvedPath'
          '${queryParts.isEmpty ? '' : '?${queryParts.join('&')}'}';

      final headers = <String>[];
      final headerNames = _sortedParameterNames(
        uniqueParameters.values.toList(),
        'header',
      );
      for (final name in headerNames) {
        final parameter = uniqueParameters['header:$name'];
        if (parameter == null) continue;
        final sample = _parameterSample(parameter, root);
        headers.add('$name: ${_sampleToString(sample, fallback: 'value')}');
      }

      String? body;
      String? contentType;
      final requestBody = _asCurlMap(
        _resolveOpenApiRef(operation['requestBody'], root),
      );
      if (requestBody != null) {
        final content = _asCurlMap(requestBody['content']);
        if (content != null && content.isNotEmpty) {
          final mediaEntry = content.entries.first;
          final media = _asCurlMap(mediaEntry.value);
          final schema = media?['schema'];
          if (schema != null) {
            final sample = _sampleFromOpenApiSchema(schema, root);
            body = jsonEncode(sample);
            contentType = mediaEntry.key;
          }
        }
      } else {
        for (final parameter in operationLevelParameters) {
          if (parameter['in'] != 'body') continue;
          final schema = parameter['schema'];
          if (schema == null) continue;
          final sample = _sampleFromOpenApiSchema(schema, root);
          body = jsonEncode(sample);
          contentType = 'application/json';
          break;
        }
      }
      if (body != null && contentType != null) {
        headers.add('Content-Type: $contentType');
      }
      final summary = operation['summary'] is String
          ? (operation['summary'] as String).trim()
          : '';
      final operationId = operation['operationId'] is String
          ? (operation['operationId'] as String).trim()
          : '';
      final commandParts = <String>['curl'];
      if (url.contains('{')) commandParts.add('-g');
      commandParts.addAll(['-X', method, _shellSingleQuote(url)]);
      for (final header in headers) {
        commandParts.addAll(['-H', _shellSingleQuote(header)]);
      }
      if (body != null) {
        commandParts.addAll(['-d', _shellSingleQuote(body)]);
      }
      commands.add(
        OpenApiCurlCommand(
          method: method,
          path: path,
          url: url,
          operationId: operationId,
          summary: summary,
          headers: List<String>.unmodifiable(headers),
          body: body,
          command: commandParts.join(' '),
        ),
      );
    }
  }
  return commands;
}

/// Formats OpenAPI cURL examples into a commented shell script.
String generateOpenApiCurlScript(String jsonInput, {String? serverUrl}) {
  final commands = buildOpenApiCurlCommands(jsonInput, serverUrl: serverUrl);
  if (commands.isEmpty) return '# No endpoints found.\n';
  final buffer = StringBuffer();
  for (var index = 0; index < commands.length; index++) {
    final command = commands[index];
    if (command.summary.isNotEmpty) {
      buffer.writeln('# ${command.summary}');
    }
    buffer.writeln('# ${command.method} ${command.path}');
    if (command.operationId.isNotEmpty) {
      buffer.writeln('# Operation: ${command.operationId}');
    }
    buffer.writeln(command.command);
    if (index != commands.length - 1) buffer.writeln();
  }
  return buffer.toString();
}

class OpenApiCurlScreen extends StatefulWidget {
  const OpenApiCurlScreen({super.key});

  @override
  State<OpenApiCurlScreen> createState() => _OpenApiCurlScreenState();
}

class _OpenApiCurlScreenState extends State<OpenApiCurlScreen> {
  final _serverController = TextEditingController();
  final _jsonController = TextEditingController(
    text:
        '{\n'
        '  "openapi": "3.0.0",\n'
        '  "info": {"title": "Pets API", "version": "1.0.0"},\n'
        '  "servers": [{"url": "https://api.example.com"}],\n'
        '  "paths": {\n'
        '    "/pets": {\n'
        '      "get": {\n'
        '        "summary": "List pets",\n'
        '        "operationId": "listPets",\n'
        '        "parameters": [\n'
        '          {"name": "limit", "in": "query", '
        '"schema": {"type": "integer", "default": 10}}\n'
        '        ]\n'
        '      },\n'
        '      "post": {\n'
        '        "summary": "Create pet",\n'
        '        "requestBody": {\n'
        '          "content": {"application/json": {\n'
        '            "schema": {"type": "object", "properties": {\n'
        '              "name": {"type": "string"}\n'
        '            }}\n'
        '          }}\n'
        '        }\n'
        '      }\n'
        '    },\n'
        '    "/pets/{id}": {\n'
        '      "get": {\n'
        '        "summary": "Get pet",\n'
        '        "parameters": [\n'
        '          {"name": "id", "in": "path", "required": true, '
        '"schema": {"type": "integer"}}\n'
        '        ]\n'
        '      }\n'
        '    }\n'
        '  }\n'
        '}',
  );

  @override
  void dispose() {
    _serverController.dispose();
    _jsonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = generateOpenApiCurlScript(
        _jsonController.text,
        serverUrl: _serverController.text,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('OpenAPI to cURL')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate ready-to-edit cURL commands from OpenAPI 3 or Swagger 2 '
            'JSON, including path/query/header parameters and JSON bodies.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _serverController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Server URL override',
              hintText: 'https://api.example.com',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _jsonController,
            minLines: 8,
            maxLines: 12,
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
                          'cURL examples',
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
