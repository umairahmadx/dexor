import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum GitConflictStrategy { ours, theirs, both, bothReversed }

String gitConflictStrategyLabel(GitConflictStrategy strategy) {
  return switch (strategy) {
    GitConflictStrategy.ours => 'Ours (HEAD)',
    GitConflictStrategy.theirs => 'Theirs (incoming)',
    GitConflictStrategy.both => 'Both (ours then theirs)',
    GitConflictStrategy.bothReversed => 'Both (theirs then ours)',
  };
}

class GitConflict {
  const GitConflict({
    required this.index,
    required this.startLine,
    required this.oursLabel,
    required this.baseLabel,
    required this.theirsLabel,
    required this.oursLines,
    required this.baseLines,
    required this.theirsLines,
  });

  final int index;
  final int startLine;
  final String oursLabel;
  final String? baseLabel;
  final String theirsLabel;
  final List<String> oursLines;
  final List<String> baseLines;
  final List<String> theirsLines;

  List<String> resolve(GitConflictStrategy strategy) {
    return switch (strategy) {
      GitConflictStrategy.ours => oursLines,
      GitConflictStrategy.theirs => theirsLines,
      GitConflictStrategy.both => [...oursLines, ...theirsLines],
      GitConflictStrategy.bothReversed => [...theirsLines, ...oursLines],
    };
  }
}

class GitConflictResult {
  const GitConflictResult({required this.output, required this.conflicts});

  final String output;
  final List<GitConflict> conflicts;

  int get conflictCount => conflicts.length;
}

bool _isSeparator(String line) => line.trimRight() == '=======';

/// Resolves Git conflict markers in [input] using [strategy].
GitConflictResult resolveGitConflicts(
  String input, {
  GitConflictStrategy strategy = GitConflictStrategy.ours,
}) {
  if (input.length > 500000) {
    throw ArgumentError('Conflict input must be at most 500000 characters.');
  }
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n');
  final output = <String>[];
  final conflicts = <GitConflict>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (!line.startsWith('<<<<<<<')) {
      output.add(line);
      index++;
      continue;
    }
    final startLine = index + 1;
    final oursLabel = line.length > 7 ? line.substring(7).trim() : '';
    index++;
    final oursLines = <String>[];
    while (index < lines.length &&
        !_isSeparator(lines[index]) &&
        !lines[index].startsWith('|||||||') &&
        !lines[index].startsWith('>>>>>>>')) {
      oursLines.add(lines[index]);
      index++;
    }
    if (index >= lines.length) {
      throw FormatException(
        'Unterminated conflict at line $startLine: missing ======= separator.',
      );
    }
    final baseLines = <String>[];
    String? baseLabel;
    if (lines[index].startsWith('|||||||')) {
      baseLabel = lines[index].length > 7
          ? lines[index].substring(7).trim()
          : '';
      index++;
      while (index < lines.length && !_isSeparator(lines[index])) {
        if (lines[index].startsWith('<<<<<<<') ||
            lines[index].startsWith('>>>>>>>') ||
            lines[index].startsWith('|||||||')) {
          throw FormatException('Malformed diff3 conflict at line $startLine.');
        }
        baseLines.add(lines[index]);
        index++;
      }
      if (index >= lines.length) {
        throw FormatException(
          'Unterminated conflict at line $startLine: missing ======= separator.',
        );
      }
    }
    if (!_isSeparator(lines[index])) {
      throw FormatException(
        'Malformed conflict at line $startLine: expected ======= separator.',
      );
    }
    index++;
    final theirsLines = <String>[];
    while (index < lines.length && !lines[index].startsWith('>>>>>>>')) {
      theirsLines.add(lines[index]);
      index++;
    }
    if (index >= lines.length) {
      throw FormatException(
        'Unterminated conflict at line $startLine: missing >>>>>>> marker.',
      );
    }
    final endLine = lines[index];
    final theirsLabel = endLine.length > 7 ? endLine.substring(7).trim() : '';
    index++;
    final conflict = GitConflict(
      index: conflicts.length + 1,
      startLine: startLine,
      oursLabel: oursLabel,
      baseLabel: baseLabel,
      theirsLabel: theirsLabel,
      oursLines: oursLines,
      baseLines: baseLines,
      theirsLines: theirsLines,
    );
    conflicts.add(conflict);
    output.addAll(conflict.resolve(strategy));
  }
  return GitConflictResult(output: output.join('\n'), conflicts: conflicts);
}

const String _defaultConflictText =
    '<<<<<<< HEAD\n'
    'final color = \'blue\';\n'
    '=======\n'
    'final color = \'green\';\n'
    '>>>>>>> feature/theme\n';

class GitConflictResolverScreen extends StatefulWidget {
  const GitConflictResolverScreen({super.key});

  @override
  State<GitConflictResolverScreen> createState() =>
      _GitConflictResolverScreenState();
}

class _GitConflictResolverScreenState extends State<GitConflictResolverScreen> {
  final _controller = TextEditingController(text: _defaultConflictText);
  GitConflictStrategy _strategy = GitConflictStrategy.ours;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    GitConflictResult? result;
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        result = resolveGitConflicts(_controller.text, strategy: _strategy);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final resolution = result;
    return Scaffold(
      appBar: AppBar(title: const Text('Git Conflict Resolver')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Resolve Git conflict markers (including diff3 base sections) by '
            'choosing ours, theirs, or combined output.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<GitConflictStrategy>(
            initialValue: _strategy,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Resolution strategy',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final strategy in GitConflictStrategy.values)
                DropdownMenuItem(
                  value: strategy,
                  child: Text(gitConflictStrategyLabel(strategy)),
                ),
            ],
            onChanged: (value) =>
                setState(() => _strategy = value ?? GitConflictStrategy.ours),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 7,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Text with conflict markers',
              helperText:
                  'Supports <<<<<<<, =======, >>>>>>>, and ||||||| base markers.',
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
                          'Resolved text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: resolution?.output ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (resolution != null) ...[
                    _detailRow(
                      theme,
                      'Conflicts found',
                      '${resolution.conflictCount}',
                    ),
                    _detailRow(
                      theme,
                      'Strategy',
                      gitConflictStrategyLabel(_strategy),
                    ),
                    const SizedBox(height: 8),
                    ThemedCodeEditor(
                      initialValue: resolution.output,
                      onChanged: (_) {},
                      readOnly: true,
                      minLines: 6,
                      maxLines: 14,
                    ),
                  ] else
                    Text(
                      'Enter text containing Git conflict markers.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
