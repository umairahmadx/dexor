import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const defaultJsonSecretPatterns = <String>[
  'password',
  'secret',
  'token',
  'apikey',
  'authorization',
];

class JsonRedactionResult {
  const JsonRedactionResult({
    required this.output,
    required this.redactedCount,
    required this.redactedPaths,
  });

  final String output;
  final int redactedCount;
  final List<String> redactedPaths;
}

String _normalizeJsonKey(String value, {required bool caseInsensitive}) {
  final alphanumeric = value.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
  return caseInsensitive ? alphanumeric.toLowerCase() : alphanumeric;
}

/// Redacts values in JSON whose object keys match sensitive key patterns.
JsonRedactionResult redactJsonSecrets(
  String jsonText, {
  List<String> patterns = defaultJsonSecretPatterns,
  bool caseInsensitive = true,
}) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JSON input must be 500,000 characters or fewer.');
  }
  if (jsonText.trim().isEmpty) {
    throw const FormatException('JSON input cannot be empty.');
  }
  dynamic decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException {
    throw const FormatException('Invalid JSON input.');
  }
  final normalizedPatterns = patterns
      .map((pattern) {
        final trimmed = pattern.trim();
        if (trimmed.isEmpty) return '';
        return _normalizeJsonKey(trimmed, caseInsensitive: caseInsensitive);
      })
      .where((pattern) => pattern.isNotEmpty)
      .toSet()
      .toList();
  final redactedPaths = <String>[];
  var redactedCount = 0;
  dynamic walk(dynamic node, String path) {
    if (node is Map<String, dynamic>) {
      final result = <String, dynamic>{};
      for (final entry in node.entries) {
        final key = entry.key;
        final childPath = path.isEmpty ? key : '$path.$key';
        final normalizedKey = _normalizeJsonKey(
          key,
          caseInsensitive: caseInsensitive,
        );
        final matched = normalizedPatterns.any(normalizedKey.contains);
        if (matched) {
          redactedCount++;
          redactedPaths.add(childPath);
          result[key] = '[REDACTED]';
        } else {
          result[key] = walk(entry.value, childPath);
        }
      }
      return result;
    }
    if (node is List<dynamic>) {
      return [
        for (var index = 0; index < node.length; index++)
          walk(node[index], '$path[$index]'),
      ];
    }
    return node;
  }

  final redacted = walk(decoded, '');
  const encoder = JsonEncoder.withIndent('  ');
  return JsonRedactionResult(
    output: encoder.convert(redacted),
    redactedCount: redactedCount,
    redactedPaths: List<String>.unmodifiable(redactedPaths),
  );
}

class JsonRedactorScreen extends StatefulWidget {
  const JsonRedactorScreen({super.key});

  @override
  State<JsonRedactorScreen> createState() => _JsonRedactorScreenState();
}

class _JsonRedactorScreenState extends State<JsonRedactorScreen> {
  final _jsonController = TextEditingController(
    text:
        '{\n'
        '  "user": {\n'
        '    "name": "Ada",\n'
        '    "password": "hunter2",\n'
        '    "apiKey": "sk-123"\n'
        '  },\n'
        '  "nested": [\n'
        '    {"access_token": "xyz", "safe": true}\n'
        '  ]\n'
        '}',
  );
  final _patternsController = TextEditingController(
    text: defaultJsonSecretPatterns.join(', '),
  );
  bool _caseInsensitive = true;

  @override
  void dispose() {
    _jsonController.dispose();
    _patternsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var result = const JsonRedactionResult(
      output: '',
      redactedCount: 0,
      redactedPaths: [],
    );
    var error = '';
    try {
      final patterns = _patternsController.text
          .split(',')
          .map((pattern) => pattern.trim())
          .where((pattern) => pattern.isNotEmpty)
          .toList();
      result = redactJsonSecrets(
        _jsonController.text,
        patterns: patterns,
        caseInsensitive: _caseInsensitive,
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = result.output.isEmpty
        ? 0
        : result.output.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('JSON Secret Redactor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Recursively replace sensitive JSON object values with '
            '"[REDACTED]" based on key-name patterns, preserving structure.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _jsonController,
            minLines: 8,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'JSON input',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _patternsController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Sensitive key patterns',
              helperText:
                  'Comma-separated substrings; punctuation is ignored in matching.',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Case-insensitive matching'),
            subtitle: const Text('Match keys regardless of letter case.'),
            value: _caseInsensitive,
            onChanged: (value) => setState(() => _caseInsensitive = value),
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
                          'Redacted JSON',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: result.output),
                    ],
                  ),
                  if (result.redactedPaths.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Redacted: ${result.redactedPaths.join(', ')}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: result.output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 8,
                    maxLines: 22,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${result.redactedCount} redacted',
              '${result.redactedPaths.length} path(s)',
              '$lineCount line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
