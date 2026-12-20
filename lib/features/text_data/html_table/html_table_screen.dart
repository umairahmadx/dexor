import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/csv_json/csv_json_screen.dart';

const _namedEntities = <String, String>{
  'amp': '&',
  'lt': '<',
  'gt': '>',
  'quot': '"',
  'apos': "'",
  'nbsp': ' ',
};

String _decodeHtmlEntities(String input) {
  return input.replaceAllMapped(
    RegExp(r'&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z][a-zA-Z0-9]*);'),
    (match) {
      final code = match.group(1)!;
      if (code.startsWith('#x') || code.startsWith('#X')) {
        final value = int.tryParse(code.substring(2), radix: 16);
        if (value != null && value >= 0 && value <= 0x10FFFF) {
          return String.fromCharCode(value);
        }
        return match.group(0)!;
      }
      if (code.startsWith('#')) {
        final value = int.tryParse(code.substring(1));
        if (value != null && value >= 0 && value <= 0x10FFFF) {
          return String.fromCharCode(value);
        }
        return match.group(0)!;
      }
      return _namedEntities[code.toLowerCase()] ?? match.group(0)!;
    },
  );
}

String _cleanHtmlCell(String html) {
  var text = html.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
  text = text.replaceAll(RegExp(r'<[^>]*>', dotAll: true), ' ');
  text = _decodeHtmlEntities(text);
  return text.replaceAll(RegExp(r'\s+', unicode: true), ' ').trim();
}

/// Extracts all HTML tables as rows of cleaned text cells.
List<List<List<String>>> extractHtmlTables(String html) {
  if (html.trim().isEmpty) return const [];
  final tables = <List<List<String>>>[];
  final tableMatches = RegExp(
    r'<table\b[^>]*>([\s\S]*?)</table>',
    caseSensitive: false,
  ).allMatches(html);
  for (final tableMatch in tableMatches) {
    final tableHtml = tableMatch.group(1)!;
    final rows = <List<String>>[];
    final rowMatches = RegExp(
      r'<tr\b[^>]*>([\s\S]*?)</tr>',
      caseSensitive: false,
    ).allMatches(tableHtml);
    for (final rowMatch in rowMatches) {
      final cells = <String>[];
      final cellMatches = RegExp(
        r'<t[dh]\b[^>]*>([\s\S]*?)</t[dh]>',
        caseSensitive: false,
      ).allMatches(rowMatch.group(1)!);
      for (final cellMatch in cellMatches) {
        cells.add(_cleanHtmlCell(cellMatch.group(1)!));
      }
      if (cells.isNotEmpty) rows.add(cells);
    }
    if (rows.isNotEmpty) tables.add(rows);
  }
  return tables;
}

