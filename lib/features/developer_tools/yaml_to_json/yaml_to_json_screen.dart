import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class YamlJsonScreen extends StatefulWidget {
  const YamlJsonScreen({super.key});

  @override
  State<YamlJsonScreen> createState() => _YamlJsonScreenState();
}

class _YamlJsonScreenState extends State<YamlJsonScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  String _status = '';
  bool _toJson = true;

  void _convert() {
    final trimmed = _input.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _status = '';
      });
      return;
    }
    try {
      if (_toJson) {
        final parsed = parseYamlToJson(_input);
        setState(() {
          _output = const JsonEncoder.withIndent('  ').convert(parsed);
          _error = '';
          _status = 'YAML → JSON';
        });
      } else {
        final parsed = jsonDecode(trimmed);
        setState(() {
          _output = jsonToYaml(parsed);
          _error = '';
          _status = 'JSON → YAML';
        });
      }
    } catch (e) {
      setState(() {
        _output = '';
        _error = 'Conversion failed: $e';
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
    });
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('YAML ↔ JSON'),
        actions: [
          IconButton(
            tooltip: _toJson
                ? 'Switch to JSON → YAML'
                : 'Switch to YAML → JSON',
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
                        _toJson ? 'YAML' : 'JSON',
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
                        hint: _toJson ? 'Paste YAML...' : 'Paste JSON...',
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
                        _toJson ? 'JSON' : 'YAML',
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

// ---------------------------------------------------------------------------
// YAML parsing (pragmatic subset: mappings, sequences, flow collections,
// comments, quoted strings, block scalars, numbers, booleans and null).
// ---------------------------------------------------------------------------

class _YamlLine {
  const _YamlLine(this.indent, this.content, this.lineNo);

  final int indent;
  final String content;
  final int lineNo;
}

String _stripYamlComment(String line) {
  var inSingle = false;
  var inDouble = false;
  for (var i = 0; i < line.length; i++) {
    final c = line[i];
    if (c == "'" && !inDouble) {
      if (inSingle && i + 1 < line.length && line[i + 1] == "'") {
        i++;
        continue;
      }
      inSingle = !inSingle;
    } else if (c == '"' && !inSingle) {
      if (inDouble && i > 0 && line[i - 1] == '\\') continue;
      inDouble = !inDouble;
    } else if (c == '#' && !inSingle && !inDouble) {
      if (i == 0 || line[i - 1] == ' ' || line[i - 1] == '\t') {
        return line.substring(0, i).trimRight();
      }
    }
  }
  return line.trimRight();
}

(String, String)? _splitKeyValue(String content) {
  var inSingle = false;
  var inDouble = false;
  var depth = 0;
  for (var i = 0; i < content.length; i++) {
    final c = content[i];
    if (c == "'" && !inDouble) {
      if (inSingle && i + 1 < content.length && content[i + 1] == "'") {
        i++;
        continue;
      }
      inSingle = !inSingle;
      continue;
    }
    if (c == '"' && !inSingle) {
      if (inDouble && i > 0 && content[i - 1] == '\\') continue;
      inDouble = !inDouble;
      continue;
    }
    if (inSingle || inDouble) continue;
    if (c == '[' || c == '{') {
      depth++;
      continue;
    }
    if (c == ']' || c == '}') {
      depth--;
      continue;
    }
    if (c == ':' && depth == 0) {
      final next = i + 1 < content.length ? content[i + 1] : '';
      if (next == '' || next == ' ' || next == '\t') {
        final key = content.substring(0, i).trim();
        if (key.isEmpty) return null;
        return (key, content.substring(i + 1).trim());
      }
    }
  }
  return null;
}

bool _isYamlSequenceLine(String content) =>
    content == '-' || content.startsWith('- ');

bool _isBlockScalarIndicator(String value) =>
    RegExp(r'^[|>]\d*[+-]?$').hasMatch(value) ||
    RegExp(r'^[|>][+-]?\d*$').hasMatch(value);

String _decodeDoubleQuoted(String raw) {
  final inner = raw.substring(1, raw.length - 1);
  final buffer = StringBuffer();
  for (var i = 0; i < inner.length; i++) {
    final c = inner[i];
    if (c != '\\' || i + 1 >= inner.length) {
      buffer.write(c);
      continue;
    }
    i++;
    final esc = inner[i];
    switch (esc) {
      case 'n':
        buffer.write('\n');
        break;
      case 'r':
        buffer.write('\r');
        break;
      case 't':
        buffer.write('\t');
        break;
      case 'b':
        buffer.write('\b');
        break;
      case 'f':
        buffer.write('\f');
        break;
      case '"':
        buffer.write('"');
        break;
      case '\\':
        buffer.write('\\');
        break;
      case '/':
        buffer.write('/');
        break;
      case 'u':
        if (i + 4 < inner.length) {
          final code = int.tryParse(inner.substring(i + 1, i + 5), radix: 16);
          if (code != null) {
            buffer.writeCharCode(code);
            i += 4;
            break;
          }
        }
        buffer.write('u');
        break;
      case 'x':
        if (i + 2 < inner.length) {
          final code = int.tryParse(inner.substring(i + 1, i + 3), radix: 16);
          if (code != null) {
            buffer.writeCharCode(code);
            i += 2;
            break;
          }
        }
        buffer.write('x');
        break;
      default:
        buffer.write(esc);
        break;
    }
  }
  return buffer.toString();
}

String _decodeSingleQuoted(String raw) {
  return raw.substring(1, raw.length - 1).replaceAll("''", "'");
}

String _parseYamlKey(String raw) {
  final key = raw.trim();
  if (key.length >= 2) {
    if (key.startsWith("'") && key.endsWith("'")) {
      return _decodeSingleQuoted(key);
    }
    if (key.startsWith('"') && key.endsWith('"')) {
      return _decodeDoubleQuoted(key);
    }
  }
  return key;
}

List<String> _splitFlowItems(String inner) {
  final items = <String>[];
  final buffer = StringBuffer();
  var depth = 0;
  var inSingle = false;
  var inDouble = false;
  for (var i = 0; i < inner.length; i++) {
    final c = inner[i];
    if (c == "'" && !inDouble) {
      if (inSingle && i + 1 < inner.length && inner[i + 1] == "'") {
        buffer.write("''");
        i++;
        continue;
      }
      inSingle = !inSingle;
      buffer.write(c);
      continue;
    }
    if (c == '"' && !inSingle) {
      if (inDouble && i > 0 && inner[i - 1] == '\\') {
        buffer.write(c);
        continue;
      }
      inDouble = !inDouble;
      buffer.write(c);
      continue;
    }
    if (!inSingle && !inDouble) {
      if (c == '[' || c == '{') depth++;
      if (c == ']' || c == '}') depth--;
      if (c == ',' && depth == 0) {
        items.add(buffer.toString().trim());
        buffer.clear();
        continue;
      }
    }
    buffer.write(c);
  }
  final tail = buffer.toString().trim();
  if (tail.isNotEmpty || inner.trim().isNotEmpty) items.add(tail);
  return items;
}

dynamic parseYamlValue(String raw) {
  var value = raw.trim();
  while (value.startsWith('&')) {
    final match = RegExp(r'^&\S+\s*(.*)$', dotAll: true).firstMatch(value);
    if (match == null) break;
    value = (match.group(1) ?? '').trim();
  }
  if (value.startsWith('!!')) {
    final match = RegExp(r'^!!\S+\s*(.*)$', dotAll: true).firstMatch(value);
    if (match != null) value = (match.group(1) ?? '').trim();
  }
  if (value.isEmpty) return null;
  if (value.startsWith('[') && value.endsWith(']')) {
    final inner = value.substring(1, value.length - 1).trim();
    if (inner.isEmpty) return <dynamic>[];
    return _splitFlowItems(inner).map(parseYamlValue).toList();
  }
  if (value.startsWith('{') && value.endsWith('}')) {
    final inner = value.substring(1, value.length - 1).trim();
    final map = <String, dynamic>{};
    if (inner.isEmpty) return map;
    for (final item in _splitFlowItems(inner)) {
      final pair = _splitKeyValue(item);
      if (pair == null) {
        throw FormatException('Invalid flow mapping entry: $item');
      }
      map[_parseYamlKey(pair.$1)] = parseYamlValue(pair.$2);
    }
    return map;
  }
  if (value.length >= 2 && value.startsWith("'") && value.endsWith("'")) {
    return _decodeSingleQuoted(value);
  }
  if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
    return _decodeDoubleQuoted(value);
  }
  final lower = value.toLowerCase();
  if (value == '~' || lower == 'null') return null;
  if (lower == 'true') return true;
  if (lower == 'false') return false;
  if (value.startsWith('0x') || value.startsWith('0X')) {
    final parsed = int.tryParse(value.substring(2), radix: 16);
    if (parsed != null) return parsed;
  }
  final asInt = int.tryParse(value);
  if (asInt != null) return asInt;
  if (RegExp(r'^[+-]?(\d+\.\d*|\.\d+|\d+)([eE][+-]?\d+)?$').hasMatch(value)) {
    final asDouble = double.tryParse(value);
    if (asDouble != null) return asDouble;
  }
  return value;
}

class _YamlParser {
  _YamlParser(this.lines, this.rawLines);

  final List<_YamlLine> lines;
  final List<String> rawLines;
  int pos = 0;

  dynamic parseDocument() {
    if (lines.isEmpty) return <String, dynamic>{};
    final value = _parseBlock();
    if (pos < lines.length) {
      throw FormatException(
        'Unexpected content at line ${lines[pos].lineNo}: ${lines[pos].content}',
      );
    }
    return value;
  }

  dynamic _parseBlock() {
    if (pos >= lines.length) return null;
    final indent = lines[pos].indent;
    if (_isYamlSequenceLine(lines[pos].content)) {
      return _parseSequence(indent);
    }
    if (_splitKeyValue(lines[pos].content) != null) {
      return _parseMapping(indent);
    }
    final line = lines[pos++];
    return parseYamlValue(line.content);
  }

  Map<String, dynamic> _parseMapping(int indent) {
    final map = <String, dynamic>{};
    while (pos < lines.length) {
      final line = lines[pos];
      if (line.indent < indent) break;
      if (line.indent > indent) {
        throw FormatException(
          'Unexpected indentation at line ${line.lineNo}: ${line.content}',
        );
      }
      if (_isYamlSequenceLine(line.content)) break;
      final pair = _splitKeyValue(line.content);
      if (pair == null) {
        throw FormatException(
          'Expected key: value at line ${line.lineNo}: ${line.content}',
        );
      }
      pos++;
      final key = _parseYamlKey(pair.$1);
      final valueText = pair.$2.trim();
      if (valueText.isEmpty) {
        if (pos < lines.length && lines[pos].indent > indent) {
          map[key] = _parseBlock();
        } else if (pos < lines.length &&
            lines[pos].indent == indent &&
            _isYamlSequenceLine(lines[pos].content)) {
          map[key] = _parseSequence(indent);
        } else {
          map[key] = null;
        }
      } else if (_isBlockScalarIndicator(valueText)) {
        map[key] = _parseBlockScalar(valueText, indent, line.lineNo);
      } else {
        map[key] = parseYamlValue(valueText);
      }
    }
    return map;
  }

  List<dynamic> _parseSequence(int indent) {
    final list = <dynamic>[];
    while (pos < lines.length) {
      final line = lines[pos];
      if (line.indent != indent || !_isYamlSequenceLine(line.content)) break;
      pos++;
      final rest = line.content.length > 1
          ? line.content.substring(1).trimLeft()
          : '';
      if (rest.isEmpty) {
        if (pos < lines.length && lines[pos].indent > indent) {
          list.add(_parseBlock());
        } else {
          list.add(null);
        }
        continue;
      }
      if (_isBlockScalarIndicator(rest)) {
        list.add(_parseBlockScalar(rest, indent, line.lineNo));
        continue;
      }
      final pair = _splitKeyValue(rest);
      if (pair != null) {
        final itemMap = <String, dynamic>{};
        final key = _parseYamlKey(pair.$1);
        final valueText = pair.$2.trim();
        if (valueText.isEmpty) {
          if (pos < lines.length && lines[pos].indent > indent) {
            itemMap[key] = _parseBlock();
          } else {
            itemMap[key] = null;
          }
        } else if (_isBlockScalarIndicator(valueText)) {
          itemMap[key] = _parseBlockScalar(valueText, indent, line.lineNo);
        } else {
          itemMap[key] = parseYamlValue(valueText);
        }
        if (pos < lines.length && lines[pos].indent > indent) {
          if (!_isYamlSequenceLine(lines[pos].content)) {
            final more = _parseMapping(lines[pos].indent);
            itemMap.addAll(more);
          }
        }
        list.add(itemMap);
      } else {
        list.add(parseYamlValue(rest));
      }
    }
    return list;
  }

  String _parseBlockScalar(
    String indicator,
    int parentIndent,
    int headerLineNo,
  ) {
    final folded = indicator.startsWith('>');
    final chomp = indicator.contains('-')
        ? '-'
        : indicator.contains('+')
        ? '+'
        : '';
    final collected = <String>[];
    var rawIndex =
        headerLineNo; // 1-based header -> next raw index is headerLineNo
    int? blockIndent;
    while (rawIndex < rawLines.length) {
      final expanded = rawLines[rawIndex].replaceAll('\t', '  ');
      if (expanded.trim().isEmpty) {
        collected.add('');
        rawIndex++;
        continue;
      }
      final indent = expanded.length - expanded.trimLeft().length;
      if (indent <= parentIndent) break;
      blockIndent ??= indent;
      collected.add(
        expanded.length >= blockIndent
            ? expanded.substring(blockIndent)
            : expanded.trimLeft(),
      );
      rawIndex++;
    }
    while (pos < lines.length && lines[pos].lineNo <= rawIndex) {
      pos++;
    }
    while (collected.isNotEmpty && collected.last.trim().isEmpty) {
      collected.removeLast();
    }
    String text;
    if (folded) {
      final buffer = StringBuffer();
      var pendingBlanks = 0;
      for (final line in collected) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) {
          pendingBlanks++;
          continue;
        }
        if (buffer.isNotEmpty) {
          if (pendingBlanks > 0) {
            buffer.write('\n' * pendingBlanks);
          } else {
            buffer.write(' ');
          }
        }
        buffer.write(trimmed);
        pendingBlanks = 0;
      }
      text = buffer.toString();
    } else {
      text = collected.join('\n');
    }
    if (chomp == '+') {
      return '$text\n';
    }
    if (chomp == '-') return text;
    return text.isEmpty ? text : '$text\n';
  }
}

