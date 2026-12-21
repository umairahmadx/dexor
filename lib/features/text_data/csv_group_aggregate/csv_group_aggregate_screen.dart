import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/csv_json/csv_json_screen.dart';
import '../csv_deduplicator/csv_deduplicator_screen.dart';

enum CsvAggregate { count, sum, average, min, max }

extension CsvAggregateInfo on CsvAggregate {
  String get label => switch (this) {
    CsvAggregate.count => 'Count',
    CsvAggregate.sum => 'Sum',
    CsvAggregate.average => 'Average',
    CsvAggregate.min => 'Min',
    CsvAggregate.max => 'Max',
  };
}

class CsvGroupAggregateResult {
  const CsvGroupAggregateResult({
    required this.csv,
    required this.headers,
    required this.rows,
    required this.inputRowCount,
  });

  final String csv;
  final List<String> headers;
  final List<List<String>> rows;
  final int inputRowCount;

  int get groupCount => rows.length;
}

double? _parseFiniteNumber(String value) {
  final parsed = double.tryParse(value.trim());
  if (parsed == null || !parsed.isFinite) return null;
  return parsed;
}

String _formatAggregateNumber(double value) {
  if (!value.isFinite) return '';
  if ((value - value.roundToDouble()).abs() < 1e-9) {
    return value.round().toString();
  }
  var text = value.toStringAsFixed(6);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text;
}

