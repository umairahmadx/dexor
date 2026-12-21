import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _wrapCollapsedText(String text, int width, bool breakLongWords) {
  final words = text
      .split(' ')
      .where((word) => word.isNotEmpty)
      .toList(growable: false);
  if (words.isEmpty) return '';
  final lines = <String>[];
  var current = '';
  for (final word in words) {
    if (word.length <= width) {
      if (current.isEmpty) {
        current = word;
      } else if (current.length + 1 + word.length <= width) {
        current = '$current $word';
      } else {
        lines.add(current);
        current = word;
      }
      continue;
    }
    if (!breakLongWords) {
      if (current.isNotEmpty) {
        lines.add(current);
        current = '';
      }
      lines.add(word);
      continue;
    }
    if (current.isNotEmpty) {
      lines.add(current);
      current = '';
    }
    var remaining = word;
    while (remaining.length > width) {
      lines.add(remaining.substring(0, width));
      remaining = remaining.substring(width);
    }
    current = remaining;
  }
  if (current.isNotEmpty) lines.add(current);
  return lines.join('\n');
}

/// Wraps text to [width] columns, optionally reflowing paragraphs or breaking
/// words longer than the requested width.
String wrapText(
  String input, {
  int width = 80,
  bool breakLongWords = false,
  bool reflow = true,
}) {
  if (width < 1 || width > 1000) {
    throw ArgumentError('Wrap width must be between 1 and 1000 characters.');
  }
  if (input.isEmpty) return '';
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  if (reflow) {
    final paragraphs = normalized.split(RegExp(r'\n[ \t]*\n'));
    return paragraphs
        .map((paragraph) {
          final collapsed = paragraph.trim().replaceAll(RegExp(r'\s+'), ' ');
          if (collapsed.isEmpty) return '';
          return _wrapCollapsedText(collapsed, width, breakLongWords);
        })
        .join('\n\n');
  }
  final lines = normalized.split('\n');
  return lines
      .map((line) {
        final collapsed = line.trim().replaceAll(RegExp(r'\s+'), ' ');
        if (collapsed.isEmpty) return '';
        return _wrapCollapsedText(collapsed, width, breakLongWords);
      })
      .join('\n');
}

class TextWrapperScreen extends StatefulWidget {
  const TextWrapperScreen({super.key});

  @override
  State<TextWrapperScreen> createState() => _TextWrapperScreenState();
}

class _TextWrapperScreenState extends State<TextWrapperScreen> {
  final _inputController = TextEditingController();
  final _widthController = TextEditingController(text: '80');
  bool _breakLongWords = false;
  bool _reflow = true;

  @override
  void dispose() {
    _inputController.dispose();
    _widthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text;
    final width = int.tryParse(_widthController.text.trim());
    final widthValid = width != null && width >= 1 && width <= 1000;
    var output = '';
    var error = '';
    if (input.isNotEmpty && !widthValid) {
      error = 'Width must be an integer between 1 and 1000.';
    } else if (input.isNotEmpty && widthValid) {
      output = wrapText(
        input,
        width: width,
        breakLongWords: _breakLongWords,
        reflow: _reflow,
      );
    }
    final outputLines = output.isEmpty ? 0 : output.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Text Wrapper')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Wrap text at a fixed column width for emails, code comments, or '
            'plain-text documents, with optional paragraph reflow.',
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
              hintText: 'Paste or type text to wrap…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _widthController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Width',
              helperText: 'Maximum characters per line (1–1000).',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Break long words'),
            subtitle: const Text('Split words longer than the target width.'),
            value: _breakLongWords,
            onChanged: (value) => setState(() => _breakLongWords = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Reflow paragraphs'),
            subtitle: const Text(
              'Join wrapped lines inside paragraphs; keep blank lines between.',
            ),
            value: _reflow,
            onChanged: (value) => setState(() => _reflow = value),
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
                          'Wrapped text',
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
              error.isNotEmpty
                  ? 'Invalid width'
                  : input.isEmpty
                  ? 'Enter text to wrap'
                  : '$outputLines line(s) at $width columns',
            ],
          ),
        ],
      ),
    );
  }
}