dynamic parseYamlToJson(String input) {
  final rawLines = input.split(RegExp(r'\r?\n'));
  final lines = <_YamlLine>[];
  for (var i = 0; i < rawLines.length; i++) {
    final expanded = rawLines[i].replaceAll('\t', '  ');
    final trimmedLeft = expanded.trimLeft();
    if (trimmedLeft.isEmpty) continue;
    final content = _stripYamlComment(trimmedLeft);
    if (content.isEmpty) continue;
    if (content == '---' || content == '...') continue;
    final indent = expanded.length - trimmedLeft.length;
    lines.add(_YamlLine(indent, content, i + 1));
  }
  if (lines.isEmpty) return <String, dynamic>{};
  return _YamlParser(lines, rawLines).parseDocument();
}

// ---------------------------------------------------------------------------
// JSON -> YAML serialization.
// ---------------------------------------------------------------------------

String jsonToYaml(dynamic data) => _toYaml(data, 0);

String _toYaml(dynamic data, int indent) {
  final pad = ' ' * indent;
  if (data is Map) {
    if (data.isEmpty) return '{}';
    final buffer = StringBuffer();
    for (final entry in data.entries) {
      final key = _yamlKey(entry.key.toString());
      final value = entry.value;
      if (value is Map && value.isNotEmpty) {
        buffer.writeln('$pad$key:');
        buffer.writeln(_toYaml(value, indent + 2));
      } else if (value is List && value.isNotEmpty) {
        buffer.writeln('$pad$key:');
        buffer.writeln(_toYaml(value, indent + 2));
      } else {
        buffer.writeln('$pad$key: ${_yamlScalar(value)}');
      }
    }
    return buffer.toString().trimRight();
  }
  if (data is List) {
    if (data.isEmpty) return '[]';
    final buffer = StringBuffer();
    for (final item in data) {
      if (item is Map && item.isNotEmpty) {
        final rendered = _toYaml(item, indent + 2).split('\n');
        buffer.writeln('$pad- ${rendered.first.trimLeft()}');
        for (final line in rendered.skip(1)) {
          buffer.writeln(line);
        }
      } else if (item is List && item.isNotEmpty) {
        buffer.writeln('$pad-');
        buffer.writeln(_toYaml(item, indent + 2));
      } else {
        buffer.writeln('$pad- ${_yamlScalar(item)}');
      }
    }
    return buffer.toString().trimRight();
  }
  return _yamlScalar(data);
}

