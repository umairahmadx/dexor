import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/csv_json/csv_json_screen.dart' show parseCsvRows;
import '../csv_deduplicator/csv_deduplicator_screen.dart' show encodeCsvRows;

/// Joins two CSV tables on matching key column values.
///
/// [joinType] is `inner` (only matching left rows) or `left` (all left rows,
/// with blank right columns when unmatched). The right key column is omitted
/// from the output; duplicate non-key right headers receive a `_right` suffix.
String joinCsvTables(
  String leftCsv,
  String rightCsv, {
  required String key,
  String joinType = 'inner',
  String delimiter = ',',
}) {
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  if (joinType != 'inner' && joinType != 'left') {
    throw ArgumentError("Join type must be 'inner' or 'left'.");
  }
  final keyName = key.trim();
  if (keyName.isEmpty) {
    throw ArgumentError('Join key must not be empty.');
  }
  final leftRows = parseCsvRows(leftCsv, delimiter: delimiter);
  final rightRows = parseCsvRows(rightCsv, delimiter: delimiter);
  if (leftRows.isEmpty || rightRows.isEmpty) {
    throw const FormatException('Both CSV tables must contain a header row.');
  }
  final leftHeaders = [for (final cell in leftRows.first) cell.trim()];
  final rightHeaders = [for (final cell in rightRows.first) cell.trim()];
  final leftKeyIndex = leftHeaders.indexOf(keyName);
  if (leftKeyIndex < 0) {
    throw FormatException('Join key "$keyName" not found in first CSV.');
  }
  final rightKeyIndex = rightHeaders.indexOf(keyName);
  if (rightKeyIndex < 0) {
    throw FormatException('Join key "$keyName" not found in second CSV.');
  }
  final rightColumns = <int>[];
  final rightOutputHeaders = <String>[];
  for (var i = 0; i < rightHeaders.length; i++) {
    if (i == rightKeyIndex) continue;
    var name = rightHeaders[i];
    if (leftHeaders.contains(name) || rightOutputHeaders.contains(name)) {
      var candidate = '${name}_right';
      var suffix = 2;
      while (leftHeaders.contains(candidate) ||
          rightOutputHeaders.contains(candidate)) {
        candidate = '${name}_right$suffix';
        suffix++;
      }
      name = candidate;
    }
    rightColumns.add(i);
    rightOutputHeaders.add(name);
  }
  final rightLookup = <String, List<List<String>>>{};
  for (final row in rightRows.skip(1)) {
    if (row.every((cell) => cell.trim().isEmpty)) continue;
    final keyValue = rightKeyIndex < row.length ? row[rightKeyIndex] : '';
    rightLookup.putIfAbsent(keyValue, () => []).add(row);
  }
  final outputRows = <List<String>>[
    [...leftHeaders, ...rightOutputHeaders],
  ];
  for (final row in leftRows.skip(1)) {
    if (row.every((cell) => cell.trim().isEmpty)) continue;
    final keyValue = leftKeyIndex < row.length ? row[leftKeyIndex] : '';
    final matches = rightLookup[keyValue];
    final leftValues = [
      for (var i = 0; i < leftHeaders.length; i++) i < row.length ? row[i] : '',
    ];
    if (matches == null) {
      if (joinType == 'inner') continue;
      outputRows.add([...leftValues, for (final _ in rightColumns) '']);
      continue;
    }
    for (final match in matches) {
      outputRows.add([
        ...leftValues,
        for (final column in rightColumns)
          column < match.length ? match[column] : '',
      ]);
    }
  }
  return encodeCsvRows(outputRows, delimiter: delimiter);
}

class CsvJoinScreen extends StatefulWidget {
  const CsvJoinScreen({super.key});

  @override
  State<CsvJoinScreen> createState() => _CsvJoinScreenState();
}

class _CsvJoinScreenState extends State<CsvJoinScreen> {
  final _leftController = TextEditingController();
  final _rightController = TextEditingController();
  final _keyController = TextEditingController(text: 'id');
  final _delimiterController = TextEditingController(text: ',');
  String _joinType = 'inner';

  @override
  void dispose() {
    _leftController.dispose();
    _rightController.dispose();
    _keyController.dispose();
    _delimiterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    if (_leftController.text.isNotEmpty || _rightController.text.isNotEmpty) {
      try {
        output = joinCsvTables(
          _leftController.text,
          _rightController.text,
          key: _keyController.text,
          joinType: _joinType,
          delimiter: _delimiterController.text,
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSV Join')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Join two CSV tables on a shared key column. Inner joins keep only '
            'matches; left joins keep every row from the first table.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _leftController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'First CSV',
              hintText: 'id,name\n1,Alice\n2,Bob',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _rightController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Second CSV',
              hintText: 'id,city\n2,Paris\n3,Rome',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _keyController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Join key',
                    helperText: 'Column name in both tables.',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _joinType,
                  decoration: const InputDecoration(
                    labelText: 'Join type',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'inner', child: Text('Inner')),
                    DropdownMenuItem(value: 'left', child: Text('Left')),
                  ],
                  onChanged: (value) =>
                      setState(() => _joinType = value ?? 'inner'),
                ),
              ),
            ],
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
                          'Joined CSV',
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
                  ? 'Could not join CSV'
                  : output.isEmpty
                  ? 'Enter both CSV tables'
                  : '${output.split('\n').length} row(s) in joined output',
            ],
          ),
        ],
      ),
    );
  }
}
