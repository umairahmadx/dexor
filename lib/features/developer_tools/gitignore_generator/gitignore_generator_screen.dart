import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class GitignoreTemplate {
  const GitignoreTemplate(this.id, this.label, this.patterns);

  final String id;
  final String label;
  final String patterns;
}

const gitignoreTemplates = <GitignoreTemplate>[
  GitignoreTemplate('flutter', 'Flutter', '''
# Flutter / Dart
.dart_tool/
.packages
.pub-cache/
.pub/
build/
.flutter-plugins
.flutter-plugins-dependencies
*.iml
'''),
  GitignoreTemplate('node', 'Node.js', '''
# Node.js
node_modules/
npm-debug.log*
yarn-debug.log*
yarn-error.log*
pnpm-debug.log*
dist/
coverage/
.env
.env.*
!.env.example
'''),
  GitignoreTemplate('python', 'Python', '''
# Python
__pycache__/
*.py[cod]
*.egg-info/
.venv/
venv/
.pytest_cache/
.mypy_cache/
.ruff_cache/
dist/
build/
'''),
  GitignoreTemplate('android', 'Android', '''
# Android
.gradle/
local.properties
*.apk
*.aab
*.ap_
*.dex
captures/
.externalNativeBuild/
.cxx/
'''),
  GitignoreTemplate('java', 'Java', '''
# Java
*.class
target/
out/
*.jar
*.war
'''),
  GitignoreTemplate('ios', 'iOS / macOS', '''
# iOS / macOS
.DS_Store
xcuserdata/
DerivedData/
build/
*.xcuserstate
Pods/
'''),
  GitignoreTemplate('go', 'Go', '''
# Go
bin/
*.exe
*.test
*.out
vendor/
'''),
  GitignoreTemplate('rust', 'Rust', '''
# Rust
target/
**/*.rs.bk
'''),
  GitignoreTemplate('ruby', 'Ruby', '''
# Ruby
.bundle/
vendor/bundle/
*.gem
log/
tmp/
'''),
  GitignoreTemplate('php', 'PHP', '''
# PHP
vendor/
*.log
.env
'''),
  GitignoreTemplate('dotnet', '.NET', '''
# .NET
bin/
obj/
*.user
*.suo
'''),
  GitignoreTemplate('ide', 'IDE / Editors', '''
# IDEs and editors
.vscode/
.idea/
*.swp
*.swo
*~
'''),
  GitignoreTemplate('os', 'Operating Systems', '''
# Operating systems
.DS_Store
Thumbs.db
Desktop.ini
'''),
  GitignoreTemplate('terraform', 'Terraform', '''
# Terraform
.terraform/
*.tfstate
*.tfstate.*
crash.log
*.tfvars
override.tf
'''),
];

/// Combines selected template patterns and optional custom lines into a
/// deduplicated `.gitignore` file.
String generateGitignore(
  Iterable<String> templateIds, {
  String extraPatterns = '',
}) {
  final selected = templateIds.toSet();
  for (final id in selected) {
    if (!gitignoreTemplates.any((template) => template.id == id)) {
      throw ArgumentError('Unknown .gitignore template: $id');
    }
  }
  final seenPatterns = <String>{};
  final sections = <String>[];
  for (final template in gitignoreTemplates) {
    if (!selected.contains(template.id)) continue;
    final header = <String>[];
    final patterns = <String>[];
    for (final rawLine in template.patterns.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#')) {
        header.add(line);
      } else if (seenPatterns.add(line)) {
        patterns.add(line);
      }
    }
    if (patterns.isNotEmpty) {
      sections.add([...header, ...patterns].join('\n'));
    }
  }
  final customLines = <String>[];
  for (final rawLine in extraPatterns.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#')) {
      customLines.add(line);
    } else if (seenPatterns.add(line)) {
      customLines.add(line);
    }
  }
  if (customLines.isNotEmpty) {
    sections.add(['# Custom', ...customLines].join('\n'));
  }
  if (sections.isEmpty) return '';
  return '${sections.join('\n\n')}\n';
}

class GitignoreGeneratorScreen extends StatefulWidget {
  const GitignoreGeneratorScreen({super.key});

  @override
  State<GitignoreGeneratorScreen> createState() =>
      _GitignoreGeneratorScreenState();
}

class _GitignoreGeneratorScreenState extends State<GitignoreGeneratorScreen> {
  final _customController = TextEditingController();
  final Set<String> _selected = {'flutter'};

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final output = generateGitignore(
      _selected,
      extraPatterns: _customController.text,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gitignore Generator'),
        actions: [
          if (output.isNotEmpty) CopyButton(text: output, label: 'Copy'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Combine project templates and custom patterns into a clean, '
            'deduplicated .gitignore file.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Text('Templates', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final template in gitignoreTemplates)
                FilterChip(
                  label: Text(template.label),
                  selected: _selected.contains(template.id),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selected.add(template.id);
                      } else {
                        _selected.remove(template.id);
                      }
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _customController,
            minLines: 2,
            maxLines: 4,
            style: const TextStyle(fontFamily: 'monospace'),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Custom patterns',
              hintText: '*.log\nsecrets/',
              helperText: 'One pattern or comment per line.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Text('Generated .gitignore', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          ThemedCodeEditor(
            initialValue: output,
            onChanged: (_) {},
            readOnly: true,
            hint: 'Select a template or enter custom patterns.',
            minLines: 12,
            maxLines: 30,
          ),
        ],
      ),
    );
  }
}
