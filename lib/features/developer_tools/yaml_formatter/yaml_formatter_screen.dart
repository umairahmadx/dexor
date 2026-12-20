import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../yaml_to_json/yaml_to_json_screen.dart';

dynamic _sortYamlValue(dynamic value) {
  if (value is Map) {
    final entries = value.entries.toList()
      ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));
    return {
      for (final entry in entries) entry.key: _sortYamlValue(entry.value),
    };
  }
  if (value is List) {
    return [for (final item in value) _sortYamlValue(item)];
  }
  return value;
}

/// Validates YAML and returns canonically formatted YAML text.
String formatYamlText(String input, {bool sortKeys = false}) {
  if (input.trim().isEmpty) return '';
  try {
    final parsed = parseYamlToJson(input);
    final value = sortKeys ? _sortYamlValue(parsed) : parsed;
    return jsonToYaml(value);
  } on FormatException {
    rethrow;
  } catch (error) {
    throw FormatException('Invalid YAML: $error');
  }
}

class YamlFormatterScreen extends StatefulWidget {
  const YamlFormatterScreen({super.key});

  @override
  State<YamlFormatterScreen> createState() => _YamlFormatterScreenState();
}

class _YamlFormatterScreenState extends State<YamlFormatterScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _sortKeys = false;

  void _format() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = formatYamlText(_input, sortKeys: _sortKeys);
      setState(() {
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'Format error: ${error.message}'
            : 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('YAML Formatter'),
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
                label: const Text('Sort keys'),
                selected: _sortKeys,
                onSelected: (value) {
                  setState(() => _sortKeys = value);
                  _format();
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
                        'YAML input',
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
                        hint: 'name: Dexor\nitems:\n  - yaml\n  - json',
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
                        'Formatted YAML',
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
                        hint: 'Formatted YAML will appear here',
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
              'YAML format',
              if (_sortKeys) 'Sorted keys',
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
