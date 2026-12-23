import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum _UnifiedOpType { equal, delete, insert }

class _UnifiedOp {
  const _UnifiedOp(this.type, this.text);

  final _UnifiedOpType type;
  final String text;
}

List<String> _splitUnifiedLines(String input) {
  if (input.isEmpty) return [];
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n');
  if (normalized.endsWith('\n')) lines.removeLast();
  return lines;
}

List<_UnifiedOp> _computeUnifiedOps(
  List<String> oldLines,
  List<String> newLines,
) {
  final oldCount = oldLines.length;
  final newCount = newLines.length;
  final width = newCount + 1;
  final dp = List<int>.filled((oldCount + 1) * width, 0);
  for (var i = oldCount - 1; i >= 0; i--) {
    for (var j = newCount - 1; j >= 0; j--) {
      final index = i * width + j;
      if (oldLines[i] == newLines[j]) {
        dp[index] = dp[(i + 1) * width + j + 1] + 1;
      } else {
        final down = dp[(i + 1) * width + j];
        final right = dp[i * width + j + 1];
        dp[index] = down >= right ? down : right;
      }
    }
  }
  final ops = <_UnifiedOp>[];
  var i = 0;
  var j = 0;
  while (i < oldCount && j < newCount) {
    if (oldLines[i] == newLines[j]) {
      ops.add(_UnifiedOp(_UnifiedOpType.equal, oldLines[i]));
      i++;
      j++;
    } else if (dp[(i + 1) * width + j] >= dp[i * width + j + 1]) {
      ops.add(_UnifiedOp(_UnifiedOpType.delete, oldLines[i]));
      i++;
    } else {
      ops.add(_UnifiedOp(_UnifiedOpType.insert, newLines[j]));
      j++;
    }
  }
  while (i < oldCount) {
    ops.add(_UnifiedOp(_UnifiedOpType.delete, oldLines[i]));
    i++;
  }
  while (j < newCount) {
    ops.add(_UnifiedOp(_UnifiedOpType.insert, newLines[j]));
    j++;
  }
  return ops;
}

String _formatUnifiedRange(int start, int count) =>
    count == 1 ? '$start' : '$start,$count';

/// Builds a standard unified diff between two text documents.
String generateUnifiedDiff(
  String oldText,
  String newText, {
  String oldLabel = 'a/file.txt',
  String newLabel = 'b/file.txt',
  int contextLines = 3,
}) {
  if (oldText.length > 300000 || newText.length > 300000) {
    throw ArgumentError('Each input must be 300,000 characters or fewer.');
  }
  if (contextLines < 0 || contextLines > 100) {
    throw ArgumentError('Context lines must be between 0 and 100.');
  }
  final oldName = oldLabel.trim();
  final newName = newLabel.trim();
  if (oldName.isEmpty || newName.isEmpty) {
    throw ArgumentError('File labels cannot be empty.');
  }
  if (oldName.contains('\n') ||
      oldName.contains('\r') ||
      newName.contains('\n') ||
      newName.contains('\r')) {
    throw ArgumentError('File labels must be single lines.');
  }
  final oldLines = _splitUnifiedLines(oldText);
  final newLines = _splitUnifiedLines(newText);
  if (oldLines.length > 2000 || newLines.length > 2000) {
    throw ArgumentError('Each input must contain 2,000 lines or fewer.');
  }
  final ops = _computeUnifiedOps(oldLines, newLines);
  final changeIndices = <int>[
    for (var index = 0; index < ops.length; index++)
      if (ops[index].type != _UnifiedOpType.equal) index,
  ];
  if (changeIndices.isEmpty) return '';
  final ranges = <List<int>>[];
  for (final index in changeIndices) {
    final start = math.max(0, index - contextLines);
    final end = math.min(ops.length - 1, index + contextLines);
    if (ranges.isNotEmpty && start <= ranges.last[1] + 1) {
      ranges.last[1] = math.max(ranges.last[1], end);
    } else {
      ranges.add([start, end]);
    }
  }
  final oldBefore = List<int>.filled(ops.length + 1, 0);
  final newBefore = List<int>.filled(ops.length + 1, 0);
  for (var index = 0; index < ops.length; index++) {
    final op = ops[index];
    oldBefore[index + 1] =
        oldBefore[index] +
        (op.type == _UnifiedOpType.equal || op.type == _UnifiedOpType.delete
            ? 1
            : 0);
    newBefore[index + 1] =
        newBefore[index] +
        (op.type == _UnifiedOpType.equal || op.type == _UnifiedOpType.insert
            ? 1
            : 0);
  }
  final output = <String>['--- $oldName', '+++ $newName'];
  for (final range in ranges) {
    final start = range[0];
    final end = range[1];
    final oldCount = oldBefore[end + 1] - oldBefore[start];
    final newCount = newBefore[end + 1] - newBefore[start];
    final oldStart = oldCount == 0 ? oldBefore[start] : oldBefore[start] + 1;
    final newStart = newCount == 0 ? newBefore[start] : newBefore[start] + 1;
    output.add(
      '@@ -${_formatUnifiedRange(oldStart, oldCount)} '
      '+${_formatUnifiedRange(newStart, newCount)} @@',
    );
    for (var index = start; index <= end; index++) {
      final op = ops[index];
      final prefix = op.type == _UnifiedOpType.equal
          ? ' '
          : op.type == _UnifiedOpType.delete
          ? '-'
          : '+';
      output.add('$prefix${op.text}');
    }
  }
  return '${output.join('\n')}\n';
}

class UnifiedDiffScreen extends StatefulWidget {
  const UnifiedDiffScreen({super.key});

  @override
  State<UnifiedDiffScreen> createState() => _UnifiedDiffScreenState();
}

class _UnifiedDiffScreenState extends State<UnifiedDiffScreen> {
  final _oldController = TextEditingController(
    text: 'line one\nline two\nline three',
  );
  final _newController = TextEditingController(
    text: 'line one\nline two changed\nline three\nline four',
  );
  final _oldLabelController = TextEditingController(text: 'a/example.txt');
  final _newLabelController = TextEditingController(text: 'b/example.txt');
  final _contextController = TextEditingController(text: '3');

  @override
  void dispose() {
    _oldController.dispose();
    _newController.dispose();
    _oldLabelController.dispose();
    _newLabelController.dispose();
    _contextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      final context = int.tryParse(_contextController.text.trim());
      if (context == null) {
        throw const FormatException('Context lines must be a whole number.');
      }
      output = generateUnifiedDiff(
        _oldController.text,
        _newController.text,
        oldLabel: _oldLabelController.text,
        newLabel: _newLabelController.text,
        contextLines: context,
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final added = output
        .split('\n')
        .where((line) => line.startsWith('+') && !line.startsWith('+++'))
        .length;
    final removed = output
        .split('\n')
        .where((line) => line.startsWith('-') && !line.startsWith('---'))
        .length;
    final hunkCount = output
        .split('\n')
        .where((line) => line.startsWith('@@'))
        .length;
    return Scaffold(
      appBar: AppBar(title: const Text('Unified Diff Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compare two texts line by line and produce a standard unified diff '
            'with hunk headers and configurable context lines.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _oldLabelController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Old label',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _newLabelController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'New label',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _oldController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Old text',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _newController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'New text',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _contextController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Context lines',
              helperText: '0–100 lines around each change.',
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
                          'Unified diff',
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
                    maxLines: 24,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(info: ['$hunkCount hunk(s)', '+$added', '-$removed']),
        ],
      ),
    );
  }
}
