import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class LineLengthViolation {
  const LineLengthViolation({
    required this.lineNumber,
    required this.length,
    required this.text,
  });

  final int lineNumber;
  final int length;
  final String text;

  String get reportLine => '$lineNumber ($length chars): $text';
}

class LineLengthResult {
  const LineLengthResult({
    required this.totalLines,
    required this.checkedLines,
    required this.limit,
    required this.longestLength,
    required this.longestLineNumber,
    required this.averageLength,
    required this.violations,
  });

  final int totalLines;
  final int checkedLines;
  final int limit;
  final int longestLength;
  final int longestLineNumber;
  final double averageLength;
  final List<LineLengthViolation> violations;

  int get tooLongCount => violations.length;
}

int visualLineLength(String line, {int tabWidth = 4}) {
  if (tabWidth < 1 || tabWidth > 16) {
    throw ArgumentError('Tab width must be between 1 and 16.');
  }
  var column = 0;
  for (final rune in line.runes) {
    if (rune == 9) {
      column += tabWidth - (column % tabWidth);
    } else {
      column++;
    }
  }
  return column;
}

LineLengthResult checkLineLengths(
  String input, {
  int maxLength = 80,
  int tabWidth = 4,
  bool ignoreBlankLines = true,
}) {
  if (input.length > 500000) {
    throw ArgumentError('Input must be 500,000 characters or fewer.');
  }
  if (maxLength < 1 || maxLength > 1000) {
    throw ArgumentError('Max line length must be between 1 and 1000.');
  }
  if (tabWidth < 1 || tabWidth > 16) {
    throw ArgumentError('Tab width must be between 1 and 16.');
  }
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.isEmpty ? <String>[] : normalized.split('\n');
  if (normalized.endsWith('\n') && lines.isNotEmpty) lines.removeLast();
  var checkedLines = 0;
  var totalLength = 0;
  var longestLength = 0;
  var longestLineNumber = 0;
  final violations = <LineLengthViolation>[];
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index];
    if (ignoreBlankLines && line.trim().isEmpty) continue;
    checkedLines++;
    final length = visualLineLength(line, tabWidth: tabWidth);
    totalLength += length;
    if (length > longestLength) {
      longestLength = length;
      longestLineNumber = index + 1;
    }
    if (length > maxLength) {
      violations.add(
        LineLengthViolation(lineNumber: index + 1, length: length, text: line),
      );
    }
  }
  return LineLengthResult(
    totalLines: lines.length,
    checkedLines: checkedLines,
    limit: maxLength,
    longestLength: longestLength,
    longestLineNumber: longestLength > 0 ? longestLineNumber : 0,
    averageLength: checkedLines == 0 ? 0 : totalLength / checkedLines,
    violations: List<LineLengthViolation>.unmodifiable(violations),
  );
}

class LineLengthScreen extends StatefulWidget {
  const LineLengthScreen({super.key});

  @override
  State<LineLengthScreen> createState() => _LineLengthScreenState();
}

class _LineLengthScreenState extends State<LineLengthScreen> {
  final _inputController = TextEditingController(
    text:
        'This line is short.\n'
        'This line is intentionally much longer than the configured limit so the checker reports it with its original line number.\n'
        'Another short line.',
  );
  final _limitController = TextEditingController(text: '80');
  final _tabWidthController = TextEditingController(text: '4');
  bool _ignoreBlankLines = true;

  @override
  void dispose() {
    _inputController.dispose();
    _limitController.dispose();
    _tabWidthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var result = const LineLengthResult(
      totalLines: 0,
      checkedLines: 0,
      limit: 80,
      longestLength: 0,
      longestLineNumber: 0,
      averageLength: 0,
      violations: [],
    );
    var error = '';
    try {
      final limit = int.tryParse(_limitController.text.trim());
      final tabWidth = int.tryParse(_tabWidthController.text.trim());
      if (limit == null) {
        throw const FormatException('Max line length must be a whole number.');
      }
      if (tabWidth == null) {
        throw const FormatException('Tab width must be a whole number.');
      }
      result = checkLineLengths(
        _inputController.text,
        maxLength: limit,
        tabWidth: tabWidth,
        ignoreBlankLines: _ignoreBlankLines,
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final report = result.violations
        .map((violation) => violation.reportLine)
        .join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Line Length Checker')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Find lines that exceed a maximum visual width, accounting for '
            'tab stops, with line numbers and length statistics.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Text input',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _limitController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Max line length',
                    helperText: '1–1000 characters.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _tabWidthController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Tab width',
                    helperText: '1–16 columns.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ignore blank lines'),
            subtitle: const Text('Skip whitespace-only lines from statistics.'),
            value: _ignoreBlankLines,
            onChanged: (value) => setState(() => _ignoreBlankLines = value),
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
                          'Long lines',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (result.violations.isEmpty)
                    Text(
                      error.isEmpty
                          ? 'No lines exceed the ${result.limit}-character limit.'
                          : 'Fix the input error to check line lengths.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final violation in result.violations)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          'Line ${violation.lineNumber} · '
                          '${violation.length} chars\n${violation.text}',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${result.totalLines} line(s)',
              '${result.checkedLines} checked',
              '${result.tooLongCount} too long',
              'max ${result.longestLength}',
            ],
          ),
        ],
      ),
    );
  }
}
