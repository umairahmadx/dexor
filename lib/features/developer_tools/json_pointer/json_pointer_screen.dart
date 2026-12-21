import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _decodePointerToken(String token) {
  if (RegExp(r'~(?![01])').hasMatch(token)) {
    throw const FormatException('Invalid escape sequence in JSON Pointer.');
  }
  return token.replaceAll('~1', '/').replaceAll('~0', '~');
}

/// Resolves an RFC 6901 JSON Pointer against a decoded JSON document.
dynamic resolveJsonPointer(dynamic document, String pointer) {
  if (pointer.isEmpty) return document;
  if (!pointer.startsWith('/')) {
    throw const FormatException(
      'JSON Pointer must be empty or start with "/".',
    );
  }
  final tokens = pointer
      .substring(1)
      .split('/')
      .map(_decodePointerToken)
      .toList(growable: false);
  dynamic current = document;
  for (final token in tokens) {
    if (current is Map) {
      if (!current.containsKey(token)) {
        throw FormatException('Path not found at token "$token".');
      }
      current = current[token];
      continue;
    }
    if (current is List) {
      if (!RegExp(r'^(0|[1-9][0-9]*)$').hasMatch(token)) {
        throw FormatException('Invalid array index "$token".');
      }
      final index = int.parse(token);
      if (index >= current.length) {
        throw FormatException('Array index $index is out of range.');
      }
      current = current[index];
      continue;
    }
    throw FormatException('Cannot traverse into a primitive at "$token".');
  }
  return current;
}

/// Resolves a JSON Pointer and returns the value as indented JSON text.
String formatJsonPointerResult(dynamic document, String pointer) {
  final value = resolveJsonPointer(document, pointer);
  return const JsonEncoder.withIndent('  ').convert(value);
}

class JsonPointerScreen extends StatefulWidget {
  const JsonPointerScreen({super.key});

  @override
  State<JsonPointerScreen> createState() => _JsonPointerScreenState();
}

class _JsonPointerScreenState extends State<JsonPointerScreen> {
  static const String _defaultDocument = '''{
  "user": {
    "name": "Ada",
    "roles": ["admin", "editor"]
  },
  "a/b": 1,
  "m~n": 2
}''';

  final _pointerController = TextEditingController(text: '/user/roles/1');
  String _documentText = _defaultDocument;

  @override
  void dispose() {
    _pointerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    if (_documentText.trim().isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(_documentText);
        output = formatJsonPointerResult(
          decoded,
          _pointerController.text.trim(),
        );
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON Pointer Evaluator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Resolve RFC 6901 JSON Pointer paths against a JSON document. '
            'Supports object keys, array indexes, and ~0/~1 escapes.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Text('Document JSON', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          ThemedCodeEditor(
            initialValue: _documentText,
            onChanged: (value) {
              _documentText = value;
              setState(() {});
            },
            minLines: 8,
            maxLines: 16,
            hint: 'Enter a JSON document…',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pointerController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'JSON Pointer',
              hintText: '/user/roles/0',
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
                          'Resolved value',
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
                    minLines: 4,
                    maxLines: 10,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Pointer resolution failed'
                  : 'Resolved ${_pointerController.text.trim().isEmpty ? 'document root' : 'pointer path'}',
            ],
          ),
        ],
      ),
    );
  }
}
