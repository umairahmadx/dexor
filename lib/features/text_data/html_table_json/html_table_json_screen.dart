import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../html_table/html_table_screen.dart' show extractHtmlTables;

String _escapeHtml(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

/// Converts the selected HTML table into a JSON array of row objects.
String htmlTableToJson(String html, {int tableIndex = 0}) {
  if (html.length > 500000) {
    throw ArgumentError('HTML input must be at most 500000 characters.');
  }
  final tables = extractHtmlTables(html);
  if (tables.isEmpty) {
    throw const FormatException('No HTML tables found.');
  }
  if (tableIndex < 0 || tableIndex >= tables.length) {
    throw ArgumentError(
      'Table index $tableIndex is out of range (found ${tables.length}).',
    );
  }
  final rows = tables[tableIndex];
  if (rows.isEmpty) {
    throw const FormatException('Selected HTML table has no rows.');
  }
  final rawHeaders = rows.first;
  final usedHeaders = <String>{};
  final headers = <String>[];
  for (var index = 0; index < rawHeaders.length; index++) {
    var header = rawHeaders[index].trim();
    if (header.isEmpty) header = 'column${index + 1}';
    var unique = header;
    var suffix = 2;
    while (!usedHeaders.add(unique)) {
      unique = '$header$suffix';
      suffix++;
    }
    headers.add(unique);
  }
  final records = <Map<String, String>>[];
  for (var rowIndex = 1; rowIndex < rows.length; rowIndex++) {
    final row = rows[rowIndex];
    final record = <String, String>{};
    for (var column = 0; column < headers.length; column++) {
      record[headers[column]] = column < row.length ? row[column] : '';
    }
    records.add(record);
  }
  const encoder = JsonEncoder.withIndent('  ');
  return '${encoder.convert(records)}\n';
}

/// Converts a JSON array of objects into an escaped HTML table.
String jsonToHtmlTable(String jsonInput) {
  if (jsonInput.length > 500000) {
    throw ArgumentError('JSON input must be at most 500000 characters.');
  }
  final decoded = jsonDecode(jsonInput);
  if (decoded is! List) {
    throw const FormatException('JSON root must be an array of objects.');
  }
  if (decoded.isEmpty) {
    throw const FormatException('JSON array is empty.');
  }
  final records = <Map<String, dynamic>>[];
  for (final item in decoded) {
    if (item is! Map<String, dynamic>) {
      throw const FormatException('JSON array must contain objects.');
    }
    records.add(item);
  }
  final columns = <String>[];
  final seenColumns = <String>{};
  for (final record in records) {
    for (final key in record.keys) {
      if (seenColumns.add(key)) columns.add(key);
    }
  }
  String cellValue(Object? value) {
    if (value == null) return '';
    if (value is String) return value;
    if (value is num || value is bool) return value.toString();
    return jsonEncode(value);
  }

  final buffer = StringBuffer('<table>\n  <thead>\n    <tr>\n');
  for (final column in columns) {
    buffer.writeln('      <th>${_escapeHtml(column)}</th>');
  }
  buffer.write('    </tr>\n  </thead>\n  <tbody>\n');
  for (final record in records) {
    buffer.write('    <tr>\n');
    for (final column in columns) {
      buffer.writeln(
        '      <td>${_escapeHtml(cellValue(record[column]))}</td>',
      );
    }
    buffer.write('    </tr>\n');
  }
  buffer.write('  </tbody>\n</table>\n');
  return buffer.toString();
}

class HtmlTableJsonScreen extends StatefulWidget {
  const HtmlTableJsonScreen({super.key});

  @override
  State<HtmlTableJsonScreen> createState() => _HtmlTableJsonScreenState();
}

class _HtmlTableJsonScreenState extends State<HtmlTableJsonScreen> {
  final _htmlController = TextEditingController(
    text:
        '<table>\n'
        '  <tr><th>Name</th><th>Age</th></tr>\n'
        '  <tr><td>Ada</td><td>36</td></tr>\n'
        '  <tr><td>Bob</td><td>41</td></tr>\n'
        '</table>',
  );
  final _jsonController = TextEditingController(
    text: '[{"Name": "Ada", "Age": 36}, {"Name": "Bob", "Age": 41}]',
  );
  final _tableIndexController = TextEditingController(text: '0');
  bool _htmlMode = true;

  @override
  void dispose() {
    _htmlController.dispose();
    _jsonController.dispose();
    _tableIndexController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    if (_htmlMode) {
      final tableIndex = int.tryParse(_tableIndexController.text.trim());
      if (tableIndex == null) {
        error = 'Table index must be a whole number.';
      } else {
        try {
          output = htmlTableToJson(
            _htmlController.text,
            tableIndex: tableIndex,
          );
        } on FormatException catch (caught) {
          error = caught.message;
        } on ArgumentError catch (caught) {
          error = '${caught.message}';
        }
      }
    } else {
      try {
        output = jsonToHtmlTable(_jsonController.text);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('HTML Table ↔ JSON')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert HTML tables into JSON arrays of row objects, or render a '
            'JSON array of objects as an escaped HTML table.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('HTML to JSON')),
              ButtonSegment(value: false, label: Text('JSON to HTML')),
            ],
            selected: {_htmlMode},
            onSelectionChanged: (selection) =>
                setState(() => _htmlMode = selection.first),
          ),
          const SizedBox(height: 16),
          if (_htmlMode) ...[
            TextField(
              controller: _htmlController,
              minLines: 7,
              maxLines: 14,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'HTML input',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tableIndexController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Table index',
                helperText: '0-based index when the HTML has multiple tables.',
                border: OutlineInputBorder(),
              ),
            ),
          ] else
            TextField(
              controller: _jsonController,
              minLines: 7,
              maxLines: 14,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'JSON input',
                helperText: 'Array of objects; columns are the union of keys.',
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
                          _htmlMode ? 'JSON output' : 'HTML output',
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
