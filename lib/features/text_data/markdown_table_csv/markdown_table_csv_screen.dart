import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class MarkdownTable {
  const MarkdownTable({
    required this.headers,
    required this.rows,
    required this.alignments,
  });

  final List<String> headers;
  final List<List<String>> rows;

  /// Column alignments: `left`, `center`, `right`, or `default`.
  final List<String> alignments;

  int get columnCount => headers.length;
}

/// Parses one Markdown table row, honoring escaped pipes and inline code.
List<String> parseMarkdownTableRow(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return const [];
  var index = trimmed.startsWith('|') ? 1 : 0;
  final cells = <String>[];
  final field = StringBuffer();
  var inCode = false;
  var escaped = false;
  var endedWithPipe = false;

  for (; index < trimmed.length; index++) {
    final char = trimmed[index];
    if (escaped) {
      if (char == '|' || char == '\\') {
        field.write(char);
      } else {
        field.write('\\');
        field.write(char);
      }
      escaped = false;
      continue;
    }
    if (char == '\\') {
      escaped = true;
      continue;
    }
    if (char == '`') {
      inCode = !inCode;
      field.write(char);
      continue;
    }
    if (char == '|' && !inCode) {
      cells.add(field.toString().trim());
      field.clear();
      endedWithPipe = index == trimmed.length - 1;
      continue;
    }
    endedWithPipe = false;
    field.write(char);
  }
  if (escaped) field.write('\\');
  final last = field.toString().trim();
  if (last.isNotEmpty || !endedWithPipe) cells.add(last);
  return cells;
}

final _separatorCellPattern = RegExp(r'^:?-{3,}:?$');

/// Parses the first Markdown table found in [input].
MarkdownTable parseMarkdownTable(String input) {
  final lines = input
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  for (var index = 1; index < lines.length; index++) {
    final separatorLine = lines[index].trim();
    if (!separatorLine.contains('|')) continue;
    final separatorCells = parseMarkdownTableRow(separatorLine);
    if (separatorCells.isEmpty ||
        !separatorCells.every(_separatorCellPattern.hasMatch)) {
      continue;
    }
    final headerLine = lines[index - 1].trim();
    if (headerLine.isEmpty || !headerLine.contains('|')) continue;
    final headers = parseMarkdownTableRow(headerLine);
    if (separatorCells.length != headers.length) {
      throw FormatException(
        'Table separator has ${separatorCells.length} column(s) but header has ${headers.length}.',
      );
    }
    final alignments = separatorCells.map((cell) {
      final left = cell.startsWith(':');
      final right = cell.endsWith(':');
      if (left && right) return 'center';
      if (left) return 'left';
      if (right) return 'right';
      return 'default';
    }).toList();
    final rows = <List<String>>[];
    for (var rowIndex = index + 1; rowIndex < lines.length; rowIndex++) {
      final line = lines[rowIndex].trim();
      if (line.isEmpty || !line.contains('|')) break;
      final cells = parseMarkdownTableRow(line);
      if (cells.length < headers.length) {
        cells.addAll(List<String>.filled(headers.length - cells.length, ''));
      }
      rows.add(cells);
    }
    return MarkdownTable(headers: headers, rows: rows, alignments: alignments);
  }
  throw const FormatException(
    'No Markdown table found. Include a header row and a --- separator row.',
  );
}

String _escapeCsvCell(String value, String delimiter) {
  final needsQuote =
      value.contains(delimiter) ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r');
  if (!needsQuote) return value;
  return '"${value.replaceAll('"', '""')}"';
}

/// Converts the first Markdown table in [markdown] to delimited text.
String markdownTableToCsv(
  String markdown, {
  String delimiter = ',',
  bool includeHeader = true,
}) {
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  final table = parseMarkdownTable(markdown);
  final lines = <String>[];
  if (includeHeader) {
    lines.add(
      table.headers
          .map((cell) => _escapeCsvCell(cell, delimiter))
          .join(delimiter),
    );
  }
  for (final row in table.rows) {
    lines.add(
      row.map((cell) => _escapeCsvCell(cell, delimiter)).join(delimiter),
    );
  }
  return lines.join('\n');
}

class MarkdownTableCsvScreen extends StatefulWidget {
  const MarkdownTableCsvScreen({super.key});

  @override
  State<MarkdownTableCsvScreen> createState() => _MarkdownTableCsvScreenState();
}

class _MarkdownTableCsvScreenState extends State<MarkdownTableCsvScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  String _delimiter = ',';
  bool _includeHeader = true;
  int _rowCount = 0;
  int _columnCount = 0;

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _rowCount = 0;
        _columnCount = 0;
      });
      return;
    }
    try {
      final table = parseMarkdownTable(_input);
      final output = markdownTableToCsv(
        _input,
        delimiter: _delimiter,
        includeHeader: _includeHeader,
      );
      setState(() {
        _output = output;
        _error = '';
        _rowCount = table.rows.length + (_includeHeader ? 1 : 0);
        _columnCount = table.columnCount;
      });
    } on FormatException catch (error) {
      setState(() {
        _output = '';
        _error = error.message;
        _rowCount = 0;
        _columnCount = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Markdown Table to CSV'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy CSV'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 160,
                  child: DropdownButtonFormField<String>(
                    initialValue: _delimiter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Delimiter',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: ',', child: Text('Comma')),
                      DropdownMenuItem(value: '\t', child: Text('Tab')),
                      DropdownMenuItem(value: ';', child: Text('Semicolon')),
                    ],
                    onChanged: (value) {
                      setState(() => _delimiter = value ?? ',');
                      _convert();
                    },
                  ),
                ),
                FilterChip(
                  label: const Text('Include header row'),
                  selected: _includeHeader,
                  onSelected: (value) {
                    setState(() => _includeHeader = value);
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
                        'Markdown input',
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
                        hint:
                            '| Name | Score |\n| :--- | ---: |\n| Ada | 10 |\n| Grace | 9 |',
                        minLines: 6,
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
                        'CSV output',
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
                        hint: 'CSV rows will appear here',
                        minLines: 6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              if (_error.isNotEmpty) 'Error',
              if (_output.isNotEmpty) '$_rowCount row(s)',
              if (_output.isNotEmpty) '$_columnCount column(s)',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
