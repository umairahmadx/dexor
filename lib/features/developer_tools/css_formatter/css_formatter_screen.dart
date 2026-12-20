import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _normalizeCssSpacing(String raw, {bool declarationValue = false}) {
  final output = StringBuffer();
  var pendingSpace = false;
  var quote = '';
  var parenDepth = 0;

  void trimTrailingSpace() {
    final current = output.toString();
    if (current.endsWith(' ')) {
      final trimmed = current.replaceFirst(RegExp(r' +$'), '');
      output
        ..clear()
        ..write(trimmed);
    }
  }

  for (var index = 0; index < raw.length; index++) {
    final char = raw[index];
    if (quote.isNotEmpty) {
      output.write(char);
      if (char == r'\' && index + 1 < raw.length) {
        output.write(raw[++index]);
      } else if (char == quote) {
        quote = '';
      }
      continue;
    }
    if (char == '"' || char == "'") {
      if (pendingSpace &&
          output.isNotEmpty &&
          !output.toString().endsWith('(')) {
        output.write(' ');
      }
      pendingSpace = false;
      quote = char;
      output.write(char);
      continue;
    }
    if (char.trim().isEmpty) {
      pendingSpace = true;
      continue;
    }
    if (char == '(') {
      if (pendingSpace &&
          output.isNotEmpty &&
          !output.toString().endsWith(' ')) {
        output.write(' ');
      }
      parenDepth++;
      pendingSpace = false;
      output.write(char);
      continue;
    }
    if (char == ')') {
      if (parenDepth > 0) parenDepth--;
      pendingSpace = false;
      output.write(char);
      continue;
    }
    if (char == ',') {
      trimTrailingSpace();
      pendingSpace = false;
      output.write(', ');
      continue;
    }
    if (!declarationValue &&
        parenDepth == 0 &&
        (char == '>' || char == '+' || char == '~')) {
      trimTrailingSpace();
      pendingSpace = false;
      if (output.isNotEmpty && !output.toString().endsWith(' ')) {
        output.write(' ');
      }
      output.write('$char ');
      while (index + 1 < raw.length && raw[index + 1].trim().isEmpty) {
        index++;
      }
      continue;
    }
    if (pendingSpace) {
      final text = output.toString();
      if (text.isNotEmpty && !text.endsWith(' ') && !text.endsWith('(')) {
        output.write(' ');
      }
    }
    pendingSpace = false;
    output.write(char);
  }
  return output.toString().trim();
}

