import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _TomlParser {
  _TomlParser(this.input);

  final String input;
  int index = 0;
  final Map<String, dynamic> root = <String, dynamic>{};
  Map<String, dynamic> current = <String, dynamic>{};

  void parse() {
    current = root;
    while (true) {
      _skipWhitespaceAndComments();
      if (index >= input.length) break;
      if (input[index] == '[') {
        _parseHeader();
      } else {
        final path = _parseKeyPath();
        _skipHorizontalWhitespace();
        _expect('=');
        _skipHorizontalWhitespace();
        final value = _parseValue();
        _assign(current, path, value);
        _expectLineEnd();
      }
    }
  }

  void _expect(String char) {
    if (index >= input.length || input[index] != char) {
      throw FormatException('Expected "$char" at offset $index.');
    }
    index++;
  }

  void _expectLineEnd() {
    _skipHorizontalWhitespace();
    if (index < input.length && input[index] == '#') {
      while (index < input.length && input[index] != '\n') {
        index++;
      }
    }
    if (index < input.length && input[index] != '\n' && input[index] != '\r') {
      throw FormatException('Unexpected trailing content at offset $index.');
    }
  }

  void _skipHorizontalWhitespace() {
    while (index < input.length &&
        (input[index] == ' ' || input[index] == '\t')) {
      index++;
    }
  }

  void _skipWhitespaceAndComments() {
    while (index < input.length) {
      final char = input[index];
      if (char == ' ' || char == '\t' || char == '\n' || char == '\r') {
        index++;
      } else if (char == '#') {
        while (index < input.length && input[index] != '\n') {
          index++;
        }
      } else {
        break;
      }
    }
  }

  void _parseHeader() {
    final arrayTable = input.startsWith('[[', index);
    index += arrayTable ? 2 : 1;
    _skipHorizontalWhitespace();
    final path = _parseKeyPath();
    _skipHorizontalWhitespace();
    _expect(']');
    if (arrayTable) _expect(']');
    _expectLineEnd();
    if (arrayTable) {
      final parent = _resolveParent(path.sublist(0, path.length - 1));
      final key = path.last;
      final existing = parent[key];
      late final List<dynamic> list;
      if (existing == null) {
        list = <dynamic>[];
        parent[key] = list;
      } else if (existing is List) {
        list = existing;
      } else {
        throw FormatException('Key "$key" is not an array of tables.');
      }
      final table = <String, dynamic>{};
      list.add(table);
      current = table;
    } else {
      final parent = _resolveParent(path.sublist(0, path.length - 1));
      final key = path.last;
      final existing = parent[key];
      if (existing == null) {
        final table = <String, dynamic>{};
        parent[key] = table;
        current = table;
      } else if (existing is Map) {
        current = Map<String, dynamic>.from(existing);
        parent[key] = current;
      } else {
        throw FormatException('Key "$key" is not a table.');
      }
    }
  }

  Map<String, dynamic> _resolveParent(List<String> segments) {
    var container = root;
    for (final segment in segments) {
      final value = container[segment];
      if (value == null) {
        final child = <String, dynamic>{};
        container[segment] = child;
        container = child;
      } else if (value is Map) {
        final child = Map<String, dynamic>.from(value);
        container[segment] = child;
        container = child;
      } else if (value is List) {
        if (value.isEmpty || value.last is! Map) {
          throw FormatException('Key "$segment" is not a table.');
        }
        final child = Map<String, dynamic>.from(value.last as Map);
        value[value.length - 1] = child;
        container = child;
      } else {
        throw FormatException('Key "$segment" is not a table.');
      }
    }
    return container;
  }

  void _assign(Map<String, dynamic> table, List<String> path, dynamic value) {
    var container = table;
    for (final segment in path.sublist(0, path.length - 1)) {
      final existing = container[segment];
      if (existing == null) {
        final child = <String, dynamic>{};
        container[segment] = child;
        container = child;
      } else if (existing is Map) {
        final child = Map<String, dynamic>.from(existing);
        container[segment] = child;
        container = child;
      } else {
        throw FormatException('Key "$segment" is not a table.');
      }
    }
    final key = path.last;
    if (container.containsKey(key)) {
      throw FormatException('Duplicate key "${path.join('.')}".');
    }
    container[key] = value;
  }

  List<String> _parseKeyPath() {
    final parts = <String>[];
    while (true) {
      _skipHorizontalWhitespace();
      if (index >= input.length) {
        throw const FormatException('Unexpected end of input in key.');
      }
      final char = input[index];
      if (char == '"') {
        parts.add(_parseBasicString());
      } else if (char == "'") {
        parts.add(_parseLiteralString());
      } else {
        final start = index;
        while (index < input.length &&
            RegExp(r'[A-Za-z0-9_-]').hasMatch(input[index])) {
          index++;
        }
        if (start == index) {
          throw FormatException('Invalid key at offset $index.');
        }
        parts.add(input.substring(start, index));
      }
      _skipHorizontalWhitespace();
      if (index < input.length && input[index] == '.') {
        index++;
        continue;
      }
      break;
    }
    return parts;
  }

  dynamic _parseValue() {
    if (index >= input.length) {
      throw const FormatException('Unexpected end of input in value.');
    }
    final char = input[index];
    if (char == '"') {
      if (input.startsWith('"""', index)) return _parseMultilineBasicString();
      return _parseBasicString();
    }
    if (char == "'") {
      if (input.startsWith("'''", index)) {
        return _parseMultilineLiteralString();
      }
      return _parseLiteralString();
    }
    if (char == '[') return _parseArray();
    if (char == '{') return _parseInlineTable();
    final start = index;
    while (index < input.length &&
        !',]}#\n\r'.contains(input[index]) &&
        input[index] != ' ' &&
        input[index] != '\t') {
      index++;
    }
    final token = input.substring(start, index).trim();
    if (token.isEmpty) {
      throw FormatException('Expected a value at offset $start.');
    }
    return _parsePrimitive(token);
  }

  dynamic _parsePrimitive(String token) {
    if (token == 'true') return true;
    if (token == 'false') return false;
    if (token == 'inf' ||
        token == '+inf' ||
        token == '-inf' ||
        token == 'nan' ||
        token == '+nan' ||
        token == '-nan') {
      throw const FormatException(
        'Infinity and NaN cannot be represented in JSON.',
      );
    }
    final cleaned = token.replaceAll('_', '');
    if (cleaned.startsWith('0x') ||
        cleaned.startsWith('0o') ||
        cleaned.startsWith('0b')) {
      final radix = cleaned[1] == 'x'
          ? 16
          : cleaned[1] == 'o'
          ? 8
          : 2;
      final parsed = int.tryParse(cleaned.substring(2), radix: radix);
      if (parsed == null) throw FormatException('Invalid integer "$token".');
      return parsed;
    }
    if (RegExp(r'^[+-]?\d+$').hasMatch(cleaned)) {
      final parsed = int.tryParse(cleaned);
      if (parsed == null) throw FormatException('Invalid integer "$token".');
      return parsed;
    }
    if (RegExp(
      r'^[+-]?(\d+(\.\d*)?|\.\d+)([eE][+-]?\d+)?$',
    ).hasMatch(cleaned)) {
      final parsed = double.tryParse(cleaned);
      if (parsed == null) throw FormatException('Invalid float "$token".');
      return parsed;
    }
    if (RegExp(
          r'^\d{4}-\d{2}-\d{2}([Tt ]\d{2}:\d{2}(:\d{2}(\.\d+)?)?([Zz]|[+-]\d{2}:\d{2})?)?$',
        ).hasMatch(token) ||
        RegExp(r'^\d{2}:\d{2}(:\d{2}(\.\d+)?)?$').hasMatch(token)) {
      return token;
    }
    throw FormatException('Invalid TOML value "$token".');
  }

  String _parseBasicString() {
    _expect('"');
    final buffer = StringBuffer();
    while (index < input.length) {
      final char = input[index++];
      if (char == '"') return buffer.toString();
      if (char == '\n' || char == '\r') {
        throw const FormatException('Unterminated string.');
      }
      if (char == r'\') {
        buffer.write(_parseEscape());
      } else {
        buffer.write(char);
      }
    }
    throw const FormatException('Unterminated string.');
  }

  String _parseEscape() {
    if (index >= input.length) {
      throw const FormatException('Unterminated escape sequence.');
    }
    final char = input[index++];
    switch (char) {
      case 'b':
        return '\b';
      case 't':
        return '\t';
      case 'n':
        return '\n';
      case 'f':
        return '\f';
      case 'r':
        return '\r';
      case '"':
        return '"';
      case r'\':
        return r'\';
      case 'u':
        return String.fromCharCode(_parseHex(4));
      case 'U':
        return String.fromCharCode(_parseHex(8));
      default:
        throw FormatException('Invalid escape "\\$char".');
    }
  }

  int _parseHex(int length) {
    if (index + length > input.length) {
      throw const FormatException('Invalid unicode escape.');
    }
    final value = int.tryParse(
      input.substring(index, index + length),
      radix: 16,
    );
    if (value == null) throw const FormatException('Invalid unicode escape.');
    index += length;
    return value;
  }

  String _parseMultilineBasicString() {
    index += 3;
    if (index < input.length && input[index] == '\r') index++;
    if (index < input.length && input[index] == '\n') index++;
    final buffer = StringBuffer();
    while (index < input.length) {
      if (input.startsWith('"""', index)) {
        index += 3;
        return buffer.toString();
      }
      final char = input[index++];
      if (char == r'\') {
        if (index < input.length &&
            (input[index] == ' ' ||
                input[index] == '\t' ||
                input[index] == '\n' ||
                input[index] == '\r')) {
          while (index < input.length && input[index].trim().isEmpty) {
            index++;
          }
          continue;
        }
        buffer.write(_parseEscape());
      } else {
        buffer.write(char);
      }
    }
    throw const FormatException('Unterminated multiline string.');
  }

  String _parseLiteralString() {
    _expect("'");
    final start = index;
    while (index < input.length) {
      final char = input[index++];
      if (char == "'") return input.substring(start, index - 1);
      if (char == '\n' || char == '\r') {
        throw const FormatException('Unterminated literal string.');
      }
    }
    throw const FormatException('Unterminated literal string.');
  }

  String _parseMultilineLiteralString() {
    index += 3;
    if (index < input.length && input[index] == '\r') index++;
    if (index < input.length && input[index] == '\n') index++;
    final start = index;
    while (index < input.length) {
      if (input.startsWith("'''", index)) {
        final value = input.substring(start, index);
        index += 3;
        return value;
      }
      index++;
    }
    throw const FormatException('Unterminated multiline literal string.');
  }

  List<dynamic> _parseArray() {
    _expect('[');
    final values = <dynamic>[];
    while (true) {
      _skipWhitespaceAndComments();
      if (index >= input.length) {
        throw const FormatException('Unterminated array.');
      }
      if (input[index] == ']') {
        index++;
        return values;
      }
      values.add(_parseValue());
      _skipWhitespaceAndComments();
      if (index >= input.length) {
        throw const FormatException('Unterminated array.');
      }
      if (input[index] == ',') {
        index++;
        continue;
      }
      if (input[index] == ']') {
        index++;
        return values;
      }
      throw FormatException('Expected "," or "]" at offset $index.');
    }
  }

  Map<String, dynamic> _parseInlineTable() {
    _expect('{');
    final table = <String, dynamic>{};
    while (true) {
      _skipHorizontalWhitespace();
      if (index >= input.length) {
        throw const FormatException('Unterminated inline table.');
      }
      if (input[index] == '}') {
        index++;
        return table;
      }
      final path = _parseKeyPath();
      _skipHorizontalWhitespace();
      _expect('=');
      _skipHorizontalWhitespace();
      _assign(table, path, _parseValue());
      _skipHorizontalWhitespace();
      if (index >= input.length) {
        throw const FormatException('Unterminated inline table.');
      }
      if (input[index] == ',') {
        index++;
        continue;
      }
      if (input[index] == '}') {
        index++;
        return table;
      }
      throw FormatException('Expected "," or "}" at offset $index.');
    }
  }
}