String _escapeDelimited(String value, String delimiter) {
  if (value.contains(delimiter) ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}

String _rowsToCsv(List<List<String>> rows, String delimiter) {
  return [
    for (final row in rows)
      row.map((cell) => _escapeDelimited(cell, delimiter)).join(delimiter),
  ].join('\n');
}

/// Converts an HTML table (by index) into CSV, TSV, or another delimiter.
String htmlTableToCsv(
  String html, {
  String delimiter = ',',
  int tableIndex = 0,
}) {
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  final tables = extractHtmlTables(html);
  if (tables.isEmpty) {
    throw const FormatException('No HTML tables were found.');
  }
  if (tableIndex < 0 || tableIndex >= tables.length) {
    throw FormatException('Table ${tableIndex + 1} was not found.');
  }
  return _rowsToCsv(tables[tableIndex], delimiter);
}

String _escapeHtml(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

/// Converts CSV rows into an HTML table with the first row as header cells.
String csvToHtmlTable(String csv, {String delimiter = ','}) {
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  final rows = parseCsvRows(csv, delimiter: delimiter);
  if (rows.isEmpty) {
    throw const FormatException('CSV input has no rows.');
  }
  final maxColumns = rows.fold<int>(
    0,
    (maximum, row) => row.length > maximum ? row.length : maximum,
  );
  final padded = [
    for (final row in rows)
      [...row, ...List<String>.filled(maxColumns - row.length, '')],
  ];
  final header = padded.first;
  final body = padded.skip(1).toList();
  final output = StringBuffer('<table>\n');
  output.write('  <thead>\n    <tr>');
  for (final cell in header) {
    output.write('<th>${_escapeHtml(cell)}</th>');
  }
  output.write('</tr>\n  </thead>\n');
  if (body.isNotEmpty) {
    output.write('  <tbody>\n');
    for (final row in body) {
      output.write('    <tr>');
      for (final cell in row) {
        output.write('<td>${_escapeHtml(cell)}</td>');
      }
      output.write('</tr>\n');
    }
    output.write('  </tbody>\n');
  }
  output.write('</table>');
  return output.toString();
}

class HtmlTableScreen extends StatefulWidget {
  const HtmlTableScreen({super.key});

  @override
  State<HtmlTableScreen> createState() => _HtmlTableScreenState();
}

class _HtmlTableScreenState extends State<HtmlTableScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  String _delimiter = ',';
  bool _htmlToCsv = true;
  List<List<List<String>>> _tables = const [];
  int _tableIndex = 0;

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _tables = const [];
        _tableIndex = 0;
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      if (_htmlToCsv) {
        final tables = extractHtmlTables(_input);
        if (tables.isEmpty) {
          throw const FormatException('No HTML tables were found.');
        }
        var index = _tableIndex;
        if (index < 0 || index >= tables.length) index = 0;
        final output = htmlTableToCsv(
          _input,
          delimiter: _delimiter,
          tableIndex: index,
        );
        setState(() {
          _tables = tables;
          _tableIndex = index;
          _output = output;
          _error = '';
        });
      } else {
        final output = csvToHtmlTable(_input, delimiter: _delimiter);
        setState(() {
          _tables = const [];
          _tableIndex = 0;
          _output = output;
          _error = '';
        });
      }
    } catch (error) {
      setState(() {
        _tables = const [];
        _tableIndex = 0;
        _output = '';
        _error = error is FormatException
            ? 'Conversion error: ${error.message}'
            : error is ArgumentError
            ? 'Error: ${error.message}'
            : 'Error: $error';
      });
    }
  }

  void _swap() {
    setState(() {
      _htmlToCsv = !_htmlToCsv;
      if (_output.isNotEmpty && _error.isEmpty) {
        final previous = _input;
        _input = _output;
        _output = previous;
      } else {
        _output = '';
      }
      _tables = const [];
      _tableIndex = 0;
      _error = '';
    });
    _convert();
  }

  String _delimiterLabel(String value) => switch (value) {
    ',' => 'Comma (,)',
    '\t' => 'Tab',
    ';' => 'Semicolon (;)',
    _ => value,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('HTML Table ↔ CSV'),
        actions: [
          IconButton(
            tooltip: _htmlToCsv
                ? 'Switch to CSV → HTML Table'
                : 'Switch to HTML Table → CSV',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _delimiter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Delimiter',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: ',', child: Text('Comma (,)')),
                      DropdownMenuItem(value: '\t', child: Text('Tab')),
                      DropdownMenuItem(
                        value: ';',
                        child: Text('Semicolon (;)'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _delimiter = value ?? ',');
                      _convert();
                    },
                  ),
                ),
                if (_htmlToCsv && _tables.length > 1) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('${_tables.length}-$_tableIndex'),
                      initialValue: _tableIndex,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Table',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        for (var index = 0; index < _tables.length; index++)
                          DropdownMenuItem(
                            value: index,
                            child: Text('Table ${index + 1}'),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() => _tableIndex = value ?? 0);
                        _convert();
                      },
                    ),
                  ),
                ],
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
                        _htmlToCsv ? 'HTML input' : 'CSV input',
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
                          _tableIndex = 0;
                          _convert();
                        },
                        hint: _htmlToCsv
                            ? '<table><tr><th>Name</th><th>Age</th></tr><tr><td>Alice</td><td>30</td></tr></table>'
                            : 'Name,Age\nAlice,30\nBob,25',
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
                        _htmlToCsv ? 'CSV output' : 'HTML output',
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
              _htmlToCsv ? 'HTML → CSV' : 'CSV → HTML',
              _delimiterLabel(_delimiter),
              if (_htmlToCsv && _tables.length > 1)
                'Table ${_tableIndex + 1}/${_tables.length}',
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
