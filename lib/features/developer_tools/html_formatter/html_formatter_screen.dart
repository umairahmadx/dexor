import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _HtmlToken {
  const _HtmlToken.text(this.text)
    : kind = _HtmlTokenKind.text,
      raw = '',
      name = '',
      selfClosing = false,
      voidElement = false;

  const _HtmlToken.comment(this.raw)
    : kind = _HtmlTokenKind.comment,
      text = '',
      name = '',
      selfClosing = false,
      voidElement = false;

  const _HtmlToken.doctype(this.raw)
    : kind = _HtmlTokenKind.doctype,
      text = '',
      name = '',
      selfClosing = false,
      voidElement = false;

  const _HtmlToken.open(
    this.raw,
    this.name, {
    required this.selfClosing,
    required this.voidElement,
  }) : kind = _HtmlTokenKind.openTag,
       text = '';

  const _HtmlToken.close(this.raw, this.name)
    : kind = _HtmlTokenKind.closeTag,
      text = '',
      selfClosing = false,
      voidElement = false;

  const _HtmlToken.rawContent(this.text, this.name)
    : kind = _HtmlTokenKind.raw,
      raw = '',
      selfClosing = false,
      voidElement = false;

  final _HtmlTokenKind kind;
  final String raw;
  final String text;
  final String name;
  final bool selfClosing;
  final bool voidElement;
}

enum _HtmlTokenKind { text, comment, doctype, openTag, closeTag, raw }

const _voidElements = {
  'area',
  'base',
  'br',
  'col',
  'embed',
  'hr',
  'img',
  'input',
  'link',
  'meta',
  'param',
  'source',
  'track',
  'wbr',
};

const _inlineElements = {
  'a',
  'abbr',
  'b',
  'bdi',
  'bdo',
  'br',
  'button',
  'cite',
  'code',
  'data',
  'del',
  'dfn',
  'em',
  'i',
  'img',
  'input',
  'ins',
  'kbd',
  'label',
  'mark',
  'option',
  'q',
  's',
  'samp',
  'select',
  'small',
  'span',
  'strong',
  'sub',
  'sup',
  'time',
  'title',
  'u',
  'var',
  'wbr',
};

const _rawElements = {'script', 'style', 'pre', 'textarea'};

int _findTagEnd(String input, int start) {
  var quote = '';
  for (var index = start; index < input.length; index++) {
    final char = input[index];
    if (quote.isNotEmpty) {
      if (char == quote) quote = '';
    } else if (char == '"' || char == "'") {
      quote = char;
    } else if (char == '>') {
      return index;
    }
  }
  return -1;
}

String _normalizeAttributes(String input) {
  final buffer = StringBuffer();
  var pendingSpace = false;
  var afterEquals = false;
  var quote = '';
  for (var index = 0; index < input.length; index++) {
    final char = input[index];
    if (quote.isNotEmpty) {
      buffer.write(char);
      if (char == quote) quote = '';
      continue;
    }
    if (char == '"' || char == "'") {
      if (pendingSpace && buffer.isNotEmpty && !afterEquals) {
        buffer.write(' ');
      }
      pendingSpace = false;
      afterEquals = false;
      quote = char;
      buffer.write(char);
      continue;
    }
    if (char.trim().isEmpty) {
      pendingSpace = true;
      continue;
    }
    if (char == '=') {
      pendingSpace = false;
      afterEquals = true;
      buffer.write('=');
      continue;
    }
    if (pendingSpace && buffer.isNotEmpty && !afterEquals) {
      buffer.write(' ');
    }
    pendingSpace = false;
    afterEquals = false;
    buffer.write(char);
  }
  return buffer.toString().trim();
}

String _normalizeOpenTag(
  String inner, {
  required bool selfClosing,
  required bool voidElement,
}) {
  final trimmed = inner.trimLeft();
  final nameMatch = RegExp(r'^([A-Za-z][A-Za-z0-9:-]*)').firstMatch(trimmed);
  if (nameMatch == null) {
    throw const FormatException('Invalid HTML tag.');
  }
  final name = nameMatch.group(1)!;
  var rest = trimmed.substring(name.length).trim();
  if (rest.endsWith('/')) {
    rest = rest.substring(0, rest.length - 1).trim();
  }
  final attributes = _normalizeAttributes(rest);
  final suffix = selfClosing && !voidElement ? ' /' : '';
  return '<$name${attributes.isEmpty ? '' : ' $attributes'}$suffix>';
}

