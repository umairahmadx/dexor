import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const gitHookTypes = <String>[
  'pre-commit',
  'pre-push',
  'commit-msg',
  'post-commit',
  'post-merge',
  'pre-rebase',
];

class GitHookOptions {
  const GitHookOptions({
    this.hook = 'pre-commit',
    this.commands =
        'dart format --output=none --set-exit-if-changed .\ndart analyze',
  });

  final String hook;
  final String commands;
}

/// Builds a POSIX shell Git hook script that runs each command in order.
String buildGitHook(GitHookOptions options) {
  final hook = options.hook.trim();
  if (!gitHookTypes.contains(hook)) {
    throw ArgumentError('Hook must be one of: ${gitHookTypes.join(', ')}.');
  }
  final normalized = options.commands
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final commands = normalized
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  if (commands.isEmpty) {
    throw ArgumentError('At least one hook command is required.');
  }
  for (final command in commands) {
    if (command.contains('\u0000')) {
      throw ArgumentError('Hook commands cannot contain null bytes.');
    }
  }
  return [
    '#!/usr/bin/env sh',
    '',
    '# Git $hook hook',
    '',
    'set -eu',
    '',
    ...commands,
    '',
  ].join('\n');
}

class GitHookScreen extends StatefulWidget {
  const GitHookScreen({super.key});

  @override
  State<GitHookScreen> createState() => _GitHookScreenState();
}

class _GitHookScreenState extends State<GitHookScreen> {
  final _commandsController = TextEditingController(
    text: 'dart format --output=none --set-exit-if-changed .\ndart analyze',
  );
  String _hook = 'pre-commit';

  @override
  void dispose() {
    _commandsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var script = '';
    var error = '';
    try {
      script = buildGitHook(
        GitHookOptions(hook: _hook, commands: _commandsController.text),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final commandCount = _commandsController.text
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .length;
    return Scaffold(
      appBar: AppBar(title: const Text('Git Hook Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a POSIX shell Git hook script that runs commands in '
            'order and stops on the first failure.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _hook,
            decoration: const InputDecoration(
              labelText: 'Hook type',
              helperText: 'Save as .git/hooks/<hook> and chmod +x.',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final hook in gitHookTypes)
                DropdownMenuItem(value: hook, child: Text(hook)),
            ],
            onChanged: (value) => setState(() => _hook = value ?? 'pre-commit'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _commandsController,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Commands',
              hintText: 'dart test\nflutter analyze',
              helperText:
                  'One shell command per line. Use \$1 for commit-msg hooks.',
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
                          'Hook script',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: script),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: script,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 10,
                    maxLines: 22,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(info: [_hook, '$commandCount command(s)', 'sh']),
        ],
      ),
    );
  }
}
