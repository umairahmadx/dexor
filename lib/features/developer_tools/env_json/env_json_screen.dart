import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

final _envKeyPattern = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');
final _safeEnvValuePattern = RegExp(r'^[A-Za-z0-9_./:@%+,-]+$');

bool _isValidEnvKey(String key) => _envKeyPattern.hasMatch(key);

/// Parses a dotenv document into an ordered string map.
Map<String, String> parseEnvMap(String input) {
  var text = input;
  if (text.startsWith('\uFEFF')) text = text.substring(1);
  final lines = text.split(RegExp(r'\r\n|\r|\n'));
  final values = <String, String>{};
  var index = 0;
  while (index < lines.length) {
    final lineNumber = index + 1;
    var working = lines[index].trim();
    index++;
    if (working.isEmpty || working.startsWith('#')) continue;
    if (working.startsWith('export')) {
      final remainder = working.substring(6);
      if (remainder.startsWith(' ') || remainder.startsWith('\t')) {
        working = remainder.trimLeft();
      }
    }
    final equals = working.indexOf('=');
    if (equals <= 0) {
      throw FormatException(
        'Invalid .env line $lineNumber: expected KEY=VALUE.',
      );
    }
    final key = working.substring(0, equals).trim();
    if (!_isValidEnvKey(key)) {
      throw FormatException(
        'Invalid environment variable name "$key" on line $lineNumber.',
      );
    }
    final rawValue = working.substring(equals + 1).trimLeft();
    if (rawValue.isEmpty) {
      values[key] = '';
      continue;
    }
    final first = rawValue[0];
    if (first == '"' || first == "'") {
      final parsed = _readQuotedValue(
        rawValue.substring(1),
        first,
        lines,
        index,
        lineNumber,
      );
      index = parsed.nextIndex;
      values[key] = parsed.value;
    } else {
      values[key] = _parseUnquotedValue(rawValue);
    }
  }
  return values;
}

({String value, int nextIndex}) _readQuotedValue(
  String first,
  String quote,
  List<String> lines,
  int nextIndex,
  int lineNumber,
) {
  final buffer = StringBuffer();
  var current = first;
  var lineIndex = nextIndex;
  final doubleQuoted = quote == '"';
  while (true) {
    var offset = 0;
    while (offset < current.length) {
      final character = current[offset];
      if (doubleQuoted && character == '\\' && offset + 1 < current.length) {
        final escaped = current[offset + 1];
        buffer.write(switch (escaped) {
          'n' => '\n',
          'r' => '\r',
          't' => '\t',
          _ => escaped,
        });
        offset += 2;
        continue;
      }
      if (!doubleQuoted &&
          character == '\\' &&
          offset + 1 < current.length &&
          current[offset + 1] == "'") {
        buffer.write("'");
        offset += 2;
        continue;
      }
      if (character == quote) {
        final trailing = current.substring(offset + 1).trim();
        if (trailing.isNotEmpty && !trailing.startsWith('#')) {
          throw FormatException(
            'Unexpected content after quoted value on line $lineNumber.',
          );
        }
        return (value: buffer.toString(), nextIndex: lineIndex);
      }
      buffer.write(character);
      offset++;
    }
    buffer.write('\n');
    if (lineIndex >= lines.length) {
      throw FormatException(
        'Unterminated quoted value starting on line $lineNumber.',
      );
    }
    current = lines[lineIndex];
    lineIndex++;
  }
}

String _parseUnquotedValue(String raw) {
  var end = raw.length;
  for (var index = 0; index < raw.length; index++) {
    if (raw[index] == '#' &&
        (index == 0 || raw[index - 1] == ' ' || raw[index - 1] == '\t')) {
      end = index;
      break;
    }
  }
  return raw.substring(0, end).trimRight();
}

String _formatEnvValue(String value) {
  if (value.isEmpty) return '';
  if (_safeEnvValuePattern.hasMatch(value)) return value;
  final escaped = value
      .replaceAll('\\', r'\\')
      .replaceAll('"', r'\"')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r')
      .replaceAll('\t', r'\t');
  return '"$escaped"';
}

/// Converts dotenv text to JSON, optionally pretty-printed.
String envToJsonText(String envText, {bool pretty = true}) {
  final values = parseEnvMap(envText);
  if (pretty) return const JsonEncoder.withIndent('  ').convert(values);
  return jsonEncode(values);
}

/// Converts a JSON object to dotenv text.
String jsonToEnvText(String jsonText) {
  if (jsonText.trim().isEmpty) return '';
  final dynamic decoded;
  try {
    decoded = jsonDecode(jsonText);
  } catch (error) {
    throw FormatException('Invalid JSON: $error');
  }
  if (decoded is! Map) {
    throw const FormatException(
      'JSON root must be an object of key/value pairs.',
    );
  }
  final lines = <String>[];
  for (final entry in decoded.entries) {
    final key = entry.key.toString();
    if (!_isValidEnvKey(key)) {
      throw FormatException('Invalid environment variable name "$key".');
    }
    final value = entry.value;
    final String rendered;
    if (value == null) {
      rendered = '';
    } else if (value is String) {
      rendered = _formatEnvValue(value);
    } else if (value is num || value is bool) {
      rendered = value.toString();
    } else {
      throw FormatException(
        'Value for "$key" must be a string, number, boolean, or null.',
      );
    }
    lines.add('$key=$rendered');
  }
  return lines.join('\n');
}

class EnvJsonScreen extends StatefulWidget {
  const EnvJsonScreen({super.key});

  @override
  State<EnvJsonScreen> createState() => _EnvJsonScreenState();
}

class _EnvJsonScreenState extends State<EnvJsonScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _envToJson = true;
  bool _pretty = true;

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = _envToJson
          ? envToJsonText(_input, pretty: _pretty)
          : jsonToEnvText(_input);
      setState(() {
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'Conversion error: ${error.message}'
            : 'Error: $error';
      });
    }
  }

  void _swap() {
    setState(() {
      _envToJson = !_envToJson;
      if (_output.isNotEmpty && _error.isEmpty) {
        final previous = _input;
        _input = _output;
        _output = previous;
      } else {
        _output = '';
      }
      _error = '';
    });
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('.env ↔ JSON'),
        actions: [
          IconButton(
            tooltip: _envToJson
                ? 'Switch to JSON → .env'
                : 'Switch to .env → JSON',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          if (_envToJson)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: FilterChip(
                label: const Text('Pretty print'),
                selected: _pretty,
                onSelected: (value) {
                  setState(() => _pretty = value);
                  _convert();
                },
              ),
            ),
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _envToJson ? '.env input' : 'JSON input',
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
                          _input = value;
                          _convert();
                        },
                        hint: _envToJson
                            ? '# App settings\nAPI_URL=https://example.com\nGREETING="Hello world"'
                            : '{"API_URL": "https://example.com", "GREETING": "Hello world"}',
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
                        _envToJson ? 'JSON output' : '.env output',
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
              _envToJson ? '.env → JSON' : 'JSON → .env',
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
              '${_output.length} chars out',
            ],
          ),
        ],
      ),
    );
  }
}
