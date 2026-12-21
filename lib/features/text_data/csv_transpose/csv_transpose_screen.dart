import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/csv_json/csv_json_screen.dart';
import '../csv_deduplicator/csv_deduplicator_screen.dart';

/// Transposes CSV rows and columns, padding ragged rows with empty cells.
String transposeCsv(String input, {String delimiter = ','}) {
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  if (input.trim().isEmpty) {
    throw const FormatException('No CSV rows found.');
  }
  final rows = parseCsvRows(input, delimiter: delimiter);
  if (rows.isEmpty) {
    throw const FormatException('No CSV rows found.');
  }
  var columnCount = 0;
  for (final row in rows) {
    columnCount = math.max(columnCount, row.length);
  }
  final transposed = <List<String>>[];
  for (var column = 0; column < columnCount; column++) {
    transposed.add([
      for (final row in rows) column < row.length ? row[column] : '',
    ]);
  }
  return encodeCsvRows(transposed, delimiter: delimiter);
}

class CsvTransposeScreen extends StatefulWidget {
  const CsvTransposeScreen({super.key});

  @override
  State<CsvTransposeScreen> createState() => _CsvTransposeScreenState();
}

class _CsvTransposeScreenState extends State<CsvTransposeScreen> {
  final _csvController = TextEditingController();
  final _delimiterController = TextEditingController(text: ',');
  String _output = '';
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
      _output = '';
      _error = '';
      return;
    }
    final delimiter = _delimiterController.text;
    if (delimiter.length != 1) {
      _output = '';
      _error = 'Delimiter must be a single character.';
      return;
    }
    try {
      _output = transposeCsv(input, delimiter: delimiter);
      _error = '';
    } on FormatException catch (error) {
      _output = '';
      _error = error.message;
    } on ArgumentError catch (error) {
      _output = '';
      _error = '${error.message}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('CSV Transpose'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'CSV'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Swap CSV rows and columns. The first row becomes the first '
                  'column, ragged rows are padded with empty cells, and quoted '
                  'fields are preserved.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _csvController,
                  minLines: 5,
                  maxLines: 10,
                  style: const TextStyle(fontFamily: 'monospace'),
                  onChanged: (_) => setState(_recompute),
                  decoration: const InputDecoration(
                    labelText: 'CSV input',
                    hintText: 'name,city,score\nAlice,Paris,92\nBob,London,78',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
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
                            'Transposed CSV',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 230,
                            child: ThemedCodeEditor(
                              initialValue: _output,
                              onChanged: (_) {},
                              readOnly: true,
                              hint: 'Transposed CSV will appear here',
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
              _output.isEmpty
                  ? 'Ready'
                  : '${_output.split('\n').length} output rows',
              _output.isEmpty
                  ? '0 rows'
                  : '${_output.split('\n').first.split(_delimiterController.text).length} columns',
            ],
          ),
        ],
      ),
    );
  }
}
