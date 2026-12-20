import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum MarkdownLintSeverity { error, warning }

class MarkdownLintIssue {
  const MarkdownLintIssue({
    required this.line,
    required this.rule,
    required this.message,
    required this.severity,
  });

  final int line;
  final String rule;
  final String message;
  final MarkdownLintSeverity severity;
}

final _fencePattern = RegExp(r'^ {0,3}(`{3,}|~{3,})(.*)$');
final _headingPattern = RegExp(r'^( {0,3})(#{1,6})(?:[ \t]+(.*))?$');
final _missingHeadingSpacePattern = RegExp(r'^ {0,3}#{1,6}[^#\s]');

/// Lints Markdown text for common formatting and structure problems.
List<MarkdownLintIssue> lintMarkdown(
  String markdown, {
  int maxLineLength = 120,
}) {
  if (maxLineLength < 1) {
    throw ArgumentError('Max line length must be at least 1.');
  }
  final normalized = markdown.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return const [];
  final endsWithNewline = normalized.endsWith('\n');
  final lines = normalized.split('\n');
  if (endsWithNewline) lines.removeLast();

  var lintStart = 0;
  if (lines.isNotEmpty && lines.first.trim() == '---') {
    for (var index = 1; index < lines.length; index++) {
      if (lines[index].trim() == '---') {
        lintStart = index + 1;
        break;
      }
    }
  }

  final issues = <MarkdownLintIssue>[];
  var blankRun = 0;
  var previousHeadingLevel = 0;
  var inCodeFence = false;
  var fenceChar = '';
  var fenceLength = 0;
  var fenceStart = 0;

  void addIssue(
    int line,
    String rule,
    String message, {
    MarkdownLintSeverity severity = MarkdownLintSeverity.warning,
  }) {
    issues.add(
      MarkdownLintIssue(
        line: line,
        rule: rule,
        message: message,
        severity: severity,
      ),
    );
  }

  for (var index = lintStart; index < lines.length; index++) {
    final line = lines[index];
    final lineNumber = index + 1;
    final trimmed = line.trim();
    final fenceMatch = _fencePattern.firstMatch(line);
    final marker = fenceMatch?.group(1) ?? '';
    final fenceRest = fenceMatch?.group(2)?.trim() ?? '';
    final isClosingFence =
        inCodeFence &&
        fenceMatch != null &&
        marker.isNotEmpty &&
        marker[0] == fenceChar &&
        marker.length >= fenceLength &&
        fenceRest.isEmpty;

    if (trimmed.isNotEmpty) {
      if (line.contains('\t')) {
        addIssue(lineNumber, 'no-tabs', 'Use spaces instead of tabs.');
      }
      if (line != line.trimRight()) {
        final trailing = line.substring(line.trimRight().length);
        if (trailing != '  ') {
          addIssue(
            lineNumber,
            'trailing-whitespace',
            'Remove trailing whitespace.',
          );
        }
      }
      final length = line.runes.length;
      if (length > maxLineLength) {
        addIssue(
          lineNumber,
          'line-length',
          'Line exceeds $maxLineLength characters ($length).',
        );
      }
    }

    if (inCodeFence) {
      if (isClosingFence) {
        if (index + 1 < lines.length && lines[index + 1].trim().isNotEmpty) {
          addIssue(
            lineNumber,
            'fenced-code-blank-lines',
            'Fenced code blocks should be surrounded by blank lines.',
          );
        }
        inCodeFence = false;
      }
      continue;
    }

    if (fenceMatch != null) {
      inCodeFence = true;
      fenceChar = marker[0];
      fenceLength = marker.length;
      fenceStart = lineNumber;
      if (fenceRest.isEmpty) {
        addIssue(
          lineNumber,
          'fenced-code-language',
          'Fenced code block should specify a language.',
        );
      }
      if (index > 0 && lines[index - 1].trim().isNotEmpty) {
        addIssue(
          lineNumber,
          'fenced-code-blank-lines',
          'Fenced code blocks should be surrounded by blank lines.',
        );
      }
      blankRun = 0;
      continue;
    }

    if (trimmed.isEmpty) {
      blankRun++;
      if (blankRun == 2) {
        addIssue(
          lineNumber,
          'no-multiple-blanks',
          'Multiple consecutive blank lines.',
        );
      }
      continue;
    }
    blankRun = 0;

    if (_missingHeadingSpacePattern.hasMatch(line)) {
      addIssue(
        lineNumber,
        'heading-missing-space',
        'Add a space after the heading marker.',
      );
      continue;
    }

    final headingMatch = _headingPattern.firstMatch(line);
    if (headingMatch != null) {
      final indent = headingMatch.group(1)!.length;
      final level = headingMatch.group(2)!.length;
      if (indent > 0) {
        addIssue(
          lineNumber,
          'heading-indentation',
          'Headings should start at the beginning of the line.',
        );
      }
      if (previousHeadingLevel > 0 && level > previousHeadingLevel + 1) {
        addIssue(
          lineNumber,
          'heading-increment',
          'Heading level jumps from H$previousHeadingLevel to H$level.',
        );
      }
      previousHeadingLevel = level;
      final missingBefore = index > 0 && lines[index - 1].trim().isNotEmpty;
      final missingAfter =
          index + 1 < lines.length && lines[index + 1].trim().isNotEmpty;
      if (missingBefore || missingAfter) {
        addIssue(
          lineNumber,
          'heading-blank-lines',
          'Headings should be surrounded by blank lines.',
        );
      }
    }
  }

  if (inCodeFence) {
    addIssue(
      fenceStart,
      'fenced-code-unclosed',
      'Unclosed fenced code block.',
      severity: MarkdownLintSeverity.error,
    );
  }

  if (!endsWithNewline) {
    addIssue(
      lines.isEmpty ? 1 : lines.length,
      'eof-newline',
      'File should end with a single newline.',
    );
  } else if (normalized.endsWith('\n\n')) {
    addIssue(
      lines.isEmpty ? 1 : lines.length,
      'eof-newline',
      'File should end with a single newline.',
    );
  }
  return issues;
}

