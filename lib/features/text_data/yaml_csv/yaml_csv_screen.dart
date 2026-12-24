import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/yaml_to_json/yaml_to_json_screen.dart'
    show parseYamlToJson;

String _yamlCsvCell(Object? value) {
  if (value == null) return '';
  if (value is String) return value;
  if (value is bool || value is num) return value.toString();
  return jsonEncode(value);
}

String _escapeYamlCsvField(String value, String delimiter) {
  final needsQuotes =
      value.contains(delimiter) ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r');
  if (!needsQuotes) return value;
  return '"${value.replaceAll('"', '""')}"';
}

Map<String, Object?> _yamlRowMap(Object value) {
  if (value is! Map) {
    throw const FormatException('All items in the YAML list must be mappings.');
  }
  final row = <String, Object?>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw const FormatException('YAML mapping keys must be strings.');
    }
    row[entry.key as String] = entry.value;
  }
  return row;
}

/// Converts a YAML mapping or list of mappings into CSV rows.
String yamlToCsv(
  String yaml, {
  String delimiter = ',',
  bool includeHeader = true,
}) {
  if (yaml.length > 500000) {
    throw ArgumentError('YAML input must be at most 500000 characters.');
  }
  if (delimiter.length != 1 ||
      delimiter == '"' ||
      delimiter == '\n' ||
      delimiter == '\r') {
    throw ArgumentError(
      'Delimiter must be a single character other than a quote or newline.',
    );
  }
  if (yaml.trim().isEmpty) {
    throw const FormatException('YAML input is required.');
  }
  final Object? parsed;
  try {
    parsed = parseYamlToJson(yaml);
  } on FormatException catch (caught) {
    throw FormatException('Invalid YAML: ${caught.message}');
  } catch (caught) {
    throw FormatException('Invalid YAML: $caught');
  }
  final rows = <Map<String, Object?>>[];
  if (parsed is Map) {
    rows.add(_yamlRowMap(parsed));
  } else if (parsed is List) {
    if (parsed.isEmpty) {
      throw const FormatException(
        'YAML list must contain at least one mapping.',
      );
    }
    for (final item in parsed) {
      rows.add(_yamlRowMap(item));
    }
  } else {
    throw const FormatException(
      'Root YAML value must be a mapping or a list of mappings.',
    );
  }
  final columns = <String>[];
  final seenColumns = <String>{};
  for (final row in rows) {
    for (final key in row.keys) {
      if (seenColumns.add(key)) columns.add(key);
    }
  }
  if (columns.isEmpty) {
    throw const FormatException('YAML mappings have no columns.');
  }
  final lines = <String>[];
  if (includeHeader) {
    lines.add(
      columns
          .map((column) => _escapeYamlCsvField(column, delimiter))
          .join(delimiter),
    );
  }
  for (final row in rows) {
    lines.add(
      columns
          .map(
            (column) =>
                _escapeYamlCsvField(_yamlCsvCell(row[column]), delimiter),
          )
          .join(delimiter),
    );
  }
  return '${lines.join('\n')}\n';
}

class YamlCsvScreen extends StatefulWidget {
  const YamlCsvScreen({super.key});

  @override
  State<YamlCsvScreen> createState() => _YamlCsvScreenState();
}

class _YamlCsvScreenState extends State<YamlCsvScreen> {
  final _controller = TextEditingController(
    text:
        '- name: Ada Lovelace\n'
        '  age: 36\n'
        '  active: true\n'
        '- name: Grace Hopper\n'
        '  age: 85\n'
        '  active: false\n',
  );
  String _delimiter = ',';
  bool _includeHeader = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = yamlToCsv(
        _controller.text,
        delimiter: _delimiter,
        includeHeader: _includeHeader,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('YAML to CSV Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert a YAML mapping or list of mappings into CSV rows with '
            'unioned columns, quoting, and delimiter options.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _delimiter,
            decoration: const InputDecoration(
              labelText: 'Delimiter',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: ',', child: Text('Comma')),
              DropdownMenuItem(value: ';', child: Text('Semicolon')),
              DropdownMenuItem(value: '\t', child: Text('Tab')),
              DropdownMenuItem(value: '|', child: Text('Pipe')),
            ],
            onChanged: (value) => setState(() => _delimiter = value ?? ','),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include header row'),
            value: _includeHeader,
            onChanged: (value) => setState(() => _includeHeader = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            minLines: 8,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'YAML input',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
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
                          'CSV output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 6,
                    maxLines: 16,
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