bool _needsYamlQuote(String value) {
  if (value.isEmpty) return true;
  if (value.trim() != value) return true;
  final lower = value.toLowerCase();
  if (const [
    'null',
    '~',
    'true',
    'false',
    'yes',
    'no',
    'on',
    'off',
  ].contains(lower)) {
    return true;
  }
  if (RegExp(r'^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$').hasMatch(value)) {
    return true;
  }
  if (RegExp(r"^[-?:,\[\]{}#&*!|>'" + r'`%@]').hasMatch(value)) return true;
  if (value.contains(': ') || value.endsWith(':') || value.contains(' #')) {
    return true;
  }
  if (value.contains('\n') || value.contains('\r')) return true;
  return false;
}

String _yamlQuote(String value) {
  if (value.contains('\n') ||
      value.contains('\r') ||
      value.contains('\t') ||
      RegExp(r'[\x00-\x1f]').hasMatch(value)) {
    final escaped = value
        .replaceAll('\\', '\\\\')
        .replaceAll('"', '\\"')
        .replaceAll('\n', '\\n')
        .replaceAll('\r', '\\r')
        .replaceAll('\t', '\\t');
    return '"$escaped"';
  }
  return "'${value.replaceAll("'", "''")}'";
}

String _yamlKey(String key) {
  final requiresQuote =
      key.isEmpty ||
      key.trim() != key ||
      RegExp("[:#\\[\\]{},&*!|>'\"@" + r'`%]').hasMatch(key) ||
      key.startsWith('-') ||
      key.startsWith('?');
  return requiresQuote ? _yamlQuote(key) : key;
}

String _yamlScalar(dynamic value) {
  if (value == null) return 'null';
  if (value is bool || value is num) return value.toString();
  if (value is String) {
    return _needsYamlQuote(value) ? _yamlQuote(value) : value;
  }
  if (value is Map && value.isEmpty) return '{}';
  if (value is List && value.isEmpty) return '[]';
  final text = value.toString();
  return _needsYamlQuote(text) ? _yamlQuote(text) : text;
}