/// Formats lint results as a human-readable report.
String formatMarkdownLintReport(List<MarkdownLintIssue> issues) {
  if (issues.isEmpty) return 'No Markdown issues found.';
  final errors = issues
      .where((issue) => issue.severity == MarkdownLintSeverity.error)
      .length;
  final warnings = issues.length - errors;
  final sorted = [...issues]..sort((a, b) => a.line.compareTo(b.line));
  final buffer = StringBuffer()
    ..writeln(
      '${issues.length} issue(s): $errors error(s), $warnings warning(s)',
    )
    ..writeln();
  for (final issue in sorted) {
    buffer.writeln(
      '${issue.severity.name.toUpperCase()} line ${issue.line} [${issue.rule}]: ${issue.message}',
    );
  }
  return buffer.toString().trimRight();
}

class MarkdownLintScreen extends StatefulWidget {
  const MarkdownLintScreen({super.key});

  @override
  State<MarkdownLintScreen> createState() => _MarkdownLintScreenState();
}

class _MarkdownLintScreenState extends State<MarkdownLintScreen> {
  final _maxLengthController = TextEditingController(text: '120');
  String _input = '';
  List<MarkdownLintIssue> _issues = const [];
  bool _hasInput = false;

  @override
  void dispose() {
    _maxLengthController.dispose();
    super.dispose();
  }

  void _lint() {
    if (_input.trim().isEmpty) {
      setState(() {
        _issues = const [];
        _hasInput = false;
      });
      return;
    }
    final maxLength = int.tryParse(_maxLengthController.text.trim()) ?? 120;
    final issues = lintMarkdown(
      _input,
      maxLineLength: maxLength < 1 ? 120 : maxLength,
    );
    setState(() {
      _issues = issues;
      _hasInput = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final report = _hasInput ? formatMarkdownLintReport(_issues) : '';
    final errorCount = _issues
        .where((issue) => issue.severity == MarkdownLintSeverity.error)
        .length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Markdown Lint'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Copy report'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: 170,
                child: TextField(
                  controller: _maxLengthController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _lint(),
                  decoration: const InputDecoration(
                    labelText: 'Max line length',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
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
                        'Markdown input',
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
                          _lint();
                        },
                        hint: '# Title\n\n## Section\n\nSome text.',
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
                        'Lint report',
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
                        initialValue: report,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Markdown lint issues will appear here',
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
              if (!_hasInput) 'Waiting for Markdown',
              if (_hasInput && _issues.isEmpty) 'Clean',
              if (_issues.isNotEmpty) '${_issues.length} issue(s)',
              if (_issues.isNotEmpty) '$errorCount error(s)',
              if (_issues.isNotEmpty)
                '${_issues.length - errorCount} warning(s)',
            ],
          ),
        ],
      ),
    );
  }
}
