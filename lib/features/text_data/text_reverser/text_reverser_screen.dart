import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Reverses text by Unicode code point, keeping combining sequences intact
/// only as far as individual code points allow.
String reverseTextCharacters(String input) {
  if (input.isEmpty) return '';
  return String.fromCharCodes(input.runes.toList().reversed);
}

/// Reverses word order while preserving the original whitespace separators.
String reverseTextWords(String input) {
  final matches = RegExp(r'\S+').allMatches(input).toList();
  if (matches.isEmpty) return input;
  final reversedWords = matches
      .map((match) => match.group(0)!)
      .toList()
      .reversed
      .toList(growable: false);
  final output = StringBuffer();
  var lastEnd = 0;
  for (var index = 0; index < matches.length; index++) {
    final match = matches[index];
    output.write(input.substring(lastEnd, match.start));
    output.write(reversedWords[index]);
    lastEnd = match.end;
  }
  output.write(input.substring(lastEnd));
  return output.toString();
}

/// Reverses line order and normalizes line endings to `\n`.
String reverseTextLines(String input) {
  if (input.isEmpty) return '';
  final lines = input.split(RegExp(r'\r\n|\r|\n'));
  return lines.reversed.join('\n');
}

class TextReverserScreen extends StatefulWidget {
  const TextReverserScreen({super.key});

  @override
  State<TextReverserScreen> createState() => _TextReverserScreenState();
}

class _TextReverserScreenState extends State<TextReverserScreen> {
  final _inputController = TextEditingController();
  String _mode = 'characters';

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text;
    final output = switch (_mode) {
      'words' => reverseTextWords(input),
      'lines' => reverseTextLines(input),
      _ => reverseTextCharacters(input),
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Text Reverser')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Reverse text character by character, swap word order, or flip '
            'lines while keeping whitespace intact where possible.',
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
              hintText: 'Paste or type text to reverse…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Text('Mode', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'characters',
                label: Text('Characters'),
                icon: Icon(Icons.text_fields),
              ),
              ButtonSegment(
                value: 'words',
                label: Text('Words'),
                icon: Icon(Icons.short_text),
              ),
              ButtonSegment(
                value: 'lines',
                label: Text('Lines'),
                icon: Icon(Icons.format_align_left),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) =>
                setState(() => _mode = selection.first),
          ),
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
                          'Reversed text',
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
              _mode,
              input.isEmpty
                  ? 'Enter text to reverse'
                  : '${input.runes.length} character(s)',
            ],
          ),
        ],
      ),
    );
  }
}