String tomlToJsonText(String toml, {bool pretty = true}) {
  if (toml.trim().isEmpty) return '';
  final parser = _TomlParser(toml)..parse();
  final encoder = pretty
      ? const JsonEncoder.withIndent('  ')
      : const JsonEncoder();
  return encoder.convert(parser.root);
}

String _escapeTomlString(String value) {
  final buffer = StringBuffer('"');
  for (final rune in value.runes) {
    switch (rune) {
      case 0x08:
        buffer.write(r'\b');
      case 0x09:
        buffer.write(r'\t');
      case 0x0A:
        buffer.write(r'\n');
      case 0x0C:
        buffer.write(r'\f');
      case 0x0D:
        buffer.write(r'\r');
      case 0x22:
        buffer.write(r'\"');
      case 0x5C:
        buffer.write(r'\\');
      default:
        if (rune < 0x20 || rune == 0x7F) {
          buffer.write(r'\u');
          buffer.write(rune.toRadixString(16).padLeft(4, '0'));
        } else {
          buffer.writeCharCode(rune);
        }
    }
  }
  buffer.write('"');
  return buffer.toString();
}

String _tomlKey(String key) {
  if (RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(key)) return key;
  return _escapeTomlString(key);
}

String _tomlPath(List<String> parts) => parts.map(_tomlKey).join('.');

