import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum _GqlTokenType { name, number, string, punctuator, comment }

class _GqlToken {
  const _GqlToken(this.type, this.value);

  final _GqlTokenType type;
  final String value;
}

bool _isNameStart(String character) {
  final code = character.codeUnitAt(0);
  return (code >= 65 && code <= 90) ||
      (code >= 97 && code <= 122) ||
      code == 95;
}

bool _isNamePart(String character) {
  final code = character.codeUnitAt(0);
  return _isNameStart(character) || (code >= 48 && code <= 57);
}

bool _isDigit(String character) {
  final code = character.codeUnitAt(0);
  return code >= 48 && code <= 57;
}

List<_GqlToken> _tokenizeGraphQl(String input) {
  final tokens = <_GqlToken>[];
  var index = 0;
  while (index < input.length) {
    final character = input[index];
    if (character == ' ' ||
        character == '\t' ||
        character == '\n' ||
        character == '\r') {
      index++;
      continue;
    }
    if (character == '#') {
      final start = index;
      while (index < input.length &&
          input[index] != '\n' &&
          input[index] != '\r') {
        index++;
      }
      tokens.add(
        _GqlToken(_GqlTokenType.comment, input.substring(start, index)),
      );
      continue;
    }
    if (character == '"') {
      final start = index;
      if (input.startsWith('"""', index)) {
        index += 3;
        var closed = false;
        while (index < input.length) {
          if (input[index] == '\\' && index + 1 < input.length) {
            index += 2;
            continue;
          }
          if (input.startsWith('"""', index)) {
            index += 3;
            closed = true;
            break;
          }
          index++;
        }
        if (!closed) {
          throw const FormatException('Unterminated GraphQL block string.');
        }
      } else {
        index++;
        var closed = false;
        while (index < input.length) {
          final current = input[index];
          if (current == '\\') {
            index += index + 1 < input.length ? 2 : 1;
            continue;
          }
          if (current == '"') {
            index++;
            closed = true;
            break;
          }
          if (current == '\n' || current == '\r') break;
          index++;
        }
        if (!closed) {
          throw const FormatException('Unterminated GraphQL string.');
        }
      }
      tokens.add(
        _GqlToken(_GqlTokenType.string, input.substring(start, index)),
      );
      continue;
    }
    if (input.startsWith('...', index)) {
      tokens.add(const _GqlToken(_GqlTokenType.punctuator, '...'));
      index += 3;
      continue;
    }
    if (character == '-' || _isDigit(character)) {
      final match = RegExp(
        r'-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?',
      ).matchAsPrefix(input, index);
      if (match != null) {
        if (match.end < input.length &&
            (_isNamePart(input[match.end]) || input[match.end] == '.')) {
          throw FormatException('Invalid GraphQL number at offset $index.');
        }
        tokens.add(_GqlToken(_GqlTokenType.number, match.group(0)!));
        index = match.end;
        continue;
      }
      throw FormatException('Invalid GraphQL number at offset $index.');
    }
    if (_isNameStart(character)) {
      final start = index;
      index++;
      while (index < input.length && _isNamePart(input[index])) {
        index++;
      }
      tokens.add(_GqlToken(_GqlTokenType.name, input.substring(start, index)));
      continue;
    }
    if ('{}()[]:=!@\$,&|'.contains(character)) {
      tokens.add(_GqlToken(_GqlTokenType.punctuator, character));
      index++;
      continue;
    }
    throw FormatException(
      'Unexpected character "$character" in GraphQL input.',
    );
  }
  return tokens;
}

bool _gqlSpaceBetween(String previous, String current) {
  if (previous.isEmpty) return false;
  if (current == ')' ||
      current == ']' ||
      current == '}' ||
      current == ',' ||
      current == ':' ||
      current == '!') {
    return false;
  }
  if (previous == '(' ||
      previous == '[' ||
      previous == '{' ||
      previous == r'$' ||
      previous == '@') {
    return false;
  }
  if (previous == '...') return current == 'on';
  if (current == '(') return false;
  if (current == '[') {
    return previous == ':' || previous == '=' || previous == ',';
  }
  return true;
}

bool _gqlMinSpaceBetween(String previous, String current) {
  if (previous.isEmpty) return false;
  if (current == ')' ||
      current == ']' ||
      current == '}' ||
      current == ',' ||
      current == ':' ||
      current == '!' ||
      current == '(' ||
      current == '[' ||
      current == '{' ||
      current == '@' ||
      current == '=') {
    return false;
  }
  if (previous == '(' ||
      previous == '[' ||
      previous == '{' ||
      previous == r'$' ||
      previous == '@' ||
      previous == ':' ||
      previous == '=' ||
      previous == ',') {
    return false;
  }
  if (previous == '...') return current == 'on';
  return true;
}

