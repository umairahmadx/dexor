import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Cleans pasted text with configurable whitespace, blank-line, and
/// empty-line handling.
String cleanText(
  String input, {
  bool trimLines = true,
  bool collapseSpaces = true,
  bool removeEmptyLines = false,
  bool collapseBlankLines = true,
}) {
  if (input.isEmpty) return '';
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final processed = <String>[];
  for (final rawLine in normalized.split('\n')) {
    var line = rawLine;
    if (trimLines) line = line.trim();
    if (collapseSpaces) {
      line = line.replaceAll(RegExp(r'[ \t]+'), ' ');
    }
    processed.add(line);
  }
  final result = <String>[];
  var previousBlank = false;
  for (final line in processed) {
    final blank = line.trim().isEmpty;
    if (blank && removeEmptyLines) {
      previousBlank = false;
      continue;
    }
    if (blank && collapseBlankLines && previousBlank) {
      continue;
    }
    result.add(line);
    previousBlank = blank;
  }
  return result.join('\n');
}

class TextCleanerScreen extends StatefulWidget {
  const TextCleanerScreen({super.key});

  @override
  State<TextCleanerScreen> createState() => _TextCleanerScreenState();
}

class _TextCleanerScreenState extends State<TextCleanerScreen> {
  final _inputController = TextEditingController();
  bool _trimLines = true;
  bool _collapseSpaces = true;
  bool _removeEmptyLines = false;
  bool _collapseBlankLines = true;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text;
    final output = cleanText(
      input,
      trimLines: _trimLines,
      collapseSpaces: _collapseSpaces,
      removeEmptyLines: _removeEmptyLines,
      collapseBlankLines: _collapseBlankLines,
    );
    final outputLines = output.isEmpty ? 0 : output.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Text Cleaner')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Normalize line endings, trim lines, collapse repeated spaces or '
            'tabs, and tidy or remove blank lines from pasted text.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Text input',
              hintText: 'Paste messy text to clean…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Trim lines'),
            subtitle: const Text('Remove leading and trailing whitespace.'),
            value: _trimLines,
            onChanged: (value) => setState(() => _trimLines = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Collapse spaces'),
            subtitle: const Text(
              'Replace repeated spaces and tabs with one space.',
            ),
            value: _collapseSpaces,
            onChanged: (value) => setState(() => _collapseSpaces = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Remove empty lines'),
            subtitle: const Text('Delete all blank lines from the output.'),
            value: _removeEmptyLines,
            onChanged: (value) => setState(() => _removeEmptyLines = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Collapse blank lines'),
            subtitle: const Text('Keep at most one blank line in a row.'),
            value: _collapseBlankLines,
            onChanged: (value) => setState(() => _collapseBlankLines = value),
          ),
          const SizedBox(height: 8),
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
                          'Cleaned text',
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
                    minLines: 5,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              input.isEmpty
                  ? 'Enter text to clean'
                  : '${input.length} → ${output.length} chars · '
                        '$outputLines line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
