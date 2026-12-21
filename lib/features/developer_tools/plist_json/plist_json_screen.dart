import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _PlistElement {
  _PlistElement(this.tag);

  final String tag;
  final List<_PlistElement> children = [];
  final StringBuffer text = StringBuffer();
}

String _decodePlistEntities(String value) {
  return value.replaceAllMapped(
    RegExp(r'&(#x[0-9a-fA-F]+|#[0-9]+|[A-Za-z]+);'),
    (match) {
      final entity = match.group(1)!;
      if (entity.startsWith('#x') || entity.startsWith('#X')) {
        final code = int.tryParse(entity.substring(2), radix: 16);
        return code == null ? match.group(0)! : String.fromCharCode(code);
      }
      if (entity.startsWith('#')) {
        final code = int.tryParse(entity.substring(1));
        return code == null ? match.group(0)! : String.fromCharCode(code);
      }
      return switch (entity) {
        'amp' => '&',
        'lt' => '<',
        'gt' => '>',
        'quot' => '"',
        'apos' => "'",
        _ => match.group(0)!,
      };
    },
  );
}

class _PlistParser {
  _PlistParser(this.input);

  final String input;
  int index = 0;

  void _skipWhitespace() {
    while (index < input.length && input[index].trim().isEmpty) {
      index++;
    }
  }

  void _skipComment() {
    final end = input.indexOf('-->', index + 4);
    if (end < 0) throw const FormatException('Unterminated XML comment.');
    index = end + 3;
  }

  void _skipProcessingInstruction() {
    final end = input.indexOf('?>', index + 2);
    if (end < 0) {
      throw const FormatException('Unterminated XML processing instruction.');
    }
    index = end + 2;
  }

  void _skipDeclaration() {
    var quote = '';
    var brackets = 0;
    for (var cursor = index + 2; cursor < input.length; cursor++) {
      final character = input[cursor];
      if (quote.isNotEmpty) {
        if (character == quote) quote = '';
        continue;
      }
      if (character == '"' || character == "'") {
        quote = character;
        continue;
      }
      if (character == '[') {
        brackets++;
        continue;
      }
      if (character == ']' && brackets > 0) {
        brackets--;
        continue;
      }
      if (character == '>' && brackets == 0) {
        index = cursor + 1;
        return;
      }
    }
    throw const FormatException('Unterminated XML declaration.');
  }

  void _skipMisc() {
    while (true) {
      _skipWhitespace();
      if (index >= input.length) return;
      if (input.startsWith('<!--', index)) {
        _skipComment();
        continue;
      }
      if (input.startsWith('<?', index)) {
        _skipProcessingInstruction();
        continue;
      }
      if (input.startsWith('<!DOCTYPE', index)) {
        _skipDeclaration();
        continue;
      }
      return;
    }
  }

  bool _isTagTerminator(String character) =>
      character.trim().isEmpty || character == '>' || character == '/';

  String _readName() {
    final start = index;
    while (index < input.length && !_isTagTerminator(input[index])) {
      index++;
    }
    return input.substring(start, index);
  }

