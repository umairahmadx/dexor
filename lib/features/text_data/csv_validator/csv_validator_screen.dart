import 'package:flutter/material.dart';

class CsvIssue {
  const CsvIssue({
    required this.line,
    required this.severity,
    required this.message,
  });

  final int line;
  final String severity;
  final String message;

  String get reportLine =>
      line > 0 ? 'Line $line: $severity — $message' : '$severity — $message';
}

class CsvValidationResult {
  const CsvValidationResult({
    required this.rowCount,
    required this.columnCount,
    required this.headers,
    required this.columnCounts,
    required this.issues,
  });

  final int rowCount;
  final int columnCount;
  final List<String> headers;
  final List<int> columnCounts;
  final List<CsvIssue> issues;

  int get dataRowCount => rowCount > 0 ? rowCount - 1 : 0;
  bool get hasErrors => issues.any((issue) => issue.severity == 'error');
  bool get isValid => !hasErrors;
}

class _CsvRow {
  const _CsvRow({required this.fields, required this.line});

  final List<String> fields;
  final int line;
}

class _CsvParseOutput {
  const _CsvParseOutput({required this.rows, required this.issues});

  final List<_CsvRow> rows;
  final List<CsvIssue> issues;
}

_CsvParseOutput _parseCsvWithIssues(String input, String delimiter) {
  final rows = <_CsvRow>[];
  final issues = <CsvIssue>[];
  final delimiterCode = delimiter.codeUnitAt(0);
  var line = 1;
  var rowStartLine = 1;
  var rowStarted = false;
  var inQuotes = false;
  var afterQuote = false;
  var quoteStartLine = 1;
  final fields = <String>[];
  final field = StringBuffer();

  void finishField() {
    fields.add(field.toString());
    field.clear();
    afterQuote = false;
  }

  void finishRow() {
    finishField();
    rows.add(_CsvRow(fields: List<String>.from(fields), line: rowStartLine));
    fields.clear();
    rowStarted = false;
  }

  var index = 0;
  while (index < input.length) {
    final code = input.codeUnitAt(index);
    final char = String.fromCharCode(code);
    if (inQuotes) {
      if (code == 0x22) {
        if (index + 1 < input.length && input.codeUnitAt(index + 1) == 0x22) {
          field.write('"');
          index += 2;
          continue;
        }
        inQuotes = false;
        afterQuote = true;
        index++;
        continue;
      }
      if (code == 0x0A) line++;
      field.write(char);
      index++;
      continue;
    }
    if (code == 0x22) {
      if (field.isEmpty && !afterQuote) {
        inQuotes = true;
        quoteStartLine = line;
        rowStarted = true;
        index++;
        continue;
      }
      issues.add(
        CsvIssue(
          line: line,
          severity: 'error',
          message: 'Unexpected quote in an unquoted field.',
        ),
      );
      field.write(char);
      rowStarted = true;
      index++;
      continue;
    }
    if (code == delimiterCode) {
      finishField();
      rowStarted = true;
      index++;
      continue;
    }
    if (code == 0x0A) {
      if (!rowStarted && fields.isEmpty && field.isEmpty) {
        line++;
        rowStartLine = line;
        index++;
        continue;
      }
      finishRow();
      line++;
      rowStartLine = line;
      index++;
      continue;
    }
    if (afterQuote) {
      issues.add(
        CsvIssue(
          line: line,
          severity: 'error',
          message: 'Unexpected character after a closing quote.',
        ),
      );
      afterQuote = false;
    }
    field.write(char);
    rowStarted = true;
    index++;
  }
  if (inQuotes) {
    issues.add(
      CsvIssue(
        line: quoteStartLine,
        severity: 'error',
        message: 'Unclosed quoted field.',
      ),
    );
  }
  if (rowStarted || fields.isNotEmpty || field.isNotEmpty || afterQuote) {
    finishRow();
  }
  return _CsvParseOutput(rows: rows, issues: issues);
}

