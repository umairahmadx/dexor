import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/toml_json/toml_json_screen.dart';
import '../../developer_tools/yaml_to_json/yaml_to_json_screen.dart';

/// Converts a YAML mapping into TOML text.
String yamlToTomlText(String yaml) {
  if (yaml.length > 500000) {
    throw ArgumentError('YAML input must be at most 500000 characters.');
  }
  if (yaml.trim().isEmpty) return '';
  Object? parsed;
  try {
    parsed = parseYamlToJson(yaml);
  } on FormatException catch (caught) {
    throw FormatException('Invalid YAML: ${caught.message}');
  } catch (error) {
    throw FormatException('Invalid YAML: $error');
  }
  if (parsed is! Map) {
    throw const FormatException(
      'YAML root must be a mapping to convert to TOML.',
    );
  }
  try {
    return jsonToTomlText(jsonEncode(parsed));
  } on FormatException catch (caught) {
    throw FormatException('Cannot convert to TOML: ${caught.message}');
  } catch (error) {
    throw FormatException('Cannot convert to TOML: $error');
  }
}

/// Converts TOML text into YAML text.
String tomlToYamlText(String toml) {
  if (toml.length > 500000) {
    throw ArgumentError('TOML input must be at most 500000 characters.');
  }
  if (toml.trim().isEmpty) return '';
  try {
    final jsonText = tomlToJsonText(toml, pretty: false);
    if (jsonText.trim().isEmpty) return '';
    return jsonToYaml(jsonDecode(jsonText));
  } on FormatException catch (caught) {
    throw FormatException('Invalid TOML: ${caught.message}');
  } catch (error) {
    throw FormatException('Invalid TOML: $error');
  }
}

class YamlTomlScreen extends StatefulWidget {
  const YamlTomlScreen({super.key});

  @override
  State<YamlTomlScreen> createState() => _YamlTomlScreenState();
}

class _YamlTomlScreenState extends State<YamlTomlScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _yamlToToml = true;

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = _yamlToToml
          ? yamlToTomlText(_input)
          : tomlToYamlText(_input);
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
      _yamlToToml = !_yamlToToml;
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
        title: const Text('YAML ↔ TOML'),
        actions: [
          IconButton(
            tooltip: _yamlToToml
                ? 'Switch to TOML → YAML'
                : 'Switch to YAML → TOML',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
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
                        _yamlToToml ? 'YAML input' : 'TOML input',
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
                        hint: _yamlToToml
                            ? 'server:\n  host: localhost\n  port: 8080'
                            : '[server]\nhost = "localhost"\nport = 8080',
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
                        _yamlToToml ? 'TOML output' : 'YAML output',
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
                            color: theme.colorScheme.error,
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
              _yamlToToml ? 'YAML → TOML' : 'TOML → YAML',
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
