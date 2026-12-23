import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class GitConfigOptions {
  const GitConfigOptions({
    this.userName = 'Ada Lovelace',
    this.userEmail = 'ada@example.com',
    this.defaultBranch = 'main',
    this.editor = 'code --wait',
    this.pullRebase = true,
    this.colorUi = true,
    this.aliases =
        'co = checkout\nst = status\nlg = log --oneline --graph --decorate',
  });

  final String userName;
  final String userEmail;
  final String defaultBranch;
  final String editor;
  final bool pullRebase;
  final bool colorUi;
  final String aliases;
}

/// Generates a .gitconfig file from common personal and repository preferences.
String buildGitConfig(GitConfigOptions options) {
  final name = options.userName.trim();
  if (name.isEmpty) {
    throw ArgumentError('User name is required.');
  }
  if (name.contains('\n') || name.contains('\r')) {
    throw ArgumentError('User name must be a single line.');
  }
  final email = options.userEmail.trim();
  if (email.isEmpty) {
    throw ArgumentError('User email is required.');
  }
  if (!RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(email)) {
    throw ArgumentError('Email must look like name@example.com.');
  }
  final branch = options.defaultBranch.trim();
  if (branch.isEmpty || !RegExp(r'^\S+$').hasMatch(branch)) {
    throw ArgumentError('Default branch must be a single word without spaces.');
  }
  final editor = options.editor.trim();
  if (editor.isEmpty) {
    throw ArgumentError('Editor command is required.');
  }
  if (editor.contains('\n') || editor.contains('\r')) {
    throw ArgumentError('Editor command must be a single line.');
  }
  final aliases = <String>[];
  for (final rawLine in options.aliases.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final separator = line.indexOf('=');
    if (separator <= 0) {
      throw ArgumentError('Alias "$line" must use the form name = command.');
    }
    final aliasName = line.substring(0, separator).trim();
    final aliasCommand = line.substring(separator + 1).trim();
    if (!RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(aliasName)) {
      throw ArgumentError('Invalid alias name "$aliasName".');
    }
    if (aliasCommand.isEmpty) {
      throw ArgumentError('Alias "$aliasName" needs a command.');
    }
    aliases.add('\t$aliasName = $aliasCommand');
  }
  final sections = <String>[
    '[user]\n\tname = $name\n\temail = $email',
    '[init]\n\tdefaultBranch = $branch',
    '[pull]\n\trebase = ${options.pullRebase}',
    '[core]\n\teditor = $editor',
    if (options.colorUi) '[color]\n\tui = auto',
    if (aliases.isNotEmpty) '[alias]\n${aliases.join('\n')}',
  ];
  return '${sections.join('\n')}\n';
}

class GitConfigScreen extends StatefulWidget {
  const GitConfigScreen({super.key});

  @override
  State<GitConfigScreen> createState() => _GitConfigScreenState();
}

class _GitConfigScreenState extends State<GitConfigScreen> {
  final _nameController = TextEditingController(text: 'Ada Lovelace');
  final _emailController = TextEditingController(text: 'ada@example.com');
  final _branchController = TextEditingController(text: 'main');
  final _editorController = TextEditingController(text: 'code --wait');
  final _aliasesController = TextEditingController(
    text: 'co = checkout\nst = status\nlg = log --oneline --graph --decorate',
  );
  bool _pullRebase = true;
  bool _colorUi = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _branchController.dispose();
    _editorController.dispose();
    _aliasesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var content = '';
    var error = '';
    try {
      content = buildGitConfig(
        GitConfigOptions(
          userName: _nameController.text,
          userEmail: _emailController.text,
          defaultBranch: _branchController.text,
          editor: _editorController.text,
          pullRebase: _pullRebase,
          colorUi: _colorUi,
          aliases: _aliasesController.text,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final sectionCount = RegExp(
      r'^\[[^\]]+\]$',
      multiLine: true,
    ).allMatches(content).length;
    final lineCount = content.isEmpty ? 0 : content.trim().split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Git Config Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a .gitconfig with identity, default branch, pull '
            'strategy, editor, color output, and command aliases.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'User name',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _emailController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _branchController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Default branch',
                    helperText: 'Used by git init.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _editorController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Editor',
                    helperText: 'Core editor command.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Rebase on pull'),
            subtitle: const Text('Sets pull.rebase to true when enabled.'),
            value: _pullRebase,
            onChanged: (value) => setState(() => _pullRebase = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Color UI'),
            subtitle: const Text('Adds [color] ui = auto.'),
            value: _colorUi,
            onChanged: (value) => setState(() => _colorUi = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _aliasesController,
            minLines: 3,
            maxLines: 7,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Aliases',
              hintText: 'co = checkout\nst = status',
              helperText: 'One "name = git command" alias per line.',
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
                          '.gitconfig',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: content),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: content,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 10,
                    maxLines: 24,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '$sectionCount section(s)',
              '$lineCount line(s)',
              _pullRebase ? 'rebase pull' : 'merge pull',
            ],
          ),
        ],
      ),
    );
  }
}
