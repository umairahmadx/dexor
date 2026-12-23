import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class WhitespaceCounts {
  const WhitespaceCounts({
    required this.spaces,
    required this.tabs,
    required this.lineBreaks,
  });

  final int spaces;
  final int tabs;
  final int lineBreaks;
}

String _normalizeLineBreaks(String input) =>
    input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

/// Reveals spaces, tabs, and line endings as visible symbols.
String visualizeWhitespace(
  String input, {
  bool showSpaces = true,
  bool showTabs = true,
  bool showLineEndings = true,
}) {
  if (input.length > 200000) {
    throw ArgumentError('Input must be 200,000 characters or fewer.');
  }
  final normalized = _normalizeLineBreaks(input);
  final buffer = StringBuffer();
  for (final rune in normalized.runes) {
    final character = String.fromCharCode(rune);
    if (character == ' ') {
      buffer.write(showSpaces ? '·' : ' ');
    } else if (character == '\t') {
      buffer.write(showTabs ? '→' : '\t');
    } else if (character == '\n') {
      if (showLineEndings) buffer.write('↵');
      buffer.write('\n');
    } else {
      buffer.write(character);
    }
  }
  return buffer.toString();
}

WhitespaceCounts countWhitespace(String input) {
  final normalized = _normalizeLineBreaks(input);
  var spaces = 0;
  var tabs = 0;
  var lineBreaks = 0;
  for (final rune in normalized.runes) {
    if (rune == 32) {
      spaces++;
    } else if (rune == 9) {
      tabs++;
    } else if (rune == 10) {
      lineBreaks++;
    }
  }
  return WhitespaceCounts(spaces: spaces, tabs: tabs, lineBreaks: lineBreaks);
}

class WhitespaceVisualizerScreen extends StatefulWidget {
  const WhitespaceVisualizerScreen({super.key});

  @override
  State<WhitespaceVisualizerScreen> createState() =>
      _WhitespaceVisualizerScreenState();
}

class _WhitespaceVisualizerScreenState
    extends State<WhitespaceVisualizerScreen> {
  final _inputController = TextEditingController(
    text: 'function demo() {\n\tconst value = 42;  \n\treturn value;\n}',
  );
  bool _showSpaces = true;
  bool _showTabs = true;
  bool _showLineEndings = true;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    var counts = const WhitespaceCounts(spaces: 0, tabs: 0, lineBreaks: 0);
    try {
      output = visualizeWhitespace(
        _inputController.text,
        showSpaces: _showSpaces,
        showTabs: _showTabs,
        showLineEndings: _showLineEndings,
      );
      counts = countWhitespace(_inputController.text);
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Whitespace Visualizer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Reveal spaces, tabs, and line endings with visible symbols to '
            'debug indentation, trailing whitespace, and mixed line endings.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Text input',
              hintText: 'Paste text to inspect whitespace…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show spaces'),
            subtitle: const Text('Displays spaces as middle dots (·).'),
            value: _showSpaces,
            onChanged: (value) => setState(() => _showSpaces = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show tabs'),
            subtitle: const Text('Displays tabs as arrows (→).'),
            value: _showTabs,
            onChanged: (value) => setState(() => _showTabs = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show line endings'),
            subtitle: const Text('Displays line endings as return marks (↵).'),
            value: _showLineEndings,
            onChanged: (value) => setState(() => _showLineEndings = value),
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
                          'Visualized text',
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
                    maxLines: 18,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${counts.spaces} space(s)',
              '${counts.tabs} tab(s)',
              '${counts.lineBreaks} line ending(s)',
            ],
          ),
        ],
      ),
    );
  }
}
