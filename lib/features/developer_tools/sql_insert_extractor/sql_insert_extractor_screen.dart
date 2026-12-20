import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SqlInsertTable {
  const SqlInsertTable({
    required this.table,
    required this.columns,
    required this.rows,
  });

  final String table;
  final List<String> columns;
  final List<List<Object?>> rows;
}

class _SqlInsertStatement {
  const _SqlInsertStatement({
    required this.table,
    required this.columns,
    required this.rows,
  });

  final String table;
  final List<String> columns;
  final List<List<Object?>> rows;
}

class _SqlScanner {
  _SqlScanner(this.input);

  final String input;
  int index = 0;

  bool get isDone => index >= input.length;

  String? _peek(int offset) =>
      index + offset < input.length ? input[index + offset] : null;

  bool isAtKeyword(String keyword) {
    if (index + keyword.length > input.length) return false;
    if (input.substring(index, index + keyword.length).toUpperCase() !=
        keyword.toUpperCase()) {
      return false;
    }
    final next = index + keyword.length < input.length
        ? input[index + keyword.length]
        : null;
    return next == null || !RegExp(r'[A-Za-z0-9_$]').hasMatch(next);
  }

  void consumeWord() {
    while (index < input.length &&
        RegExp(r'[A-Za-z0-9_$]').hasMatch(input[index])) {
      index++;
    }
  }

  void consumeChar(String char) {
    if (index >= input.length || input[index] != char) {
      throw FormatException('Expected "$char" at offset $index.');
    }
    index++;
  }

  void skipWhitespaceAndComments() {
    while (index < input.length) {
      if (input[index].trim().isEmpty) {
        index++;
        continue;
      }
      if (input[index] == '-' && _peek(1) == '-') {
        index += 2;
        while (index < input.length &&
            input[index] != '\n' &&
            input[index] != '\r') {
          index++;
        }
        continue;
      }
      if (input[index] == '/' && _peek(1) == '*') {
        index += 2;
        while (index + 1 < input.length &&
            !(input[index] == '*' && input[index + 1] == '/')) {
          index++;
        }
        if (index + 1 < input.length) {
          index += 2;
        } else {
          index = input.length;
        }
        continue;
      }
      break;
    }
  }

  void skipStatement() {
    while (index < input.length) {
      final char = input[index];
      if (char == ';') {
        index++;
        return;
      }
      if (char == '-' && _peek(1) == '-') {
        skipWhitespaceAndComments();
        continue;
      }
      if (char == '/' && _peek(1) == '*') {
        skipWhitespaceAndComments();
        continue;
      }
      if (char == "'" || char == '"' || char == '`') {
        final quote = char;
        index++;
        while (index < input.length) {
          if (input[index] == quote) {
            if (index + 1 < input.length && input[index + 1] == quote) {
              index += 2;
              continue;
            }
            index++;
            break;
          }
          index++;
        }
        continue;
      }
      index++;
    }
  }

  String readIdentifier() {
    skipWhitespaceAndComments();
    if (index >= input.length) {
      throw const FormatException('Unexpected end of SQL input.');
    }
    final char = input[index];
    if (char == '`' || char == '"') {
      final quote = char;
      index++;
      final buffer = StringBuffer();
      while (index < input.length) {
        final current = input[index];
        if (current == quote) {
          if (index + 1 < input.length && input[index + 1] == quote) {
            buffer.write(quote);
            index += 2;
            continue;
          }
          index++;
          return buffer.toString();
        }
        buffer.write(current);
        index++;
      }
      throw const FormatException('Unterminated quoted identifier.');
    }
    if (char == '[') {
      index++;
      final end = input.indexOf(']', index);
      if (end < 0) {
        throw const FormatException('Unterminated bracketed identifier.');
      }
      final name = input.substring(index, end);
      index = end + 1;
      return name;
    }
    final start = index;
    while (index < input.length &&
        RegExp(r'[A-Za-z0-9_$.]').hasMatch(input[index])) {
      index++;
    }
    if (start == index) {
      throw FormatException('Expected identifier at offset $index.');
    }
    return input.substring(start, index);
  }

  String readString(String quote) {
    index++;
    final buffer = StringBuffer();
    while (index < input.length) {
      final char = input[index];
      if (char == quote) {
        if (index + 1 < input.length && input[index + 1] == quote) {
          buffer.write(quote);
          index += 2;
          continue;
        }
        index++;
        return buffer.toString();
      }
      buffer.write(char);
      index++;
    }
    throw const FormatException('Unterminated SQL string literal.');
  }

