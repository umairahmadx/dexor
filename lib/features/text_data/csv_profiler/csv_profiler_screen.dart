import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/csv_json/csv_json_screen.dart';

enum CsvValueType { empty, integer, number, boolean, text }

extension CsvValueTypeLabel on CsvValueType {
  String get label => switch (this) {
    CsvValueType.empty => 'Empty',
    CsvValueType.integer => 'Integer',
    CsvValueType.number => 'Number',
    CsvValueType.boolean => 'Boolean',
    CsvValueType.text => 'Text',
  };
}

class CsvColumnStats {
  const CsvColumnStats({
    required this.name,
    required this.index,
    required this.type,
    required this.count,
    required this.nonEmptyCount,
    required this.emptyCount,
    required this.uniqueCount,
    required this.mostCommonValue,
    required this.mostCommonCount,
    required this.min,
    required this.max,
    required this.mean,
    required this.median,
    required this.minLength,
    required this.maxLength,
    required this.averageLength,
  });

  final String name;
  final int index;
  final CsvValueType type;
  final int count;
  final int nonEmptyCount;
  final int emptyCount;
  final int uniqueCount;
  final String? mostCommonValue;
  final int mostCommonCount;
  final double? min;
  final double? max;
  final double? mean;
  final double? median;
  final int? minLength;
  final int? maxLength;
  final double? averageLength;

  String get typeLabel => type.label;
  bool get isNumeric =>
      type == CsvValueType.integer || type == CsvValueType.number;
}

class CsvProfile {
  const CsvProfile({
    required this.headers,
    required this.rowCount,
    required this.columns,
  });

  final List<String> headers;
  final int rowCount;
  final List<CsvColumnStats> columns;

  int get columnCount => columns.length;
  int get totalCells => rowCount * columnCount;
  int get emptyCellCount =>
      columns.fold<int>(0, (sum, column) => sum + column.emptyCount);
  int get nonEmptyCellCount => totalCells - emptyCellCount;

  CsvColumnStats? column(String name) {
    for (final column in columns) {
      if (column.name == name) return column;
    }
    return null;
  }
}

double? _parseFiniteNumber(String value) {
  final parsed = double.tryParse(value);
  if (parsed == null || !parsed.isFinite) return null;
  return parsed;
}

String formatCsvStatNumber(double value) {
  if (value == value.roundToDouble() && value.abs() < 1e15) {
    return value.toInt().toString();
  }
  var text = value.toStringAsFixed(4);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  text = text.replaceFirst(RegExp(r'\.$'), '');
  return text;
}

CsvColumnStats _profileColumn(String name, int index, List<String> rawValues) {
  final values = [
    for (final raw in rawValues)
      if (raw.trim().isNotEmpty) raw.trim(),
  ];
  final frequency = <String, int>{};
  for (final value in values) {
    frequency[value] = (frequency[value] ?? 0) + 1;
  }
  String? mostCommonValue;
  var mostCommonCount = 0;
  for (final entry in frequency.entries) {
    if (entry.value > mostCommonCount) {
      mostCommonValue = entry.key;
      mostCommonCount = entry.value;
    }
  }
  final intPattern = RegExp(r'^[+-]?\d+$');
  final allFiniteNumbers =
      values.isNotEmpty &&
      values.every((value) => _parseFiniteNumber(value) != null);
  CsvValueType type;
  if (values.isEmpty) {
    type = CsvValueType.empty;
  } else if (allFiniteNumbers &&
      values.every((value) => intPattern.hasMatch(value))) {
    type = CsvValueType.integer;
  } else if (allFiniteNumbers) {
    type = CsvValueType.number;
  } else if (values.every((value) {
    final lower = value.toLowerCase();
    return lower == 'true' || lower == 'false';
  })) {
    type = CsvValueType.boolean;
  } else {
    type = CsvValueType.text;
  }

  double? min;
  double? max;
  double? mean;
  double? median;
  if (type == CsvValueType.integer || type == CsvValueType.number) {
    final numbers = values.map(double.parse).toList()..sort();
    min = numbers.first;
    max = numbers.last;
    mean = numbers.reduce((a, b) => a + b) / numbers.length;
    final middle = numbers.length ~/ 2;
    median = numbers.length.isOdd
        ? numbers[middle]
        : (numbers[middle - 1] + numbers[middle]) / 2;
  }

  int? minLength;
  int? maxLength;
  double? averageLength;
  if (values.isNotEmpty) {
    final lengths = values.map((value) => value.length).toList();
    minLength = lengths.reduce((a, b) => a < b ? a : b);
    maxLength = lengths.reduce((a, b) => a > b ? a : b);
    averageLength = lengths.reduce((a, b) => a + b) / lengths.length;
  }
  return CsvColumnStats(
    name: name,
    index: index,
    type: type,
    count: rawValues.length,
    nonEmptyCount: values.length,
    emptyCount: rawValues.length - values.length,
    uniqueCount: frequency.length,
    mostCommonValue: mostCommonValue,
    mostCommonCount: mostCommonCount,
    min: min,
    max: max,
    mean: mean,
    median: median,
    minLength: minLength,
    maxLength: maxLength,
    averageLength: averageLength,
  );
}

