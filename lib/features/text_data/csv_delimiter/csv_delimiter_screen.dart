import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const Map<String, String> csvDelimiterLabels = {
  ',': 'Comma (,)',
  '\t': 'Tab',
  ';': 'Semicolon (;)',
  '|': 'Pipe (|)',
};

String _validateDelimiter(String value, String label) {
  if (value.length != 1 || value == '"' || value == '\r' || value == '\n') {
    throw ArgumentError(
      '$label must be a single character other than a quote or newline.',
    );
  }
  return value;
}

/// Detects the most likely delimiter from the first logical CSV row.
String detectCsvDelimiter(String input) {
  var source = input;
  if (source.startsWith('\uFEFF')) source = source.substring(1);
  final counts = <String, int>{
    for (final key in csvDelimiterLabels.keys) key: 0,
  };
  var inQuotes = false;
  for (var index = 0; index < source.length; index++) {
    final char = source[index];
    if (char == '"') {
      if (inQuotes && index + 1 < source.length && source[index + 1] == '"') {
        index++;
      } else {
        inQuotes = !inQuotes;
      }
      continue;
    }
    if (!inQuotes && (char == '\r' || char == '\n')) break;
    if (!inQuotes && counts.containsKey(char)) {
      counts[char] = counts[char]! + 1;
    }
  }
  var best = ',';
  var bestCount = 0;
  for (final entry in counts.entries) {
    if (entry.value > bestCount) {
      best = entry.key;
      bestCount = entry.value;
    }
  }
  return best;
}

/// Parses delimited text with RFC 4180-style quoting and multiline fields.
List<List<String>> parseCsvDelimitedText(
  String input, {
  required String delimiter,
}) {
  final separator = _validateDelimiter(delimiter, 'Input delimiter');
  var source = input;
  if (source.startsWith('\uFEFF')) source = source.substring(1);
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  var atFieldStart = true;
  var justClosedQuote = false;
  var rowHasContent = false;
  var index = 0;
  while (index < source.length) {
    final char = source[index];
    if (inQuotes) {
      if (char == '"') {
        if (index + 1 < source.length && source[index + 1] == '"') {
          field.write('"');
          index += 2;
          continue;
        }
        inQuotes = false;
        justClosedQuote = true;
        index++;
        continue;
      }
      field.write(char);
      rowHasContent = true;
      index++;
      continue;
    }
    if (justClosedQuote) {
      if (char == separator || char == '\r' || char == '\n') {
        justClosedQuote = false;
      } else {
        throw const FormatException(
          'Unexpected character after closing quote.',
        );
      }
    }
    if (char == '"' && atFieldStart) {
      inQuotes = true;
      atFieldStart = false;
      rowHasContent = true;
      index++;
      continue;
    }
    if (char == separator) {
      row.add(field.toString());
      field.clear();
      atFieldStart = true;
      rowHasContent = true;
      justClosedQuote = false;
      index++;
      continue;
    }
    if (char == '\r' || char == '\n') {
      if (char == '\r' &&
          index + 1 < source.length &&
          source[index + 1] == '\n') {
        index += 2;
      } else {
        index++;
      }
      if (rowHasContent || row.isNotEmpty || field.isNotEmpty) {
        row.add(field.toString());
        rows.add(row);
        row = <String>[];
      }
      field.clear();
      atFieldStart = true;
      rowHasContent = false;
      justClosedQuote = false;
      continue;
    }
    field.write(char);
    atFieldStart = false;
    rowHasContent = true;
    index++;
  }
  if (inQuotes) {
    throw const FormatException('Unterminated quoted field.');
  }
  if (rowHasContent || row.isNotEmpty || field.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

String _encodeCsvField(
  String value, {
  required String delimiter,
  required bool quoteAll,
}) {
  final needsQuote =
      quoteAll ||
      value.contains(delimiter) ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r');
  if (!needsQuote) return value;
  return '"${value.replaceAll('"', '""')}"';
}

/// Encodes rows back into delimited text.
String encodeCsvDelimitedRows(
  List<List<String>> rows, {
  String delimiter = ',',
  bool quoteAll = false,
  String lineEnding = '\n',
}) {
  final separator = _validateDelimiter(delimiter, 'Output delimiter');
  if (lineEnding != '\n' && lineEnding != '\r\n') {
    throw ArgumentError('Line ending must be "\\n" or "\\r\\n".');
  }
  return rows
      .map(
        (row) => row
            .map(
              (field) => _encodeCsvField(
                field,
                delimiter: separator,
                quoteAll: quoteAll,
              ),
            )
            .join(separator),
      )
      .join(lineEnding);
}

/// Converts delimited text from one delimiter to another.
String convertCsvDelimiter(
  String input, {
  String fromDelimiter = 'auto',
  String toDelimiter = ',',
  bool quoteAll = false,
  String? lineEnding,
}) {
  if (input.length > 500000) {
    throw ArgumentError('Delimited input must be at most 500000 characters.');
  }
  final hadBom = input.startsWith('\uFEFF');
  final body = hadBom ? input.substring(1) : input;
  final from = fromDelimiter == 'auto'
      ? detectCsvDelimiter(body)
      : _validateDelimiter(fromDelimiter, 'Input delimiter');
  final to = _validateDelimiter(toDelimiter, 'Output delimiter');
  final rows = parseCsvDelimitedText(body, delimiter: from);
  final ending = lineEnding ?? (body.contains('\r\n') ? '\r\n' : '\n');
  var output = encodeCsvDelimitedRows(
    rows,
    delimiter: to,
    quoteAll: quoteAll,
    lineEnding: ending,
  );
  final hadTrailingNewline = body.endsWith('\n') || body.endsWith('\r');
  if (rows.isNotEmpty && hadTrailingNewline) {
    output = '$output$ending';
  }
  return hadBom ? '\uFEFF$output' : output;
}

const String _defaultDelimitedInput =
    'name,city,note\n'
    'Ada,London,"Hello, world"\n'
    'Bob,Paris,"Says ""hi"""\n';

class CsvDelimiterConverterScreen extends StatefulWidget {
  const CsvDelimiterConverterScreen({super.key});

  @override
  State<CsvDelimiterConverterScreen> createState() =>
      _CsvDelimiterConverterScreenState();
}

class _CsvDelimiterConverterScreenState
    extends State<CsvDelimiterConverterScreen> {
  final _controller = TextEditingController(text: _defaultDelimitedInput);
  String _from = 'auto';
  String _to = '\t';
  bool _quoteAll = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        output = convertCsvDelimiter(
          _controller.text,
          fromDelimiter: _from,
          toDelimiter: _to,
          quoteAll: _quoteAll,
        );
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSV Delimiter Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert CSV-style text between comma, tab, semicolon, and pipe '
            'delimiters while preserving quoted and multiline fields.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _from,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Input delimiter',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: 'auto', child: Text('Auto detect')),
              for (final entry in csvDelimiterLabels.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (value) => setState(() => _from = value ?? 'auto'),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _to,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Output delimiter',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final entry in csvDelimiterLabels.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (value) => setState(() => _to = value ?? ','),
          ),
          const SizedBox(height: 8),
          FilterChip(
            label: const Text('Quote all fields'),
            selected: _quoteAll,
            onSelected: (value) => setState(() => _quoteAll = value),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 7,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Delimited text input',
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
                          'Converted output',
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
                    minLines: 6,
                    maxLines: 14,
                    hint: 'Converted delimited text will appear here',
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