  Object? readValue() {
    skipWhitespaceAndComments();
    if (index >= input.length) {
      throw const FormatException('Unexpected end of SQL input.');
    }
    final char = input[index];
    if (char == "'" || char == '"') {
      return readString(char);
    }
    if (isAtKeyword('NULL')) {
      consumeWord();
      return null;
    }
    if (isAtKeyword('TRUE')) {
      consumeWord();
      return true;
    }
    if (isAtKeyword('FALSE')) {
      consumeWord();
      return false;
    }
    final numberMatch = RegExp(
      r'[+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?',
    ).matchAsPrefix(input, index);
    if (numberMatch != null) {
      final text = numberMatch.group(0)!;
      index += text.length;
      if (text.contains(RegExp(r'[.eE]'))) return double.parse(text);
      return int.tryParse(text) ?? double.parse(text);
    }
    throw FormatException('Unsupported SQL value at offset $index.');
  }

  _SqlInsertStatement parseInsert() {
    if (isAtKeyword('REPLACE')) {
      consumeWord();
      skipWhitespaceAndComments();
      if (isAtKeyword('INTO')) {
        consumeWord();
      }
    } else {
      if (isAtKeyword('INSERT')) {
        consumeWord();
        skipWhitespaceAndComments();
      }
      if (isAtKeyword('IGNORE')) {
        consumeWord();
        skipWhitespaceAndComments();
      }
      if (isAtKeyword('OR')) {
        consumeWord();
        skipWhitespaceAndComments();
        consumeWord();
        skipWhitespaceAndComments();
      }
      if (isAtKeyword('INTO')) {
        consumeWord();
      }
    }
    final table = readIdentifier();
    skipWhitespaceAndComments();
    final columns = <String>[];
    if (index < input.length && input[index] == '(') {
      index++;
      while (true) {
        columns.add(readIdentifier());
        skipWhitespaceAndComments();
        if (index < input.length && input[index] == ',') {
          index++;
          continue;
        }
        consumeChar(')');
        break;
      }
    }
    skipWhitespaceAndComments();
    if (!isAtKeyword('VALUES') && !isAtKeyword('VALUE')) {
      throw FormatException('Expected VALUES for INSERT into "$table".');
    }
    consumeWord();
    final rows = <List<Object?>>[];
    while (true) {
      skipWhitespaceAndComments();
      consumeChar('(');
      skipWhitespaceAndComments();
      final row = <Object?>[];
      if (index < input.length && input[index] == ')') {
        index++;
      } else {
        while (true) {
          row.add(readValue());
          skipWhitespaceAndComments();
          if (index < input.length && input[index] == ',') {
            index++;
            continue;
          }
          consumeChar(')');
          break;
        }
      }
      if (row.isEmpty) {
        throw FormatException('Empty VALUES tuple for "$table".');
      }
      if (columns.isNotEmpty && row.length != columns.length) {
        throw FormatException(
          'INSERT into "$table" has ${row.length} values for ${columns.length} columns.',
        );
      }
      rows.add(row);
      skipWhitespaceAndComments();
      if (index < input.length && input[index] == ',') {
        index++;
        continue;
      }
      break;
    }
    skipWhitespaceAndComments();
    if (index < input.length && input[index] == ';') {
      index++;
    } else if (!isDone && !isAtKeyword('INSERT') && !isAtKeyword('REPLACE')) {
      skipStatement();
    }
    return _SqlInsertStatement(table: table, columns: columns, rows: rows);
  }
}

class _TableBuilder {
  _TableBuilder(this.table, Iterable<String> initialColumns) {
    ensureColumns(initialColumns);
  }

  final String table;
  final List<String> columns = [];
  final List<Map<String, Object?>> rowMaps = [];

  void ensureColumns(Iterable<String> names) {
    for (final name in names) {
      if (!columns.contains(name)) columns.add(name);
    }
  }

  void addRow(Map<String, Object?> row) {
    ensureColumns(row.keys);
    rowMaps.add(row);
  }

  SqlInsertTable build() => SqlInsertTable(
    table: table,
    columns: List.unmodifiable(columns),
    rows: List.unmodifiable([
      for (final row in rowMaps)
        List<Object?>.unmodifiable([for (final column in columns) row[column]]),
    ]),
  );
}

List<String> _generatedColumns(int count) => [
  for (var index = 0; index < count; index++) 'column_${index + 1}',
];