CsvProfile profileCsv(
  String input, {
  String delimiter = ',',
  bool hasHeader = true,
}) {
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
  final width = rows.fold<int>(
    0,
    (max, row) => row.length > max ? row.length : max,
  );
  if (width == 0) {
    throw const FormatException('No CSV rows found.');
  }
  final List<String> headers;
  final List<List<String>> dataRows;
  if (hasHeader) {
    final used = <String>{};
    headers = <String>[];
    for (var index = 0; index < width; index++) {
      var header = index < rows.first.length ? rows.first[index].trim() : '';
      if (header.isEmpty) header = 'column_${index + 1}';
      var unique = header;
      var suffix = 2;
      while (!used.add(unique)) {
        unique = '${header}_${suffix++}';
      }
      headers.add(unique);
    }
    dataRows = rows.skip(1).toList(growable: false);
  } else {
    headers = [
      for (var index = 0; index < width; index++) 'column_${index + 1}',
    ];
    dataRows = rows;
  }
  final columns = <CsvColumnStats>[];
  for (var index = 0; index < width; index++) {
    final values = [
      for (final row in dataRows) index < row.length ? row[index] : '',
    ];
    columns.add(_profileColumn(headers[index], index, values));
  }
  return CsvProfile(
    headers: headers,
    rowCount: dataRows.length,
    columns: columns,
  );
}

class CsvProfilerScreen extends StatefulWidget {
  const CsvProfilerScreen({super.key});

  @override
  State<CsvProfilerScreen> createState() => _CsvProfilerScreenState();
}

class _CsvProfilerScreenState extends State<CsvProfilerScreen> {
  final _csvController = TextEditingController();
  final _delimiterController = TextEditingController(text: ',');
  bool _hasHeader = true;
  CsvProfile? _profile;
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
      _profile = null;
      _error = '';
      return;
    }
    final delimiter = _delimiterController.text;
    if (delimiter.length != 1) {
      _profile = null;
      _error = 'Delimiter must be a single character.';
      return;
    }
    try {
      _profile = profileCsv(input, delimiter: delimiter, hasHeader: _hasHeader);
      _error = '';
    } on FormatException catch (error) {
      _profile = null;
      _error = error.message;
    } on ArgumentError catch (error) {
      _profile = null;
      _error = '${error.message}';
    }
  }

  String _report(CsvProfile profile) {
    final lines = <String>[
      'Rows: ${profile.rowCount}',
      'Columns: ${profile.columnCount}',
      'Cells: ${profile.totalCells}',
      'Empty cells: ${profile.emptyCellCount}',
    ];
    for (final column in profile.columns) {
      lines.add('');
      lines.add(
        'Column ${column.index + 1}: ${column.name} (${column.typeLabel})',
      );
      lines.add('  Non-empty: ${column.nonEmptyCount} / ${column.count}');
      lines.add('  Empty: ${column.emptyCount}');
      lines.add('  Unique: ${column.uniqueCount}');
      lines.add(
        '  Most common: ${column.mostCommonValue == null ? '—' : '${column.mostCommonValue} (${column.mostCommonCount})'}',
      );
      if (column.min != null) {
        lines.add('  Min: ${formatCsvStatNumber(column.min!)}');
        lines.add('  Max: ${formatCsvStatNumber(column.max!)}');
        lines.add('  Mean: ${formatCsvStatNumber(column.mean!)}');
        lines.add('  Median: ${formatCsvStatNumber(column.median!)}');
      }
      if (column.minLength != null) {
        lines.add(
          '  Length: ${column.minLength}–${column.maxLength} '
          '(avg ${formatCsvStatNumber(column.averageLength!)})',
        );
      }
    }
    return lines.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = _profile;
    return Scaffold(
      appBar: AppBar(
        title: const Text('CSV Profiler'),
        actions: [
          if (profile != null)
            CopyButton(text: _report(profile), label: 'Profile'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect CSV tables with column type detection, empty/unique '
            'counts, numeric summaries, text lengths, and most common values.',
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
              hintText: 'name,age,active\nAlice,30,true\nBob,,false',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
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
            ],
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          if (profile != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _ProfileRow(label: 'Rows', value: '${profile.rowCount}'),
                    _ProfileRow(
                      label: 'Columns',
                      value: '${profile.columnCount}',
                    ),
                    _ProfileRow(label: 'Cells', value: '${profile.totalCells}'),
                    _ProfileRow(
                      label: 'Empty cells',
                      value: '${profile.emptyCellCount}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Column statistics', style: theme.textTheme.titleMedium),
            for (final column in profile.columns) ...[
              const SizedBox(height: 8),
              _ColumnCard(stats: column),
            ],
          ],
        ],
      ),
    );
  }
}

class _ColumnCard extends StatelessWidget {
  const _ColumnCard({required this.stats});

  final CsvColumnStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    stats.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Chip(
                  label: Text(stats.typeLabel),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            _ProfileRow(
              label: 'Non-empty',
              value: '${stats.nonEmptyCount} / ${stats.count}',
            ),
            _ProfileRow(label: 'Empty', value: '${stats.emptyCount}'),
            _ProfileRow(label: 'Unique', value: '${stats.uniqueCount}'),
            _ProfileRow(
              label: 'Most common',
              value: stats.mostCommonValue == null
                  ? '—'
                  : '${stats.mostCommonValue} (${stats.mostCommonCount})',
            ),
            if (stats.min != null) ...[
              _ProfileRow(label: 'Min', value: formatCsvStatNumber(stats.min!)),
              _ProfileRow(label: 'Max', value: formatCsvStatNumber(stats.max!)),
              _ProfileRow(
                label: 'Mean',
                value: formatCsvStatNumber(stats.mean!),
              ),
              _ProfileRow(
                label: 'Median',
                value: formatCsvStatNumber(stats.median!),
              ),
            ],
            if (stats.minLength != null)
              _ProfileRow(
                label: 'Length',
                value:
                    '${stats.minLength}–${stats.maxLength} '
                    '(avg ${formatCsvStatNumber(stats.averageLength!)})',
              ),
          ],
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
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
