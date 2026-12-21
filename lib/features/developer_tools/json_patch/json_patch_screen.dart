import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

Object? _deepCopyJson(Object? value) {
  if (value is Map) {
    return <String, dynamic>{
      for (final entry in value.entries)
        '${entry.key}': _deepCopyJson(entry.value),
    };
  }
  if (value is List) {
    return <dynamic>[for (final item in value) _deepCopyJson(item)];
  }
  return value;
}

bool _jsonEquals(Object? first, Object? second) {
  if (first is Map && second is Map) {
    if (first.length != second.length) return false;
    for (final key in first.keys) {
      if (!second.containsKey(key)) return false;
      if (!_jsonEquals(first[key], second[key])) return false;
    }
    return true;
  }
  if (first is List && second is List) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (!_jsonEquals(first[index], second[index])) return false;
    }
    return true;
  }
  return first == second;
}

List<String> _parseJsonPointer(String path) {
  if (path.isEmpty) return const [];
  if (!path.startsWith('/')) {
    throw FormatException('JSON Pointer "$path" must start with "/".');
  }
  return path
      .substring(1)
      .split('/')
      .map((token) {
        if (RegExp(r'~(?![01])').hasMatch(token)) {
          throw FormatException('Invalid JSON Pointer escape in "$path".');
        }
        return token.replaceAll('~1', '/').replaceAll('~0', '~');
      })
      .toList(growable: false);
}

int _parseListIndex(
  String token,
  int length, {
  required bool allowEnd,
  required String path,
}) {
  if (!RegExp(r'^(?:0|[1-9]\d*)$').hasMatch(token)) {
    throw FormatException('Invalid array index "$token" in "$path".');
  }
  final index = int.tryParse(token);
  final maximum = allowEnd ? length : length - 1;
  if (index == null || index < 0 || index > maximum) {
    throw FormatException('Array index out of range in "$path".');
  }
  return index;
}

(Object, String) _resolveParent(
  Object? root,
  List<String> tokens,
  String path,
) {
  var current = root;
  for (var index = 0; index < tokens.length - 1; index++) {
    final token = tokens[index];
    if (current is Map<String, dynamic>) {
      if (!current.containsKey(token)) {
        throw FormatException('Path not found: "$path".');
      }
      current = current[token];
    } else if (current is List<dynamic>) {
      final listIndex = _parseListIndex(
        token,
        current.length,
        allowEnd: false,
        path: path,
      );
      current = current[listIndex];
    } else {
      throw FormatException('Path not found: "$path".');
    }
  }
  if (current is Map<String, dynamic> || current is List<dynamic>) {
    return (current!, tokens.last);
  }
  throw FormatException('Path not found: "$path".');
}

Object? _getAt(Object? root, List<String> tokens, String path) {
  var current = root;
  for (final token in tokens) {
    if (current is Map<String, dynamic>) {
      if (!current.containsKey(token)) {
        throw FormatException('Path not found: "$path".');
      }
      current = current[token];
    } else if (current is List<dynamic>) {
      final index = _parseListIndex(
        token,
        current.length,
        allowEnd: false,
        path: path,
      );
      current = current[index];
    } else {
      throw FormatException('Path not found: "$path".');
    }
  }
  return current;
}

Object? _addAt(Object? root, List<String> tokens, Object? value, String path) {
  if (tokens.isEmpty) return value;
  final (container, last) = _resolveParent(root, tokens, path);
  if (container is Map<String, dynamic>) {
    container[last] = value;
    return root;
  }
  if (container is List<dynamic>) {
    if (last == '-') {
      container.add(value);
    } else {
      final index = _parseListIndex(
        last,
        container.length,
        allowEnd: true,
        path: path,
      );
      container.insert(index, value);
    }
    return root;
  }
  throw FormatException('Path "$path" is not an object or array.');
}

(Object?, Object?) _removeAt(Object? root, List<String> tokens, String path) {
  if (tokens.isEmpty) {
    throw const FormatException('Cannot remove the document root.');
  }
  final (container, last) = _resolveParent(root, tokens, path);
  if (container is Map<String, dynamic>) {
    if (!container.containsKey(last)) {
      throw FormatException('Path not found: "$path".');
    }
    return (root, container.remove(last));
  }
  if (container is List<dynamic>) {
    final index = _parseListIndex(
      last,
      container.length,
      allowEnd: false,
      path: path,
    );
    return (root, container.removeAt(index));
  }
  throw FormatException('Path "$path" is not an object or array.');
}

Object? _replaceAt(
  Object? root,
  List<String> tokens,
  Object? value,
  String path,
) {
  if (tokens.isEmpty) return value;
  final (container, last) = _resolveParent(root, tokens, path);
  if (container is Map<String, dynamic>) {
    if (!container.containsKey(last)) {
      throw FormatException('Path not found: "$path".');
    }
    container[last] = value;
    return root;
  }
  if (container is List<dynamic>) {
    final index = _parseListIndex(
      last,
      container.length,
      allowEnd: false,
      path: path,
    );
    container[index] = value;
    return root;
  }
  throw FormatException('Path "$path" is not an object or array.');
}