/// Validates CSV structure, quoted fields, headers, and row column counts.
CsvValidationResult validateCsv(String input, {String delimiter = ','}) {
  if (input.length > 1000000) {
    throw ArgumentError('CSV input must be at most 1000000 characters.');
  }
  if (delimiter.runes.length != 1 ||
      delimiter.length != 1 ||
      delimiter == '"' ||
      delimiter == '\n' ||
      delimiter == '\r') {
    throw ArgumentError(
      'Delimiter must be a single character other than quotes or newlines.',
    );
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) {
    return const CsvValidationResult(
      rowCount: 0,
      columnCount: 0,
      headers: [],
      columnCounts: [],
      issues: [
        CsvIssue(line: 1, severity: 'error', message: 'CSV input is empty.'),
      ],
    );
  }
  final parsed = _parseCsvWithIssues(normalized, delimiter);
  final rows = parsed.rows;
  final issues = List<CsvIssue>.from(parsed.issues);
  if (rows.isEmpty) {
    return CsvValidationResult(
      rowCount: 0,
      columnCount: 0,
      headers: const [],
      columnCounts: const [],
      issues: List<CsvIssue>.unmodifiable(
        issues.isEmpty
            ? const [
                CsvIssue(
                  line: 1,
                  severity: 'error',
                  message: 'CSV input is empty.',
                ),
              ]
            : issues,
      ),
    );
  }
  final headers = rows.first.fields;
  final columnCount = headers.length;
  final columnCounts = [for (final row in rows) row.fields.length];
  final seenHeaders = <String>{};
  for (var index = 0; index < headers.length; index++) {
    final name = headers[index].trim();
    if (name.isEmpty) {
      issues.add(
        CsvIssue(
          line: rows.first.line,
          severity: 'warning',
          message: 'Column ${index + 1} has an empty header name.',
        ),
      );
    } else if (!seenHeaders.add(name)) {
      issues.add(
        CsvIssue(
          line: rows.first.line,
          severity: 'warning',
          message: 'Duplicate header name "$name".',
        ),
      );
    }
  }
  for (var rowIndex = 1; rowIndex < rows.length; rowIndex++) {
    final row = rows[rowIndex];
    if (row.fields.length != columnCount) {
      issues.add(
        CsvIssue(
          line: row.line,
          severity: 'error',
          message:
              'Row ${rowIndex + 1} has ${row.fields.length} columns; expected $columnCount.',
        ),
      );
    }
  }
  issues.sort((a, b) {
    final lineComparison = a.line.compareTo(b.line);
    if (lineComparison != 0) return lineComparison;
    final severityComparison = a.severity.compareTo(b.severity);
    if (severityComparison != 0) return severityComparison;
    return a.message.compareTo(b.message);
  });
  return CsvValidationResult(
    rowCount: rows.length,
    columnCount: columnCount,
    headers: List<String>.unmodifiable(headers),
    columnCounts: List<int>.unmodifiable(columnCounts),
    issues: List<CsvIssue>.unmodifiable(issues),
  );
}

class CsvValidatorScreen extends StatefulWidget {
  const CsvValidatorScreen({super.key});

  @override
  State<CsvValidatorScreen> createState() => _CsvValidatorScreenState();
}

class _CsvValidatorScreenState extends State<CsvValidatorScreen> {
  final _csvController = TextEditingController(
    text:
        'name,email,age\n'
        'Ada,ada@example.com,36\n'
        'Grace,grace@example.com,85\n',
  );
  final _delimiterController = TextEditingController(text: ',');

  @override
  void dispose() {
    _csvController.dispose();
    _delimiterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    CsvValidationResult? result;
    var error = '';
    final rawDelimiter = _delimiterController.text;
    final delimiter = rawDelimiter == r'\t' ? '\t' : rawDelimiter;
    try {
      result = validateCsv(_csvController.text, delimiter: delimiter);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSV Validator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Validate CSV structure, quoted and multiline fields, duplicate or '
            'empty headers, and inconsistent row column counts.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _delimiterController,
                  maxLength: 2,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Delimiter',
                    helperText: 'Use \\t for tab',
                    border: OutlineInputBorder(),
                    isDense: true,
                    counterText: '',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _csvController,
            minLines: 8,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'CSV input',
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
                  Text(
                    'Validation report',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (result != null) ...[
                    Text(
                      '${result.dataRowCount} data row(s), '
                      '${result.columnCount} column(s)',
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      result.hasErrors ? 'Invalid CSV' : 'Valid CSV',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    if (result.issues.isEmpty)
                      Text('No issues found.', style: theme.textTheme.bodySmall)
                    else
                      for (final issue in result.issues)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: SelectableText(
                            issue.reportLine,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              color: issue.severity == 'error'
                                  ? theme.colorScheme.error
                                  : null,
                            ),
                          ),
                        ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
