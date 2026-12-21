import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/csv_json/csv_json_screen.dart' show parseCsvRows;
import '../csv_deduplicator/csv_deduplicator_screen.dart' show encodeCsvRows;

/// Merges multiple CSV tables by unioning their header columns.
///
/// When [hasHeaders] is true, the first row of each non-empty table is treated
/// as a header; columns absent from a table are filled with empty strings.
/// When false, rows are concatenated and padded to the widest row.
String mergeCsvTables(
  List<String> tables, {
  String delimiter = ',',
  bool hasHeaders = true,
  bool trimValues = false,
  bool ignoreEmptyRows = true,
}) {
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  final parsedTables = <List<List<String>>>[];
  for (final table in tables) {
    final rows = parseCsvRows(table, delimiter: delimiter);
    final hasContent = rows.any(
      (row) => row.any((cell) => cell.trim().isNotEmpty),
    );
    if (rows.isNotEmpty && hasContent) parsedTables.add(rows);
  }
  if (parsedTables.isEmpty) return '';
  String cleanCell(String value) => trimValues ? value.trim() : value;

  if (!hasHeaders) {
    final rows = <List<String>>[];
    var maxColumns = 0;
    for (final table in parsedTables) {
      for (final row in table) {
        if (ignoreEmptyRows && row.every((cell) => cell.trim().isEmpty)) {
          continue;
        }
        final cleaned = [for (final cell in row) cleanCell(cell)];
        if (cleaned.length > maxColumns) maxColumns = cleaned.length;
        rows.add(cleaned);
      }
    }
    if (rows.isEmpty) return '';
    final padded = [
      for (final row in rows)
        [...row, for (var i = row.length; i < maxColumns; i++) ''],
    ];
    return encodeCsvRows(padded, delimiter: delimiter);
  }

  final headers = <String>[];
  final headerIndexes = <Map<String, int>>[];
  for (final table in parsedTables) {
    final rawHeader = table.first;
    final header = [for (final cell in rawHeader) cleanCell(cell)];
    final indexMap = <String, int>{};
    for (var i = 0; i < header.length; i++) {
      final name = header[i];
      indexMap.putIfAbsent(name, () => i);
      if (!headers.contains(name)) headers.add(name);
    }
    headerIndexes.add(indexMap);
  }
  final outputRows = <List<String>>[headers];
  for (var tableIndex = 0; tableIndex < parsedTables.length; tableIndex++) {
    final table = parsedTables[tableIndex];
    final indexMap = headerIndexes[tableIndex];
    for (var rowIndex = 1; rowIndex < table.length; rowIndex++) {
      final row = table[rowIndex];
      if (ignoreEmptyRows && row.every((cell) => cell.trim().isEmpty)) {
        continue;
      }
      final mapped = <String>[];
      for (final header in headers) {
        final sourceIndex = indexMap[header];
        final value = sourceIndex != null && sourceIndex < row.length
            ? cleanCell(row[sourceIndex])
            : '';
        mapped.add(value);
      }
      outputRows.add(mapped);
    }
  }
  return encodeCsvRows(outputRows, delimiter: delimiter);
}

class CsvMergerScreen extends StatefulWidget {
  const CsvMergerScreen({super.key});

  @override
  State<CsvMergerScreen> createState() => _CsvMergerScreenState();
}

class _CsvMergerScreenState extends State<CsvMergerScreen> {
  final _firstController = TextEditingController();
  final _secondController = TextEditingController();
  final _delimiterController = TextEditingController(text: ',');
  bool _hasHeaders = true;
  bool _trimValues = false;
  bool _ignoreEmptyRows = true;

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    _delimiterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final delimiter = _delimiterController.text;
    var output = '';
    var error = '';
    if (_firstController.text.isNotEmpty || _secondController.text.isNotEmpty) {
      try {
        output = mergeCsvTables(
          [_firstController.text, _secondController.text],
          delimiter: delimiter,
          hasHeaders: _hasHeaders,
          trimValues: _trimValues,
          ignoreEmptyRows: _ignoreEmptyRows,
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSV Merger')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Combine two CSV tables vertically. With headers enabled, columns '
            'are matched by name and merged into the union of both headers.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _firstController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'First CSV',
              hintText: 'name,age\nAlice,30',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _secondController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Second CSV',
              hintText: 'name,city\nBob,Paris',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _delimiterController,
            maxLength: 1,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Delimiter',
              counterText: '',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Has headers'),
            subtitle: const Text('Match and merge columns by header name.'),
            value: _hasHeaders,
            onChanged: (value) => setState(() => _hasHeaders = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Trim values'),
            subtitle: const Text('Trim whitespace around headers and cells.'),
            value: _trimValues,
            onChanged: (value) => setState(() => _trimValues = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ignore empty rows'),
            subtitle: const Text('Skip rows where every cell is blank.'),
            value: _ignoreEmptyRows,
            onChanged: (value) => setState(() => _ignoreEmptyRows = value),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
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
                          'Merged CSV',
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
                    minLines: 4,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Could not merge CSV'
                  : output.isEmpty
                  ? 'Enter CSV tables to merge'
                  : '${output.split('\n').length} row(s) in merged output',
            ],
          ),
        ],
      ),
    );
  }
}