bool _isProperPrefix(List<String> prefix, List<String> path) {
  if (prefix.length >= path.length) return false;
  for (var index = 0; index < prefix.length; index++) {
    if (prefix[index] != path[index]) return false;
  }
  return true;
}

/// Applies an RFC 6902 JSON Patch operation list to [document].
Object? applyJsonPatch(Object? document, List<dynamic> patch) {
  var result = _deepCopyJson(document);
  for (var index = 0; index < patch.length; index++) {
    final operation = patch[index];
    final label = 'Patch operation ${index + 1}';
    if (operation is! Map) {
      throw FormatException('$label must be an object.');
    }
    final op = operation['op'];
    final path = operation['path'];
    if (op is! String) {
      throw FormatException('$label is missing a string "op".');
    }
    if (path is! String) {
      throw FormatException('$label is missing a string "path".');
    }
    try {
      switch (op) {
        case 'add':
          if (!operation.containsKey('value')) {
            throw const FormatException('Add operation requires "value".');
          }
          result = _addAt(
            result,
            _parseJsonPointer(path),
            _deepCopyJson(operation['value']),
            path,
          );
        case 'remove':
          final (updated, _) = _removeAt(result, _parseJsonPointer(path), path);
          result = updated;
        case 'replace':
          if (!operation.containsKey('value')) {
            throw const FormatException('Replace operation requires "value".');
          }
          result = _replaceAt(
            result,
            _parseJsonPointer(path),
            _deepCopyJson(operation['value']),
            path,
          );
        case 'move':
          final from = operation['from'];
          if (from is! String) {
            throw const FormatException('Move operation requires "from".');
          }
          final fromTokens = _parseJsonPointer(from);
          final pathTokens = _parseJsonPointer(path);
          if (_isProperPrefix(fromTokens, pathTokens)) {
            throw const FormatException(
              'Cannot move a value into one of its own children.',
            );
          }
          final (updated, moved) = _removeAt(result, fromTokens, from);
          result = _addAt(updated, pathTokens, moved, path);
        case 'copy':
          final from = operation['from'];
          if (from is! String) {
            throw const FormatException('Copy operation requires "from".');
          }
          final fromTokens = _parseJsonPointer(from);
          final value = _deepCopyJson(_getAt(result, fromTokens, from));
          result = _addAt(result, _parseJsonPointer(path), value, path);
        case 'test':
          if (!operation.containsKey('value')) {
            throw const FormatException('Test operation requires "value".');
          }
          final actual = _getAt(result, _parseJsonPointer(path), path);
          if (!_jsonEquals(actual, operation['value'])) {
            throw FormatException('Test operation failed at "$path".');
          }
        default:
          throw FormatException('Unsupported patch operation "$op".');
      }
    } on FormatException catch (error) {
      throw FormatException('$label: ${error.message}');
    }
  }
  return result;
}

/// Applies a JSON Patch array of operations to a JSON document text.
String applyJsonPatchText(String documentText, String patchText) {
  final document = jsonDecode(documentText);
  final patch = jsonDecode(patchText);
  if (patch is! List) {
    throw const FormatException('JSON Patch must be an array of operations.');
  }
  return const JsonEncoder.withIndent(
    '  ',
  ).convert(applyJsonPatch(document, patch));
}

class JsonPatchScreen extends StatefulWidget {
  const JsonPatchScreen({super.key});

  @override
  State<JsonPatchScreen> createState() => _JsonPatchScreenState();
}

class _JsonPatchScreenState extends State<JsonPatchScreen> {
  final _documentController = TextEditingController();
  final _patchController = TextEditingController();
  String _output = '';
  String _error = '';

  @override
  void dispose() {
    _documentController.dispose();
    _patchController.dispose();
    super.dispose();
  }

  void _apply() {
    final documentText = _documentController.text;
    final patchText = _patchController.text;
    if (documentText.trim().isEmpty || patchText.trim().isEmpty) {
      _output = '';
      _error = '';
      return;
    }
    try {
      _output = applyJsonPatchText(documentText, patchText);
      _error = '';
    } catch (error) {
      _output = '';
      _error = 'Patch failed: $error';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('JSON Patch Applier'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Apply an RFC 6902 JSON Patch array (add, remove, replace, '
                  'move, copy, test) to a JSON document using JSON Pointer '
                  'paths.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _documentController,
                  minLines: 4,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace'),
                  onChanged: (_) => setState(_apply),
                  decoration: const InputDecoration(
                    labelText: 'Document JSON',
                    hintText: '{"foo": "bar"}',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _patchController,
                  minLines: 4,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace'),
                  onChanged: (_) => setState(_apply),
                  decoration: const InputDecoration(
                    labelText: 'Patch JSON',
                    hintText: '[{"op": "add", "path": "/baz", "value": "qux"}]',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
                if (_output.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Patched JSON',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 220,
                            child: ThemedCodeEditor(
                              initialValue: _output,
                              onChanged: (_) {},
                              readOnly: true,
                              hint: 'Patched JSON will appear here',
                              minLines: 5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ToolStatusBar(info: [_output.isEmpty ? 'Ready' : 'Patched']),
        ],
      ),
    );
  }
}
