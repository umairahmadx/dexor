import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/xml_json/xml_json_screen.dart'
    show jsonToXmlText, xmlToJsonText;
import '../../developer_tools/yaml_to_json/yaml_to_json_screen.dart'
    show jsonToYaml, parseYamlToJson;

const int xmlYamlMaxChars = 500000;

void _validateXmlYamlKeys(String attributePrefix, String textKey) {
  if (textKey.trim().isEmpty) {
    throw ArgumentError('Text key must not be empty.');
  }
}

String xmlToYaml(
  String xml, {
  String attributePrefix = '@',
  String textKey = '#text',
}) {
  if (xml.length > xmlYamlMaxChars) {
    throw ArgumentError(
      'XML input must be at most $xmlYamlMaxChars characters.',
    );
  }
  _validateXmlYamlKeys(attributePrefix, textKey);
  if (xml.trim().isEmpty) {
    throw const FormatException('XML input is required.');
  }
  try {
    final jsonText = xmlToJsonText(
      xml,
      attributePrefix: attributePrefix,
      textKey: textKey,
      pretty: false,
    );
    if (jsonText.trim().isEmpty) {
      throw const FormatException('XML input is required.');
    }
    return jsonToYaml(jsonDecode(jsonText));
  } on FormatException catch (caught) {
    throw FormatException('Invalid XML: ${caught.message}');
  } on ArgumentError {
    rethrow;
  } catch (error) {
    throw FormatException('Invalid XML: $error');
  }
}

String yamlToXml(
  String yaml, {
  String rootName = 'root',
  String attributePrefix = '@',
  String textKey = '#text',
}) {
  if (yaml.length > xmlYamlMaxChars) {
    throw ArgumentError(
      'YAML input must be at most $xmlYamlMaxChars characters.',
    );
  }
  _validateXmlYamlKeys(attributePrefix, textKey);
  final cleanedRoot = rootName.trim();
  if (cleanedRoot.isNotEmpty &&
      !RegExp(r'^[A-Za-z_][A-Za-z0-9_.-]*$').hasMatch(cleanedRoot)) {
    throw ArgumentError('Root name must be a valid XML element name.');
  }
  if (yaml.trim().isEmpty) {
    throw const FormatException('YAML input is required.');
  }
  try {
    final parsed = parseYamlToJson(yaml);
    return jsonToXmlText(
      jsonEncode(parsed),
      rootName: cleanedRoot,
      attributePrefix: attributePrefix,
      textKey: textKey,
      pretty: true,
    );
  } on FormatException catch (caught) {
    throw FormatException('Invalid YAML: ${caught.message}');
  } on ArgumentError {
    rethrow;
  } catch (error) {
    throw FormatException('Invalid YAML: $error');
  }
}

const String _sampleXml =
    '<catalog id="1">\n'
    '  <book id="bk101">\n'
    '    <author>Gambardella, Matthew</author>\n'
    '    <title>XML Developer</title>\n'
    '    <price>44.95</price>\n'
    '  </book>\n'
    '  <book id="bk102">\n'
    '    <author>Ralls, Kim</author>\n'
    '    <title>Midnight Rain</title>\n'
    '    <price>5.95</price>\n'
    '  </book>\n'
    '</catalog>';

const String _sampleYaml =
    'book:\n'
    "  '@id': bk101\n"
    '  author: Gambardella, Matthew\n'
    '  title: XML Developer\n'
    '  tags:\n'
    '    - xml\n'
    '    - yaml\n';

class XmlYamlScreen extends StatefulWidget {
  const XmlYamlScreen({super.key});

  @override
  State<XmlYamlScreen> createState() => _XmlYamlScreenState();
}

class _XmlYamlScreenState extends State<XmlYamlScreen> {
  final _xmlController = TextEditingController(text: _sampleXml);
  final _yamlController = TextEditingController(text: _sampleYaml);
  final _attributePrefixController = TextEditingController(text: '@');
  final _textKeyController = TextEditingController(text: '#text');
  final _rootNameController = TextEditingController(text: 'root');
  bool _xmlToYaml = true;

  @override
  void dispose() {
    _xmlController.dispose();
    _yamlController.dispose();
    _attributePrefixController.dispose();
    _textKeyController.dispose();
    _rootNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = _xmlToYaml
          ? xmlToYaml(
              _xmlController.text,
              attributePrefix: _attributePrefixController.text,
              textKey: _textKeyController.text,
            )
          : yamlToXml(
              _yamlController.text,
              rootName: _rootNameController.text,
              attributePrefix: _attributePrefixController.text,
              textKey: _textKeyController.text,
            );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('XML ↔ YAML Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert XML documents to YAML or YAML configuration to XML '
            'offline, with configurable attribute prefix, text key, and root '
            'name.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('XML → YAML'),
                icon: Icon(Icons.arrow_forward),
              ),
              ButtonSegment(
                value: false,
                label: Text('YAML → XML'),
                icon: Icon(Icons.arrow_back),
              ),
            ],
            selected: {_xmlToYaml},
            onSelectionChanged: (selection) {
              setState(() => _xmlToYaml = selection.first);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _xmlToYaml ? _xmlController : _yamlController,
            minLines: 6,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _xmlToYaml ? 'XML input' : 'YAML input',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _attributePrefixController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Attribute prefix',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _textKeyController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Text key',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          if (!_xmlToYaml) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _rootNameController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Root name',
                helperText:
                    'Used when the YAML root is not a single-key mapping.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _xmlToYaml ? 'YAML output' : 'XML output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
