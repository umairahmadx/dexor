import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Flattens nested JSON objects and arrays into a single-level path map.
Map<String, dynamic> flattenJson(Object? value, {String separator = '.'}) {
  if (separator.isEmpty) {
    throw ArgumentError('Separator cannot be empty.');
  }
  final result = <String, dynamic>{};
  void visit(Object? node, String path) {
    if (node is Map) {
      if (node.isEmpty) {
        result[path] = <String, dynamic>{};
        return;
      }
      for (final entry in node.entries) {
        final key = '${entry.key}';
        final childPath = path.isEmpty ? key : '$path$separator$key';
        visit(entry.value, childPath);
      }
      return;
    }
    if (node is List) {
      if (node.isEmpty) {
        result[path] = <dynamic>[];
        return;
      }
      for (var index = 0; index < node.length; index++) {
        final childPath = path.isEmpty ? '$index' : '$path$separator$index';
        visit(node[index], childPath);
      }
      return;
    }
    result[path] = node;
  }

  visit(value, '');
  return result;
}

/// Rebuilds nested JSON from a flattened path map. Numeric keys are restored
/// as arrays when they form a complete 0..n-1 sequence.
Object? unflattenJson(Map<String, dynamic> flat, {String separator = '.'}) {
  if (separator.isEmpty) {
    throw ArgumentError('Separator cannot be empty.');
  }
  final root = <String, dynamic>{};
  for (final entry in flat.entries) {
    if (entry.key.isEmpty) {
      if (flat.length == 1) return entry.value;
      throw const FormatException(
        'Empty path conflicts with other flattened keys.',
      );
    }
    final parts = entry.key.split(separator);
    if (parts.any((part) => part.isEmpty)) {
      throw FormatException('Invalid flattened path "${entry.key}".');
    }
    var container = root;
    for (var index = 0; index < parts.length - 1; index++) {
      final part = parts[index];
      final existing = container[part];
      if (existing == null) {
        final child = <String, dynamic>{};
        container[part] = child;
        container = child;
      } else if (existing is Map<String, dynamic>) {
        container = existing;
      } else {
        throw FormatException(
          'Path conflict at "${parts.sublist(0, index + 1).join(separator)}".',
        );
      }
    }
    final leaf = parts.last;
    if (container.containsKey(leaf)) {
      throw FormatException('Duplicate or conflicting path "${entry.key}".');
    }
    container[leaf] = entry.value;
  }
  Object? convert(Object? node) {
    if (node is Map<String, dynamic>) {
      if (node.isEmpty) return <String, dynamic>{};
      final keys = node.keys.toList();
      final allNumeric = keys.every(
        (key) => RegExp(r'^(?:0|[1-9]\d*)$').hasMatch(key),
      );
      if (allNumeric) {
        final numbers = keys.map(int.parse).toList()..sort();
        var sequential = numbers.first == 0;
        for (var index = 0; index < numbers.length; index++) {
          if (numbers[index] != index) {
            sequential = false;
            break;
          }
        }
        if (sequential) {
          return [
            for (var index = 0; index < numbers.length; index++)
              convert(node['$index']),
          ];
        }
      }
      return {
        for (final entry in node.entries) entry.key: convert(entry.value),
      };
    }
    return node;
  }

  return convert(root);
}

/// Flattens JSON text into a single-level JSON object.
String flattenJsonText(String input, {String separator = '.'}) {
  final decoded = jsonDecode(input);
  return const JsonEncoder.withIndent(
    '  ',
  ).convert(flattenJson(decoded, separator: separator));
}

/// Unflattens a single-level JSON object into nested JSON.
String unflattenJsonText(String input, {String separator = '.'}) {
  final decoded = jsonDecode(input);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Flat JSON input must be a JSON object.');
  }
  return const JsonEncoder.withIndent(
    '  ',
  ).convert(unflattenJson(decoded, separator: separator));
}

class JsonFlattenScreen extends StatefulWidget {
  const JsonFlattenScreen({super.key});

  @override
  State<JsonFlattenScreen> createState() => _JsonFlattenScreenState();
}

class _JsonFlattenScreenState extends State<JsonFlattenScreen> {
  final _separatorController = TextEditingController(text: '.');
  String _input = '';
  String _output = '';
  String _error = '';
  String _status = '';
  bool _flatten = true;

  @override
  void dispose() {
    _separatorController.dispose();
    super.dispose();
  }

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _status = '';
      });
      return;
    }
    final separator = _separatorController.text;
    if (separator.isEmpty) {
      setState(() {
        _output = '';
        _error = 'Conversion failed: Separator cannot be empty.';
        _status = 'Error';
      });
      return;
    }
    try {
      final output = _flatten
          ? flattenJsonText(_input, separator: separator)
          : unflattenJsonText(_input, separator: separator);
      setState(() {
        _output = output;
        _error = '';
        _status = _flatten ? 'Flatten' : 'Unflatten';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = 'Conversion failed: $error';
        _status = 'Error';
      });
    }
  }

  void _toggleDirection() {
    setState(() {
      _flatten = !_flatten;
      if (_output.isNotEmpty && _error.isEmpty) {
        final previousInput = _input;
        _input = _output;
        _output = previousInput;
      } else {
        _output = '';
      }
      _error = '';
      _status = '';
    });
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('JSON Flatten & Unflatten'),
        actions: [
          IconButton(
            tooltip: _flatten ? 'Switch to unflatten' : 'Switch to flatten',
            icon: const Icon(Icons.swap_horiz),
            onPressed: _toggleDirection,
          ),
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                SizedBox(
                  width: 150,
                  child: TextField(
                    controller: _separatorController,
                    onChanged: (_) => setState(_convert),
                    decoration: const InputDecoration(
                      labelText: 'Key separator',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _flatten
                        ? 'Nested JSON paths are joined into flat keys.'
                        : 'Dotted keys are rebuilt into nested objects/arrays.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _flatten ? 'Nested JSON' : 'Flat JSON',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _input,
                        onChanged: (value) {
                          setState(() => _input = value);
                          _convert();
                        },
                        hint: _flatten
                            ? 'Paste nested JSON...'
                            : 'Paste flat JSON...',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _flatten ? 'Flat JSON' : 'Nested JSON',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Converted JSON will appear here',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              _status.isEmpty ? 'Ready' : _status,
              '${_input.split('\n').length} input lines',
            ],
          ),
        ],
      ),
    );
  }
}
