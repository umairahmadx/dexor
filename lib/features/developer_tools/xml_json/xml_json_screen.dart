import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _XmlNode {
  _XmlNode(this.name);

  final String name;
  final Map<String, String> attributes = <String, String>{};
  final List<_XmlNode> children = <_XmlNode>[];
  final StringBuffer text = StringBuffer();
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

int _findDeclarationEnd(String input, int start) {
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

String _decodeXmlEntities(String value) {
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

String _escapeXmlText(String value) {
  return value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
}

String _escapeXmlAttribute(String value) {
  return _escapeXmlText(
    value,
  ).replaceAll('"', '&quot;').replaceAll("'", '&apos;');
}

class _XmlParser {
  _XmlParser(this.input);

  final String input;
  int index = 0;

  void _skipWhitespace() {
    while (index < input.length && input[index].trim().isEmpty) {
      index++;
    }
  }

  void _skipMisc() {
    while (true) {
      _skipWhitespace();
      if (input.startsWith('<!--', index)) {
        final end = input.indexOf('-->', index + 4);
        if (end < 0) throw const FormatException('Unterminated XML comment.');
        index = end + 3;
        continue;
      }
      if (input.startsWith('<?', index)) {
        final end = input.indexOf('?>', index + 2);
        if (end < 0) {
          throw const FormatException('Unterminated processing instruction.');
        }
        index = end + 2;
        continue;
      }
      if (input.startsWith('<!', index)) {
        final end = _findDeclarationEnd(input, index + 2);
        if (end < 0) {
          throw const FormatException('Unterminated XML declaration.');
        }
        index = end + 1;
        continue;
      }
      break;
    }
  }

  _XmlNode parse() {
    _skipMisc();
    if (index >= input.length || input[index] != '<') {
      throw const FormatException('No root XML element found.');
    }
    final root = _parseElement();
    _skipMisc();
    if (index < input.length) {
      throw const FormatException('Unexpected content after root element.');
    }
    return root;
  }

  _XmlNode _parseElement() {
    if (input[index] != '<' || input.startsWith('</', index)) {
      throw const FormatException('Expected an opening XML tag.');
    }
    final end = _findTagEnd(input, index + 1);
    if (end < 0) throw const FormatException('Unterminated opening tag.');
    final raw = input.substring(index + 1, end);
    final selfClosing = raw.trimRight().endsWith('/');
    final body = selfClosing
        ? raw.trimRight().substring(0, raw.trimRight().length - 1).trim()
        : raw.trim();
    final nameMatch = RegExp(r'^([A-Za-z_][A-Za-z0-9_.:-]*)').firstMatch(body);
    if (nameMatch == null) {
      throw const FormatException('Invalid XML tag name.');
    }
    final name = nameMatch.group(1)!;
    final node = _XmlNode(name);
    final attributesText = body.substring(name.length);
    var cursor = 0;
    while (cursor < attributesText.length) {
      while (cursor < attributesText.length &&
          attributesText[cursor].trim().isEmpty) {
        cursor++;
      }
      if (cursor >= attributesText.length) break;
      final attrNameMatch = RegExp(
        r'([A-Za-z_][A-Za-z0-9_.:-]*)',
      ).matchAsPrefix(attributesText, cursor);
      if (attrNameMatch == null) {
        throw FormatException('Malformed attribute in <$name>.');
      }
      final attrName = attrNameMatch.group(1)!;
      cursor = attrNameMatch.end;
      while (cursor < attributesText.length &&
          attributesText[cursor].trim().isEmpty) {
        cursor++;
      }
      if (cursor >= attributesText.length || attributesText[cursor] != '=') {
        throw FormatException('Malformed attribute in <$name>.');
      }
      cursor++;
      while (cursor < attributesText.length &&
          attributesText[cursor].trim().isEmpty) {
        cursor++;
      }
      if (cursor >= attributesText.length ||
          (attributesText[cursor] != '"' && attributesText[cursor] != "'")) {
        throw FormatException('Unquoted attribute in <$name>.');
      }
      final quote = attributesText[cursor];
      final valueStart = cursor + 1;
      final valueEnd = attributesText.indexOf(quote, valueStart);
      if (valueEnd < 0) {
        throw FormatException('Unterminated attribute in <$name>.');
      }
      node.attributes[attrName] = _decodeXmlEntities(
        attributesText.substring(valueStart, valueEnd),
      );
      cursor = valueEnd + 1;
    }
    index = end + 1;
    if (selfClosing) return node;

    while (index < input.length) {
      if (input.startsWith('<!--', index)) {
        final commentEnd = input.indexOf('-->', index + 4);
        if (commentEnd < 0) {
          throw const FormatException('Unterminated XML comment.');
        }
        index = commentEnd + 3;
        continue;
      }
      if (input.startsWith('<![CDATA[', index)) {
        final cdataEnd = input.indexOf(']]>', index + 9);
        if (cdataEnd < 0) {
          throw const FormatException('Unterminated CDATA section.');
        }
        node.text.write(input.substring(index + 9, cdataEnd));
        index = cdataEnd + 3;
        continue;
      }
      if (input.startsWith('<?', index)) {
        final piEnd = input.indexOf('?>', index + 2);
        if (piEnd < 0) {
          throw const FormatException('Unterminated processing instruction.');
        }
        index = piEnd + 2;
        continue;
      }
      if (input.startsWith('</', index)) {
        final closeEnd = _findTagEnd(input, index + 2);
        if (closeEnd < 0) {
          throw const FormatException('Unterminated closing tag.');
        }
        final closeName = input.substring(index + 2, closeEnd).trim();
        if (closeName != node.name) {
          throw FormatException(
            'Mismatched closing tag </$closeName>; expected </${node.name}>.',
          );
        }
        index = closeEnd + 1;
        return node;
      }
      if (input[index] == '<') {
        node.children.add(_parseElement());
        continue;
      }
      final nextTag = input.indexOf('<', index);
      final endText = nextTag < 0 ? input.length : nextTag;
      node.text.write(_decodeXmlEntities(input.substring(index, endText)));
      index = endText;
    }
    throw FormatException('Unclosed tag <${node.name}>.');
  }
}

dynamic _nodeToJson(
  _XmlNode node, {
  required String attributePrefix,
  required String textKey,
}) {
  final text = node.text.toString().trim();
  if (node.attributes.isEmpty && node.children.isEmpty) {
    return text;
  }
  final result = <String, dynamic>{};
  for (final entry in node.attributes.entries) {
    result['$attributePrefix${entry.key}'] = entry.value;
  }
  if (node.children.isNotEmpty) {
    for (final child in node.children) {
      final value = _nodeToJson(
        child,
        attributePrefix: attributePrefix,
        textKey: textKey,
      );
      if (result.containsKey(child.name) &&
          !result[child.name].toString().startsWith('@')) {
        final existing = result[child.name];
        if (existing is List) {
          existing.add(value);
        } else {
          result[child.name] = [existing, value];
        }
      } else if (result.containsKey(child.name)) {
        final existing = result[child.name];
        if (existing is List) {
          existing.add(value);
        } else {
          result[child.name] = [existing, value];
        }
      } else {
        result[child.name] = value;
      }
    }
    if (text.isNotEmpty) result[textKey] = text;
  } else if (text.isNotEmpty) {
    result[textKey] = text;
  }
  return result;
}

/// Converts XML text to a JSON string.
String xmlToJsonText(
  String xml, {
  String attributePrefix = '@',
  String textKey = '#text',
  bool pretty = true,
}) {
  final trimmed = xml.trim();
  if (trimmed.isEmpty) return '';
  final root = _XmlParser(trimmed).parse();
  final data = <String, dynamic>{
    root.name: _nodeToJson(
      root,
      attributePrefix: attributePrefix,
      textKey: textKey,
    ),
  };
  return pretty
      ? const JsonEncoder.withIndent('  ').convert(data)
      : jsonEncode(data);
}

String _renderXmlElement(
  String name,
  dynamic value, {
  required int depth,
  required String attributePrefix,
  required String textKey,
  required bool pretty,
}) {
  final indent = pretty ? '  ' * depth : '';
  if (value is List) {
    return value
        .map(
          (item) => _renderXmlElement(
            name,
            item,
            depth: depth,
            attributePrefix: attributePrefix,
            textKey: textKey,
            pretty: pretty,
          ),
        )
        .join(pretty ? '\n' : '');
  }
  if (value is Map) {
    final attributes = StringBuffer();
    String? text;
    final children = <MapEntry<String, dynamic>>[];
    for (final entry in value.entries) {
      final key = entry.key.toString();
      if (attributePrefix.isNotEmpty && key.startsWith(attributePrefix)) {
        final attrName = key.substring(attributePrefix.length);
        if (attrName.isNotEmpty) {
          attributes.write(
            ' $attrName="${_escapeXmlAttribute(entry.value?.toString() ?? '')}"',
          );
        }
      } else if (key == textKey) {
        text = entry.value?.toString();
      } else {
        children.add(MapEntry(key, entry.value));
      }
    }
    if (children.isEmpty) {
      final content = text == null ? '' : _escapeXmlText(text);
      if (content.isEmpty) return '$indent<$name$attributes/>';
      return '$indent<$name$attributes>$content</$name>';
    }
    final buffer = StringBuffer('$indent<$name$attributes>');
    if (text != null && text.isNotEmpty) {
      buffer.write(_escapeXmlText(text));
    }
    if (pretty) buffer.write('\n');
    for (var index = 0; index < children.length; index++) {
      buffer.write(
        _renderXmlElement(
          children[index].key,
          children[index].value,
          depth: depth + 1,
          attributePrefix: attributePrefix,
          textKey: textKey,
          pretty: pretty,
        ),
      );
      if (pretty) buffer.write('\n');
    }
    buffer.write('$indent</$name>');
    return buffer.toString();
  }
  if (value == null) return '$indent<$name/>';
  final text = _escapeXmlText(value.toString());
  if (text.isEmpty) return '$indent<$name/>';
  return '$indent<$name>$text</$name>';
}

/// Converts JSON text into XML with configurable root and attribute syntax.
String jsonToXmlText(
  String jsonText, {
  String rootName = 'root',
  String attributePrefix = '@',
  String textKey = '#text',
  bool pretty = true,
}) {
  final trimmed = jsonText.trim();
  if (trimmed.isEmpty) return '';
  final decoded = jsonDecode(trimmed);
  var elementName = rootName.trim().isEmpty ? 'root' : rootName.trim();
  dynamic value = decoded;
  if (decoded is Map &&
      decoded.length == 1 &&
      decoded.keys.first.toString() != textKey &&
      !(attributePrefix.isNotEmpty &&
          decoded.keys.first.toString().startsWith(attributePrefix))) {
    elementName = decoded.keys.first.toString();
    value = decoded.values.first;
  }
  if (value is List) {
    final inner = value
        .map(
          (item) => _renderXmlElement(
            'item',
            item,
            depth: 1,
            attributePrefix: attributePrefix,
            textKey: textKey,
            pretty: pretty,
          ),
        )
        .join(pretty ? '\n' : '');
    if (!pretty) return '<$elementName>$inner</$elementName>';
    return inner.isEmpty
        ? '<$elementName/>'
        : '<$elementName>\n$inner\n</$elementName>';
  }
  return _renderXmlElement(
    elementName,
    value,
    depth: 0,
    attributePrefix: attributePrefix,
    textKey: textKey,
    pretty: pretty,
  );
}

class XmlJsonScreen extends StatefulWidget {
  const XmlJsonScreen({super.key});

  @override
  State<XmlJsonScreen> createState() => _XmlJsonScreenState();
}

class _XmlJsonScreenState extends State<XmlJsonScreen> {
  final _rootController = TextEditingController(text: 'root');
  String _input = '';
  String _output = '';
  String _error = '';
  bool _toJson = true;
  bool _pretty = true;

  @override
  void initState() {
    super.initState();
    _rootController.addListener(_convert);
  }

  @override
  void dispose() {
    _rootController.removeListener(_convert);
    _rootController.dispose();
    super.dispose();
  }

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
      final result = _toJson
          ? xmlToJsonText(_input, pretty: _pretty)
          : jsonToXmlText(
              _input,
              rootName: _rootController.text,
              pretty: _pretty,
            );
      setState(() {
        _output = result;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = 'Conversion failed: $error';
      });
    }
  }

  void _switcher() {
    setState(() {
      _toJson = !_toJson;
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
        title: const Text('XML ↔ JSON'),
        actions: [
          IconButton(
            tooltip: _toJson ? 'Switch to JSON → XML' : 'Switch to XML → JSON',
            onPressed: _switcher,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: _rootController,
                    decoration: const InputDecoration(
                      labelText: 'Root element',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                FilterChip(
                  label: const Text('Pretty print'),
                  selected: _pretty,
                  onSelected: (value) {
                    setState(() => _pretty = value);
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
                        _toJson ? 'XML' : 'JSON',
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
                        hint: _toJson
                            ? '<book id="1"><title>Dexor</title></book>'
                            : '{"book": {"@id": "1", "title": "Dexor"}}',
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
                        _toJson ? 'JSON' : 'XML',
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
                        hint: _toJson
                            ? 'Converted JSON will appear here'
                            : 'Converted XML will appear here',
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
              _toJson ? 'XML → JSON' : 'JSON → XML',
              if (_error.isNotEmpty) 'Error',
              '${_input.trim().isEmpty ? 0 : _input.split('\n').length} input lines',
            ],
          ),
        ],
      ),
    );
  }
}