List<_HtmlToken> _tokenizeHtml(String input) {
  final tokens = <_HtmlToken>[];
  var index = 0;
  while (index < input.length) {
    if (input.startsWith('<!--', index)) {
      final end = input.indexOf('-->', index + 4);
      if (end < 0) throw const FormatException('Unterminated HTML comment.');
      tokens.add(_HtmlToken.comment(input.substring(index, end + 3)));
      index = end + 3;
      continue;
    }
    if (input.startsWith('<!', index)) {
      final end = _findTagEnd(input, index + 2);
      if (end < 0) {
        throw const FormatException('Unterminated HTML declaration.');
      }
      tokens.add(_HtmlToken.doctype(input.substring(index, end + 1).trim()));
      index = end + 1;
      continue;
    }
    if (input.startsWith('</', index)) {
      final end = _findTagEnd(input, index + 2);
      if (end < 0) throw const FormatException('Unterminated closing tag.');
      final body = input.substring(index + 2, end).trim();
      final nameMatch = RegExp(r'^([A-Za-z][A-Za-z0-9:-]*)').firstMatch(body);
      if (nameMatch == null) {
        throw const FormatException('Invalid closing HTML tag.');
      }
      final name = nameMatch.group(1)!.toLowerCase();
      tokens.add(_HtmlToken.close('</$name>', name));
      index = end + 1;
      continue;
    }
    if (input[index] == '<' &&
        index + 1 < input.length &&
        RegExp(r'[A-Za-z]').hasMatch(input[index + 1])) {
      final end = _findTagEnd(input, index + 1);
      if (end < 0) throw const FormatException('Unterminated HTML tag.');
      final inner = input.substring(index + 1, end);
      final trimmedRight = inner.trimRight();
      final explicitSelfClosing = trimmedRight.endsWith('/');
      final trimmed = trimmedRight.endsWith('/')
          ? trimmedRight.substring(0, trimmedRight.length - 1)
          : trimmedRight;
      final nameMatch = RegExp(
        r'^\s*([A-Za-z][A-Za-z0-9:-]*)',
      ).firstMatch(trimmed);
      if (nameMatch == null) {
        throw const FormatException('Invalid HTML tag.');
      }
      final name = nameMatch.group(1)!.toLowerCase();
      final voidElement = _voidElements.contains(name);
      final selfClosing = explicitSelfClosing || voidElement;
      final raw = _normalizeOpenTag(
        trimmed,
        selfClosing: selfClosing,
        voidElement: voidElement,
      );
      tokens.add(
        _HtmlToken.open(
          raw,
          name,
          selfClosing: selfClosing,
          voidElement: voidElement,
        ),
      );
      index = end + 1;
      if (!selfClosing && _rawElements.contains(name)) {
        final pattern = RegExp(
          '</\\s*${RegExp.escape(name)}\\s*>',
          caseSensitive: false,
        );
        final match = pattern.firstMatch(input.substring(index));
        if (match == null) {
          throw FormatException('Unclosed <$name> element.');
        }
        final content = input.substring(index, index + match.start);
        if (content.isNotEmpty) {
          tokens.add(_HtmlToken.rawContent(content, name));
        }
        tokens.add(_HtmlToken.close('</$name>', name));
        index += match.end;
      }
      continue;
    }
    final next = input.indexOf('<', index);
    final end = next < 0 ? input.length : next;
    tokens.add(_HtmlToken.text(input.substring(index, end)));
    index = end;
  }
  return tokens;
}

bool _isInlineToken(_HtmlToken? token) {
  if (token == null) return false;
  return switch (token.kind) {
    _HtmlTokenKind.text => token.text.trim().isNotEmpty,
    _HtmlTokenKind.openTag => _inlineElements.contains(token.name),
    _HtmlTokenKind.closeTag => _inlineElements.contains(token.name),
    _ => false,
  };
}

_HtmlToken? _significantToken(List<_HtmlToken> tokens, int from, int step) {
  for (var index = from; index >= 0 && index < tokens.length; index += step) {
    final token = tokens[index];
    if (token.kind == _HtmlTokenKind.comment) continue;
    return token;
  }
  return null;
}

