import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum MarkdownTableAlignment { left, center, right }

extension MarkdownTableAlignmentInfo on MarkdownTableAlignment {
  String get label => switch (this) {
    MarkdownTableAlignment.left => 'Left',
    MarkdownTableAlignment.center => 'Center',
    MarkdownTableAlignment.right => 'Right',
  };
}

List<String> _splitTableRow(String line) {
  var text = line.trim();
  if (text.startsWith('|')) text = text.substring(1);
  if (text.endsWith('|') && !text.endsWith(r'\|')) {
    text = text.substring(0, text.length - 1);
  }
  final cells = <String>[];
  final buffer = StringBuffer();
  for (var index = 0; index < text.length; index++) {
    final character = text[index];
    if (character == r'\' && index + 1 < text.length) {
      buffer.write(character);
      buffer.write(text[index + 1]);
      index++;
      continue;
    }
    if (character == '|') {
      cells.add(buffer.toString().trim());
      buffer.clear();
    } else {
      buffer.write(character);
    }
  }
  cells.add(buffer.toString().trim());
  return cells;
}

int _displayLength(String cell) => cell.replaceAll(r'\|', '|').length;

({bool left, bool right}) _parseSeparatorMarkers(String cell) {
  if (!RegExp(r'^:?-+:?$').hasMatch(cell)) {
    throw FormatException('Invalid Markdown table separator "$cell".');
  }
  return (left: cell.startsWith(':'), right: cell.endsWith(':'));
}

String _separatorCell(int width, {required bool left, required bool right}) {
  if (left && right) {
    return ':${'-' * math.max(1, width - 2)}:';
  }
  if (left) return ':${'-' * math.max(1, width - 1)}';
  if (right) return '${'-' * math.max(1, width - 1)}:';
  return '-' * width;
}

/// Reformats a GitHub-flavored Markdown table with aligned padded columns.
String formatMarkdownTable(String input, {MarkdownTableAlignment? alignment}) {
  final lines = input
      .split(RegExp(r'\r\n|\r|\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  if (lines.isEmpty) {
    throw const FormatException('No Markdown table found.');
  }
  if (lines.length < 2) {
    throw const FormatException(
      'Markdown table needs a header row and separator row.',
    );
  }
  for (final line in lines) {
    if (!line.contains('|')) {
      throw const FormatException(
        'Every line must be a Markdown table row containing "|" separators.',
      );
    }
  }
  final header = _splitTableRow(lines.first);
  final separator = _splitTableRow(lines[1]);
  if (separator.length != header.length) {
    throw const FormatException(
      'Separator row must have the same number of columns as the header.',
    );
  }
  final parsedMarkers = [
    for (final cell in separator) _parseSeparatorMarkers(cell),
  ];
  final dataRows = [
    for (var index = 2; index < lines.length; index++)
      _splitTableRow(lines[index]),
  ];
  var columnCount = header.length;
  for (final row in dataRows) {
    columnCount = math.max(columnCount, row.length);
  }
  List<String> normalizeRow(List<String> row) => [
    for (var column = 0; column < columnCount; column++)
      column < row.length ? row[column] : '',
  ];
  final rows = [
    normalizeRow(header),
    for (final row in dataRows) normalizeRow(row),
  ];
  final markers = [
    for (var column = 0; column < columnCount; column++)
      column < parsedMarkers.length
          ? parsedMarkers[column]
          : (left: false, right: false),
  ];
  final widths = List<int>.generate(columnCount, (column) {
    var width = 3;
    for (final row in rows) {
      width = math.max(width, _displayLength(row[column]));
    }
    return width;
  });
  String renderRow(List<String> cells) {
    final buffer = StringBuffer('| ');
    for (var column = 0; column < columnCount; column++) {
      if (column > 0) buffer.write(' | ');
      final cell = cells[column];
      final padding = widths[column] - _displayLength(cell);
      buffer.write(cell);
      if (padding > 0) buffer.write(' ' * padding);
    }
    buffer.write(' |');
    return buffer.toString();
  }

  final separatorCells = <String>[];
  for (var column = 0; column < columnCount; column++) {
    final bool left;
    final bool right;
    if (alignment == null) {
      left = markers[column].left;
      right = markers[column].right;
    } else {
      left =
          alignment == MarkdownTableAlignment.left ||
          alignment == MarkdownTableAlignment.center;
      right =
          alignment == MarkdownTableAlignment.right ||
          alignment == MarkdownTableAlignment.center;
    }
    separatorCells.add(
      _separatorCell(widths[column], left: left, right: right),
    );
  }
  final output = <String>[
    renderRow(rows.first),
    '| ${separatorCells.join(' | ')} |',
    for (var index = 1; index < rows.length; index++) renderRow(rows[index]),
  ];
  return output.join('\n');
}

class MarkdownTableFormatterScreen extends StatefulWidget {
  const MarkdownTableFormatterScreen({super.key});

  @override
  State<MarkdownTableFormatterScreen> createState() =>
      _MarkdownTableFormatterScreenState();
}

class _MarkdownTableFormatterScreenState
    extends State<MarkdownTableFormatterScreen> {
  final _inputController = TextEditingController();
  MarkdownTableAlignment? _alignment;
  String _output = '';
  String _error = '';

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _recompute() {
    final input = _inputController.text;
    if (input.trim().isEmpty) {
      _output = '';
      _error = '';
      return;
    }
    try {
      _output = formatMarkdownTable(input, alignment: _alignment);
      _error = '';
    } on FormatException catch (error) {
      _output = '';
      _error = error.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Markdown Table Formatter'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Table'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Parse a GitHub-flavored Markdown table and rewrite it with '
                  'aligned padded columns, normalized separator rows, and '
                  'optional alignment overrides.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _inputController,
                  minLines: 6,
                  maxLines: 12,
                  style: const TextStyle(fontFamily: 'monospace'),
                  onChanged: (_) => setState(_recompute),
                  decoration: const InputDecoration(
                    labelText: 'Markdown table',
                    hintText:
                        '| Name | Score |\n| --- | :---: |\n| Alice | 92 |\n| Bob | 7 |',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: 'preserve',
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Alignment',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'preserve',
                      child: Text('Preserve existing'),
                    ),
                    DropdownMenuItem(value: 'left', child: Text('Left')),
                    DropdownMenuItem(value: 'center', child: Text('Center')),
                    DropdownMenuItem(value: 'right', child: Text('Right')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _alignment = switch (value) {
                        'left' => MarkdownTableAlignment.left,
                        'center' => MarkdownTableAlignment.center,
                        'right' => MarkdownTableAlignment.right,
                        _ => null,
                      };
                      _recompute();
                    });
                  },
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
                if (_output.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Formatted table',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 220,
                            child: ThemedCodeEditor(
                              initialValue: _output,
                              onChanged: (_) {},
                              readOnly: true,
                              hint: 'Formatted Markdown table will appear here',
                              minLines: 5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              _output.isEmpty ? 'Ready' : 'Formatted',
              _output.isEmpty
                  ? '0 rows'
                  : '${_output.split('\n').length} lines',
            ],
          ),
        ],
      ),
    );
  }
}
