import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../csv_json/csv_json_screen.dart' show parseCsvRows;

String _escapeXmlText(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

String _validateXmlElementName(String value, String label) {
  final trimmed = value.trim();
  if (!RegExp(r'^[A-Za-z_][A-Za-z0-9._-]*$').hasMatch(trimmed)) {
    throw FormatException(
      '$label must start with a letter or underscore and use letters, digits, ., _, or -.',
    );
  }
  if (trimmed.toLowerCase().startsWith('xml')) {
    throw FormatException('$label cannot start with "xml".');
  }
  return trimmed;
}

/// Converts CSV/TSV rows into nested XML elements.
String convertCsvToXml(
  String input, {
  String delimiter = ',',
  String rootName = 'rows',
  String rowName = 'row',
  bool hasHeader = true,
}) {
  if (input.length > 500000) {
    throw ArgumentError('CSV input must be at most 500000 characters.');
  }
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  final root = _validateXmlElementName(rootName, 'Root element');
  final row = _validateXmlElementName(rowName, 'Row element');
  if (input.trim().isEmpty) {
    throw ArgumentError('CSV input is empty.');
  }
  final rows = parseCsvRows(input, delimiter: delimiter);
  if (rows.isEmpty) {
    throw ArgumentError('CSV input is empty.');
  }
  final List<String> headers;
  final dataRows = <List<String>>[];
  if (hasHeader) {
    headers = rows.first
        .map((cell) => _validateXmlElementName(cell, 'Header column'))
        .toList();
    dataRows.addAll(rows.skip(1));
  } else {
    headers = const [];
    dataRows.addAll(rows);
  }
  final buffer = StringBuffer('<$root>\n');
  for (var rowIndex = 0; rowIndex < dataRows.length; rowIndex++) {
    final cells = dataRows[rowIndex];
    final columnCount = hasHeader ? headers.length : cells.length;
    if (hasHeader && cells.length > headers.length) {
      throw FormatException(
        'Row ${rowIndex + 2} has more cells than header columns.',
      );
    }
    buffer.writeln('  <$row>');
    for (var index = 0; index < columnCount; index++) {
      final name = hasHeader ? headers[index] : 'column${index + 1}';
      final value = index < cells.length ? cells[index] : '';
      buffer.writeln('    <$name>${_escapeXmlText(value)}</$name>');
    }
    buffer.writeln('  </$row>');
  }
  buffer.write('</$root>\n');
  return buffer.toString();
}

class CsvToXmlScreen extends StatefulWidget {
  const CsvToXmlScreen({super.key});

  @override
  State<CsvToXmlScreen> createState() => _CsvToXmlScreenState();
}

class _CsvToXmlScreenState extends State<CsvToXmlScreen> {
  final _inputController = TextEditingController(
    text: 'id,name,role\n1,Ada,Engineer\n2,Grace,Admiral',
  );
  final _delimiterController = TextEditingController(text: ',');
  final _rootController = TextEditingController(text: 'rows');
  final _rowController = TextEditingController(text: 'row');
  bool _hasHeader = true;

  @override
  void dispose() {
    _inputController.dispose();
    _delimiterController.dispose();
    _rootController.dispose();
    _rowController.dispose();
    super.dispose();
  }

  String _resolvedDelimiter(String input) {
    if (input == r'\t') return '\t';
    return input;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = convertCsvToXml(
        _inputController.text,
        delimiter: _resolvedDelimiter(_delimiterController.text),
        rootName: _rootController.text,
        rowName: _rowController.text,
        hasHeader: _hasHeader,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSV to XML Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert CSV, TSV, or delimited rows into readable XML elements '
            'with configurable root/row names and XML escaping.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _delimiterController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Delimiter',
                    helperText: 'Use \\t for tab.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _rootController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Root element',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _rowController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Row element',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('First row is header'),
            value: _hasHeader,
            onChanged: (value) => setState(() => _hasHeader = value),
          ),
          TextField(
            controller: _inputController,
            minLines: 6,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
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
                          'XML output',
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
                    minLines: 8,
                    maxLines: 22,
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