  _PlistElement _parseElement() {
    if (index >= input.length || input[index] != '<') {
      throw const FormatException('Expected an XML element.');
    }
    if (input.startsWith('</', index) ||
        input.startsWith('<!', index) ||
        input.startsWith('<?', index)) {
      throw const FormatException('Unexpected XML markup.');
    }
    index++;
    final name = _readName();
    if (name.isEmpty) {
      throw const FormatException('Missing XML element name.');
    }
    var quote = '';
    var lastNonWhitespace = '';
    var selfClosing = false;
    var closedStartTag = false;
    while (index < input.length) {
      final character = input[index];
      if (quote.isNotEmpty) {
        if (character == quote) quote = '';
        index++;
        continue;
      }
      if (character == '"' || character == "'") {
        quote = character;
        lastNonWhitespace = character;
        index++;
        continue;
      }
      if (character == '>') {
        selfClosing = lastNonWhitespace == '/';
        index++;
        closedStartTag = true;
        break;
      }
      if (character.trim().isNotEmpty) lastNonWhitespace = character;
      index++;
    }
    if (!closedStartTag) {
      throw FormatException('Unterminated XML start tag <$name>.');
    }
    final node = _PlistElement(name);
    if (selfClosing) return node;
    while (index < input.length) {
      if (input.startsWith('</', index)) {
        index += 2;
        final closeName = _readName();
        if (closeName.isEmpty) {
          throw const FormatException('Missing XML closing tag name.');
        }
        _skipWhitespace();
        if (index >= input.length || input[index] != '>') {
          throw const FormatException('Unterminated XML closing tag.');
        }
        index++;
        if (closeName != name) {
          throw FormatException(
            'Mismatched XML closing tag </$closeName> for <$name>.',
          );
        }
        return node;
      }
      if (input.startsWith('<!--', index)) {
        _skipComment();
        continue;
      }
      if (input.startsWith('<![CDATA[', index)) {
        index += 9;
        final end = input.indexOf(']]>', index);
        if (end < 0) {
          throw const FormatException('Unterminated XML CDATA section.');
        }
        node.text.write(input.substring(index, end));
        index = end + 3;
        continue;
      }
      if (input[index] == '<') {
        node.children.add(_parseElement());
        continue;
      }
      final next = input.indexOf('<', index);
      if (next < 0) {
        throw FormatException('XML element <$name> is not closed.');
      }
      node.text.write(input.substring(index, next));
      index = next;
    }
    throw FormatException('XML element <$name> is not closed.');
  }

  Object? parseDocument() {
    _skipMisc();
    if (index >= input.length) {
      throw const FormatException('Empty plist document.');
    }
    final root = _parseElement();
    _skipMisc();
    if (index < input.length) {
      throw const FormatException('Unexpected content after plist document.');
    }
    if (root.tag != 'plist') {
      throw const FormatException('Root element must be <plist>.');
    }
    if (root.children.length != 1) {
      throw const FormatException(
        'A plist must contain exactly one root value.',
      );
    }
    return _decodePlistValue(root.children.first);
  }
}

void _ensureScalar(_PlistElement node) {
  if (node.children.isNotEmpty) {
    throw FormatException('Plist <${node.tag}> cannot contain child elements.');
  }
}

Object? _decodePlistValue(_PlistElement node) {
  switch (node.tag) {
    case 'dict':
      final map = <String, Object?>{};
      for (var index = 0; index < node.children.length; index += 2) {
        final keyNode = node.children[index];
        if (keyNode.tag != 'key') {
          throw FormatException(
            'Plist <dict> expected <key> but found <${keyNode.tag}>.',
          );
        }
        if (keyNode.children.isNotEmpty) {
          throw const FormatException('Plist <key> cannot contain elements.');
        }
        if (index + 1 >= node.children.length) {
          throw const FormatException('Plist <key> has no value.');
        }
        final valueNode = node.children[index + 1];
        if (valueNode.tag == 'key') {
          throw const FormatException('Plist <key> has no value.');
        }
        final key = _decodePlistEntities(keyNode.text.toString());
        map[key] = _decodePlistValue(valueNode);
      }
      return map;
    case 'array':
      return [for (final child in node.children) _decodePlistValue(child)];
    case 'string':
      _ensureScalar(node);
      return _decodePlistEntities(node.text.toString());
    case 'integer':
      _ensureScalar(node);
      final text = _decodePlistEntities(node.text.toString()).trim();
      final parsed = int.tryParse(text);
      if (parsed == null) {
        throw FormatException('Invalid plist integer "$text".');
      }
      return parsed;
    case 'real':
      _ensureScalar(node);
      final text = _decodePlistEntities(node.text.toString()).trim();
      final parsed = double.tryParse(text);
      if (parsed == null || !parsed.isFinite) {
        throw FormatException('Invalid plist real "$text".');
      }
      return parsed;
    case 'true':
      _ensureScalar(node);
      return true;
    case 'false':
      _ensureScalar(node);
      return false;
    case 'data':
      _ensureScalar(node);
      final raw = _decodePlistEntities(
        node.text.toString(),
      ).replaceAll(RegExp(r'\s+'), '');
      try {
        return base64Encode(base64Decode(raw));
      } on FormatException {
        throw const FormatException('Invalid plist <data> Base64.');
      }
    case 'date':
      _ensureScalar(node);
      return _decodePlistEntities(node.text.toString()).trim();
    case 'key':
      throw const FormatException('Unexpected <key> outside <dict>.');
    default:
      throw FormatException('Unsupported plist element <${node.tag}>.');
  }
}

