import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/csv_json/csv_json_screen.dart';

String _escapeMarkdownCell(String value) {
  return value
      .trim()
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll('|', r'\|')
      .replaceAll('\n', '<br>');
}

/// Generates a padded GitHub-flavored Markdown table from [rows].
/// The first row is treated as the header.
String generateMarkdownTable(
  List<List<String>> rows, {
  String alignment = 'left',
}) {
  if (rows.isEmpty) return '';
  final columnCount = rows.map((row) => row.length).reduce(math.max);
  if (columnCount == 0) return '';
  final normalized = rows
      .map(
        (row) => [
          for (var index = 0; index < columnCount; index++)
            index < row.length ? row[index] : '',
        ],
      )
      .toList();
  final escaped = normalized
      .map((row) => row.map(_escapeMarkdownCell).toList())
      .toList();
  final widths = List<int>.generate(columnCount, (column) {
    var width = 3;
    for (final row in escaped) {
      if (row[column].length > width) width = row[column].length;
    }
    return width;
  });

  String separator(int width) {
    return switch (alignment) {
      'center' => ':${'-' * (width - 2)}:',
      'right' => '${'-' * (width - 1)}:',
      'left' => ':${'-' * (width - 1)}',
      _ => throw ArgumentError.value(
        alignment,
        'alignment',
        'Must be left, center, or right.',
      ),
    };
  }

  String renderRow(List<String> cells) {
    final buffer = StringBuffer('| ');
    for (var column = 0; column < columnCount; column++) {
      if (column > 0) buffer.write(' | ');
      buffer.write(cells[column].padRight(widths[column]));
    }
    buffer.write(' |');
    return buffer.toString();
  }

  final lines = <String>[
    renderRow(escaped.first),
    '| ${List.generate(columnCount, (column) => separator(widths[column])).join(' | ')} |',
    for (var index = 1; index < escaped.length; index++)
      renderRow(escaped[index]),
  ];
  return lines.join('\n');
}

/// Parses delimited text (CSV/TSV/semicolon) and converts it to Markdown.
String textToMarkdownTable(
  String input, {
  String delimiter = ',',
  String alignment = 'left',
}) {
  if (input.trim().isEmpty) return '';
  final rows = parseCsvRows(input, delimiter: delimiter);
  return generateMarkdownTable(rows, alignment: alignment);
}

class MarkdownTableScreen extends StatefulWidget {
  const MarkdownTableScreen({super.key});

  @override
  State<MarkdownTableScreen> createState() => _MarkdownTableScreenState();
}

class _MarkdownTableScreenState extends State<MarkdownTableScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  String _delimiter = ',';
  String _alignment = 'left';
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
      final rows = parseCsvRows(_input, delimiter: _delimiter);
      setState(() {
        _output = generateMarkdownTable(rows, alignment: _alignment);
        _rowCount = rows.length;
        _columnCount = rows.isEmpty
            ? 0
            : rows.map((row) => row.length).reduce(math.max);
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _rowCount = 0;
        _columnCount = 0;
        _error = error is FormatException ? error.message : 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Markdown Table Generator'),
        actions: [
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
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _alignment,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Alignment',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'left', child: Text('Left')),
                      DropdownMenuItem(value: 'center', child: Text('Center')),
                      DropdownMenuItem(value: 'right', child: Text('Right')),
                    ],
                    onChanged: (value) {
                      setState(() => _alignment = value ?? 'left');
                      _convert();
                    },
                  ),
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
                        'Table input',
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
                            'Name,Role,Score\nAda,Engineer,42\nGrace,Admiral,99',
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
                        'Markdown table',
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
                        hint: 'Markdown table will appear here',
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
              if (_error.isNotEmpty)
                'Error'
              else
                '$_rowCount rows × $_columnCount cols',
              'Align: $_alignment',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