/// Formats GraphQL text with indentation, one selection per line, and spacing.
String formatGraphQl(String input) {
  final tokens = _tokenizeGraphQl(input);
  if (tokens.isEmpty) return '';
  final lines = <String>[];
  final current = StringBuffer();
  var indent = 0;
  final braceSelection = <bool>[];
  var parenDepth = 0;
  var bracketDepth = 0;
  var previous = '';

  void finishLine() {
    if (current.isNotEmpty) {
      lines.add(current.toString().trimRight());
      current.clear();
    }
  }

  void writeToken(String token, {required bool spaceBefore}) {
    if (current.isEmpty) {
      current.write('  ' * indent);
    } else if (spaceBefore) {
      current.write(' ');
    }
    current.write(token);
  }

  for (var index = 0; index < tokens.length; index++) {
    final token = tokens[index];
    final value = token.value;
    final next = index + 1 < tokens.length ? tokens[index + 1] : null;
    final inSelection =
        braceSelection.isNotEmpty &&
        braceSelection.last &&
        parenDepth == 0 &&
        bracketDepth == 0;

    if (token.type == _GqlTokenType.comment) {
      finishLine();
      writeToken(value, spaceBefore: false);
      finishLine();
      previous = value;
      continue;
    }
    if (value == '{') {
      final isSelection = parenDepth == 0 && bracketDepth == 0;
      writeToken('{', spaceBefore: current.isNotEmpty);
      braceSelection.add(isSelection);
      if (isSelection) {
        indent++;
        if (next == null || next.value != '}') finishLine();
      }
      previous = value;
      continue;
    }
    if (value == '}') {
      final wasSelection = braceSelection.isNotEmpty
          ? braceSelection.removeLast()
          : true;
      if (wasSelection) {
        if (indent > 0) indent--;
        if (previous == '{' && current.isNotEmpty) {
          current.write('}');
        } else {
          finishLine();
          writeToken('}', spaceBefore: false);
        }
        if (next != null &&
            next.value != '}' &&
            next.value != ')' &&
            next.value != ']' &&
            next.value != ',') {
          finishLine();
        }
      } else {
        writeToken('}', spaceBefore: false);
      }
      previous = value;
      continue;
    }
    if (value == ',') {
      if (inSelection) {
        previous = value;
        continue;
      }
      writeToken(',', spaceBefore: false);
      previous = value;
      continue;
    }
    if (value == '(' || value == '[') {
      writeToken(value, spaceBefore: _gqlSpaceBetween(previous, value));
      if (value == '(') {
        parenDepth++;
      } else {
        bracketDepth++;
      }
      previous = value;
      continue;
    }
    if (value == ')' || value == ']') {
      writeToken(value, spaceBefore: false);
      if (value == ')' && parenDepth > 0) {
        parenDepth--;
      } else if (value == ']' && bracketDepth > 0) {
        bracketDepth--;
      }
      previous = value;
      continue;
    }
    if (inSelection && (token.type == _GqlTokenType.name || value == '...')) {
      final followsInlineFragmentOn =
          previous == 'on' && index >= 2 && tokens[index - 2].value == '...';
      final startsNewSelection =
          value == '...' ||
          (token.type == _GqlTokenType.name &&
              previous != ':' &&
              previous != '@' &&
              previous != '...' &&
              !followsInlineFragmentOn);
      if (startsNewSelection) finishLine();
      writeToken(value, spaceBefore: _gqlSpaceBetween(previous, value));
      previous = value;
      continue;
    }
    writeToken(value, spaceBefore: _gqlSpaceBetween(previous, value));
    previous = value;
  }
  finishLine();
  return lines.join('\n');
}

/// Removes GraphQL comments, commas, and insignificant whitespace.
String minifyGraphQl(String input) {
  final tokens = _tokenizeGraphQl(input);
  final buffer = StringBuffer();
  var previous = '';
  for (final token in tokens) {
    if (token.type == _GqlTokenType.comment) continue;
    final value = token.value;
    if (value == ',') continue;
    if (_gqlMinSpaceBetween(previous, value)) buffer.write(' ');
    buffer.write(value);
    previous = value;
  }
  return buffer.toString();
}

class GraphQlFormatterScreen extends StatefulWidget {
  const GraphQlFormatterScreen({super.key});

  @override
  State<GraphQlFormatterScreen> createState() => _GraphQlFormatterScreenState();
}

class _GraphQlFormatterScreenState extends State<GraphQlFormatterScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _minify = false;

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = _minify ? minifyGraphQl(_input) : formatGraphQl(_input);
      setState(() {
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'GraphQL error: ${error.message}'
            : 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('GraphQL Formatter'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('Minify'),
                selected: _minify,
                onSelected: (value) {
                  setState(() => _minify = value);
                  _convert();
                },
              ),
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
                        'GraphQL input',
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
                        hint:
                            'query GetUser(\$id: ID!) { user(id: \$id) { id name } }',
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
                        _minify ? 'Minified GraphQL' : 'Formatted GraphQL',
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
                        hint: 'Formatted GraphQL will appear here',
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
              _minify ? 'Minify' : 'Format',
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