/// Parses an XML property list into JSON-compatible Dart objects.
Object? parsePlist(String xml) => _PlistParser(xml).parseDocument();

/// Converts XML plist text to pretty-printed JSON.
String plistToJsonText(String xml) {
  final parsed = parsePlist(xml);
  return const JsonEncoder.withIndent('  ').convert(parsed);
}

String _escapePlistText(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

void _writePlistValue(StringBuffer buffer, Object? value, int depth) {
  final pad = '  ' * depth;
  if (value is Map) {
    if (value.isEmpty) {
      buffer.writeln('$pad<dict/>');
      return;
    }
    buffer.writeln('$pad<dict>');
    for (final entry in value.entries) {
      final key = entry.key;
      if (key is! String) {
        throw const FormatException('Plist dictionaries require string keys.');
      }
      buffer.writeln('$pad  <key>${_escapePlistText(key)}</key>');
      _writePlistValue(buffer, entry.value, depth + 1);
    }
    buffer.writeln('$pad</dict>');
    return;
  }
  if (value is List) {
    if (value.isEmpty) {
      buffer.writeln('$pad<array/>');
      return;
    }
    buffer.writeln('$pad<array>');
    for (final item in value) {
      _writePlistValue(buffer, item, depth + 1);
    }
    buffer.writeln('$pad</array>');
    return;
  }
  if (value is String) {
    buffer.writeln('$pad<string>${_escapePlistText(value)}</string>');
    return;
  }
  if (value is bool) {
    buffer.writeln('$pad${value ? '<true/>' : '<false/>'}');
    return;
  }
  if (value is int) {
    buffer.writeln('$pad<integer>$value</integer>');
    return;
  }
  if (value is double) {
    if (!value.isFinite) {
      throw const FormatException('Plist real values must be finite.');
    }
    buffer.writeln('$pad<real>$value</real>');
    return;
  }
  if (value == null) {
    throw const FormatException('JSON null cannot be represented in a plist.');
  }
  throw FormatException('Unsupported plist value type: ${value.runtimeType}.');
}

/// Converts a JSON-compatible value into a pretty-printed XML plist.
String toPlistXml(Object? value) {
  final buffer = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" '
      '"http://www.apple.com/DTDs/PropertyList-1.0.dtd">',
    )
    ..writeln('<plist version="1.0">');
  _writePlistValue(buffer, value, 0);
  buffer.writeln('</plist>');
  return buffer.toString();
}

/// Converts JSON text into a pretty-printed XML plist.
String jsonToPlistText(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException catch (error) {
    throw FormatException('Invalid JSON: ${error.message}');
  }
  return toPlistXml(decoded);
}

class PlistJsonScreen extends StatefulWidget {
  const PlistJsonScreen({super.key});

  @override
  State<PlistJsonScreen> createState() => _PlistJsonScreenState();
}

class _PlistJsonScreenState extends State<PlistJsonScreen> {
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
      final output = _toJson
          ? plistToJsonText(_input)
          : jsonToPlistText(_input);
      setState(() {
        _output = output;
        _error = '';
        _status = _toJson ? 'Plist → JSON' : 'JSON → Plist';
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
        title: const Text('Plist ↔ JSON'),
        actions: [
          IconButton(
            tooltip: _toJson
                ? 'Switch to JSON → Plist'
                : 'Switch to Plist → JSON',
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
                        _toJson ? 'Plist XML' : 'JSON',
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
                        hint: _toJson ? 'Paste plist XML...' : 'Paste JSON...',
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
                        _toJson ? 'JSON' : 'Plist XML',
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
