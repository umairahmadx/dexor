import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class DiffApplyResult {
  const DiffApplyResult({
    required this.output,
    required this.hunksApplied,
    required this.linesAdded,
    required this.linesRemoved,
  });

  final String output;
  final int hunksApplied;
  final int linesAdded;
  final int linesRemoved;
}

class _DiffHunkLine {
  const _DiffHunkLine({required this.prefix, required this.text});

  final String prefix;
  final String text;
}

class _DiffHunk {
  _DiffHunk({
    required this.oldStart,
    required this.oldCount,
    required this.newStart,
    required this.newCount,
  });

  final int oldStart;
  final int oldCount;
  final int newStart;
  final int newCount;
  final List<_DiffHunkLine> lines = [];
  bool oldNoNewline = false;
  bool newNoNewline = false;
}

List<_DiffHunk> _parseUnifiedDiff(String diff) {
  final normalized = diff
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final diffLines = normalized.split('\n');
  final headerPattern = RegExp(r'^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@');
  final hunks = <_DiffHunk>[];
  var index = 0;
  while (index < diffLines.length) {
    final headerMatch = headerPattern.firstMatch(diffLines[index].trimRight());
    if (headerMatch == null) {
      index++;
      continue;
    }
    final oldStart = int.parse(headerMatch.group(1)!);
    final oldCount = headerMatch.group(2) == null
        ? 1
        : int.parse(headerMatch.group(2)!);
    final newStart = int.parse(headerMatch.group(3)!);
    final newCount = headerMatch.group(4) == null
        ? 1
        : int.parse(headerMatch.group(4)!);
    final hunk = _DiffHunk(
      oldStart: oldStart,
      oldCount: oldCount,
      newStart: newStart,
      newCount: newCount,
    );
    index++;
    var oldConsumed = 0;
    var newConsumed = 0;
    String? lastPrefix;
    while (oldConsumed < oldCount || newConsumed < newCount) {
      if (index >= diffLines.length) {
        throw const FormatException(
          'Unexpected end of diff while reading a hunk.',
        );
      }
      final raw = diffLines[index++];
      if (raw.startsWith('\\')) {
        if (lastPrefix == null) {
          throw const FormatException(
            'No-newline marker appears before any hunk line.',
          );
        }
        if (lastPrefix == '-' || lastPrefix == ' ') {
          hunk.oldNoNewline = true;
        }
        if (lastPrefix == '+' || lastPrefix == ' ') {
          hunk.newNoNewline = true;
        }
        continue;
      }
      if (raw.isEmpty) {
        throw const FormatException(
          'Hunk line is missing a diff prefix (space, +, or -).',
        );
      }
      final prefix = raw[0];
      if (prefix != ' ' && prefix != '+' && prefix != '-') {
        throw FormatException('Invalid diff line prefix "$prefix".');
      }
      hunk.lines.add(_DiffHunkLine(prefix: prefix, text: raw.substring(1)));
      lastPrefix = prefix;
      if (prefix == ' ') {
        oldConsumed++;
        newConsumed++;
      } else if (prefix == '-') {
        oldConsumed++;
      } else {
        newConsumed++;
      }
      if (oldConsumed > oldCount || newConsumed > newCount) {
        throw const FormatException('Hunk contains more lines than declared.');
      }
    }
    while (index < diffLines.length && diffLines[index].startsWith('\\')) {
      if (lastPrefix == null) {
        throw const FormatException(
          'No-newline marker appears before any hunk line.',
        );
      }
      if (lastPrefix == '-' || lastPrefix == ' ') hunk.oldNoNewline = true;
      if (lastPrefix == '+' || lastPrefix == ' ') hunk.newNoNewline = true;
      index++;
    }
    hunks.add(hunk);
  }
  return hunks;
}

