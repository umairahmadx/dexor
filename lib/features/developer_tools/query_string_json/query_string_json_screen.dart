import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _decodeQueryPart(String value) {
  try {
    return Uri.decodeQueryComponent(value);
  } on ArgumentError {
    throw const FormatException('Invalid percent-encoding in query string.');
  }
}

void _addQueryValue(
  Map<String, dynamic> result,
  String key,
  String value,
  bool forceList,
) {
  if (!result.containsKey(key)) {
    result[key] = forceList ? <String>[value] : value;
    return;
  }
  final existing = result[key];
  if (existing is List<String>) {
    existing.add(value);
    return;
  }
  if (existing is String) {
    result[key] = <String>[existing, value];
  }
}

/// Parses a query string into a JSON-compatible map.
///
/// Repeated keys and `key[]` entries become string lists; the input may be a
/// bare query string, start with `?`, or be a full URL.
Map<String, dynamic> parseQueryString(String input) {
  final cleaned = input.trim();
  if (cleaned.isEmpty) return <String, dynamic>{};
  var query = cleaned;
  final question = query.indexOf('?');
  if (question >= 0) query = query.substring(question + 1);
  final hash = query.indexOf('#');
  if (hash >= 0) query = query.substring(0, hash);
  if (query.isEmpty) return <String, dynamic>{};
  final result = <String, dynamic>{};
  for (final segment in query.split('&')) {
    if (segment.isEmpty) continue;
    final equals = segment.indexOf('=');
    final rawKey = equals >= 0 ? segment.substring(0, equals) : segment;
    final rawValue = equals >= 0 ? segment.substring(equals + 1) : '';
    final key = _decodeQueryPart(rawKey);
    if (key.isEmpty) {
      throw const FormatException('Query parameter names must not be empty.');
    }
    final forceList = key.endsWith('[]');
    final baseKey = forceList ? key.substring(0, key.length - 2) : key;
    if (baseKey.isEmpty) {
      throw const FormatException('Query parameter names must not be empty.');
    }
    _addQueryValue(result, baseKey, _decodeQueryPart(rawValue), forceList);
  }
  return result;
}

String _encodeQueryPair(String key, String value) =>
    '${Uri.encodeQueryComponent(key)}=${Uri.encodeQueryComponent(value)}';

/// Encodes a flat map of scalar or list values as a query string.
String queryStringFromMap(Map<String, dynamic> parameters) {
  final pairs = <String>[];
  for (final entry in parameters.entries) {
    final key = entry.key;
    if (key.isEmpty) {
      throw const FormatException('Query parameter names must not be empty.');
    }
    final value = entry.value;
    void addValue(String text) => pairs.add(_encodeQueryPair(key, text));
    if (value == null) {
      addValue('');
    } else if (value is String) {
      addValue(value);
    } else if (value is num || value is bool) {
      addValue(value.toString());
    } else if (value is List) {
      for (final item in value) {
        if (item == null) {
          addValue('');
        } else if (item is String) {
          addValue(item);
        } else if (item is num || item is bool) {
          addValue(item.toString());
        } else {
          throw const FormatException(
            'List values must be strings, numbers, booleans, or null.',
          );
        }
      }
    } else {
      throw const FormatException(
        'Query JSON values must be strings, numbers, booleans, null, or lists.',
      );
    }
  }
  return pairs.join('&');
}

/// Converts a JSON object text into a query string.
String buildQueryString(String jsonText) {
  final dynamic decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (exception) {
    throw FormatException('Invalid JSON: ${exception.message}');
  }
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException(
      'JSON input must be an object of query parameters.',
    );
  }
  return queryStringFromMap(decoded);
}

/// Parses a query string and returns indented JSON text.
String formatQueryJson(String queryString) {
  const encoder = JsonEncoder.withIndent('  ');
  return encoder.convert(parseQueryString(queryString));
}

class QueryStringJsonScreen extends StatefulWidget {
  const QueryStringJsonScreen({super.key});

  @override
  State<QueryStringJsonScreen> createState() => _QueryStringJsonScreenState();
}

class _QueryStringJsonScreenState extends State<QueryStringJsonScreen> {
  final _inputController = TextEditingController();
  bool _queryToJson = true;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text;
    var output = '';
    var error = '';
    if (input.trim().isNotEmpty) {
      try {
        output = _queryToJson
            ? formatQueryJson(input)
            : buildQueryString(input);
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Query String ↔ JSON')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert URL query strings and JSON objects in both directions. '
            'Repeated keys and key[] values become arrays, and spaces encode '
            'as +.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<bool>(
            isExpanded: true,
            initialValue: _queryToJson,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: true, child: Text('Query string → JSON')),
              DropdownMenuItem(
                value: false,
                child: Text('JSON → Query string'),
              ),
            ],
            onChanged: (value) => setState(() => _queryToJson = value ?? true),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: 'Input',
              hintText: _queryToJson
                  ? 'a=1&b=hello+world&tag=red&tag=blue'
                  : '{"a": "1", "tag": ["red", "blue"]}',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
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
                          'Output',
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
                    minLines: 5,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Conversion error'
                  : input.trim().isEmpty
                  ? 'Enter a query string or JSON object'
                  : '${input.length} → ${output.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