/// Extracts rows from SQL INSERT statements, grouped by table.
List<SqlInsertTable> extractSqlInsertTables(String sql) {
  final scanner = _SqlScanner(sql);
  final builders = <String, _TableBuilder>{};
  final order = <String>[];
  var foundAny = false;
  while (true) {
    scanner.skipWhitespaceAndComments();
    if (scanner.isDone) break;
    if (scanner.isAtKeyword('INSERT') || scanner.isAtKeyword('REPLACE')) {
      final statement = scanner.parseInsert();
      foundAny = true;
      final existing = builders[statement.table];
      if (existing == null) {
        final maxLength = statement.rows.fold<int>(
          0,
          (length, row) => row.length > length ? row.length : length,
        );
        final columns = statement.columns.isNotEmpty
            ? statement.columns
            : _generatedColumns(maxLength);
        final builder = _TableBuilder(statement.table, columns);
        builders[statement.table] = builder;
        order.add(statement.table);
        for (final row in statement.rows) {
          if (statement.columns.isNotEmpty) {
            builder.addRow({
              for (var index = 0; index < row.length; index++)
                statement.columns[index]: row[index],
            });
          } else {
            builder.addRow({
              for (var index = 0; index < row.length; index++)
                columns[index]: row[index],
            });
          }
        }
      } else {
        if (statement.columns.isNotEmpty) {
          existing.ensureColumns(statement.columns);
          for (final row in statement.rows) {
            existing.addRow({
              for (var index = 0; index < row.length; index++)
                statement.columns[index]: row[index],
            });
          }
        } else {
          for (final row in statement.rows) {
            final List<String> names;
            if (row.length == existing.columns.length) {
              names = existing.columns;
            } else {
              names = _generatedColumns(row.length);
              existing.ensureColumns(names);
            }
            existing.addRow({
              for (var index = 0; index < row.length; index++)
                names[index]: row[index],
            });
          }
        }
      }
    } else {
      scanner.skipStatement();
    }
  }
  if (!foundAny) {
    throw const FormatException('No INSERT statements were found.');
  }
  return [for (final table in order) builders[table]!.build()];
}

SqlInsertTable _selectTable(List<SqlInsertTable> tables, String? tableName) {
  if (tableName == null) return tables.first;
  for (final table in tables) {
    if (table.table == tableName) return table;
  }
  throw FormatException(
    'Table "$tableName" was not found in the INSERT statements.',
  );
}

String _csvValue(Object? value) {
  if (value == null) return '';
  if (value is bool) return value ? 'true' : 'false';
  return value.toString();
}

String _escapeCsv(String value) {
  if (value.contains(',') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}

/// Converts rows from SQL INSERT statements into CSV text.
String sqlInsertsToCsv(String sql, {String? table}) {
  final tables = extractSqlInsertTables(sql);
  final selected = _selectTable(tables, table);
  final lines = <String>[
    selected.columns.map(_escapeCsv).join(','),
    for (final row in selected.rows)
      row.map((value) => _escapeCsv(_csvValue(value))).join(','),
  ];
  return lines.join('\n');
}

/// Converts rows from SQL INSERT statements into a JSON array of objects.
String sqlInsertsToJson(String sql, {String? table, bool pretty = true}) {
  final tables = extractSqlInsertTables(sql);
  final selected = _selectTable(tables, table);
  final rows = <Map<String, Object?>>[
    for (final row in selected.rows)
      {
        for (var index = 0; index < selected.columns.length; index++)
          selected.columns[index]: index < row.length ? row[index] : null,
      },
  ];
  if (pretty) return const JsonEncoder.withIndent('  ').convert(rows);
  return jsonEncode(rows);
}

class SqlInsertExtractorScreen extends StatefulWidget {
  const SqlInsertExtractorScreen({super.key});

  @override
  State<SqlInsertExtractorScreen> createState() =>
      _SqlInsertExtractorScreenState();
}

class _SqlInsertExtractorScreenState extends State<SqlInsertExtractorScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  String _format = 'CSV';
  String? _selectedTable;
  List<SqlInsertTable> _tables = const [];

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _tables = const [];
        _selectedTable = null;
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final tables = extractSqlInsertTables(_input);
      var selected = _selectedTable;
      if (selected == null || !tables.any((table) => table.table == selected)) {
        selected = tables.first.table;
      }
      final output = _format == 'CSV'
          ? sqlInsertsToCsv(_input, table: selected)
          : sqlInsertsToJson(_input, table: selected);
      setState(() {
        _tables = tables;
        _selectedTable = selected;
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _tables = const [];
        _selectedTable = null;
        _output = '';
        _error = error is FormatException
            ? 'Extraction error: ${error.message}'
            : 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('SQL INSERT Extractor'),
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
                    initialValue: _format,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Output format',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'CSV', child: Text('CSV')),
                      DropdownMenuItem(value: 'JSON', child: Text('JSON')),
                    ],
                    onChanged: (value) {
                      setState(() => _format = value ?? 'CSV');
                      _convert();
                    },
                  ),
                ),
                if (_tables.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(_selectedTable),
                      initialValue: _selectedTable,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Table',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        for (final table in _tables)
                          DropdownMenuItem(
                            value: table.table,
                            child: Text(table.table),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedTable = value);
                        _convert();
                      },
                    ),
                  ),
                ],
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
                        'SQL input',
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
                            "INSERT INTO users (id, name) VALUES (1, 'Alice'), (2, 'Bob');",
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
                        '$_format output',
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
                        hint: 'Extracted rows will appear here',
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
              'SQL → $_format',
              ?_selectedTable,
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
