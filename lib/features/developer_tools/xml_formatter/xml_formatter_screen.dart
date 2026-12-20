import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _XmlToken {
  const _XmlToken(
    this.type,
    this.raw, {
    this.name = '',
    this.selfClosing = false,
  });

  final String type;
  final String raw;
  final String name;
  final bool selfClosing;
}

int _findTagEnd(String input, int start) {
  var quote = '';
  for (var index = start; index < input.length; index++) {
    final char = input[index];
    if (quote.isNotEmpty) {
      if (char == quote) quote = '';
      continue;
    }
    if (char == '"' || char == "'") {
      quote = char;
      continue;
    }
    if (char == '>') return index;
  }
  return -1;
}

int _findDoctypeEnd(String input, int start) {
  var quote = '';
  var brackets = 0;
  for (var index = start; index < input.length; index++) {
    final char = input[index];
    if (quote.isNotEmpty) {
      if (char == quote) quote = '';
      continue;
    }
    if (char == '"' || char == "'") {
      quote = char;
      continue;
    }
    if (char == '[') {
      brackets++;
      continue;
    }
    if (char == ']' && brackets > 0) {
      brackets--;
      continue;
    }
    if (char == '>' && brackets == 0) return index;
  }
  return -1;
}

List<_XmlToken> _tokenizeXml(String input) {
  final tokens = <_XmlToken>[];
  final stack = <String>[];
  var index = 0;
  while (index < input.length) {
    final char = input[index];
    if (char != '<') {
      final next = input.indexOf('<', index);
      final end = next < 0 ? input.length : next;
      final text = input.substring(index, end);
      if (text.isNotEmpty) tokens.add(_XmlToken('text', text));
      index = end;
      continue;
    }
    if (input.startsWith('<!--', index)) {
      final end = input.indexOf('-->', index + 4);
      if (end < 0) {
        throw const FormatException('Unterminated XML comment.');
      }
      tokens.add(_XmlToken('raw', input.substring(index, end + 3)));
      index = end + 3;
      continue;
    }
    if (input.startsWith('<![CDATA[', index)) {
      final end = input.indexOf(']]>', index + 9);
      if (end < 0) {
        throw const FormatException('Unterminated CDATA section.');
      }
      tokens.add(_XmlToken('cdata', input.substring(index, end + 3)));
      index = end + 3;
      continue;
    }
    if (input.startsWith('<?', index)) {
      final end = input.indexOf('?>', index + 2);
      if (end < 0) {
        throw const FormatException('Unterminated processing instruction.');
      }
      tokens.add(_XmlToken('raw', input.substring(index, end + 2)));
      index = end + 2;
      continue;
    }
    if (input.startsWith('<!', index)) {
      final end = _findDoctypeEnd(input, index + 2);
      if (end < 0) {
        throw const FormatException('Unterminated XML declaration.');
      }
      tokens.add(_XmlToken('raw', input.substring(index, end + 1)));
      index = end + 1;
      continue;
    }
    if (input.startsWith('</', index)) {
      final end = _findTagEnd(input, index + 2);
      if (end < 0) {
        throw const FormatException('Unterminated closing tag.');
      }
      final name = input.substring(index + 2, end).trim();
      if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_.:-]*$').hasMatch(name)) {
        throw FormatException('Invalid closing tag </$name>.');
      }
      if (stack.isEmpty) {
        throw FormatException('Unexpected closing tag </$name>.');
      }
      final expected = stack.removeLast();
      if (expected != name) {
        throw FormatException(
          'Mismatched closing tag </$name>; expected </$expected>.',
        );
      }
      tokens.add(_XmlToken('close', '</$name>', name: name));
      index = end + 1;
      continue;
    }
    final end = _findTagEnd(input, index + 1);
    if (end < 0) {
      throw const FormatException('Unterminated opening tag.');
    }
    final raw = input.substring(index, end + 1);
    final match = RegExp(r'^<\s*([A-Za-z_][A-Za-z0-9_.:-]*)').firstMatch(raw);
    if (match == null) {
      throw FormatException('Invalid tag: $raw');
    }
    final name = match.group(1)!;
    final selfClosing = raw.endsWith('/>');
    tokens.add(_XmlToken('open', raw, name: name, selfClosing: selfClosing));
    if (!selfClosing) stack.add(name);
    index = end + 1;
  }
  if (stack.isNotEmpty) {
    throw FormatException('Unclosed tag <${stack.last}>.');
  }
  return tokens;
}

