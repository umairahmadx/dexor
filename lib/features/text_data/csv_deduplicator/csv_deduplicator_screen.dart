import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/csv_json/csv_json_screen.dart';

String _encodeCsvCell(String value, String delimiter) {
  final needsQuotes =
      value.contains(delimiter) ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r');
  if (!needsQuotes) return value;
  return '"${value.replaceAll('"', '""')}"';
}

String encodeCsvRows(List<List<String>> rows, {String delimiter = ','}) {
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  return rows
      .map(
        (row) =>
            row.map((cell) => _encodeCsvCell(cell, delimiter)).join(delimiter),
      )
      .join('\n');
}

class CsvDedupResult {
  const CsvDedupResult({
    required this.csv,
    required this.header,
    required this.rows,
    required this.inputRowCount,
  });

  final String csv;
  final List<String>? header;
  final List<List<String>> rows;
  final int inputRowCount;

  int get outputRowCount => rows.length;
  int get duplicateRowCount => inputRowCount - rows.length;

  String get report => [
    'Input rows: $inputRowCount',
    'Unique rows: $outputRowCount',
    'Duplicates removed: $duplicateRowCount',
  ].join('\n');
}

/// Removes duplicate CSV rows, keeping the first occurrence of each row.
CsvDedupResult deduplicateCsv(
  String input, {
  String delimiter = ',',
  bool hasHeader = true,
  bool ignoreCase = false,
  bool trimFields = false,
}) {
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  if (input.trim().isEmpty) {
    throw const FormatException('No CSV rows found.');
  }
  final parsed = parseCsvRows(input, delimiter: delimiter);
  if (parsed.isEmpty) {
    throw const FormatException('No CSV rows found.');
  }
  List<String>? header;
  Iterable<List<String>> dataRows;
  if (hasHeader) {
    header = [
      for (final field in parsed.first) trimFields ? field.trim() : field,
    ];
    dataRows = parsed.skip(1);
  } else {
    dataRows = parsed;
  }
  final seenKeys = <String>{};
  final kept = <List<String>>[];
  var inputRowCount = 0;
  for (final rawRow in dataRows) {
    inputRowCount++;
    final row = [for (final field in rawRow) trimFields ? field.trim() : field];
    final key = row
        .map((field) => ignoreCase ? field.toLowerCase() : field)
        .map((field) => '${field.length}:$field')
        .join('|');
    if (seenKeys.add(key)) kept.add(row);
  }
  final outputRows = <List<String>>[?header, ...kept];
  return CsvDedupResult(
    csv: encodeCsvRows(outputRows, delimiter: delimiter),
    header: header,
    rows: kept,
    inputRowCount: inputRowCount,
  );
}

class CsvDeduplicatorScreen extends StatefulWidget {
  const CsvDeduplicatorScreen({super.key});

  @override
  State<CsvDeduplicatorScreen> createState() => _CsvDeduplicatorScreenState();
}

class _CsvDeduplicatorScreenState extends State<CsvDeduplicatorScreen> {
  final _csvController = TextEditingController();
  final _delimiterController = TextEditingController(text: ',');
  bool _hasHeader = true;
  bool _ignoreCase = false;
  bool _trimFields = false;
  CsvDedupResult? _result;
  String _error = '';

  @override
  void dispose() {
    _csvController.dispose();
    _delimiterController.dispose();
    super.dispose();
  }

  void _recompute() {
    final input = _csvController.text;
    if (input.trim().isEmpty) {
      _result = null;
      _error = '';
      return;
    }
    final delimiter = _delimiterController.text;
    if (delimiter.length != 1) {
      _result = null;
      _error = 'Delimiter must be a single character.';
      return;
    }
    try {
      _result = deduplicateCsv(
        input,
        delimiter: delimiter,
        hasHeader: _hasHeader,
        ignoreCase: _ignoreCase,
        trimFields: _trimFields,
      );
      _error = '';
    } on FormatException catch (error) {
      _result = null;
      _error = error.message;
    } on ArgumentError catch (error) {
      _result = null;
      _error = '${error.message}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    return Scaffold(
      appBar: AppBar(
        title: const Text('CSV Deduplicator'),
        actions: [
          if (result != null) CopyButton(text: result.csv, label: 'CSV'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Remove duplicate CSV rows while keeping the first occurrence. '
            'Optionally ignore case or trim whitespace when comparing fields.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _csvController,
            minLines: 4,
            maxLines: 8,
            style: const TextStyle(fontFamily: 'monospace'),
            onChanged: (_) => setState(_recompute),
            decoration: const InputDecoration(
              labelText: 'CSV input',
              hintText: 'name,city\nAlice,Paris\nBob,London\nAlice,Paris',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _delimiterController,
                  onChanged: (_) => setState(_recompute),
                  decoration: const InputDecoration(
                    labelText: 'Delimiter',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FilterChip(
                      label: const Text('Has header'),
                      selected: _hasHeader,
                      onSelected: (value) {
                        setState(() {
                          _hasHeader = value;
                          _recompute();
                        });
                      },
                    ),
                    FilterChip(
                      label: const Text('Ignore case'),
                      selected: _ignoreCase,
                      onSelected: (value) {
                        setState(() {
                          _ignoreCase = value;
                          _recompute();
                        });
                      },
                    ),
                    FilterChip(
                      label: const Text('Trim whitespace'),
                      selected: _trimFields,
                      onSelected: (value) {
                        setState(() {
                          _trimFields = value;
                          _recompute();
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          if (result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _DedupRow(
                      label: 'Input rows',
                      value: '${result.inputRowCount}',
                    ),
                    _DedupRow(
                      label: 'Unique rows',
                      value: '${result.outputRowCount}',
                    ),
                    _DedupRow(
                      label: 'Duplicates removed',
                      value: '${result.duplicateRowCount}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Deduplicated CSV', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ThemedCodeEditor(
              initialValue: result.csv,
              onChanged: (_) {},
              readOnly: true,
              hint: 'Deduplicated CSV will appear here',
              minLines: 8,
              maxLines: 20,
            ),
          ],
        ],
      ),
    );
  }
}

class _DedupRow extends StatelessWidget {
  const _DedupRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
