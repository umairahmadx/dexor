import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const conventionalCommitTypes = <String>[
  'feat',
  'fix',
  'docs',
  'style',
  'refactor',
  'perf',
  'test',
  'build',
  'ci',
  'chore',
  'revert',
];

/// Formats a Conventional Commits message from structured fields.
String buildConventionalCommit({
  required String type,
  String scope = '',
  required String description,
  String body = '',
  String footer = '',
  bool breakingChange = false,
  String breakingDescription = '',
}) {
  final cleanType = type.trim().toLowerCase();
  if (!conventionalCommitTypes.contains(cleanType)) {
    throw ArgumentError(
      'Commit type must be one of: ${conventionalCommitTypes.join(', ')}.',
    );
  }
  final cleanDescription = description.trim();
  if (cleanDescription.isEmpty) {
    throw ArgumentError('Description must not be empty.');
  }
  if (cleanDescription.contains('\n') || cleanDescription.contains('\r')) {
    throw ArgumentError('Description must be a single line.');
  }
  final cleanScope = scope.trim();
  if (cleanScope.contains(RegExp(r'[\s()]'))) {
    throw ArgumentError(
      'Scope must not contain spaces, parentheses, or line breaks.',
    );
  }
  final header =
      '$cleanType'
      '${cleanScope.isEmpty ? '' : '($cleanScope)'}'
      '${breakingChange ? '!' : ''}: $cleanDescription';
  final sections = <String>[header];
  final cleanBody = body.trim();
  if (cleanBody.isNotEmpty) sections.add(cleanBody);
  final footerLines = <String>[];
  if (breakingChange) {
    final details = breakingDescription.trim().isEmpty
        ? cleanDescription
        : breakingDescription.trim();
    footerLines.add('BREAKING CHANGE: $details');
  }
  final cleanFooter = footer.trim();
  if (cleanFooter.isNotEmpty) footerLines.add(cleanFooter);
  if (footerLines.isNotEmpty) sections.add(footerLines.join('\n'));
  return sections.join('\n\n');
}

class ConventionalCommitScreen extends StatefulWidget {
  const ConventionalCommitScreen({super.key});

  @override
  State<ConventionalCommitScreen> createState() =>
      _ConventionalCommitScreenState();
}

class _ConventionalCommitScreenState extends State<ConventionalCommitScreen> {
  final _scopeController = TextEditingController(text: 'tools');
  final _descriptionController = TextEditingController(
    text: 'add new utility tool',
  );
  final _bodyController = TextEditingController();
  final _footerController = TextEditingController();
  final _breakingController = TextEditingController();
  String _type = 'feat';
  bool _breakingChange = false;

  @override
  void dispose() {
    _scopeController.dispose();
    _descriptionController.dispose();
    _bodyController.dispose();
    _footerController.dispose();
    _breakingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var message = '';
    var error = '';
    try {
      message = buildConventionalCommit(
        type: _type,
        scope: _scopeController.text,
        description: _descriptionController.text,
        body: _bodyController.text,
        footer: _footerController.text,
        breakingChange: _breakingChange,
        breakingDescription: _breakingController.text,
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Conventional Commit Builder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compose a Conventional Commits message with type, optional scope, '
            'breaking-change marker, body, and footer.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _type,
            decoration: const InputDecoration(
              labelText: 'Commit type',
              border: OutlineInputBorder(),
            ),
            items: conventionalCommitTypes
                .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                .toList(),
            onChanged: (value) => setState(() => _type = value ?? 'feat'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _scopeController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Scope (optional)',
              helperText: 'Component or area, e.g. api, ui, auth.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Description',
              helperText: 'Short imperative summary of the change.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bodyController,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Body (optional)',
              helperText: 'Additional context — what and why.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _footerController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Footer (optional)',
              helperText: 'Issue references or metadata, e.g. Refs: #123.',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Breaking change'),
            subtitle: const Text('Adds ! to the header and a footer note.'),
            value: _breakingChange,
            onChanged: (value) => setState(() => _breakingChange = value),
          ),
          if (_breakingChange) ...[
            TextField(
              controller: _breakingController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Breaking change details',
                helperText: 'Leave empty to reuse the description.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (error.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 12),
          ],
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
                          'Commit message',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: message),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: message,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 3,
                    maxLines: 10,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${message.length} chars',
              '${message.isEmpty ? 0 : message.split('\n').length} line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
