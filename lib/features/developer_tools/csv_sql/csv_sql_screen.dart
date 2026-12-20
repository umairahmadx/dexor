import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Parses CSV text into rows, supporting quoted fields, escaped quotes,
/// embedded newlines, configurable single-character delimiters, and BOMs.
List<List<String>> parseCsvGrid(String input, {String delimiter = ','}) {
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  final text = input.startsWith('\uFEFF') ? input.substring(1) : input;
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  var rowStarted = false;
  var fieldStartedWithQuote = false;

  void finishField() {
    row.add(field.toString());
    field.clear();
    fieldStartedWithQuote = false;
  }

  void finishRow() {
    finishField();
    if (rowStarted || row.length > 1 || row.first.isNotEmpty) {
      rows.add(row);
    }
    row = <String>[];
    rowStarted = false;
  }

  var index = 0;
  while (index < text.length) {
    final char = text[index];
    if (inQuotes) {
      if (char == '"') {
        if (index + 1 < text.length && text[index + 1] == '"') {
          field.write('"');
          index += 2;
          continue;
        }
        inQuotes = false;
        index++;
        continue;
      }
      field.write(char);
      index++;
      continue;
    }
    if (char == '"' && field.isEmpty && !fieldStartedWithQuote) {
      inQuotes = true;
      fieldStartedWithQuote = true;
      rowStarted = true;
      index++;
      continue;
    }
    if (char == delimiter) {
      rowStarted = true;
      finishField();
      index++;
      continue;
    }
    if (char == '\r' || char == '\n') {
      if (char == '\r' && index + 1 < text.length && text[index + 1] == '\n') {
        index++;
      }
      index++;
      finishRow();
      continue;
    }
    field.write(char);
    rowStarted = true;
    index++;
  }
  if (inQuotes) {
    throw const FormatException('Unterminated quoted CSV field.');
  }
  if (rowStarted || row.isNotEmpty || field.isNotEmpty) finishRow();
  return rows;
}

final _sqlNumberPattern = RegExp(
  r'^-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?$',
);

String _quoteSqlIdentifier(String identifier) =>
    '"${identifier.replaceAll('"', '""')}"';

String sqlLiteral(
  String value, {
  bool emptyCellsAsNull = true,
  bool inferNumbers = true,
}) {
  final trimmed = value.trim();
  if (trimmed.isEmpty && emptyCellsAsNull) return 'NULL';
  if (inferNumbers && _sqlNumberPattern.hasMatch(trimmed)) return trimmed;
  return "'${value.replaceAll("'", "''")}'";
}

/// Converts CSV text into ANSI-style SQL INSERT statements.
String csvToSqlInserts(
  String csv, {
  required String tableName,
  String delimiter = ',',
  bool firstRowHasHeaders = true,
  bool emptyCellsAsNull = true,
  bool inferNumbers = true,
  int rowsPerInsert = 1,
}) {
  if (csv.trim().isEmpty) {
    throw ArgumentError('Enter CSV data to convert.');
  }
  final cleanTable = tableName.trim();
  if (cleanTable.isEmpty) {
    throw ArgumentError('Enter a table name.');
  }
  final tableParts = cleanTable.split('.').map((part) => part.trim()).toList();
  if (tableParts.any((part) => part.isEmpty)) {
    throw ArgumentError('Table name has an empty segment.');
  }
  final quotedTable = tableParts.map(_quoteSqlIdentifier).join('.');
  final rows = parseCsvGrid(csv, delimiter: delimiter);
  if (rows.isEmpty) {
    throw const FormatException('CSV input has no rows.');
  }
  final firstRow = rows.first;
  final headers = firstRowHasHeaders
      ? firstRow.map((value) => value.trim()).toList()
      : [
          for (var index = 0; index < firstRow.length; index++)
            'column${index + 1}',
        ];
  if (headers.any((header) => header.isEmpty)) {
    throw const FormatException('CSV headers cannot be empty.');
  }
  if (headers.toSet().length != headers.length) {
    throw const FormatException('CSV headers must be unique.');
  }
  final dataRows = firstRowHasHeaders ? rows.sublist(1) : rows;
  if (dataRows.isEmpty) {
    throw ArgumentError('CSV has no data rows to insert.');
  }
  for (var index = 0; index < dataRows.length; index++) {
    final row = dataRows[index];
    final rowNumber = index + (firstRowHasHeaders ? 2 : 1);
    if (row.length != headers.length) {
      throw FormatException(
        'Row $rowNumber has ${row.length} column(s); expected ${headers.length}.',
      );
    }
  }
  final batchSize = rowsPerInsert < 1 ? 1 : rowsPerInsert;
  final columns = headers.map(_quoteSqlIdentifier).join(', ');
  final prefix = 'INSERT INTO $quotedTable ($columns) VALUES';
  final statements = <String>[];
  for (var start = 0; start < dataRows.length; start += batchSize) {
    final end = math.min(start + batchSize, dataRows.length);
    final tuples = [
      for (final row in dataRows.sublist(start, end))
        '(${row.map((cell) => sqlLiteral(cell, emptyCellsAsNull: emptyCellsAsNull, inferNumbers: inferNumbers)).join(', ')})',
    ];
    if (tuples.length == 1) {
      statements.add('$prefix ${tuples.first};');
    } else {
      statements.add('$prefix\n  ${tuples.join(',\n  ')};');
    }
  }
  return statements.join('\n\n');
}