/// Applies a unified diff to text and returns the patched output.
DiffApplyResult applyUnifiedDiff(String original, String diff) {
  if (original.length > 1000000) {
    throw ArgumentError('Original text must be at most 1000000 characters.');
  }
  if (diff.length > 1000000) {
    throw ArgumentError('Diff must be at most 1000000 characters.');
  }
  final normalizedOriginal = original
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (diff.trim().isEmpty) {
    return DiffApplyResult(
      output: normalizedOriginal,
      hunksApplied: 0,
      linesAdded: 0,
      linesRemoved: 0,
    );
  }
  final hunks = _parseUnifiedDiff(diff);
  if (hunks.isEmpty) {
    throw const FormatException('No unified diff hunks found.');
  }
  final originalLines = <String>[];
  if (normalizedOriginal.isNotEmpty) {
    final parts = normalizedOriginal.split('\n');
    if (normalizedOriginal.endsWith('\n')) parts.removeLast();
    originalLines.addAll(parts);
  }
  var oldIndex = 0;
  var added = 0;
  var removed = 0;
  final outputLines = <String>[];
  var finalEndsWithNewline =
      normalizedOriginal.isNotEmpty && normalizedOriginal.endsWith('\n');
  for (final hunk in hunks) {
    final hunkStart = hunk.oldCount == 0 ? hunk.oldStart : hunk.oldStart - 1;
    if (hunkStart < oldIndex) {
      throw const FormatException('Diff hunks overlap or are out of order.');
    }
    if (hunkStart > originalLines.length) {
      throw FormatException(
        'Hunk starts beyond the end of the original text (line ${hunk.oldStart}).',
      );
    }
    outputLines.addAll(originalLines.sublist(oldIndex, hunkStart));
    oldIndex = hunkStart;
    var hunkOld = 0;
    var hunkNew = 0;
    for (final line in hunk.lines) {
      if (line.prefix == ' ') {
        if (oldIndex >= originalLines.length ||
            originalLines[oldIndex] != line.text) {
          throw FormatException(
            'Context mismatch at original line ${oldIndex + 1}.',
          );
        }
        outputLines.add(line.text);
        oldIndex++;
        hunkOld++;
        hunkNew++;
      } else if (line.prefix == '-') {
        if (oldIndex >= originalLines.length ||
            originalLines[oldIndex] != line.text) {
          throw FormatException(
            'Removal mismatch at original line ${oldIndex + 1}.',
          );
        }
        oldIndex++;
        hunkOld++;
        removed++;
      } else {
        outputLines.add(line.text);
        hunkNew++;
        added++;
      }
    }
    if (hunkOld != hunk.oldCount) {
      throw const FormatException('Hunk old line count mismatch.');
    }
    if (hunkNew != hunk.newCount) {
      throw const FormatException('Hunk new line count mismatch.');
    }
    if (oldIndex == originalLines.length) {
      if (hunkNew > 0) {
        finalEndsWithNewline = !hunk.newNoNewline;
      } else if (outputLines.isNotEmpty) {
        finalEndsWithNewline = true;
      } else {
        finalEndsWithNewline = false;
      }
    }
  }
  outputLines.addAll(originalLines.sublist(oldIndex));
  final body = outputLines.join('\n');
  final output = body.isEmpty
      ? ''
      : finalEndsWithNewline
      ? '$body\n'
      : body;
  return DiffApplyResult(
    output: output,
    hunksApplied: hunks.length,
    linesAdded: added,
    linesRemoved: removed,
  );
}

class UnifiedDiffApplierScreen extends StatefulWidget {
  const UnifiedDiffApplierScreen({super.key});

  @override
  State<UnifiedDiffApplierScreen> createState() =>
      _UnifiedDiffApplierScreenState();
}

class _UnifiedDiffApplierScreenState extends State<UnifiedDiffApplierScreen> {
  final _originalController = TextEditingController(
    text: 'alpha\nbeta\ngamma\n',
  );
  final _diffController = TextEditingController(
    text:
        '--- a/file.txt\n'
        '+++ b/file.txt\n'
        '@@ -1,3 +1,3 @@\n'
        ' alpha\n'
        '-beta\n'
        '+BETA\n'
        ' gamma\n',
  );

  @override
  void dispose() {
    _originalController.dispose();
    _diffController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var summary = '';
    var error = '';
    try {
      final result = applyUnifiedDiff(
        _originalController.text,
        _diffController.text,
      );
      output = result.output;
      summary =
          '${result.hunksApplied} hunk(s) applied | '
          '+${result.linesAdded} | -${result.linesRemoved}';
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Unified Diff Applier')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Apply a unified diff patch to original text and inspect the '
            'patched result, with context and hunk validation.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _originalController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Original text',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _diffController,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Unified diff',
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
                          'Patched text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (summary.isNotEmpty) ...[
                    Text(summary, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 8),
                  ],
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 5,
                    maxLines: 14,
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
