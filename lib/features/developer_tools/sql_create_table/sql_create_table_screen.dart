import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _inferSqlColumnType(Set<String> seenTypes) {
  if (seenTypes.isEmpty) return 'TEXT';
  if (seenTypes.every((type) => type == 'TEXT')) return 'TEXT';
  if (seenTypes.every((type) => type == 'BOOLEAN')) return 'BOOLEAN';
  if (seenTypes.every((type) => type == 'INTEGER' || type == 'REAL')) {
    if (seenTypes.contains('REAL')) return 'REAL';
    return 'INTEGER';
  }
  return 'TEXT';
}

String _jsonValueType(Object? value) {
  if (value == null) return 'NULL';
  if (value is bool) return 'BOOLEAN';
  if (value is int) return 'INTEGER';
  if (value is double) return 'REAL';
  if (value is String) return 'TEXT';
  return 'TEXT';
}

String _quoteSqlIdentifier(String name) => '"${name.replaceAll('"', '""')}"';

/// Infers a `CREATE TABLE` DDL statement from a JSON object or array of objects.
String buildSqlCreateTable(String jsonInput, {String tableName = 'my_table'}) {
  if (jsonInput.length > 200000) {
    throw ArgumentError('JSON input must be at most 200000 characters.');
  }
  final table = tableName.trim();
  if (table.isEmpty) {
    throw const FormatException('Table name is required.');
  }
  if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(table)) {
    throw const FormatException(
      'Table name must start with a letter or underscore and use letters, digits, or underscores.',
    );
  }
  final decoded = jsonDecode(jsonInput);
  final List<Map<String, dynamic>> rows;
  if (decoded is Map<String, dynamic>) {
    rows = [decoded];
  } else if (decoded is List) {
    if (decoded.isEmpty) {
      throw const FormatException(
        'JSON array must contain at least one object.',
      );
    }
    rows = <Map<String, dynamic>>[];
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('JSON array must contain only objects.');
      }
      rows.add(item);
    }
  } else {
    throw const FormatException(
      'JSON input must be an object or an array of objects.',
    );
  }
  final columnTypes = <String, Set<String>>{};
  for (final row in rows) {
    for (final entry in row.entries) {
      if (entry.key.trim().isEmpty) {
        throw const FormatException('Column names cannot be empty.');
      }
      final type = _jsonValueType(entry.value);
      final types = columnTypes.putIfAbsent(entry.key, () => <String>{});
      if (type != 'NULL') types.add(type);
    }
  }
  if (columnTypes.isEmpty) {
    throw const FormatException('JSON object must contain at least one field.');
  }
  final definitions = <String>[];
  for (final entry in columnTypes.entries) {
    definitions.add(
      '  ${_quoteSqlIdentifier(entry.key)} ${_inferSqlColumnType(entry.value)}',
    );
  }
  return 'CREATE TABLE ${_quoteSqlIdentifier(table)} (\n'
      '${definitions.join(',\n')}\n'
      ');\n';
}

class SqlCreateTableScreen extends StatefulWidget {
  const SqlCreateTableScreen({super.key});

  @override
  State<SqlCreateTableScreen> createState() => _SqlCreateTableScreenState();
}

class _SqlCreateTableScreenState extends State<SqlCreateTableScreen> {
  final _tableController = TextEditingController(text: 'users');
  final _jsonController = TextEditingController(
    text: '[{"id": 1, "name": "Ada", "active": true, "score": 9.5}]',
  );

  @override
  void dispose() {
    _tableController.dispose();
    _jsonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildSqlCreateTable(
        _jsonController.text,
        tableName: _tableController.text,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('SQL CREATE TABLE Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Infer SQL column types from a JSON object or array of objects and '
            'generate a quoted CREATE TABLE statement.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _tableController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Table name',
              helperText: 'Letters, digits, and underscores.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _jsonController,
            minLines: 7,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'JSON sample',
              helperText:
                  'Object or array of objects; arrays/objects map to TEXT.',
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
                          'SQL DDL',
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
                    maxLines: 22,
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
