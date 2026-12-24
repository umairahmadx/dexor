import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../csv_markdown/csv_markdown_screen.dart' show parseCsvRowsForMarkdown;

const _yamlReservedWords = <String>{
  'true',
  'false',
  'null',
  'yes',
  'no',
  'on',
  'off',
  '~',
};

bool _isPlainYamlString(String value) {
  if (value.isEmpty) return false;
  if (value.trim() != value) return false;
  if (_yamlReservedWords.contains(value.toLowerCase())) return false;
  return RegExp(r'^[A-Za-z][A-Za-z0-9 _./()-]*$').hasMatch(value);
}

String _dedupeKey(String key, Set<String> used) {
  if (used.add(key)) return key;
  var suffix = 2;
  while (!used.add('${key}_$suffix')) {
    suffix++;
  }
  return '${key}_$suffix';
}

String _yamlKey(String value, int index, Set<String> used) {
  final trimmed = value.trim();
  final base = trimmed.isEmpty ? 'column_$index' : trimmed;
  final key = _dedupeKey(base, used);
  return _isPlainYamlString(key) ? key : jsonEncode(key);
}

/// Formats one CSV cell as a YAML scalar, optionally inferring simple types.
String formatYamlScalar(String value, {bool inferTypes = true}) {
  final trimmed = value.trim();
  if (inferTypes) {
    if (trimmed.isEmpty) return 'null';
    final lowered = trimmed.toLowerCase();
    if (lowered == 'true' || lowered == 'false') return lowered;
    if (lowered == 'null' || trimmed == '~') return 'null';
    if (RegExp(r'^-?(0|[1-9][0-9]*)(\.[0-9]+)?$').hasMatch(trimmed)) {
      return trimmed;
    }
  }
  if (_isPlainYamlString(trimmed)) return trimmed;
  return jsonEncode(trimmed);
}

/// Converts CSV or delimited rows into a YAML sequence of mappings.
String csvToYaml(
  String csv, {
  String delimiter = ',',
  bool firstRowIsHeader = true,
  bool inferTypes = true,
}) {
  if (csv.length > 500000) {
    throw ArgumentError('CSV input must be at most 500000 characters.');
  }
  final rows = parseCsvRowsForMarkdown(
    csv,
    delimiter: delimiter,
  ).where((row) => row.any((cell) => cell.trim().isNotEmpty)).toList();
  if (rows.isEmpty) {
    throw const FormatException('CSV input is required.');
  }
  final width = rows.fold<int>(
    0,
    (maximum, row) => row.length > maximum ? row.length : maximum,
  );
  final headerSource = firstRowIsHeader ? rows.first : <String>[];
  final usedKeys = <String>{};
  final keys = List<String>.generate(width, (index) {
    final raw = index < headerSource.length ? headerSource[index] : '';
    return _yamlKey(raw, index + 1, usedKeys);
  });
  final dataRows = firstRowIsHeader ? rows.skip(1) : rows;
  final output = <String>[];
  for (final row in dataRows) {
    if (row.every((cell) => cell.trim().isEmpty)) continue;
    if (output.isNotEmpty) output.add('');
    for (var index = 0; index < width; index++) {
      final raw = index < row.length ? row[index] : '';
      final scalar = formatYamlScalar(raw, inferTypes: inferTypes);
      if (index == 0) {
        output.add('- ${keys[index]}: $scalar');
      } else {
        output.add('  ${keys[index]}: $scalar');
      }
    }
  }
  if (output.isEmpty) return '[]\n';
  return '${output.join('\n')}\n';
}

class CsvYamlScreen extends StatefulWidget {
  const CsvYamlScreen({super.key});

  @override
  State<CsvYamlScreen> createState() => _CsvYamlScreenState();
}

class _CsvYamlScreenState extends State<CsvYamlScreen> {
  final _controller = TextEditingController(
    text:
        'name,age,active,notes\n'
        'Ada Lovelace,36,true,"First programmer"\n'
        'Grace Hopper,85,false,"COBOL: pioneer"\n',
  );
  String _delimiter = ',';
  bool _firstRowIsHeader = true;
  bool _inferTypes = true;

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
      output = csvToYaml(
        _controller.text,
        delimiter: _delimiter,
        firstRowIsHeader: _firstRowIsHeader,
        inferTypes: _inferTypes,
      );
    } on ArgumentError catch (exception) {
      error = exception.message.toString();
    } on FormatException catch (exception) {
      error = exception.message;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSV to YAML Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert CSV or delimited rows into a YAML sequence of mappings '
            'with safe quoting and optional number, boolean, and null '
            'inference.',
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
            title: const Text('First row contains column names'),
            value: _firstRowIsHeader,
            onChanged: (value) => setState(() => _firstRowIsHeader = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Infer numbers, booleans, and null'),
            value: _inferTypes,
            onChanged: (value) => setState(() => _inferTypes = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'CSV input',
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
                          'YAML output',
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
                    maxLines: 12,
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