String _prettyHtml(String input) {
  final tokens = _tokenizeHtml(input);
  final lines = <String>[];
  var indent = 0;
  final inlineBuffer = StringBuffer();
  var pendingInlineSpace = false;

  void flushInline() {
    final content = inlineBuffer.toString().trim();
    inlineBuffer.clear();
    pendingInlineSpace = false;
    if (content.isNotEmpty) {
      lines.add('${'  ' * indent}$content');
    }
  }

  void writeLine(String content) {
    lines.add(content.isEmpty ? '' : '${'  ' * indent}$content');
  }

  void appendInline(String value) {
    if (pendingInlineSpace &&
        inlineBuffer.isNotEmpty &&
        !inlineBuffer.toString().endsWith(' ')) {
      inlineBuffer.write(' ');
    }
    pendingInlineSpace = false;
    inlineBuffer.write(value);
  }

  for (var index = 0; index < tokens.length; index++) {
    final token = tokens[index];
    switch (token.kind) {
      case _HtmlTokenKind.comment:
      case _HtmlTokenKind.doctype:
        flushInline();
        writeLine(token.raw);
      case _HtmlTokenKind.raw:
        final raw = token.text.trim();
        if (raw.isNotEmpty) {
          for (final line in raw.split('\n')) {
            writeLine(line.replaceAll(RegExp(r'\s+$'), ''));
          }
        }
      case _HtmlTokenKind.openTag:
        if (_inlineElements.contains(token.name)) {
          appendInline(token.raw);
        } else {
          flushInline();
          writeLine(token.raw);
          if (!token.selfClosing) indent++;
        }
      case _HtmlTokenKind.closeTag:
        if (_inlineElements.contains(token.name)) {
          appendInline(token.raw);
        } else {
          flushInline();
          if (indent > 0) indent--;
          writeLine(token.raw);
        }
      case _HtmlTokenKind.text:
        final raw = token.text;
        final collapsed = raw.replaceAll(RegExp(r'\s+'), ' ');
        if (collapsed.trim().isEmpty) {
          if (inlineBuffer.isNotEmpty &&
              _isInlineToken(_significantToken(tokens, index + 1, 1))) {
            if (!inlineBuffer.toString().endsWith(' ')) {
              inlineBuffer.write(' ');
            }
          }
          continue;
        }
        if (collapsed.startsWith(' ') &&
            inlineBuffer.isNotEmpty &&
            !inlineBuffer.toString().endsWith(' ')) {
          inlineBuffer.write(' ');
        }
        inlineBuffer.write(collapsed.trim());
        pendingInlineSpace = collapsed.endsWith(' ');
    }
  }
  flushInline();
  return lines.join('\n').trim();
}

String _minifyHtml(String input) {
  final tokens = _tokenizeHtml(input);
  final output = StringBuffer();
  var pendingSpace = false;

  for (var index = 0; index < tokens.length; index++) {
    final token = tokens[index];
    switch (token.kind) {
      case _HtmlTokenKind.comment:
        continue;
      case _HtmlTokenKind.doctype:
        output.write(token.raw);
      case _HtmlTokenKind.raw:
        output.write(token.text);
        pendingSpace = false;
      case _HtmlTokenKind.openTag:
      case _HtmlTokenKind.closeTag:
        if (pendingSpace && _isInlineToken(token)) {
          if (output.isNotEmpty && !output.toString().endsWith(' ')) {
            output.write(' ');
          }
        }
        pendingSpace = false;
        output.write(token.raw);
      case _HtmlTokenKind.text:
        final raw = token.text;
        final collapsed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
        if (collapsed.isEmpty) {
          if (output.isNotEmpty &&
              !output.toString().endsWith(' ') &&
              _isInlineToken(_significantToken(tokens, index - 1, -1)) &&
              _isInlineToken(_significantToken(tokens, index + 1, 1))) {
            output.write(' ');
          }
          pendingSpace = false;
          continue;
        }
        if (RegExp(r'^\s').hasMatch(raw) &&
            output.isNotEmpty &&
            !output.toString().endsWith(' ') &&
            _isInlineToken(_significantToken(tokens, index - 1, -1))) {
          output.write(' ');
        }
        output.write(collapsed);
        pendingSpace = RegExp(r'\s$').hasMatch(raw);
    }
  }
  return output.toString().trim();
}

/// Formats HTML with indentation or minifies it when [minify] is true.
String formatHtmlText(String input, {bool minify = false}) {
  if (input.trim().isEmpty) return '';
  return minify ? _minifyHtml(input) : _prettyHtml(input);
}

class HtmlFormatterScreen extends StatefulWidget {
  const HtmlFormatterScreen({super.key});

  @override
  State<HtmlFormatterScreen> createState() => _HtmlFormatterScreenState();
}

class _HtmlFormatterScreenState extends State<HtmlFormatterScreen> {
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
      final output = formatHtmlText(_input, minify: _minify);
      setState(() {
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'Invalid HTML: ${error.message}'
            : 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('HTML Formatter'),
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
                  _minify ? 'Compact HTML' : 'Indented HTML',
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
                        'HTML input',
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
                        hint: '<div><p>Hello <b>world</b></p></div>',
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
                        'HTML output',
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
                        hint: 'Formatted HTML will appear here',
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
