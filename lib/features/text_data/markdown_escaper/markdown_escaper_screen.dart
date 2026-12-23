import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const markdownEscapableCharacters = r'\`*_{}[]()#+-.!|>~';

/// Escapes Markdown punctuation so text renders literally.
String escapeMarkdown(String input) {
  if (input.length > 200000) {
    throw ArgumentError('Input must be 200,000 characters or fewer.');
  }
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final character = String.fromCharCode(rune);
    if (markdownEscapableCharacters.contains(character)) {
      buffer.write('\\');
    }
    buffer.write(character);
  }
  return buffer.toString();
}

/// Removes backslash escapes before Markdown punctuation.
String unescapeMarkdown(String input) {
  if (input.length > 200000) {
    throw ArgumentError('Input must be 200,000 characters or fewer.');
  }
  final buffer = StringBuffer();
  var index = 0;
  while (index < input.length) {
    final character = input[index];
    if (character == '\\' &&
        index + 1 < input.length &&
        markdownEscapableCharacters.contains(input[index + 1])) {
      buffer.write(input[index + 1]);
      index += 2;
    } else {
      buffer.write(character);
      index++;
    }
  }
  return buffer.toString();
}

class MarkdownEscaperScreen extends StatefulWidget {
  const MarkdownEscaperScreen({super.key});

  @override
  State<MarkdownEscaperScreen> createState() => _MarkdownEscaperScreenState();
}

class _MarkdownEscaperScreenState extends State<MarkdownEscaperScreen> {
  final _inputController = TextEditingController(
    text: '*Bold* _text_ [link](https://example.com) # heading',
  );
  String _mode = 'escape';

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
    try {
      output = _mode == 'escape'
          ? escapeMarkdown(_inputController.text)
          : unescapeMarkdown(_inputController.text);
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = output.isEmpty ? 0 : output.split('\n').length;
    final backslashCount = '\\'.allMatches(output).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown Escaper')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Escape Markdown punctuation with backslashes or remove existing '
            'escapes so user text renders literally in Markdown documents.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Conversion mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'escape', child: Text('Escape Markdown')),
              DropdownMenuItem(
                value: 'unescape',
                child: Text('Unescape Markdown'),
              ),
            ],
            onChanged: (value) => setState(() => _mode = value ?? 'escape'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == 'escape'
                  ? 'Markdown text'
                  : 'Escaped Markdown text',
              hintText: _mode == 'escape'
                  ? 'Text to escape for Markdown…'
                  : r'Escaped text with backslashes…',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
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
                          'Markdown result',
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
                    minLines: 6,
                    maxLines: 16,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _mode == 'escape' ? 'Escaped' : 'Unescaped',
              '$lineCount line(s)',
              '$backslashCount backslash(es)',
            ],
          ),
        ],
      ),
    );
  }
}