String _tomlInlineValue(dynamic value) {
  if (value == null) {
    throw const FormatException('TOML cannot represent null values.');
  }
  if (value is String) return _escapeTomlString(value);
  if (value is bool) return value ? 'true' : 'false';
  if (value is int) return value.toString();
  if (value is double) {
    if (value.isNaN || value.isInfinite) {
      throw const FormatException(
        'Infinity and NaN cannot be represented in TOML.',
      );
    }
    final text = value.toString();
    return text.contains('.') || text.contains('e') || text.contains('E')
        ? text
        : '$text.0';
  }
  if (value is List) {
    return '[${value.map(_tomlInlineValue).join(', ')}]';
  }
  if (value is Map) {
    final entries = value.entries
        .map(
          (entry) =>
              '${_tomlKey(entry.key.toString())} = ${_tomlInlineValue(entry.value)}',
        )
        .join(', ');
    return '{$entries}';
  }
  throw FormatException('Unsupported TOML value type: ${value.runtimeType}.');
}

bool _isArrayOfTables(dynamic value) =>
    value is List &&
    value.isNotEmpty &&
    value.every((element) => element is Map);

void _writeTable(
  List<String> path,
  Map<dynamic, dynamic> table,
  List<String> sections,
) {
  final lines = <String>['[${_tomlPath(path)}]'];
  final nested = <MapEntry<String, dynamic>>[];
  final arrayTables = <MapEntry<String, dynamic>>[];
  for (final entry in table.entries) {
    final key = entry.key.toString();
    final value = entry.value;
    if (value is Map) {
      nested.add(MapEntry(key, value));
    } else if (_isArrayOfTables(value)) {
      arrayTables.add(MapEntry(key, value));
    } else if (value is List && value.any((element) => element is Map)) {
      throw FormatException(
        'Mixed arrays are not supported in TOML key "$key".',
      );
    } else {
      lines.add('${_tomlKey(key)} = ${_tomlInlineValue(value)}');
    }
  }
  sections.add(lines.join('\n'));
  for (final entry in nested) {
    _writeTable([...path, entry.key], entry.value as Map, sections);
  }
  for (final entry in arrayTables) {
    for (final element in entry.value as List) {
      _writeArrayTable([...path, entry.key], element as Map, sections);
    }
  }
}

