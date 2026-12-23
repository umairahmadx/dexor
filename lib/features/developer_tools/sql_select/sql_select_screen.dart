import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SqlSelectOptions {
  const SqlSelectOptions({
    this.table = 'users',
    this.columns = 'id, name, email',
    this.where = 'status = active\nage >= 18',
    this.orderBy = 'name ASC',
    this.limit = '10',
    this.distinct = false,
  });

  final String table;
  final String columns;
  final String where;
  final String orderBy;
  final String limit;
  final bool distinct;
}

final _sqlIdentifier = RegExp(r'^[A-Za-z_][A-Za-z0-9_.]*$');

String _formatSqlValue(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Condition value is required.');
  }
  if (RegExp(r'^-?\d+(\.\d+)?$').hasMatch(trimmed)) return trimmed;
  final upper = trimmed.toUpperCase();
  if (upper == 'NULL' || upper == 'TRUE' || upper == 'FALSE') return upper;
  var literal = trimmed;
  if (literal.length >= 2 && literal.startsWith("'") && literal.endsWith("'")) {
    literal = literal.substring(1, literal.length - 1).replaceAll("''", "'");
  }
  return "'${literal.replaceAll("'", "''")}'";
}

String _formatSqlColumns(String raw) {
  final columns = <String>[];
  for (final part in raw.split(',')) {
    final trimmed = part.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Columns cannot contain empty entries.');
    }
    if (trimmed == '*') {
      columns.add('*');
      continue;
    }
    final match = RegExp(
      r'^([A-Za-z_][A-Za-z0-9_.]*)(?:\s+(?:AS\s+)?([A-Za-z_][A-Za-z0-9_]*))?$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid column expression "$trimmed".');
    }
    final name = match.group(1)!;
    final alias = match.group(2);
    columns.add(alias == null ? name : '$name AS $alias');
  }
  if (columns.isEmpty) {
    throw const FormatException('At least one column is required.');
  }
  return columns.join(', ');
}

String _formatSqlWhere(String raw) {
  final conditions = <String>[];
  final pattern = RegExp(
    r'^([A-Za-z_][A-Za-z0-9_.]*)\s+(IS NOT NULL|IS NULL|NOT LIKE|NOT IN|LIKE|IN|!=|<>|<=|>=|=|<|>)\s*(.*)$',
    caseSensitive: false,
  );
  for (final rawLine in raw.replaceAll('\r\n', '\n').split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final match = pattern.firstMatch(line);
    if (match == null) {
      throw FormatException(
        'Invalid condition "$line". Use "column operator value".',
      );
    }
    final column = match.group(1)!;
    final operator = match.group(2)!.toUpperCase();
    final value = match.group(3)!.trim();
    if (operator == 'IS NULL' || operator == 'IS NOT NULL') {
      if (value.isNotEmpty) {
        throw FormatException('$operator condition cannot include a value.');
      }
      conditions.add('$column $operator');
      continue;
    }
    if (operator == 'IN' || operator == 'NOT IN') {
      if (!(value.startsWith('(') && value.endsWith(')') && value.length > 2)) {
        throw FormatException(
          '$operator condition requires a parenthesized list.',
        );
      }
      conditions.add('$column $operator $value');
      continue;
    }
    conditions.add('$column $operator ${_formatSqlValue(value)}');
  }
  return conditions.join(' AND ');
}

String _formatSqlOrderBy(String raw) {
  final terms = <String>[];
  for (final part in raw.split(',')) {
    final trimmed = part.trim();
    if (trimmed.isEmpty) continue;
    final match = RegExp(
      r'^([A-Za-z_][A-Za-z0-9_.]*)(?:\s+(ASC|DESC))?$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid ORDER BY term "$trimmed".');
    }
    final column = match.group(1)!;
    final direction = match.group(2)?.toUpperCase();
    terms.add(direction == null ? column : '$column $direction');
  }
  return terms.join(', ');
}

/// Builds a SELECT query from structured options.
String buildSqlSelect(SqlSelectOptions options) {
  final table = options.table.trim();
  if (!_sqlIdentifier.hasMatch(table)) {
    throw ArgumentError(
      'Table must be a simple identifier such as users or app.users.',
    );
  }
  final columns = _formatSqlColumns(options.columns);
  final where = _formatSqlWhere(options.where);
  final orderBy = _formatSqlOrderBy(options.orderBy);
  final limitText = options.limit.trim();
  int? limit;
  if (limitText.isNotEmpty) {
    limit = int.tryParse(limitText);
    if (limit == null || limit < 1 || limit > 1000000) {
      throw const FormatException(
        'Limit must be a whole number between 1 and 1,000,000.',
      );
    }
  }
  final lines = <String>[
    'SELECT ${options.distinct ? 'DISTINCT ' : ''}$columns',
    'FROM $table',
    if (where.isNotEmpty) 'WHERE $where',
    if (orderBy.isNotEmpty) 'ORDER BY $orderBy',
    if (limit != null) 'LIMIT $limit',
  ];
  return lines.join('\n');
}

class SqlSelectScreen extends StatefulWidget {
  const SqlSelectScreen({super.key});

  @override
  State<SqlSelectScreen> createState() => _SqlSelectScreenState();
}

class _SqlSelectScreenState extends State<SqlSelectScreen> {
  final _tableController = TextEditingController(text: 'users');
  final _columnsController = TextEditingController(text: 'id, name, email');
  final _whereController = TextEditingController(
    text: 'status = active\nage >= 18',
  );
  final _orderController = TextEditingController(text: 'name ASC');
  final _limitController = TextEditingController(text: '10');
  bool _distinct = false;

  @override
  void dispose() {
    _tableController.dispose();
    _columnsController.dispose();
    _whereController.dispose();
    _orderController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var query = '';
    var error = '';
    try {
      query = buildSqlSelect(
        SqlSelectOptions(
          table: _tableController.text,
          columns: _columnsController.text,
          where: _whereController.text,
          orderBy: _orderController.text,
          limit: _limitController.text,
          distinct: _distinct,
        ),
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = query.isEmpty ? 0 : query.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('SQL SELECT Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Build a readable SQL SELECT statement with column aliases, '
            'typed WHERE conditions, ordering, distinct mode, and a limit.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _tableController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Table',
                    hintText: 'users',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _limitController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Limit',
                    helperText: 'Empty omits LIMIT.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _columnsController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Columns',
              helperText: 'Comma-separated columns, aliases, or *.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _whereController,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Conditions',
              hintText: 'status = active\nage >= 18',
              helperText:
                  'One "column operator value" per line; joined with AND.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _orderController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Order by',
              hintText: 'name ASC, id DESC',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('SELECT DISTINCT'),
            subtitle: const Text('Remove duplicate rows from results.'),
            value: _distinct,
            onChanged: (value) => setState(() => _distinct = value),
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
                          'SQL query',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: query),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: query,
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
              _distinct ? 'DISTINCT' : 'ALL rows',
              '$lineCount line(s)',
              '${query.length} char(s)',
            ],
          ),
        ],
      ),
    );
  }
}
