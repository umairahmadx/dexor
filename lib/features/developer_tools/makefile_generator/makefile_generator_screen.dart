import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class MakefileOptions {
  const MakefileOptions({
    this.useBash = true,
    this.installCommand = 'npm install',
    this.buildCommand = 'npm run build',
    this.testCommand = 'npm test',
    this.lintCommand = 'npm run lint',
    this.cleanCommand = 'rm -rf build dist',
  });

  final bool useBash;
  final String installCommand;
  final String buildCommand;
  final String testCommand;
  final String lintCommand;
  final String cleanCommand;
}

/// Builds a Makefile with tab-indented recipes for common project targets.
String buildMakefile(MakefileOptions options) {
  final entries = <MapEntry<String, String>>[];
  void addTarget(String name, String rawCommand) {
    final command = rawCommand.trim();
    if (command.isEmpty) return;
    if (command.contains('\n') || command.contains('\r')) {
      throw ArgumentError('$name command must be a single line.');
    }
    entries.add(MapEntry(name, command));
  }

  addTarget('install', options.installCommand);
  addTarget('build', options.buildCommand);
  addTarget('test', options.testCommand);
  addTarget('lint', options.lintCommand);
  addTarget('clean', options.cleanCommand);
  if (entries.isEmpty) {
    throw ArgumentError('At least one target command is required.');
  }
  final sections = <String>[];
  if (options.useBash) {
    sections.add('SHELL := /bin/bash');
  }
  sections.add('.PHONY: ${entries.map((entry) => entry.key).join(' ')}');
  sections.add(
    entries.map((entry) => '${entry.key}:\n\t${entry.value}').join('\n\n'),
  );
  return sections.join('\n\n');
}

class MakefileScreen extends StatefulWidget {
  const MakefileScreen({super.key});

  @override
  State<MakefileScreen> createState() => _MakefileScreenState();
}

class _MakefileScreenState extends State<MakefileScreen> {
  final _installController = TextEditingController(text: 'npm install');
  final _buildController = TextEditingController(text: 'npm run build');
  final _testController = TextEditingController(text: 'npm test');
  final _lintController = TextEditingController(text: 'npm run lint');
  final _cleanController = TextEditingController(text: 'rm -rf build dist');
  bool _useBash = true;

  @override
  void dispose() {
    _installController.dispose();
    _buildController.dispose();
    _testController.dispose();
    _lintController.dispose();
    _cleanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var content = '';
    var error = '';
    try {
      content = buildMakefile(
        MakefileOptions(
          useBash: _useBash,
          installCommand: _installController.text,
          buildCommand: _buildController.text,
          testCommand: _testController.text,
          lintCommand: _lintController.text,
          cleanCommand: _cleanController.text,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final targetCount = content.isEmpty
        ? 0
        : content
              .split('\n')
              .where((line) => line.endsWith(':') && line != '.PHONY:')
              .length;
    final lineCount = content.isEmpty ? 0 : content.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Makefile Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a Makefile with .PHONY targets and tab-indented recipes '
            'for installing, building, testing, linting, and cleaning a project.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Use bash shell'),
            subtitle: const Text('Adds SHELL := /bin/bash at the top.'),
            value: _useBash,
            onChanged: (value) => setState(() => _useBash = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _installController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Install command',
              hintText: 'npm install',
              helperText: 'Empty omits the install target.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _buildController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Build command',
              hintText: 'npm run build',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _testController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Test command',
              hintText: 'npm test',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _lintController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Lint command',
              hintText: 'npm run lint',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cleanController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Clean command',
              hintText: 'rm -rf build dist',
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
                          'Makefile',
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
              '$targetCount target(s)',
              '$lineCount line(s)',
              _useBash ? 'bash' : 'default shell',
            ],
          ),
        ],
      ),
    );
  }
}