void _writeArrayTable(
  List<String> path,
  Map<dynamic, dynamic> table,
  List<String> sections,
) {
  final lines = <String>['[[${_tomlPath(path)}]]'];
  final nested = <MapEntry<String, dynamic>>[];
  final arrayTables = <MapEntry<String, dynamic>>[];
  for (final entry in table.entries) {
    final key = entry.key.toString();
    final value = entry.value;
    if (value is Map) {
      nested.add(MapEntry(key, value));
    } else if (_isArrayOfTables(value)) {
      arrayTables.add(MapEntry(key, value));
    } else if (value is List && value.any((element) => element is Map)) {
      throw FormatException(
        'Mixed arrays are not supported in TOML key "$key".',
      );
    } else {
      lines.add('${_tomlKey(key)} = ${_tomlInlineValue(value)}');
    }
  }
  sections.add(lines.join('\n'));
  for (final entry in nested) {
    _writeTable([...path, entry.key], entry.value as Map, sections);
  }
  for (final entry in arrayTables) {
    for (final element in entry.value as List) {
      _writeArrayTable([...path, entry.key], element as Map, sections);
    }
  }
}

String jsonToTomlText(String jsonText) {
  if (jsonText.trim().isEmpty) return '';
  final dynamic decoded;
  try {
    decoded = jsonDecode(jsonText);
  } catch (error) {
    throw FormatException('Invalid JSON: $error');
  }
  if (decoded is! Map) {
    throw const FormatException('TOML root must be a JSON object.');
  }
  final rootLines = <String>[];
  final sections = <String>[];
  for (final entry in decoded.entries) {
    final key = entry.key.toString();
    final value = entry.value;
    if (value is Map) {
      _writeTable([key], value, sections);
    } else if (_isArrayOfTables(value)) {
      for (final element in value as List) {
        _writeArrayTable([key], element as Map, sections);
      }
    } else if (value is List && value.any((element) => element is Map)) {
      throw FormatException(
        'Mixed arrays are not supported in TOML key "$key".',
      );
    } else {
      rootLines.add('${_tomlKey(key)} = ${_tomlInlineValue(value)}');
    }
  }
  final blocks = <String>[
    if (rootLines.isNotEmpty) rootLines.join('\n'),
    ...sections,
  ];
  return blocks.join('\n\n');
}

class TomlJsonScreen extends StatefulWidget {
  const TomlJsonScreen({super.key});

  @override
  State<TomlJsonScreen> createState() => _TomlJsonScreenState();
}

class _TomlJsonScreenState extends State<TomlJsonScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _tomlToJson = true;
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
      final output = _tomlToJson
          ? tomlToJsonText(_input, pretty: _pretty)
          : jsonToTomlText(_input);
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
      _tomlToJson = !_tomlToJson;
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
        title: const Text('TOML ↔ JSON'),
        actions: [
          IconButton(
            tooltip: _tomlToJson
                ? 'Switch to JSON → TOML'
                : 'Switch to TOML → JSON',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          if (_tomlToJson)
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
                        _tomlToJson ? 'TOML input' : 'JSON input',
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
                        hint: _tomlToJson
                            ? '[server]\nhost = "localhost"\nport = 8080'
                            : '{"server": {"host": "localhost", "port": 8080}}',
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
                        _tomlToJson ? 'JSON output' : 'TOML output',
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
              _tomlToJson ? 'TOML → JSON' : 'JSON → TOML',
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
