import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _unquotedSqlIdentifier = r'^[A-Za-z_][A-Za-z0-9_]*$';

String _sqlIdentifier(String name, {required bool quote}) {
  if (!quote) {
    if (!RegExp(_unquotedSqlIdentifier).hasMatch(name)) {
      throw FormatException(
        'Unquoted SQL identifiers must start with a letter or underscore and '
        'contain only letters, digits, and underscores: $name',
      );
    }
    return name;
  }
  return '"${name.replaceAll('"', '""')}"';
}

String _sqlLiteral(Object? value) {
  if (value == null) return 'NULL';
  if (value is bool) return value ? 'TRUE' : 'FALSE';
  if (value is int) return value.toString();
  if (value is double) {
    if (!value.isFinite) {
      throw const FormatException('SQL numeric values must be finite.');
    }
    return value.toString();
  }
  if (value is String) {
    return "'${value.replaceAll("'", "''")}'";
  }
  final encoded = jsonEncode(value);
  return "'${encoded.replaceAll("'", "''")}'";
}

Map<String, Object?> _flattenRow(
  Map<String, dynamic> row, {
  required bool flattenNested,
}) {
  final result = <String, Object?>{};
  void add(String key, Object? value) {
    if (result.containsKey(key)) {
      throw FormatException('Flattened column name collision: $key');
    }
    result[key] = value;
  }

  void walk(Map<String, dynamic> source, String prefix) {
    for (final entry in source.entries) {
      final key = prefix.isEmpty ? entry.key : '${prefix}_${entry.key}';
      final value = entry.value;
      if (flattenNested && value is Map<String, dynamic> && value.isNotEmpty) {
        walk(value, key);
      } else {
        add(key, value);
      }
    }
  }

  walk(row, '');
  return result;
}

/// Converts JSON objects into a SQL INSERT statement with unioned columns.
String jsonToSqlInsert(
  String jsonText, {
  String tableName = 'items',
  bool flattenNested = true,
  bool quoteIdentifiers = true,
}) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JSON input must be at most 500000 characters.');
  }
  if (tableName.trim().isEmpty) {
    throw const FormatException('Table name is required.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  final rows = <Map<String, dynamic>>[];
  if (decoded is Map<String, dynamic>) {
    rows.add(decoded);
  } else if (decoded is List) {
    if (decoded.isEmpty) {
      throw const FormatException(
        'JSON array must contain at least one object.',
      );
    }
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException(
          'All items in the JSON array must be objects.',
        );
      }
      rows.add(item);
    }
  } else {
    throw const FormatException(
      'Root JSON value must be an object or an array of objects.',
    );
  }
  final flattenedRows = <Map<String, Object?>>[];
  for (final row in rows) {
    final flattened = _flattenRow(row, flattenNested: flattenNested);
    if (flattened.isEmpty) {
      throw const FormatException('JSON object has no columns to insert.');
    }
    flattenedRows.add(flattened);
  }
  final columns = <String>[];
  final seenColumns = <String>{};
  for (final row in flattenedRows) {
    for (final key in row.keys) {
      if (seenColumns.add(key)) columns.add(key);
    }
  }
  final table = _sqlIdentifier(tableName.trim(), quote: quoteIdentifiers);
  final columnList = columns
      .map((column) => _sqlIdentifier(column, quote: quoteIdentifiers))
      .join(', ');
  final buffer = StringBuffer('INSERT INTO $table ($columnList)\nVALUES\n');
  for (var index = 0; index < flattenedRows.length; index++) {
    final row = flattenedRows[index];
    final values = columns.map((column) => _sqlLiteral(row[column])).join(', ');
    final ending = index == flattenedRows.length - 1 ? ';' : ',';
    buffer.write('  ($values)$ending\n');
  }
  return buffer.toString();
}

class JsonToSqlInsertScreen extends StatefulWidget {
  const JsonToSqlInsertScreen({super.key});

  @override
  State<JsonToSqlInsertScreen> createState() => _JsonToSqlInsertScreenState();
}

class _JsonToSqlInsertScreenState extends State<JsonToSqlInsertScreen> {
  final _jsonController = TextEditingController(
    text:
        '[\n'
        '  {\n'
        '    "name": "Ada Lovelace",\n'
        '    "age": 36,\n'
        '    "active": true,\n'
        '    "address": {"city": "London"}\n'
        '  },\n'
        '  {\n'
        '    "name": "Grace Hopper",\n'
        '    "age": 85,\n'
        '    "active": false,\n'
        '    "address": {"city": "New York"}\n'
        '  }\n'
        ']',
  );
  final _tableController = TextEditingController(text: 'users');
  bool _flattenNested = true;
  bool _quoteIdentifiers = true;

  @override
  void dispose() {
    _jsonController.dispose();
    _tableController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = jsonToSqlInsert(
        _jsonController.text,
        tableName: _tableController.text,
        flattenNested: _flattenNested,
        quoteIdentifiers: _quoteIdentifiers,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to SQL INSERT')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a SQL INSERT statement from a JSON object or array of '
            'objects, with unioned columns, nested flattening, and escaping.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _tableController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Table name',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Flatten nested objects'),
            value: _flattenNested,
            onChanged: (value) => setState(() => _flattenNested = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Quote identifiers'),
            value: _quoteIdentifiers,
            onChanged: (value) => setState(() => _quoteIdentifiers = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _jsonController,
            minLines: 10,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'JSON input',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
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
                          'SQL INSERT statement',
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
                    minLines: 8,
                    maxLines: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
