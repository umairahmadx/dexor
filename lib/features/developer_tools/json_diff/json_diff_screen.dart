import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum JsonChangeType { added, removed, changed }

class JsonChange {
  const JsonChange({
    required this.path,
    required this.type,
    this.oldValue,
    this.newValue,
  });

  final String path;
  final JsonChangeType type;
  final dynamic oldValue;
  final dynamic newValue;

  String get symbol => switch (type) {
    JsonChangeType.added => '+',
    JsonChangeType.removed => '-',
    JsonChangeType.changed => '~',
  };

  String format() {
    return switch (type) {
      JsonChangeType.added => '+ $path: ${_formatValue(newValue)}',
      JsonChangeType.removed => '- $path: ${_formatValue(oldValue)}',
      JsonChangeType.changed =>
        '~ $path: ${_formatValue(oldValue)} → ${_formatValue(newValue)}',
    };
  }
}

String _formatValue(dynamic value) {
  try {
    return jsonEncode(value);
  } catch (_) {
    return value.toString();
  }
}

bool _jsonEqual(dynamic a, dynamic b) {
  if (a is num && b is num) return a == b;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (!_jsonEqual(a[index], b[index])) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || !_jsonEqual(a[key], b[key])) return false;
    }
    return true;
  }
  return a == b;
}

String _jsonPathChild(String parent, String key) {
  if (RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$').hasMatch(key)) {
    return '$parent.$key';
  }
  final escaped = key.replaceAll(r'\', r'\\').replaceAll("'", r"\'");
  return "$parent['$escaped']";
}

void _diffValues(
  dynamic original,
  dynamic modified,
  String path,
  List<JsonChange> changes,
) {
  if (_jsonEqual(original, modified)) return;
  if (original is Map && modified is Map) {
    final keys = <String>[];
    final seen = <String>{};
    for (final key in original.keys) {
      final text = key.toString();
      if (seen.add(text)) keys.add(text);
    }
    for (final key in modified.keys) {
      final text = key.toString();
      if (seen.add(text)) keys.add(text);
    }
    for (final key in keys) {
      final childPath = _jsonPathChild(path, key);
      final inOriginal = original.containsKey(key);
      final inModified = modified.containsKey(key);
      if (!inOriginal) {
        changes.add(
          JsonChange(
            path: childPath,
            type: JsonChangeType.added,
            newValue: modified[key],
          ),
        );
      } else if (!inModified) {
        changes.add(
          JsonChange(
            path: childPath,
            type: JsonChangeType.removed,
            oldValue: original[key],
          ),
        );
      } else {
        _diffValues(original[key], modified[key], childPath, changes);
      }
    }
    return;
  }
  if (original is List && modified is List) {
    final length = original.length > modified.length
        ? original.length
        : modified.length;
    for (var index = 0; index < length; index++) {
      final childPath = '$path[$index]';
      if (index >= original.length) {
        changes.add(
          JsonChange(
            path: childPath,
            type: JsonChangeType.added,
            newValue: modified[index],
          ),
        );
      } else if (index >= modified.length) {
        changes.add(
          JsonChange(
            path: childPath,
            type: JsonChangeType.removed,
            oldValue: original[index],
          ),
        );
      } else {
        _diffValues(original[index], modified[index], childPath, changes);
      }
    }
    return;
  }
  changes.add(
    JsonChange(
      path: path,
      type: JsonChangeType.changed,
      oldValue: original,
      newValue: modified,
    ),
  );
}

/// Returns the structural differences between two decoded JSON values.
List<JsonChange> diffJson(dynamic original, dynamic modified) {
  final changes = <JsonChange>[];
  _diffValues(original, modified, r'$', changes);
  return changes;
}

/// Formats diff changes as one human-readable line per difference.
String formatJsonDiff(List<JsonChange> changes) {
  if (changes.isEmpty) return 'No differences found.';
  return changes.map((change) => change.format()).join('\n');
}

class JsonDiffScreen extends StatefulWidget {
  const JsonDiffScreen({super.key});

  @override
  State<JsonDiffScreen> createState() => _JsonDiffScreenState();
}

class _JsonDiffScreenState extends State<JsonDiffScreen> {
  String _originalInput = '';
  String _modifiedInput = '';
  String _output = '';
  String _error = '';
  int _changeCount = 0;

  void _compare() {
    if (_originalInput.trim().isEmpty && _modifiedInput.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _changeCount = 0;
      });
      return;
    }
    try {
      final original = jsonDecode(_originalInput);
      final modified = jsonDecode(_modifiedInput);
      final changes = diffJson(original, modified);
      setState(() {
        _output = formatJsonDiff(changes);
        _changeCount = changes.length;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _changeCount = 0;
        _error = 'Invalid JSON: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('JSON Diff'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Original JSON',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: ThemedCodeEditor(
                        initialValue: _originalInput,
                        onChanged: (value) {
                          _originalInput = value;
                          _compare();
                        },
                        hint: '{"name":"Ada","age":30,"tags":["a","b"]}',
                        minLines: 3,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Modified JSON',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: ThemedCodeEditor(
                        initialValue: _modifiedInput,
                        onChanged: (value) {
                          _modifiedInput = value;
                          _compare();
                        },
                        hint: '{"name":"Ada","age":31,"tags":["a","c"]}',
                        minLines: 3,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Differences',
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
                        hint: 'Differences will appear here',
                        minLines: 4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              if (_error.isNotEmpty)
                'Invalid input'
              else if (_output.isEmpty)
                'Waiting for two JSON values'
              else
                '$_changeCount difference${_changeCount == 1 ? '' : 's'}',
              '${_originalInput.length + _modifiedInput.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
