import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Parses RFC-4180-style CSV text into rows of fields.
List<List<String>> parseCsvRows(String input, {String delimiter = ','}) {
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  var fieldStarted = false;

  void finishRow() {
    row.add(field.toString());
    field.clear();
    fieldStarted = false;
    if (row.length > 1 || row.first.isNotEmpty || rows.isNotEmpty) {
      rows.add(row);
    }
    row = <String>[];
  }

  for (var index = 0; index < input.length; index++) {
    final char = input[index];
    if (inQuotes) {
      if (char == '"') {
        if (index + 1 < input.length && input[index + 1] == '"') {
          field.write('"');
          index++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(char);
      }
      continue;
    }
    if (char == '"' && !fieldStarted) {
      inQuotes = true;
      fieldStarted = true;
    } else if (char == delimiter) {
      row.add(field.toString());
      field.clear();
      fieldStarted = false;
    } else if (char == '\r' || char == '\n') {
      if (char == '\r' &&
          index + 1 < input.length &&
          input[index + 1] == '\n') {
        index++;
      }
      finishRow();
    } else {
      field.write(char);
      fieldStarted = true;
    }
  }
  if (inQuotes) {
    throw const FormatException('Unterminated quoted field in CSV.');
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    if (row.length > 1 || row.first.isNotEmpty || rows.isNotEmpty) {
      rows.add(row);
    }
  }
  return rows;
}

dynamic _convertCsvValue(String value, bool detectTypes) {
  if (!detectTypes) return value;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return value;
  final lower = trimmed.toLowerCase();
  if (lower == 'true') return true;
  if (lower == 'false') return false;
  if (lower == 'null') return null;
  if (RegExp(r'^-?(0|[1-9]\d*)$').hasMatch(trimmed)) {
    final parsed = int.tryParse(trimmed);
    if (parsed != null) return parsed;
  }
  if (RegExp(
    r'^-?(\d+\.\d*|\.\d+)([eE][+-]?\d+)?$|^-?\d+[eE][+-]?\d+$',
  ).hasMatch(trimmed)) {
    final parsed = double.tryParse(trimmed);
    if (parsed != null) return parsed;
  }
  return value;
}

/// Converts CSV text to a formatted JSON string.
String csvToJsonText(
  String input, {
  String delimiter = ',',
  bool hasHeader = true,
  bool detectTypes = true,
}) {
  final rows = parseCsvRows(input, delimiter: delimiter);
  if (rows.isEmpty) return '[]';
  final width = rows.fold<int>(
    0,
    (max, row) => row.length > max ? row.length : max,
  );
  final List<String> headers;
  final Iterable<List<String>> dataRows;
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
    dataRows = rows.skip(1);
  } else {
    headers = [
      for (var index = 0; index < width; index++) 'column_${index + 1}',
    ];
    dataRows = rows;
  }

  final records = <Map<String, dynamic>>[];
  for (final row in dataRows) {
    final record = <String, dynamic>{};
    for (var index = 0; index < headers.length; index++) {
      final value = index < row.length ? row[index] : '';
      record[headers[index]] = _convertCsvValue(value, detectTypes);
    }
    records.add(record);
  }
  return const JsonEncoder.withIndent('  ').convert(records);
}

String _csvCell(dynamic value, String delimiter) {
  final String text;
  if (value == null) {
    text = '';
  } else if (value is String) {
    text = value;
  } else if (value is Map || value is List) {
    text = jsonEncode(value);
  } else {
    text = value.toString();
  }
  final needsQuotes =
      text.contains(delimiter) ||
      text.contains('"') ||
      text.contains('\n') ||
      text.contains('\r');
  if (!needsQuotes) return text;
  return '"${text.replaceAll('"', '""')}"';
}

