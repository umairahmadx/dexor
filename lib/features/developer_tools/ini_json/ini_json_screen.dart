import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

final _integerPattern = RegExp(r'^[+-]?(?:0|[1-9]\d*)$');
final _numberPattern = RegExp(
  r'^[+-]?(?:(?:\d+\.\d*|\.\d+)(?:[eE][+-]?\d+)?|\d+[eE][+-]?\d+)$',
);
final _inlineCommentPattern = RegExp(r'\s+[;#]');
final _invalidKeyPattern = RegExp(r'[\r\n=;#\[\]]');

Object? _parseIniValue(String raw, int lineNumber) {
  if (raw.isEmpty) return '';
  if (raw.startsWith('"') || raw.startsWith("'")) {
    final quote = raw[0];
    final buffer = StringBuffer();
    var index = 1;
    var closed = false;
    while (index < raw.length) {
      final character = raw[index];
      if (character == r'\') {
        if (index + 1 >= raw.length) {
          throw FormatException(
            'Unterminated escape sequence on line $lineNumber.',
          );
        }
        final next = raw[index + 1];
        buffer.write(switch (next) {
          'n' => '\n',
          'r' => '\r',
          't' => '\t',
          r'\' => r'\',
          '"' => '"',
          "'" => "'",
          _ => next,
        });
        index += 2;
        continue;
      }
      if (character == quote) {
        closed = true;
        index++;
        break;
      }
      buffer.write(character);
      index++;
    }
    if (!closed) {
      throw FormatException('Unterminated quoted value on line $lineNumber.');
    }
    final trailing = raw.substring(index).trim();
    if (trailing.isNotEmpty &&
        !trailing.startsWith(';') &&
        !trailing.startsWith('#')) {
      throw FormatException(
        'Unexpected text after quoted value on line $lineNumber.',
      );
    }
    return buffer.toString();
  }
  var value = raw;
  if (value.startsWith(';') || value.startsWith('#')) return '';
  final comment = _inlineCommentPattern.firstMatch(value);
  if (comment != null) value = value.substring(0, comment.start);
  value = value.trimRight();
  if (value.isEmpty) return '';
  final lower = value.toLowerCase();
  if (lower == 'true') return true;
  if (lower == 'false') return false;
  if (_integerPattern.hasMatch(value)) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  if (_numberPattern.hasMatch(value)) {
    final parsed = double.tryParse(value);
    if (parsed != null && parsed.isFinite) return parsed;
  }
  return value;
}

/// Parses INI text into a JSON-compatible map with nested sections.
Map<String, Object?> parseIni(String input) {
  final result = <String, Object?>{};
  var current = result;
  final lines = input.split(RegExp(r'\r\n|\r|\n'));
  for (var index = 0; index < lines.length; index++) {
    final lineNumber = index + 1;
    final trimmed = lines[index].trim();
    if (trimmed.isEmpty || trimmed.startsWith(';') || trimmed.startsWith('#')) {
      continue;
    }
    if (trimmed.startsWith('[')) {
      final close = trimmed.indexOf(']');
      if (close < 0) {
        throw FormatException(
          'Unterminated section header on line $lineNumber.',
        );
      }
      final trailing = trimmed.substring(close + 1).trim();
      if (trailing.isNotEmpty &&
          !trailing.startsWith(';') &&
          !trailing.startsWith('#')) {
        throw FormatException(
          'Unexpected text after section header on line $lineNumber.',
        );
      }
      final section = trimmed.substring(1, close).trim();
      if (section.isEmpty) {
        throw FormatException(
          'Section name cannot be empty on line $lineNumber.',
        );
      }
      final parts = section.split('.').map((part) => part.trim()).toList();
      if (parts.any(
        (part) =>
            part.isEmpty ||
            part.contains(';') ||
            part.contains('#') ||
            part.contains('[') ||
            part.contains(']'),
      )) {
        throw FormatException(
          'Invalid section name "$section" on line $lineNumber.',
        );
      }
      var container = result;
      for (final part in parts) {
        final existing = container[part];
        if (existing == null) {
          final child = <String, Object?>{};
          container[part] = child;
          container = child;
        } else if (existing is Map<String, Object?>) {
          container = existing;
        } else {
          throw FormatException(
            'Section "$section" conflicts with an existing key on line '
            '$lineNumber.',
          );
        }
      }
      current = container;
      continue;
    }
    final equals = trimmed.indexOf('=');
    if (equals < 0) {
      throw FormatException('Expected "key = value" on line $lineNumber.');
    }
    final key = trimmed.substring(0, equals).trim();
    if (key.isEmpty) {
      throw FormatException('Key cannot be empty on line $lineNumber.');
    }
    if (key.contains('[') || key.contains(']')) {
      throw FormatException('Invalid key "$key" on line $lineNumber.');
    }
    final rawValue = trimmed.substring(equals + 1).trimLeft();
    current[key] = _parseIniValue(rawValue, lineNumber);
  }
  return result;
}

/// Converts INI text to pretty-printed JSON.
String iniToJsonText(String input) {
  return const JsonEncoder.withIndent('  ').convert(parseIni(input));
}

