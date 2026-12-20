import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class JsonPathMatch {
  const JsonPathMatch({required this.path, required this.value});

  final String path;
  final dynamic value;
}

sealed class _PathOp {
  const _PathOp();
}

class _PropertyOp extends _PathOp {
  const _PropertyOp(this.name);
  final String name;
}

class _WildcardOp extends _PathOp {
  const _WildcardOp();
}

class _IndexOp extends _PathOp {
  const _IndexOp(this.index);
  final int index;
}

class _SliceOp extends _PathOp {
  const _SliceOp(this.start, this.end);
  final int? start;
  final int? end;
}

class _UnionOp extends _PathOp {
  const _UnionOp(this.items);
  final List<Object> items;
}

class _RecursivePropertyOp extends _PathOp {
  const _RecursivePropertyOp(this.name);
  final String name;
}

class _RecursiveWildcardOp extends _PathOp {
  const _RecursiveWildcardOp();
}

class _FilterOp extends _PathOp {
  const _FilterOp(this.filter);
  final _JsonFilter filter;
}

class _JsonFilter {
  const _JsonFilter(this.path, this.operator, this.value);
  final List<Object> path;
  final String? operator;
  final Object? value;
}

String _childPath(String parent, Object key) {
  if (key is int) return '$parent[$key]';
  final text = key.toString();
  if (RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$').hasMatch(text)) {
    return '$parent.$text';
  }
  final escaped = text.replaceAll(r'\', r'\\').replaceAll("'", r"\'");
  return "$parent['$escaped']";
}

int _findBracketClose(String input, int start) {
  var quote = '';
  var parenDepth = 0;
  for (var index = start; index < input.length; index++) {
    final char = input[index];
    if (quote.isNotEmpty) {
      if (char == r'\' && index + 1 < input.length) {
        index++;
      } else if (char == quote) {
        quote = '';
      }
      continue;
    }
    if (char == '"' || char == "'") {
      quote = char;
    } else if (char == '(') {
      parenDepth++;
    } else if (char == ')' && parenDepth > 0) {
      parenDepth--;
    } else if (char == ']' && parenDepth == 0) {
      return index;
    }
  }
  return -1;
}

List<String> _splitTopLevel(String input, String delimiter) {
  final parts = <String>[];
  var quote = '';
  var depth = 0;
  var start = 0;
  for (var index = 0; index < input.length; index++) {
    final char = input[index];
    if (quote.isNotEmpty) {
      if (char == r'\' && index + 1 < input.length) {
        index++;
      } else if (char == quote) {
        quote = '';
      }
      continue;
    }
    if (char == '"' || char == "'") {
      quote = char;
    } else if (char == '[' || char == '(' || char == '{') {
      depth++;
    } else if ((char == ']' || char == ')' || char == '}') && depth > 0) {
      depth--;
    } else if (char == delimiter && depth == 0) {
      parts.add(input.substring(start, index));
      start = index + 1;
    }
  }
  parts.add(input.substring(start));
  return parts;
}

String _unquote(String content) {
  if (content.length < 2) {
    throw const FormatException('Invalid quoted key.');
  }
  final quote = content[0];
  if ((quote != '"' && quote != "'") || content[content.length - 1] != quote) {
    throw const FormatException('Invalid quoted key.');
  }
  final body = content.substring(1, content.length - 1);
  if (quote == '"') {
    try {
      final decoded = jsonDecode(content);
      if (decoded is String) return decoded;
    } catch (_) {
      throw const FormatException('Invalid quoted key.');
    }
  }
  final buffer = StringBuffer();
  for (var index = 0; index < body.length; index++) {
    final char = body[index];
    if (char == r'\' && index + 1 < body.length) {
      final next = body[++index];
      buffer.write(switch (next) {
        'n' => '\n',
        't' => '\t',
        'r' => '\r',
        _ => next,
      });
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

Object? _parseFilterLiteral(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Missing filter value.');
  }
  if (trimmed == 'true') return true;
  if (trimmed == 'false') return false;
  if (trimmed == 'null') return null;
  if (trimmed.startsWith('"') || trimmed.startsWith("'")) {
    return _unquote(trimmed);
  }
  final number = num.tryParse(trimmed);
  if (number != null) return number;
  throw FormatException('Invalid filter literal "$trimmed".');
}

_JsonFilter _parseFilter(String text) {
  var index = 0;
  void skipSpaces() {
    while (index < text.length && text[index].trim().isEmpty) {
      index++;
    }
  }

  skipSpaces();
  if (index >= text.length || text[index] != '@') {
    throw const FormatException('Filter must start with @.');
  }
  index++;
  final path = <Object>[];
  while (true) {
    skipSpaces();
    if (index >= text.length) break;
    final char = text[index];
    if (char == '.') {
      index++;
      final start = index;
      while (index < text.length &&
          RegExp(r'[A-Za-z0-9_$-]').hasMatch(text[index])) {
        index++;
      }
      if (start == index) {
        throw const FormatException('Expected property name in filter.');
      }
      path.add(text.substring(start, index));
    } else if (char == '[') {
      final close = _findBracketClose(text, index + 1);
      if (close < 0) {
        throw const FormatException('Unclosed filter bracket.');
      }
      final content = text.substring(index + 1, close).trim();
      if (content.startsWith('"') || content.startsWith("'")) {
        path.add(_unquote(content));
      } else {
        final parsed = int.tryParse(content);
        if (parsed == null) {
          throw FormatException('Invalid filter selector "$content".');
        }
        path.add(parsed);
      }
      index = close + 1;
    } else {
      break;
    }
  }
  skipSpaces();
  if (index >= text.length) {
    if (path.isEmpty) {
      throw const FormatException('Filter requires a property path.');
    }
    return _JsonFilter(path, null, null);
  }
  String? operator;
  for (final candidate in const ['==', '!=', '>=', '<=', '>', '<']) {
    if (text.startsWith(candidate, index)) {
      operator = candidate;
      index += candidate.length;
      break;
    }
  }
  if (operator == null) {
    throw const FormatException('Invalid filter operator.');
  }
  final literal = _parseFilterLiteral(text.substring(index));
  return _JsonFilter(path, operator, literal);
}

List<_PathOp> _parseJsonPath(String expression) {
  final input = expression.trim();
  if (input.isEmpty) {
    throw const FormatException('JSONPath expression is empty.');
  }
  if (!input.startsWith(r'$')) {
    throw const FormatException('JSONPath must start with "\$".');
  }
  var index = 1;
  final ops = <_PathOp>[];
  while (index < input.length) {
    final char = input[index];
    if (char == '.') {
      if (index + 1 < input.length && input[index + 1] == '.') {
        index += 2;
        if (index < input.length && input[index] == '*') {
          ops.add(const _RecursiveWildcardOp());
          index++;
          continue;
        }
        if (index < input.length && input[index] == '[') {
          final close = _findBracketClose(input, index + 1);
          if (close < 0) {
            throw const FormatException('Unclosed recursive bracket.');
          }
          final content = input.substring(index + 1, close).trim();
          if (content == '*') {
            ops.add(const _RecursiveWildcardOp());
          } else if (content.startsWith('"') || content.startsWith("'")) {
            ops.add(_RecursivePropertyOp(_unquote(content)));
          } else {
            throw FormatException(
              'Unsupported recursive selector "[$content]".',
            );
          }
          index = close + 1;
          continue;
        }
        final start = index;
        while (index < input.length &&
            input[index] != '.' &&
            input[index] != '[') {
          index++;
        }
        final key = input.substring(start, index).trim();
        if (key.isEmpty) {
          throw const FormatException('Expected property after "..".');
        }
        ops.add(_RecursivePropertyOp(key));
        continue;
      }
      index++;
      if (index < input.length && input[index] == '*') {
        ops.add(const _WildcardOp());
        index++;
        continue;
      }
      final start = index;
      while (index < input.length &&
          input[index] != '.' &&
          input[index] != '[') {
        index++;
      }
      final key = input.substring(start, index).trim();
      if (key.isEmpty) {
        throw const FormatException('Expected property name after ".".');
      }
      ops.add(_PropertyOp(key));
      continue;
    }
    if (char == '[') {
      final close = _findBracketClose(input, index + 1);
      if (close < 0) {
        throw const FormatException('Unclosed JSONPath bracket.');
      }
      final content = input.substring(index + 1, close).trim();
      if (content.isEmpty) {
        throw const FormatException('Empty bracket selector.');
      }
      if (content == '*') {
        ops.add(const _WildcardOp());
      } else if (content.startsWith('?(')) {
        if (!content.endsWith(')')) {
          throw const FormatException('Unclosed filter expression.');
        }
        ops.add(
          _FilterOp(_parseFilter(content.substring(2, content.length - 1))),
        );
      } else if (content.contains(',')) {
        final items = <Object>[];
        for (final part in _splitTopLevel(content, ',')) {
          final item = part.trim();
          if (item.startsWith('"') || item.startsWith("'")) {
            items.add(_unquote(item));
          } else {
            final parsed = int.tryParse(item);
            if (parsed == null) {
              throw FormatException('Invalid union selector "$item".');
            }
            items.add(parsed);
          }
        }
        if (items.isEmpty) {
          throw const FormatException('Empty union selector.');
        }
        ops.add(_UnionOp(items));
      } else if ((content.startsWith('"') && content.endsWith('"')) ||
          (content.startsWith("'") && content.endsWith("'"))) {
        ops.add(_PropertyOp(_unquote(content)));
      } else if (content.contains(':')) {
        final parts = content.split(':');
        if (parts.length > 2) {
          throw const FormatException('Invalid slice selector.');
        }
        final start = parts[0].trim().isEmpty
            ? null
            : int.tryParse(parts[0].trim());
        final end = parts[1].trim().isEmpty
            ? null
            : int.tryParse(parts[1].trim());
        if ((parts[0].trim().isNotEmpty && start == null) ||
            (parts[1].trim().isNotEmpty && end == null)) {
          throw const FormatException('Invalid slice bounds.');
        }
        ops.add(_SliceOp(start, end));
      } else {
        final parsed = int.tryParse(content);
        if (parsed == null) {
          throw FormatException('Invalid bracket selector "$content".');
        }
        ops.add(_IndexOp(parsed));
      }
      index = close + 1;
      continue;
    }
    throw FormatException('Unexpected character "$char" in JSONPath.');
  }
  return ops;
}

bool _matchesFilter(dynamic candidate, _JsonFilter filter) {
  dynamic current = candidate;
  for (final segment in filter.path) {
    if (segment is String) {
      if (current is Map && current.containsKey(segment)) {
        current = current[segment];
      } else {
        return false;
      }
    } else if (segment is int) {
      if (current is List) {
        final resolved = segment < 0 ? current.length + segment : segment;
        if (resolved < 0 || resolved >= current.length) return false;
        current = current[resolved];
      } else {
        return false;
      }
    } else {
      return false;
    }
  }
  final operator = filter.operator;
  if (operator == null) return true;
  final expected = filter.value;
  if (operator == '==' || operator == '!=') {
    var equal = false;
    if (current is num && expected is num) {
      equal = current == expected;
    } else if (current is String && expected is String) {
      equal = current == expected;
    } else if (current is bool && expected is bool) {
      equal = current == expected;
    } else if (current == null && expected == null) {
      equal = true;
    } else if (current is Map || current is List) {
      equal = jsonEncode(current) == jsonEncode(expected);
    }
    return operator == '==' ? equal : !equal;
  }
  int comparison;
  if (current is num && expected is num) {
    comparison = current.compareTo(expected);
  } else if (current is String && expected is String) {
    comparison = current.compareTo(expected);
  } else {
    return false;
  }
  return switch (operator) {
    '>' => comparison > 0,
    '>=' => comparison >= 0,
    '<' => comparison < 0,
    '<=' => comparison <= 0,
    _ => false,
  };
}

void _collectRecursiveProperty(
  dynamic value,
  String path,
  String property,
  List<JsonPathMatch> output,
) {
  if (value is Map) {
    if (value.containsKey(property)) {
      output.add(
        JsonPathMatch(path: _childPath(path, property), value: value[property]),
      );
    }
    for (final entry in value.entries) {
      _collectRecursiveProperty(
        entry.value,
        _childPath(path, entry.key.toString()),
        property,
        output,
      );
    }
  } else if (value is List) {
    for (var index = 0; index < value.length; index++) {
      _collectRecursiveProperty(
        value[index],
        '$path[$index]',
        property,
        output,
      );
    }
  }
}

void _collectRecursiveWildcard(
  dynamic value,
  String path,
  List<JsonPathMatch> output,
) {
  if (value is Map) {
    for (final entry in value.entries) {
      final childPath = _childPath(path, entry.key.toString());
      output.add(JsonPathMatch(path: childPath, value: entry.value));
      _collectRecursiveWildcard(entry.value, childPath, output);
    }
  } else if (value is List) {
    for (var index = 0; index < value.length; index++) {
      final childPath = '$path[$index]';
      output.add(JsonPathMatch(path: childPath, value: value[index]));
      _collectRecursiveWildcard(value[index], childPath, output);
    }
  }
}

/// Returns all JSONPath matches with their resolved paths.
List<JsonPathMatch> jsonPathMatches(dynamic root, String expression) {
  final ops = _parseJsonPath(expression);
  var matches = <JsonPathMatch>[JsonPathMatch(path: r'$', value: root)];
  for (final op in ops) {
    final next = <JsonPathMatch>[];
    for (final match in matches) {
      final value = match.value;
      switch (op) {
        case _PropertyOp():
          if (value is Map && value.containsKey(op.name)) {
            next.add(
              JsonPathMatch(
                path: _childPath(match.path, op.name),
                value: value[op.name],
              ),
            );
          }
        case _WildcardOp():
          if (value is Map) {
            for (final entry in value.entries) {
              final key = entry.key.toString();
              next.add(
                JsonPathMatch(
                  path: _childPath(match.path, key),
                  value: entry.value,
                ),
              );
            }
          } else if (value is List) {
            for (var index = 0; index < value.length; index++) {
              next.add(
                JsonPathMatch(
                  path: '${match.path}[$index]',
                  value: value[index],
                ),
              );
            }
          }
        case _IndexOp():
          if (value is List) {
            final resolved = op.index < 0 ? value.length + op.index : op.index;
            if (resolved >= 0 && resolved < value.length) {
              next.add(
                JsonPathMatch(
                  path: '${match.path}[$resolved]',
                  value: value[resolved],
                ),
              );
            }
          }
        case _SliceOp():
          if (value is List) {
            final length = value.length;
            var start = op.start ?? 0;
            var end = op.end ?? length;
            if (start < 0) start = length + start;
            if (end < 0) end = length + end;
            if (start < 0) start = 0;
            if (start > length) start = length;
            if (end < 0) end = 0;
            if (end > length) end = length;
            for (var index = start; index < end; index++) {
              next.add(
                JsonPathMatch(
                  path: '${match.path}[$index]',
                  value: value[index],
                ),
              );
            }
          }
        case _UnionOp():
          for (final item in op.items) {
            if (item is String) {
              if (value is Map && value.containsKey(item)) {
                next.add(
                  JsonPathMatch(
                    path: _childPath(match.path, item),
                    value: value[item],
                  ),
                );
              }
            } else if (item is int && value is List) {
              final resolved = item < 0 ? value.length + item : item;
              if (resolved >= 0 && resolved < value.length) {
                next.add(
                  JsonPathMatch(
                    path: '${match.path}[$resolved]',
                    value: value[resolved],
                  ),
                );
              }
            }
          }
        case _RecursivePropertyOp():
          _collectRecursiveProperty(value, match.path, op.name, next);
        case _RecursiveWildcardOp():
          _collectRecursiveWildcard(value, match.path, next);
        case _FilterOp():
          if (value is List) {
            for (var index = 0; index < value.length; index++) {
              if (_matchesFilter(value[index], op.filter)) {
                next.add(
                  JsonPathMatch(
                    path: '${match.path}[$index]',
                    value: value[index],
                  ),
                );
              }
            }
          } else if (value is Map) {
            for (final entry in value.entries) {
              if (_matchesFilter(entry.value, op.filter)) {
                next.add(
                  JsonPathMatch(
                    path: _childPath(match.path, entry.key.toString()),
                    value: entry.value,
                  ),
                );
              }
            }
          }
      }
    }
    matches = next;
  }
  return matches;
}

/// Returns the values selected by a JSONPath expression.
List<dynamic> jsonPathQuery(dynamic root, String expression) =>
    jsonPathMatches(root, expression).map((match) => match.value).toList();

class JsonPathScreen extends StatefulWidget {
  const JsonPathScreen({super.key});

  @override
  State<JsonPathScreen> createState() => _JsonPathScreenState();
}

class _JsonPathScreenState extends State<JsonPathScreen> {
  final _expressionController = TextEditingController(
    text: r'$.store.book[*].title',
  );
  String _input = '';
  String _output = '';
  String _error = '';
  bool _includePaths = false;
  int _matchCount = 0;

  @override
  void dispose() {
    _expressionController.dispose();
    super.dispose();
  }

  void _evaluate() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _matchCount = 0;
      });
      return;
    }
    try {
      final decoded = jsonDecode(_input);
      final matches = jsonPathMatches(decoded, _expressionController.text);
      final result = _includePaths
          ? matches
                .map((match) => {'path': match.path, 'value': match.value})
                .toList()
          : matches.map((match) => match.value).toList();
      setState(() {
        _matchCount = matches.length;
        _output = const JsonEncoder.withIndent('  ').convert(result);
        _error = '';
      });
    } catch (error) {
      setState(() {
        _matchCount = 0;
        _output = '';
        _error = error is FormatException
            ? 'Error: ${error.message}'
            : 'Invalid JSON: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('JSONPath Tester'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _expressionController,
                    decoration: const InputDecoration(
                      labelText: 'JSONPath expression',
                      hintText: r'$.store.book[*].title',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (_) => _evaluate(),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Paths'),
                  selected: _includePaths,
                  onSelected: (value) {
                    setState(() => _includePaths = value);
                    _evaluate();
                  },
                ),
              ],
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
                        'JSON input',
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
                          _evaluate();
                        },
                        hint:
                            '{"store":{"book":[{"title":"A","price":8},{"title":"B","price":15}]}}',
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
                        'Query result',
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
                        hint: 'Matched values will appear here',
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
              if (_error.isNotEmpty)
                'Invalid query'
              else
                '$_matchCount match${_matchCount == 1 ? '' : 'es'}',
              if (_includePaths) 'with paths',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
