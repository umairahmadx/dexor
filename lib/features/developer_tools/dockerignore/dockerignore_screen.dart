import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class DockerignoreOptions {
  const DockerignoreOptions({
    this.includeGit = true,
    this.includeNode = true,
    this.includePython = false,
    this.includeBuild = true,
    this.includeIde = true,
    this.includeDocker = true,
    this.extraPatterns = const [],
  });

  final bool includeGit;
  final bool includeNode;
  final bool includePython;
  final bool includeBuild;
  final bool includeIde;
  final bool includeDocker;
  final List<String> extraPatterns;
}

/// Builds a `.dockerignore` file from the selected sections.
String buildDockerignoreContent(DockerignoreOptions options) {
  final lines = <String>[];
  final seen = <String>{};
  void addSection(String title, List<String> patterns) {
    final section = <String>[];
    for (final pattern in patterns) {
      if (seen.add(pattern)) section.add(pattern);
    }
    if (section.isEmpty) return;
    if (lines.isNotEmpty) lines.add('');
    lines.add('# $title');
    lines.addAll(section);
  }

  if (options.includeGit) {
    addSection('Version control', ['.git', '.gitignore']);
  }
  if (options.includeNode) {
    addSection('Node.js dependencies', [
      'node_modules',
      'npm-debug.log*',
      'yarn-debug.log*',
      'yarn-error.log*',
      'pnpm-debug.log*',
    ]);
  }
  if (options.includePython) {
    addSection('Python caches and environments', [
      '__pycache__',
      '*.py[cod]',
      '*.pyo',
      '.venv',
      'venv',
      '.pytest_cache',
      '.mypy_cache',
    ]);
  }
  if (options.includeBuild) {
    addSection('Build output and logs', [
      'build',
      'dist',
      'out',
      'coverage',
      '*.log',
    ]);
  }
  if (options.includeIde) {
    addSection('IDE and OS files', [
      '.idea',
      '.vscode',
      '.DS_Store',
      'Thumbs.db',
    ]);
  }
  if (options.includeDocker) {
    addSection('Docker files', [
      'Dockerfile*',
      'docker-compose*.yml',
      '.dockerignore',
    ]);
  }
  final extra = <String>[];
  for (final rawPattern in options.extraPatterns) {
    final pattern = rawPattern.trim();
    if (pattern.isEmpty) continue;
    if (pattern.contains('\n') || pattern.contains('\r')) {
      throw ArgumentError('Extra patterns must be single lines.');
    }
    if (seen.add(pattern)) extra.add(pattern);
  }
  if (extra.isNotEmpty) {
    if (lines.isNotEmpty) lines.add('');
    lines.add('# Extra patterns');
    lines.addAll(extra);
  }
  return lines.join('\n');
}

class DockerignoreScreen extends StatefulWidget {
  const DockerignoreScreen({super.key});

  @override
  State<DockerignoreScreen> createState() => _DockerignoreScreenState();
}

class _DockerignoreScreenState extends State<DockerignoreScreen> {
  final _extraController = TextEditingController();
  bool _includeGit = true;
  bool _includeNode = true;
  bool _includePython = false;
  bool _includeBuild = true;
  bool _includeIde = true;
  bool _includeDocker = true;

  @override
  void dispose() {
    _extraController.dispose();
    super.dispose();
  }

  List<String> _parseLines(String value) => value
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var content = '';
    var error = '';
    try {
      content = buildDockerignoreContent(
        DockerignoreOptions(
          includeGit: _includeGit,
          includeNode: _includeNode,
          includePython: _includePython,
          includeBuild: _includeBuild,
          includeIde: _includeIde,
          includeDocker: _includeDocker,
          extraPatterns: _parseLines(_extraController.text),
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = content.isEmpty ? 0 : content.split('\n').length;
    final patternCount = content.isEmpty
        ? 0
        : content
              .split('\n')
              .where((line) => line.isNotEmpty && !line.startsWith('#'))
              .length;
    return Scaffold(
      appBar: AppBar(title: const Text('Dockerignore Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a .dockerignore file to keep version control, dependencies, '
            'caches, build output, and local tools out of Docker build contexts.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Git files'),
            subtitle: const Text('Ignores .git and .gitignore.'),
            value: _includeGit,
            onChanged: (value) => setState(() => _includeGit = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Node.js dependencies'),
            subtitle: const Text(
              'Ignores node_modules and package debug logs.',
            ),
            value: _includeNode,
            onChanged: (value) => setState(() => _includeNode = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Python caches and environments'),
            subtitle: const Text(
              'Ignores __pycache__, virtualenvs, and caches.',
            ),
            value: _includePython,
            onChanged: (value) => setState(() => _includePython = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Build output and logs'),
            subtitle: const Text(
              'Ignores build, dist, out, coverage, and logs.',
            ),
            value: _includeBuild,
            onChanged: (value) => setState(() => _includeBuild = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('IDE and OS files'),
            subtitle: const Text('Ignores editor folders and OS metadata.'),
            value: _includeIde,
            onChanged: (value) => setState(() => _includeIde = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Docker files'),
            subtitle: const Text('Ignores Dockerfile and compose definitions.'),
            value: _includeDocker,
            onChanged: (value) => setState(() => _includeDocker = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _extraController,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) {
              setState(() {});
            },
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Extra patterns',
              hintText: '*.tmp\n!important.txt',
              helperText: 'One pattern per line; ! negates a pattern.',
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
                          'Dockerignore file',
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
                    maxLines: 22,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '$patternCount pattern(s)',
              '$lineCount line(s)',
              _includePython ? 'Node + Python' : 'Node.js',
            ],
          ),
        ],
      ),
    );
  }
}