String _validateIniKey(String key, {required bool sectionSegment}) {
  if (key.isEmpty) {
    throw const FormatException('INI keys cannot be empty.');
  }
  if (key != key.trim()) {
    throw FormatException(
      'INI key "$key" cannot have leading or trailing whitespace.',
    );
  }
  if (_invalidKeyPattern.hasMatch(key)) {
    throw FormatException('Invalid INI key "$key".');
  }
  if (sectionSegment && key.contains('.')) {
    throw FormatException(
      'INI section or nested object key "$key" cannot contain a period.',
    );
  }
  return key;
}

bool _coercesToNumber(String value) {
  if (_integerPattern.hasMatch(value) && int.tryParse(value) != null) {
    return true;
  }
  if (_numberPattern.hasMatch(value)) {
    final parsed = double.tryParse(value);
    if (parsed != null && parsed.isFinite) return true;
  }
  return false;
}

bool _needsQuotes(String value) {
  if (value.isEmpty) return true;
  if (value.trim() != value) return true;
  if (RegExp(r'''[\r\n;#"']''').hasMatch(value)) return true;
  final lower = value.toLowerCase();
  if (lower == 'true' || lower == 'false') return true;
  return _coercesToNumber(value);
}

String _quoteIniString(String value) {
  final escaped = value
      .replaceAll(r'\', r'\\')
      .replaceAll('"', r'\"')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r')
      .replaceAll('\t', r'\t');
  return '"$escaped"';
}

String _formatIniValue(Object? value) {
  if (value is String) {
    return _needsQuotes(value) ? _quoteIniString(value) : value;
  }
  if (value is bool) return value ? 'true' : 'false';
  if (value is int) return value.toString();
  if (value is double) {
    if (!value.isFinite) {
      throw const FormatException('INI numeric values must be finite.');
    }
    return value.toString();
  }
  if (value == null) {
    throw const FormatException('INI values cannot be null.');
  }
  if (value is List) {
    throw const FormatException('INI values cannot be arrays.');
  }
  throw FormatException('Unsupported INI value: $value');
}

void _writeIniSection(
  Map<String, dynamic> map,
  String path,
  List<String> lines,
) {
  if (lines.isNotEmpty) lines.add('');
  lines.add('[$path]');
  final scalarEntries = <MapEntry<String, dynamic>>[];
  final nestedEntries = <MapEntry<String, dynamic>>[];
  for (final entry in map.entries) {
    _validateIniKey(entry.key, sectionSegment: entry.value is Map);
    if (entry.value is Map) {
      nestedEntries.add(entry);
    } else {
      scalarEntries.add(entry);
    }
  }
  for (final entry in scalarEntries) {
    lines.add('${entry.key} = ${_formatIniValue(entry.value)}');
  }
  for (final entry in nestedEntries) {
    final nested = Map<String, dynamic>.from(entry.value as Map);
    _writeIniSection(nested, '$path.${entry.key}', lines);
  }
}

/// Converts a JSON object to INI text, nesting dotted sections for objects.
String jsonToIniText(String json) {
  final dynamic decoded = jsonDecode(json);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException(
      'JSON root must be an object to convert to INI.',
    );
  }
  final lines = <String>[];
  final scalarEntries = <MapEntry<String, dynamic>>[];
  final sectionEntries = <MapEntry<String, dynamic>>[];
  for (final entry in decoded.entries) {
    _validateIniKey(entry.key, sectionSegment: entry.value is Map);
    if (entry.value is Map) {
      sectionEntries.add(entry);
    } else {
      scalarEntries.add(entry);
    }
  }
  for (final entry in scalarEntries) {
    lines.add('${entry.key} = ${_formatIniValue(entry.value)}');
  }
  for (final entry in sectionEntries) {
    final section = Map<String, dynamic>.from(entry.value as Map);
    _writeIniSection(section, entry.key, lines);
  }
  return lines.join('\n');
}

class IniJsonScreen extends StatefulWidget {
  const IniJsonScreen({super.key});

  @override
  State<IniJsonScreen> createState() => _IniJsonScreenState();
}

class _IniJsonScreenState extends State<IniJsonScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  String _status = '';
  bool _toJson = true;

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _status = '';
      });
      return;
    }
    try {
      final output = _toJson ? iniToJsonText(_input) : jsonToIniText(_input);
      setState(() {
        _output = output;
        _error = '';
        _status = _toJson ? 'INI → JSON' : 'JSON → INI';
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
      _toJson = !_toJson;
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
        title: const Text('INI ↔ JSON'),
        actions: [
          IconButton(
            tooltip: _toJson ? 'Switch to JSON → INI' : 'Switch to INI → JSON',
            icon: const Icon(Icons.swap_horiz),
            onPressed: _toggleDirection,
          ),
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
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _toJson ? 'INI' : 'JSON',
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
                        hint: _toJson ? 'Paste INI...' : 'Paste JSON...',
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
                        _toJson ? 'JSON' : 'INI',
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
                        hint: 'Converted output will appear here',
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
