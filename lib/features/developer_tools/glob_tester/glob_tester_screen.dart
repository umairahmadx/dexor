import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _escapeClassContent(String content) {
  final buffer = StringBuffer();
  for (var i = 0; i < content.length; i++) {
    final char = content[i];
    if (char == '\\' || char == ']') {
      buffer.write('\\$char');
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

/// Converts a glob pattern (`*`, `**`, `?`, and `[...]` classes) to a RegExp.
///
/// `*` and `?` do not cross `/`; `**` crosses path separators and `**/`
/// matches zero or more directory segments.
RegExp globToRegExp(String pattern, {bool caseSensitive = true}) {
  final buffer = StringBuffer('^');
  var index = 0;
  while (index < pattern.length) {
    final char = pattern[index];
    if (char == '*') {
      if (index + 1 < pattern.length && pattern[index + 1] == '*') {
        while (index + 1 < pattern.length && pattern[index + 1] == '*') {
          index++;
        }
        if (index + 1 < pattern.length && pattern[index + 1] == '/') {
          buffer.write('(?:.*/)?');
          index += 2;
        } else {
          buffer.write('.*');
          index++;
        }
      } else {
        buffer.write('[^/]*');
        index++;
      }
      continue;
    }
    if (char == '?') {
      buffer.write('[^/]');
      index++;
      continue;
    }
    if (char == '[') {
      final close = pattern.indexOf(']', index + 1);
      if (close < 0) {
        throw const FormatException(
          'Unterminated character class in glob pattern.',
        );
      }
      var content = pattern.substring(index + 1, close);
      var negated = false;
      if (content.startsWith('!') || content.startsWith('^')) {
        negated = true;
        content = content.substring(1);
      }
      if (content.isEmpty) {
        throw const FormatException('Empty character class in glob pattern.');
      }
      final escaped = _escapeClassContent(content);
      buffer.write(negated ? '[^/$escaped]' : '[$escaped]');
      index = close + 1;
      continue;
    }
    buffer.write(RegExp.escape(char));
    index++;
  }
  buffer.write(r'$');
  return RegExp(buffer.toString(), caseSensitive: caseSensitive);
}

bool globMatches(String pattern, String path, {bool caseSensitive = true}) =>
    globToRegExp(pattern, caseSensitive: caseSensitive).hasMatch(path);

List<String> filterGlobPaths(
  String pattern,
  List<String> paths, {
  bool caseSensitive = true,
}) {
  final expression = globToRegExp(pattern, caseSensitive: caseSensitive);
  return [
    for (final path in paths)
      if (expression.hasMatch(path)) path,
  ];
}

class GlobTesterScreen extends StatefulWidget {
  const GlobTesterScreen({super.key});

  @override
  State<GlobTesterScreen> createState() => _GlobTesterScreenState();
}

class _GlobTesterScreenState extends State<GlobTesterScreen> {
  final _patternController = TextEditingController(text: '**/*.dart');
  final _pathsController = TextEditingController(
    text: 'lib/main.dart\nREADME.md\ntest/app_test.dart',
  );
  bool _caseSensitive = true;

  @override
  void dispose() {
    _patternController.dispose();
    _pathsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pattern = _patternController.text.trim();
    final paths = _pathsController.text
        .split(RegExp(r'\r?\n'))
        .map((path) => path.trim())
        .where((path) => path.isNotEmpty)
        .toList(growable: false);
    var matches = <String>[];
    var error = '';
    if (pattern.isNotEmpty) {
      try {
        matches = filterGlobPaths(
          pattern,
          paths,
          caseSensitive: _caseSensitive,
        );
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    final output = matches.join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Glob Pattern Tester')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Test glob patterns against paths. Supports *, **, ?, and '
            'character classes like [a-z] or [!0-9].',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _patternController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Glob pattern',
              hintText: 'lib/**/*.dart',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pathsController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Paths',
              hintText: 'One path per line',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Case sensitive'),
            subtitle: const Text('Match letter case exactly.'),
            value: _caseSensitive,
            onChanged: (value) => setState(() => _caseSensitive = value),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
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
                          'Matching paths',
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
                    minLines: 4,
                    maxLines: 10,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Invalid glob pattern'
                  : pattern.isEmpty
                  ? 'Enter a glob pattern'
                  : '${matches.length} of ${paths.length} path(s) match',
            ],
          ),
        ],
      ),
    );
  }
}