/// Converts a JSON object or array of objects into CSV text.
String jsonToCsvText(
  String input, {
  String delimiter = ',',
  bool includeHeader = true,
}) {
  if (delimiter.length != 1) {
    throw ArgumentError('Delimiter must be a single character.');
  }
  final trimmed = input.trim();
  if (trimmed.isEmpty) return '';
  final decoded = jsonDecode(trimmed);
  final List<dynamic> items;
  if (decoded is Map) {
    items = [decoded];
  } else if (decoded is List) {
    items = decoded;
  } else {
    throw const FormatException(
      'JSON must be an object or an array of objects.',
    );
  }
  if (items.isEmpty) return '';
  final allPrimitive = items.every((item) => item is! Map && item is! List);
  if (allPrimitive) {
    final buffer = StringBuffer();
    if (includeHeader) buffer.writeln('value');
    for (final item in items) {
      buffer.writeln(_csvCell(item, delimiter));
    }
    return buffer.toString().trimRight();
  }
  if (!items.every((item) => item is Map)) {
    throw const FormatException(
      'JSON array must contain only objects or only primitive values.',
    );
  }
  final headers = <String>[];
  final seen = <String>{};
  for (final item in items) {
    for (final key in (item as Map).keys) {
      final name = key.toString();
      if (seen.add(name)) headers.add(name);
    }
  }
  final buffer = StringBuffer();
  if (includeHeader) {
    buffer.writeln(
      headers.map((key) => _csvCell(key, delimiter)).join(delimiter),
    );
  }
  for (final item in items) {
    final map = item as Map;
    buffer.writeln(
      headers.map((key) => _csvCell(map[key], delimiter)).join(delimiter),
    );
  }
  return buffer.toString().trimRight();
}

class CsvJsonScreen extends StatefulWidget {
  const CsvJsonScreen({super.key});

  @override
  State<CsvJsonScreen> createState() => _CsvJsonScreenState();
}

class _CsvJsonScreenState extends State<CsvJsonScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _csvToJson = true;
  String _delimiter = ',';
  bool _hasHeader = true;
  bool _detectTypes = true;
  bool _includeHeader = true;

  void _convert() {
    final trimmed = _input.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final result = _csvToJson
          ? csvToJsonText(
              _input,
              delimiter: _delimiter,
              hasHeader: _hasHeader,
              detectTypes: _detectTypes,
            )
          : jsonToCsvText(
              _input,
              delimiter: _delimiter,
              includeHeader: _includeHeader,
            );
      setState(() {
        _output = result;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = 'Conversion failed: $error';
      });
    }
  }

  void _swapDirection() {
    setState(() {
      _csvToJson = !_csvToJson;
      if (_output.isNotEmpty && _error.isEmpty) {
        final previous = _input;
        _input = _output;
        _output = previous;
      } else {
        _output = '';
      }
      _error = '';
    });
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('CSV ↔ JSON'),
        actions: [
          IconButton(
            tooltip: _csvToJson
                ? 'Switch to JSON → CSV'
                : 'Switch to CSV → JSON',
            onPressed: _swapDirection,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Delimiter'),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: _delimiter,
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _delimiter = value);
                        _convert();
                      },
                      items: const [
                        DropdownMenuItem(value: ',', child: Text('Comma ,')),
                        DropdownMenuItem(
                          value: ';',
                          child: Text('Semicolon ;'),
                        ),
                        DropdownMenuItem(value: '\t', child: Text('Tab')),
                        DropdownMenuItem(value: '|', child: Text('Pipe |')),
                      ],
                    ),
                  ],
                ),
                if (_csvToJson)
                  _Flag(
                    label: 'Header row',
                    value: _hasHeader,
                    onChanged: (value) {
                      setState(() => _hasHeader = value);
                      _convert();
                    },
                  ),
                if (_csvToJson)
                  _Flag(
                    label: 'Detect types',
                    value: _detectTypes,
                    onChanged: (value) {
                      setState(() => _detectTypes = value);
                      _convert();
                    },
                  ),
                if (!_csvToJson)
                  _Flag(
                    label: 'Include header',
                    value: _includeHeader,
                    onChanged: (value) {
                      setState(() => _includeHeader = value);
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
                        _csvToJson ? 'CSV' : 'JSON',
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
                          setState(() => _input = value);
                          _convert();
                        },
                        hint: _csvToJson
                            ? 'name,role\nAda,Engineer'
                            : '[{"name":"Ada","role":"Engineer"}]',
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
                        _csvToJson ? 'JSON' : 'CSV',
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
                        hint: _csvToJson
                            ? 'Converted JSON will appear here'
                            : 'Converted CSV will appear here',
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
              _csvToJson ? 'CSV → JSON' : 'JSON → CSV',
              if (_error.isNotEmpty) 'Error',
              '${_input.split('\n').length} input lines',
            ],
          ),
        ],
      ),
    );
  }
}

class _Flag extends StatelessWidget {
  const _Flag({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
        Text(label),
      ],
    );
  }
}