String _normalizeTag(String raw) {
  final chars = <String>[];
  var quote = '';
  for (var index = 0; index < raw.length; index++) {
    final char = raw[index];
    if (quote.isNotEmpty) {
      chars.add(char);
      if (char == quote) quote = '';
      continue;
    }
    if (char == '"' || char == "'") {
      quote = char;
      chars.add(char);
      continue;
    }
    if (char.trim().isEmpty) {
      if (chars.isNotEmpty &&
          chars.last != ' ' &&
          chars.last != '<' &&
          chars.last != '/') {
        chars.add(' ');
      }
      continue;
    }
    if (char == '/' && index + 1 < raw.length && raw[index + 1] == '>') {
      if (chars.isNotEmpty && chars.last == ' ') chars.removeLast();
      chars.add('/');
      continue;
    }
    if (char == '>') {
      if (chars.isNotEmpty && chars.last == ' ') chars.removeLast();
      chars.add('>');
      continue;
    }
    chars.add(char);
  }
  return chars.join();
}

/// Formats XML with indentation and validation.
String formatXml(String input, {String indent = '  '}) {
  final trimmedInput = input.trim();
  if (trimmedInput.isEmpty) return '';
  final tokens = _tokenizeXml(input);
  final lines = <String>[];
  var depth = 0;
  var index = 0;
  while (index < tokens.length) {
    final token = tokens[index];
    switch (token.type) {
      case 'open':
        final openRaw = _normalizeTag(token.raw);
        if (!token.selfClosing &&
            index + 2 < tokens.length &&
            tokens[index + 1].type == 'text' &&
            tokens[index + 1].raw.trim().isNotEmpty &&
            tokens[index + 2].type == 'close' &&
            tokens[index + 2].name == token.name) {
          lines.add(
            '${indent * depth}$openRaw${tokens[index + 1].raw.trim()}</${token.name}>',
          );
          index += 3;
          continue;
        }
        lines.add('${indent * depth}$openRaw');
        if (!token.selfClosing) depth++;
        index++;
      case 'close':
        depth = depth > 0 ? depth - 1 : 0;
        lines.add('${indent * depth}</${token.name}>');
        index++;
      case 'text':
        final text = token.raw.trim();
        if (text.isNotEmpty) lines.add('${indent * depth}$text');
        index++;
      case 'cdata':
        lines.add('${indent * depth}${token.raw.trim()}');
        index++;
      default:
        lines.add('${indent * depth}${token.raw.trim()}');
        index++;
    }
  }
  return lines.join('\n');
}

/// Removes insignificant whitespace from XML while validating tags.
String minifyXml(String input) {
  if (input.trim().isEmpty) return '';
  final tokens = _tokenizeXml(input);
  final buffer = StringBuffer();
  for (final token in tokens) {
    switch (token.type) {
      case 'open':
        buffer.write(_normalizeTag(token.raw));
      case 'close':
        buffer.write('</${token.name}>');
      case 'text':
        final text = token.raw.trim();
        if (text.isNotEmpty) buffer.write(text);
      default:
        buffer.write(token.raw.trim());
    }
  }
  return buffer.toString();
}

class XmlFormatterScreen extends StatefulWidget {
  const XmlFormatterScreen({super.key});

  @override
  State<XmlFormatterScreen> createState() => _XmlFormatterScreenState();
}

class _XmlFormatterScreenState extends State<XmlFormatterScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _format = true;

  void _convert() {
    final trimmed = _input.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final result = _format ? formatXml(_input) : minifyXml(_input);
      setState(() {
        _output = result;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = 'Invalid XML: $error';
      });
    }
  }

  void _clear() {
    setState(() {
      _input = '';
      _output = '';
      _error = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('XML Formatter'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
          IconButton(
            tooltip: 'Clear',
            onPressed: _input.isEmpty ? null : _clear,
            icon: const Icon(Icons.clear_all),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Format')),
                    ButtonSegment(value: false, label: Text('Minify')),
                  ],
                  selected: {_format},
                  onSelectionChanged: (selection) {
                    setState(() => _format = selection.first);
                    _convert();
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
                        'Input XML',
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
                        hint: '<root><item id="1">Text</item></root>',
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
                        _format ? 'Formatted XML' : 'Minified XML',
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
                        hint: 'Output XML will appear here',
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
              _format ? 'Format' : 'Minify',
              if (_error.isNotEmpty) 'Invalid XML',
              '${_input.trim().isEmpty ? 0 : _input.split('\n').length} input lines',
            ],
          ),
        ],
      ),
    );
  }
}