/// Groups CSV rows by [groupColumn] and aggregates [valueColumn].
CsvGroupAggregateResult groupAndAggregateCsv(
  String input, {
  String delimiter = ',',
  bool hasHeader = true,
  required int groupColumn,
  CsvAggregate aggregate = CsvAggregate.sum,
  int? valueColumn,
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
  List<List<String>> dataRows;
  if (hasHeader) {
    header = List<String>.from(parsed.first);
    dataRows = parsed.skip(1).map(List<String>.from).toList();
  } else {
    dataRows = parsed.map(List<String>.from).toList();
  }
  var columnCount = header?.length ?? 0;
  if (header == null) {
    for (final row in dataRows) {
      columnCount = math.max(columnCount, row.length);
    }
  }
  if (groupColumn < 0 || groupColumn >= columnCount) {
    throw ArgumentError('Group column is out of range.');
  }
  if (aggregate != CsvAggregate.count) {
    if (valueColumn == null) {
      throw ArgumentError('Value column is required for this aggregate.');
    }
    if (valueColumn < 0 || valueColumn >= columnCount) {
      throw ArgumentError('Value column is out of range.');
    }
  } else if (valueColumn != null &&
      (valueColumn < 0 || valueColumn >= columnCount)) {
    throw ArgumentError('Value column is out of range.');
  }
  String cellAt(List<String> row, int index) =>
      index < row.length ? row[index] : '';
  final groupHeader = header == null
      ? 'Group'
      : (cellAt(header, groupColumn).trim().isEmpty
            ? 'Column ${groupColumn + 1}'
            : cellAt(header, groupColumn));
  final String valueHeader;
  if (aggregate == CsvAggregate.count) {
    valueHeader = 'Count';
  } else {
    final label = header == null
        ? 'Column ${valueColumn! + 1}'
        : (cellAt(header, valueColumn!).trim().isEmpty
              ? 'Column ${valueColumn + 1}'
              : cellAt(header, valueColumn));
    valueHeader = '${aggregate.label} of $label';
  }
  final headers = [groupHeader, valueHeader];
  final groupOrder = <String>[];
  final groupRows = <String, List<List<String>>>{};
  for (final row in dataRows) {
    final key = cellAt(row, groupColumn);
    if (!groupRows.containsKey(key)) {
      groupOrder.add(key);
      groupRows[key] = [];
    }
    groupRows[key]!.add(row);
  }
  final outputRows = <List<String>>[];
  for (final key in groupOrder) {
    final rows = groupRows[key]!;
    String value;
    if (aggregate == CsvAggregate.count) {
      value = '${rows.length}';
    } else {
      final numbers = <double>[];
      for (final row in rows) {
        final parsedNumber = _parseFiniteNumber(cellAt(row, valueColumn!));
        if (parsedNumber != null) numbers.add(parsedNumber);
      }
      switch (aggregate) {
        case CsvAggregate.sum:
          value = _formatAggregateNumber(
            numbers.fold<double>(0, (sum, number) => sum + number),
          );
        case CsvAggregate.average:
          value = numbers.isEmpty
              ? ''
              : _formatAggregateNumber(
                  numbers.fold<double>(0, (sum, number) => sum + number) /
                      numbers.length,
                );
        case CsvAggregate.min:
          value = numbers.isEmpty
              ? ''
              : _formatAggregateNumber(
                  numbers.reduce((a, b) => math.min(a, b)),
                );
        case CsvAggregate.max:
          value = numbers.isEmpty
              ? ''
              : _formatAggregateNumber(
                  numbers.reduce((a, b) => math.max(a, b)),
                );
        case CsvAggregate.count:
          value = '${rows.length}';
      }
    }
    outputRows.add([key, value]);
  }
  return CsvGroupAggregateResult(
    csv: encodeCsvRows([headers, ...outputRows], delimiter: delimiter),
    headers: headers,
    rows: outputRows,
    inputRowCount: dataRows.length,
  );
}

class CsvGroupAggregateScreen extends StatefulWidget {
  const CsvGroupAggregateScreen({super.key});

  @override
  State<CsvGroupAggregateScreen> createState() =>
      _CsvGroupAggregateScreenState();
}

class _CsvGroupAggregateScreenState extends State<CsvGroupAggregateScreen> {
  final _csvController = TextEditingController();
  final _delimiterController = TextEditingController(text: ',');
  final _groupColumnController = TextEditingController();
  final _valueColumnController = TextEditingController();
  CsvAggregate _aggregate = CsvAggregate.sum;
  bool _hasHeader = true;
  CsvGroupAggregateResult? _result;
  String _error = '';

  @override
  void dispose() {
    _csvController.dispose();
    _delimiterController.dispose();
    _groupColumnController.dispose();
    _valueColumnController.dispose();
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
      final parsed = parseCsvRows(input, delimiter: delimiter);
      if (parsed.isEmpty) {
        _result = null;
        _error = 'No CSV rows found.';
        return;
      }
      final header = _hasHeader ? parsed.first : null;
      var columnCount = 0;
      if (header != null) {
        columnCount = header.length;
      } else {
        for (final row in parsed) {
          columnCount = math.max(columnCount, row.length);
        }
      }
      int resolveColumn(String raw, String label, {bool required = true}) {
        final token = raw.trim();
        if (token.isEmpty) {
          if (required) {
            throw FormatException('$label column is required.');
          }
          return -1;
        }
        final numericIndex = int.tryParse(token);
        if (numericIndex != null) {
          if (numericIndex < 1 || numericIndex > columnCount) {
            throw FormatException(
              '$label column $numericIndex is out of range (1–$columnCount).',
            );
          }
          return numericIndex - 1;
        }
        if (header != null) {
          final target = token.toLowerCase();
          final found = header.indexWhere(
            (name) => name.trim().toLowerCase() == target,
          );
          if (found >= 0) return found;
        }
        throw FormatException('$label column "$token" was not found.');
      }

      final groupColumn = resolveColumn(_groupColumnController.text, 'Group');
      final valueColumn = _aggregate == CsvAggregate.count
          ? (() {
              if (_valueColumnController.text.trim().isEmpty) return null;
              return resolveColumn(_valueColumnController.text, 'Value');
            })()
          : resolveColumn(_valueColumnController.text, 'Value');
      _result = groupAndAggregateCsv(
        input,
        delimiter: delimiter,
        hasHeader: _hasHeader,
        groupColumn: groupColumn,
        aggregate: _aggregate,
        valueColumn: valueColumn == -1 ? null : valueColumn,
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
        title: const Text('CSV Group & Aggregate'),
        actions: [
          if (result != null) CopyButton(text: result.csv, label: 'CSV'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Group CSV rows by a column and compute count, sum, average, '
                  'minimum, or maximum values. Use header names or 1-based '
                  'column numbers.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _csvController,
                  minLines: 3,
                  maxLines: 7,
                  style: const TextStyle(fontFamily: 'monospace'),
                  onChanged: (_) => setState(_recompute),
                  decoration: const InputDecoration(
                    labelText: 'CSV input',
                    hintText:
                        'region,amount\nEast,10\nWest,20\nEast,15\nWest,5',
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
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _groupColumnController,
                        onChanged: (_) => setState(_recompute),
                        decoration: const InputDecoration(
                          labelText: 'Group column',
                          hintText: 'Name or index',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _valueColumnController,
                        onChanged: (_) => setState(_recompute),
                        decoration: InputDecoration(
                          labelText: 'Value column',
                          hintText: _aggregate == CsvAggregate.count
                              ? 'Optional'
                              : 'Name or index',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<CsvAggregate>(
                  initialValue: _aggregate,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Aggregate',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final aggregate in CsvAggregate.values)
                      DropdownMenuItem(
                        value: aggregate,
                        child: Text(aggregate.label),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _aggregate = value ?? CsvAggregate.sum;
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
                if (result != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Grouped result',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${result.groupCount} groups from '
                            '${result.inputRowCount} rows',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 200,
                            child: ThemedCodeEditor(
                              initialValue: result.csv,
                              onChanged: (_) {},
                              readOnly: true,
                              hint: 'Grouped CSV will appear here',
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
              result == null ? 'Ready' : '${result.groupCount} groups',
              if (result != null) '${result.inputRowCount} input rows',
            ],
          ),
        ],
      ),
    );
  }
}
