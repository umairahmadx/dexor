import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Parses RFC 4180 style delimited rows, including quoted and multiline cells.
List<List<String>> parseCsvRowsForMarkdown(
  String input, {
  String delimiter = ',',
}) {
  if (delimiter.length != 1 ||
      delimiter == '\n' ||
      delimiter == '\r' ||
      delimiter == '"') {
    throw ArgumentError(
      'Delimiter must be a single character other than a quote or newline.',
    );
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.isEmpty) return const [];
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  var closedQuote = false;
  var recordStarted = false;
  var index = 0;

  while (index < normalized.length) {
    final char = normalized[index];
    if (inQuotes) {
      if (char == '"') {
        if (index + 1 < normalized.length && normalized[index + 1] == '"') {
          field.write('"');
          index += 2;
          continue;
        }
        inQuotes = false;
        closedQuote = true;
        index++;
        continue;
      }
      field.write(char);
      index++;
      continue;
    }
    if (closedQuote) {
      if (char == delimiter) {
        row.add(field.toString());
        field.clear();
        closedQuote = false;
        recordStarted = true;
        index++;
        continue;
      }
      if (char == '\n') {
        row.add(field.toString());
        field.clear();
        rows.add(row);
        row = <String>[];
        closedQuote = false;
        recordStarted = false;
        index++;
        continue;
      }
      throw const FormatException(
        'Unexpected character after closing quote in CSV.',
      );
    }
    if (char == '"') {
      if (field.isNotEmpty) {
        throw const FormatException(
          'Unexpected quote inside an unquoted CSV field.',
        );
      }
      inQuotes = true;
      recordStarted = true;
      index++;
      continue;
    }
    if (char == delimiter) {
      row.add(field.toString());
      field.clear();
      recordStarted = true;
      index++;
      continue;
    }
    if (char == '\n') {
      row.add(field.toString());
      field.clear();
      rows.add(row);
      row = <String>[];
      recordStarted = false;
      index++;
      continue;
    }
    field.write(char);
    recordStarted = true;
    index++;
  }
  if (inQuotes) {
    throw const FormatException('Unterminated quoted field in CSV.');
  }
  if (recordStarted || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

String _markdownCsvCell(String value) {
  return value
      .replaceAll('\\', '\\\\')
      .replaceAll('|', '\\|')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll('\n', '<br>')
      .trim();
}

/// Converts CSV text into a GitHub-flavored Markdown table.
String csvToMarkdownTable(
  String csv, {
  String delimiter = ',',
  bool includeHeader = true,
  String alignment = 'default',
}) {
  if (csv.length > 500000) {
    throw ArgumentError('CSV input must be at most 500000 characters.');
  }
  const allowedAlignments = {'default', 'left', 'center', 'right'};
  if (!allowedAlignments.contains(alignment)) {
    throw ArgumentError('Alignment must be default, left, center, or right.');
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
  if (width == 0) {
    throw const FormatException('CSV input has no columns.');
  }
  final headerSource = includeHeader
      ? rows.first
      : List<String>.generate(width, (index) => 'Column ${index + 1}');
  final header = List<String>.generate(
    width,
    (index) => index < headerSource.length ? headerSource[index] : '',
  );
  final dataRows = includeHeader ? rows.skip(1).toList() : rows;
  final separatorCell = switch (alignment) {
    'left' => ':---',
    'center' => ':---:',
    'right' => '---:',
    _ => '---',
  };
  final lines = <String>[
    '| ${header.map(_markdownCsvCell).join(' | ')} |',
    '| ${List<String>.filled(width, separatorCell).join(' | ')} |',
    for (final row in dataRows)
      '| ${List<String>.generate(width, (index) => _markdownCsvCell(index < row.length ? row[index] : '')).join(' | ')} |',
  ];
  return '${lines.join('\n')}\n';
}

class CsvMarkdownScreen extends StatefulWidget {
  const CsvMarkdownScreen({super.key});

  @override
  State<CsvMarkdownScreen> createState() => _CsvMarkdownScreenState();
}

class _CsvMarkdownScreenState extends State<CsvMarkdownScreen> {
  final _controller = TextEditingController(
    text:
        'name,role,notes\n'
        'Ada Lovelace,Engineer,First | programmer\n'
        'Grace Hopper,Admiral,"Compiler pioneer, US Navy"\n',
  );
  String _delimiter = ',';
  String _alignment = 'default';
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
      output = csvToMarkdownTable(
        _controller.text,
        delimiter: _delimiter,
        includeHeader: _includeHeader,
        alignment: _alignment,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSV to Markdown Table')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert CSV or delimited rows into a GitHub-flavored Markdown '
            'table with quoted field support, pipe escaping, and alignment.',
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
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _alignment,
            decoration: const InputDecoration(
              labelText: 'Alignment',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'default', child: Text('Default')),
              DropdownMenuItem(value: 'left', child: Text('Left')),
              DropdownMenuItem(value: 'center', child: Text('Center')),
              DropdownMenuItem(value: 'right', child: Text('Right')),
            ],
            onChanged: (value) =>
                setState(() => _alignment = value ?? 'default'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('First row is header'),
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
                          'Markdown table',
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