int _findDeclarationColon(String statement) {
  var quote = '';
  var parenDepth = 0;
  for (var index = 0; index < statement.length; index++) {
    final char = statement[index];
    if (quote.isNotEmpty) {
      if (char == r'\' && index + 1 < statement.length) {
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
    } else if (char == ':' && parenDepth == 0) {
      return index;
    }
  }
  return -1;
}

String _prettyCss(String input) {
  final lines = <String>[];
  final statement = StringBuffer();
  var indent = 0;
  var parenDepth = 0;
  var index = 0;

  void writeLine(String text) {
    lines.add('${'  ' * indent}$text');
  }

  void flushStatement({required bool semicolon}) {
    final raw = statement.toString().trim();
    statement.clear();
    if (raw.isEmpty) return;
    final colon = _findDeclarationColon(raw);
    if (colon > 0 && !raw.startsWith('@')) {
      final property = raw.substring(0, colon).trim();
      final value = _normalizeCssSpacing(
        raw.substring(colon + 1),
        declarationValue: true,
      );
      writeLine('$property: $value${semicolon ? ';' : ''}');
    } else {
      writeLine('${_normalizeCssSpacing(raw)}${semicolon ? ';' : ''}');
    }
  }

  while (index < input.length) {
    final char = input[index];
    if (char == '/' && index + 1 < input.length && input[index + 1] == '*') {
      final end = input.indexOf('*/', index + 2);
      if (end < 0) throw const FormatException('Unterminated CSS comment.');
      final comment = input.substring(index, end + 2).trim();
      if (statement.toString().trim().isEmpty) {
        statement.clear();
        writeLine(comment);
      } else {
        statement.write(' $comment ');
      }
      index = end + 2;
      continue;
    }
    if (char == '"' || char == "'") {
      final quote = char;
      final start = index++;
      while (index < input.length) {
        final current = input[index++];
        if (current == r'\' && index < input.length) {
          index++;
        } else if (current == quote) {
          break;
        } else if (current == '\n' || current == '\r') {
          throw const FormatException('Unterminated CSS string.');
        }
      }
      if (input[index - 1] != quote) {
        throw const FormatException('Unterminated CSS string.');
      }
      statement.write(input.substring(start, index));
      continue;
    }
    if (char == '(') {
      parenDepth++;
      statement.write(char);
      index++;
      continue;
    }
    if (char == ')') {
      if (parenDepth == 0) {
        throw const FormatException('Unexpected ")" in CSS.');
      }
      parenDepth--;
      statement.write(char);
      index++;
      continue;
    }
    if (char == '{') {
      final selector = _normalizeCssSpacing(statement.toString());
      statement.clear();
      if (selector.isNotEmpty) {
        writeLine('$selector {');
      } else {
        writeLine('{');
      }
      indent++;
      index++;
      continue;
    }
    if (char == '}') {
      if (indent == 0) throw const FormatException('Unexpected "}" in CSS.');
      flushStatement(semicolon: true);
      indent--;
      writeLine('}');
      if (indent == 0 && index + 1 < input.length) {
        lines.add('');
      }
      index++;
      continue;
    }
    if (char == ';') {
      flushStatement(semicolon: true);
      index++;
      continue;
    }
    if (char.trim().isEmpty) {
      if (statement.isNotEmpty && !statement.toString().endsWith(' ')) {
        statement.write(' ');
      }
      index++;
      continue;
    }
    statement.write(char);
    index++;
  }
  if (indent != 0) throw const FormatException('Unclosed CSS block.');
  if (parenDepth != 0) throw const FormatException('Unclosed CSS parenthesis.');
  flushStatement(semicolon: false);
  return lines.join('\n').trim();
}

String _minifyCss(String input) {
  final output = StringBuffer();
  var pendingSpace = false;
  var parenDepth = 0;
  var braceDepth = 0;
  var index = 0;

  void trimTrailingSpace() {
    final current = output.toString();
    if (current.endsWith(' ')) {
      output
        ..clear()
        ..write(current.replaceFirst(RegExp(r' +$'), ''));
    }
  }

  while (index < input.length) {
    final char = input[index];
    if (char == '/' && index + 1 < input.length && input[index + 1] == '*') {
      final end = input.indexOf('*/', index + 2);
      if (end < 0) throw const FormatException('Unterminated CSS comment.');
      index = end + 2;
      pendingSpace = true;
      continue;
    }
    if (char == '"' || char == "'") {
      if (pendingSpace) {
        final text = output.toString();
        if (text.isNotEmpty &&
            !text.endsWith(' ') &&
            !'{:;,('.contains(text[text.length - 1])) {
          output.write(' ');
        }
        pendingSpace = false;
      }
      final quote = char;
      final start = index++;
      while (index < input.length) {
        final current = input[index++];
        if (current == r'\' && index < input.length) {
          index++;
        } else if (current == quote) {
          break;
        } else if (current == '\n' || current == '\r') {
          throw const FormatException('Unterminated CSS string.');
        }
      }
      if (input[index - 1] != quote) {
        throw const FormatException('Unterminated CSS string.');
      }
      output.write(input.substring(start, index));
      continue;
    }
    if (char.trim().isEmpty) {
      pendingSpace = true;
      index++;
      continue;
    }
    if (char == '(') {
      if (pendingSpace) {
        final text = output.toString();
        if (text.isNotEmpty &&
            !text.endsWith(' ') &&
            !'{:;,'.contains(text[text.length - 1])) {
          output.write(' ');
        }
      }
      pendingSpace = false;
      parenDepth++;
      output.write(char);
      index++;
      continue;
    }
    if (char == ')') {
      if (parenDepth == 0) {
        throw const FormatException('Unexpected ")" in CSS.');
      }
      parenDepth--;
      pendingSpace = false;
      output.write(char);
      index++;
      continue;
    }
    if (char == '{') {
      trimTrailingSpace();
      pendingSpace = false;
      braceDepth++;
      output.write('{');
      index++;
      continue;
    }
    if (char == '}') {
      if (braceDepth == 0) {
        throw const FormatException('Unexpected "}" in CSS.');
      }
      trimTrailingSpace();
      var text = output.toString();
      if (text.endsWith(';')) {
        output
          ..clear()
          ..write(text.substring(0, text.length - 1));
      }
      pendingSpace = false;
      braceDepth--;
      output.write('}');
      index++;
      continue;
    }
    if (char == ';') {
      trimTrailingSpace();
      pendingSpace = false;
      output.write(';');
      index++;
      continue;
    }
    if (char == ',') {
      trimTrailingSpace();
      pendingSpace = false;
      output.write(',');
      index++;
      continue;
    }
    if (char == ':') {
      trimTrailingSpace();
      pendingSpace = false;
      output.write(':');
      index++;
      continue;
    }
    if (parenDepth == 0 && (char == '>' || char == '+' || char == '~')) {
      trimTrailingSpace();
      pendingSpace = false;
      output.write(char);
      while (index + 1 < input.length && input[index + 1].trim().isEmpty) {
        index++;
      }
      index++;
      continue;
    }
    if (pendingSpace) {
      final text = output.toString();
      if (text.isNotEmpty &&
          !text.endsWith(' ') &&
          !'{:;,>+~('.contains(text[text.length - 1])) {
        output.write(' ');
      }
      pendingSpace = false;
    }
    output.write(char);
    index++;
  }
  if (parenDepth != 0) throw const FormatException('Unclosed CSS parenthesis.');
  if (braceDepth != 0) throw const FormatException('Unclosed CSS block.');
  return output.toString().trim();
}

/// Formats CSS with readable indentation, or minifies it when [minify] is true.
String formatCssText(String input, {bool minify = false}) {
  if (input.trim().isEmpty) return '';
  return minify ? _minifyCss(input) : _prettyCss(input);
}

class CssFormatterScreen extends StatefulWidget {
  const CssFormatterScreen({super.key});

  @override
  State<CssFormatterScreen> createState() => _CssFormatterScreenState();
}

class _CssFormatterScreenState extends State<CssFormatterScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _minify = false;

  void _format() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = formatCssText(_input, minify: _minify);
      setState(() {
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'Invalid CSS: ${error.message}'
            : 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('CSS Formatter'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Minify'),
                  selected: _minify,
                  onSelected: (value) {
                    setState(() => _minify = value);
                    _format();
                  },
                ),
                const Spacer(),
                Text(
                  _minify ? 'Compact output' : 'Readable output',
                  style: theme.textTheme.bodySmall,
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
                        'CSS input',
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
                          _format();
                        },
                        hint: 'body{color:#fff;margin:0}',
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
                        'CSS output',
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
                        hint: 'Formatted CSS will appear here',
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
