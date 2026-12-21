import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/csv_json/csv_json_screen.dart';
import '../csv_deduplicator/csv_deduplicator_screen.dart';

enum CsvFilterOperator {
  contains,
  equals,
  notEquals,
  startsWith,
  endsWith,
  greaterThan,
  lessThan,
  greaterOrEqual,
  lessOrEqual,
  isEmpty,
  isNotEmpty,
}

extension CsvFilterOperatorInfo on CsvFilterOperator {
  String get label => switch (this) {
    CsvFilterOperator.contains => 'Contains',
    CsvFilterOperator.equals => 'Equals',
    CsvFilterOperator.notEquals => 'Not equals',
    CsvFilterOperator.startsWith => 'Starts with',
    CsvFilterOperator.endsWith => 'Ends with',
    CsvFilterOperator.greaterThan => 'Greater than',
    CsvFilterOperator.lessThan => 'Less than',
    CsvFilterOperator.greaterOrEqual => 'Greater or equal',
    CsvFilterOperator.lessOrEqual => 'Less or equal',
    CsvFilterOperator.isEmpty => 'Is empty',
    CsvFilterOperator.isNotEmpty => 'Is not empty',
  };
}

class CsvFilterSortResult {
  const CsvFilterSortResult({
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
  int get removedRowCount => inputRowCount - rows.length;
}

double? _parseFiniteCsvNumber(String value) {
  final parsed = double.tryParse(value.trim());
  if (parsed == null || !parsed.isFinite) return null;
  return parsed;
}

bool _matchesCsvFilter(
  String cell,
  CsvFilterOperator operator,
  String filterValue,
  bool caseSensitive,
) {
  final left = caseSensitive ? cell : cell.toLowerCase();
  final right = caseSensitive ? filterValue : filterValue.toLowerCase();
  switch (operator) {
    case CsvFilterOperator.contains:
      return left.contains(right);
    case CsvFilterOperator.equals:
      return left == right;
    case CsvFilterOperator.notEquals:
      return left != right;
    case CsvFilterOperator.startsWith:
      return left.startsWith(right);
    case CsvFilterOperator.endsWith:
      return left.endsWith(right);
    case CsvFilterOperator.greaterThan:
    case CsvFilterOperator.lessThan:
    case CsvFilterOperator.greaterOrEqual:
    case CsvFilterOperator.lessOrEqual:
      final cellNumber = _parseFiniteCsvNumber(cell);
      final targetNumber = _parseFiniteCsvNumber(filterValue);
      if (cellNumber == null || targetNumber == null) return false;
      return switch (operator) {
        CsvFilterOperator.greaterThan => cellNumber > targetNumber,
        CsvFilterOperator.lessThan => cellNumber < targetNumber,
        CsvFilterOperator.greaterOrEqual => cellNumber >= targetNumber,
        CsvFilterOperator.lessOrEqual => cellNumber <= targetNumber,
        _ => false,
      };
    case CsvFilterOperator.isEmpty:
      return cell.trim().isEmpty;
    case CsvFilterOperator.isNotEmpty:
      return cell.trim().isNotEmpty;
  }
}

int _compareCsvCells(String a, String b, bool caseSensitive) {
  final numberA = _parseFiniteCsvNumber(a);
  final numberB = _parseFiniteCsvNumber(b);
  if (numberA != null && numberB != null) {
    return numberA.compareTo(numberB);
  }
  final left = caseSensitive ? a : a.toLowerCase();
  final right = caseSensitive ? b : b.toLowerCase();
  return left.compareTo(right);
}

/// Filters and sorts CSV rows with optional column projection.
CsvFilterSortResult filterAndSortCsv(
  String input, {
  String delimiter = ',',
  bool hasHeader = true,
  int? filterColumn,
  CsvFilterOperator filterOperator = CsvFilterOperator.contains,
  String filterValue = '',
  bool caseSensitive = false,
  int? sortColumn,
  bool sortDescending = false,
  List<int>? selectedColumns,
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
  if (filterColumn != null &&
      (filterColumn < 0 || filterColumn >= columnCount)) {
    throw ArgumentError('Filter column is out of range.');
  }
  if (sortColumn != null && (sortColumn < 0 || sortColumn >= columnCount)) {
    throw ArgumentError('Sort column is out of range.');
  }
  List<int>? columns = selectedColumns;
  if (columns != null) {
    if (columns.isEmpty) {
      throw ArgumentError('At least one column must be selected.');
    }
    for (final column in columns) {
      if (column < 0 || column >= columnCount) {
        throw ArgumentError('Selected column is out of range.');
      }
    }
  } else {
    columns = [for (var index = 0; index < columnCount; index++) index];
  }
  final inputRowCount = dataRows.length;
  var filtered = dataRows;
  if (filterColumn != null) {
    filtered = [
      for (final row in dataRows)
        if (_matchesCsvFilter(
          filterColumn < row.length ? row[filterColumn] : '',
          filterOperator,
          filterValue,
          caseSensitive,
        ))
          row,
    ];
  }
  if (sortColumn != null) {
    final indexed = [
      for (var index = 0; index < filtered.length; index++)
        (index: index, row: filtered[index]),
    ];
    indexed.sort((a, b) {
      final cellA = sortColumn < a.row.length ? a.row[sortColumn] : '';
      final cellB = sortColumn < b.row.length ? b.row[sortColumn] : '';
      var comparison = _compareCsvCells(cellA, cellB, caseSensitive);
      if (sortDescending) comparison = -comparison;
      if (comparison != 0) return comparison;
      return a.index.compareTo(b.index);
    });
    filtered = [for (final entry in indexed) entry.row];
  }
  String cellAt(List<String> row, int index) =>
      index < row.length ? row[index] : '';
  final projected = [
    for (final row in filtered)
      [for (final column in columns) cellAt(row, column)],
  ];
  final projectedHeader = header == null
      ? null
      : [for (final column in columns) cellAt(header, column)];
  final outputRows = <List<String>>[?projectedHeader, ...projected];
  return CsvFilterSortResult(
    csv: encodeCsvRows(outputRows, delimiter: delimiter),
    header: projectedHeader,
    rows: projected,
    inputRowCount: inputRowCount,
  );
}

class CsvFilterSortScreen extends StatefulWidget {
  const CsvFilterSortScreen({super.key});

  @override
  State<CsvFilterSortScreen> createState() => _CsvFilterSortScreenState();
}

class _CsvFilterSortScreenState extends State<CsvFilterSortScreen> {
  final _csvController = TextEditingController();
  final _delimiterController = TextEditingController(text: ',');
  final _filterColumnController = TextEditingController();
  final _filterValueController = TextEditingController();
  final _sortColumnController = TextEditingController();
  final _columnsController = TextEditingController();
  CsvFilterOperator _filterOperator = CsvFilterOperator.contains;
  bool _hasHeader = true;
  bool _caseSensitive = false;
  bool _sortDescending = false;
  CsvFilterSortResult? _result;
  String _error = '';

  @override
  void dispose() {
    _csvController.dispose();
    _delimiterController.dispose();
    _filterColumnController.dispose();
    _filterValueController.dispose();
    _sortColumnController.dispose();
    _columnsController.dispose();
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
      int? resolveColumn(String raw, String label) {
        final token = raw.trim();
        if (token.isEmpty) return null;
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

      final filterColumn = resolveColumn(
        _filterColumnController.text,
        'Filter',
      );
      final sortColumn = resolveColumn(_sortColumnController.text, 'Sort');
      List<int>? selectedColumns;
      final columnsText = _columnsController.text.trim();
      if (columnsText.isNotEmpty) {
        final tokens = columnsText
            .split(',')
            .map((token) => token.trim())
            .where((token) => token.isNotEmpty)
            .toList();
        if (tokens.isEmpty) {
          throw const FormatException('Enter at least one column to keep.');
        }
        selectedColumns = [
          for (final token in tokens) resolveColumn(token, 'Keep')!,
        ];
      }
      _result = filterAndSortCsv(
        input,
        delimiter: delimiter,
        hasHeader: _hasHeader,
        filterColumn: filterColumn,
        filterOperator: _filterOperator,
        filterValue: _filterValueController.text,
        caseSensitive: _caseSensitive,
        sortColumn: sortColumn,
        sortDescending: _sortDescending,
        selectedColumns: selectedColumns,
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
        title: const Text('CSV Filter & Sort'),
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
                  'Filter CSV rows by column value, sort by any column, and '
                  'keep only selected columns. Use header names or 1-based '
                  'column numbers.',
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
                    hintText:
                        'name,city,score\nAlice,Paris,92\nBob,London,78\nCharlie,Paris,85',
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
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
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
                              label: const Text('Case sensitive'),
                              selected: _caseSensitive,
                              onSelected: (value) {
                                setState(() {
                                  _caseSensitive = value;
                                  _recompute();
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _filterColumnController,
                        onChanged: (_) => setState(_recompute),
                        decoration: const InputDecoration(
                          labelText: 'Filter column',
                          hintText: 'Name or index',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<CsvFilterOperator>(
                        initialValue: _filterOperator,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Filter operator',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final operator in CsvFilterOperator.values)
                            DropdownMenuItem(
                              value: operator,
                              child: Text(operator.label),
                            ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _filterOperator =
                                value ?? CsvFilterOperator.contains;
                            _recompute();
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _filterValueController,
                  onChanged: (_) => setState(_recompute),
                  decoration: const InputDecoration(
                    labelText: 'Filter value',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _sortColumnController,
                        onChanged: (_) => setState(_recompute),
                        decoration: const InputDecoration(
                          labelText: 'Sort column',
                          hintText: 'Optional name or index',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilterChip(
                      label: const Text('Descending'),
                      selected: _sortDescending,
                      onSelected: (value) {
                        setState(() {
                          _sortDescending = value;
                          _recompute();
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _columnsController,
                  onChanged: (_) => setState(_recompute),
                  decoration: const InputDecoration(
                    labelText: 'Columns to keep',
                    helperText:
                        'Comma-separated names or 1-based indexes; blank keeps all',
                    border: OutlineInputBorder(),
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
                if (result != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Filtered result',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${result.outputRowCount} of '
                            '${result.inputRowCount} rows kept · '
                            '${result.removedRowCount} removed',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 220,
                            child: ThemedCodeEditor(
                              initialValue: result.csv,
                              onChanged: (_) {},
                              readOnly: true,
                              hint: 'Filtered CSV will appear here',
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
              result == null ? 'Ready' : '${result.outputRowCount} rows',
              if (result != null) '${result.removedRowCount} filtered out',
            ],
          ),
        ],
      ),
    );
  }
}