class CsvSqlScreen extends StatefulWidget {
  const CsvSqlScreen({super.key});

  @override
  State<CsvSqlScreen> createState() => _CsvSqlScreenState();
}

class _CsvSqlScreenState extends State<CsvSqlScreen> {
  final _tableController = TextEditingController(text: 'my_table');
  final _batchController = TextEditingController(text: '1');
  String _input = '';
  String _output = '';
  String _error = '';
  String _delimiter = ',';
  bool _firstRowHasHeaders = true;
  bool _emptyCellsAsNull = true;
  bool _inferNumbers = true;

  @override
  void dispose() {
    _tableController.dispose();
    _batchController.dispose();
    super.dispose();
  }

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = csvToSqlInserts(
        _input,
        tableName: _tableController.text,
        delimiter: _delimiter,
        firstRowHasHeaders: _firstRowHasHeaders,
        emptyCellsAsNull: _emptyCellsAsNull,
        inferNumbers: _inferNumbers,
        rowsPerInsert: int.tryParse(_batchController.text.trim()) ?? 1,
      );
      setState(() {
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = switch (error) {
          ArgumentError(:final message) => 'Invalid input: $message',
          FormatException(:final message) => 'Invalid CSV: $message',
          _ => 'Error: $error',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('CSV to SQL Generator'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy SQL'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: _tableController,
                    onChanged: (_) => _convert(),
                    decoration: const InputDecoration(
                      labelText: 'Table name',
                      helperText: 'schema.table supported',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  width: 150,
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
                      DropdownMenuItem(
                        value: ';',
                        child: Text('Semicolon (;)'),
                      ),
                      DropdownMenuItem(value: '\t', child: Text('Tab')),
                      DropdownMenuItem(value: '|', child: Text('Pipe')),
                    ],
                    onChanged: (value) {
                      setState(() => _delimiter = value ?? ',');
                      _convert();
                    },
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: TextField(
                    controller: _batchController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _convert(),
                    decoration: const InputDecoration(
                      labelText: 'Rows per INSERT',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                FilterChip(
                  label: const Text('First row has headers'),
                  selected: _firstRowHasHeaders,
                  onSelected: (value) {
                    setState(() => _firstRowHasHeaders = value);
                    _convert();
                  },
                ),
                FilterChip(
                  label: const Text('Empty cells as NULL'),
                  selected: _emptyCellsAsNull,
                  onSelected: (value) {
                    setState(() => _emptyCellsAsNull = value);
                    _convert();
                  },
                ),
                FilterChip(
                  label: const Text('Infer numbers'),
                  selected: _inferNumbers,
                  onSelected: (value) {
                    setState(() => _inferNumbers = value);
                    _convert();
                  },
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
                        'CSV input',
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
                        hint: 'id,name,email\n1,Ada,ada@example.com',
                        minLines: 6,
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
                        'SQL output',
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
                        hint: 'SQL INSERT statements will appear here',
                        minLines: 6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              if (_error.isNotEmpty) 'Error',
              if (_output.isNotEmpty) 'SQL ready',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
