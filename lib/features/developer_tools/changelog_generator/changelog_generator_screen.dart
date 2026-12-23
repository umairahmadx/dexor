import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const changelogTypeHeadings = <String, String>{
  'feat': 'Features',
  'fix': 'Bug Fixes',
  'perf': 'Performance',
  'refactor': 'Refactoring',
  'docs': 'Documentation',
  'style': 'Styling',
  'test': 'Tests',
  'build': 'Build',
  'ci': 'CI',
  'chore': 'Chores',
  'revert': 'Reverts',
};

class ChangelogOptions {
  const ChangelogOptions({
    this.title = 'Changelog',
    this.version = 'Unreleased',
    this.date = '',
    this.commits =
        'feat(parser): add nested tables\n'
        'fix: handle empty files\n'
        'feat!: drop legacy API\n'
        'docs: update readme',
  });

  final String title;
  final String version;
  final String date;
  final String commits;
}

/// Builds a Markdown changelog grouped by conventional commit type.
String buildChangelog(ChangelogOptions options) {
  final title = options.title.trim();
  if (title.isEmpty) {
    throw ArgumentError('Changelog title is required.');
  }
  if (title.contains('\n') || title.contains('\r')) {
    throw ArgumentError('Changelog title must be a single line.');
  }
  final version = options.version.trim();
  if (version.isEmpty) {
    throw ArgumentError('Version is required.');
  }
  if (version.contains('\n') || version.contains('\r')) {
    throw ArgumentError('Version must be a single line.');
  }
  final date = options.date.trim();
  if (date.contains('\n') || date.contains('\r')) {
    throw ArgumentError('Release date must be a single line.');
  }
  final normalized = options.commits
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final commitLines = <MapEntry<int, String>>[];
  final rawLines = normalized.split('\n');
  for (var index = 0; index < rawLines.length; index++) {
    final line = rawLines[index].trim();
    if (line.isEmpty) continue;
    commitLines.add(MapEntry(index + 1, line));
  }
  if (commitLines.isEmpty) {
    throw ArgumentError('At least one commit line is required.');
  }
  final grouped = <String, List<String>>{};
  final breaking = <String>[];
  final pattern = RegExp(r'^([A-Za-z]+)(?:\(([^)]*)\))?(!)?:\s+(.+)$');
  for (final entry in commitLines) {
    final match = pattern.firstMatch(entry.value);
    if (match == null) {
      throw FormatException(
        'Invalid commit on line ${entry.key}: "${entry.value}"',
      );
    }
    final type = match.group(1)!.toLowerCase();
    final scope = match.group(2)?.trim();
    final breakingFlag = match.group(3) == '!';
    final description = match.group(4)!.trim();
    if (description.isEmpty) {
      throw FormatException(
        'Commit description is required on line ${entry.key}.',
      );
    }
    final heading = changelogTypeHeadings[type] ?? 'Other';
    final scopePrefix = scope != null && scope.isNotEmpty ? '**$scope:** ' : '';
    final item = '- $scopePrefix$description';
    grouped.putIfAbsent(heading, () => []).add(item);
    if (breakingFlag) breaking.add(item);
  }
  final output = <String>[
    '# $title',
    '',
    '## $version${date.isEmpty ? '' : ' - $date'}',
    '',
  ];
  if (breaking.isNotEmpty) {
    output.add('### Breaking Changes');
    output.addAll(breaking);
    output.add('');
  }
  final orderedHeadings = <String>[
    ...changelogTypeHeadings.values,
    if (grouped.containsKey('Other')) 'Other',
  ];
  for (final heading in orderedHeadings) {
    final items = grouped[heading];
    if (items == null || items.isEmpty) continue;
    output.add('### $heading');
    output.addAll(items);
    output.add('');
  }
  while (output.isNotEmpty && output.last.isEmpty) {
    output.removeLast();
  }
  return '${output.join('\n')}\n';
}

class ChangelogGeneratorScreen extends StatefulWidget {
  const ChangelogGeneratorScreen({super.key});

  @override
  State<ChangelogGeneratorScreen> createState() =>
      _ChangelogGeneratorScreenState();
}

class _ChangelogGeneratorScreenState extends State<ChangelogGeneratorScreen> {
  final _titleController = TextEditingController(text: 'Changelog');
  final _versionController = TextEditingController(text: 'Unreleased');
  final _dateController = TextEditingController(
    text: DateTime.now().toIso8601String().substring(0, 10),
  );
  final _commitsController = TextEditingController(
    text:
        'feat(parser): add nested tables\n'
        'fix: handle empty files\n'
        'feat!: drop legacy API\n'
        'docs: update readme',
  );

  @override
  void dispose() {
    _titleController.dispose();
    _versionController.dispose();
    _dateController.dispose();
    _commitsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildChangelog(
        ChangelogOptions(
          title: _titleController.text,
          version: _versionController.text,
          date: _dateController.text,
          commits: _commitsController.text,
        ),
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final commitCount = _commitsController.text
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .length;
    final sectionCount = output
        .split('\n')
        .where((line) => line.startsWith('### '))
        .length;
    final breakingCount = output
        .split('\n')
        .where((line) => line.startsWith('- '))
        .length;
    return Scaffold(
      appBar: AppBar(title: const Text('Changelog Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Turn conventional commit headers into a grouped Markdown '
            'changelog with feature, fix, documentation, and breaking sections.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _titleController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Changelog title',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _versionController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Version',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dateController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Release date',
              helperText: 'Optional, e.g. 2026-12-23.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _commitsController,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Commits',
              hintText: 'feat(scope): add feature',
              helperText: 'One conventional commit header per line.',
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
                          'Changelog',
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
                    minLines: 10,
                    maxLines: 26,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '$commitCount commit(s)',
              '$sectionCount section(s)',
              '$breakingCount item(s)',
            ],
          ),
        ],
      ),
    );
  }
}
