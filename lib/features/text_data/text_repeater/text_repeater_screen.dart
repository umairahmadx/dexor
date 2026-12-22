import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const textRepeaterSeparators = <String, String>{
  'newline': '\n',
  'space': ' ',
  'comma': ', ',
  'semicolon': '; ',
  'pipe': ' | ',
  'none': '',
};

const textRepeaterSeparatorLabels = <String, String>{
  'newline': 'New line',
  'space': 'Space',
  'comma': 'Comma + space',
  'semicolon': 'Semicolon + space',
  'pipe': 'Pipe with spaces',
  'none': 'None',
};

/// Repeats [input] [times] times joined by [separator].
String repeatText(String input, {int times = 3, String separator = '\n'}) {
  if (times < 1 || times > 10000) {
    throw ArgumentError('Repeat count must be between 1 and 10000.');
  }
  if (input.isEmpty) return '';
  final totalLength =
      (input.length + separator.length) * times - separator.length;
  if (totalLength > 5000000) {
    throw ArgumentError('Result would exceed 5,000,000 characters.');
  }
  return List<String>.filled(times, input).join(separator);
}

class TextRepeaterScreen extends StatefulWidget {
  const TextRepeaterScreen({super.key});

  @override
  State<TextRepeaterScreen> createState() => _TextRepeaterScreenState();
}

class _TextRepeaterScreenState extends State<TextRepeaterScreen> {
  final _inputController = TextEditingController(text: 'Hello Dexor');
  final _countController = TextEditingController(text: '3');
  String _separatorId = 'newline';

  @override
  void dispose() {
    _inputController.dispose();
    _countController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text;
    final count = int.tryParse(_countController.text.trim());
    final separator = textRepeaterSeparators[_separatorId]!;
    var output = '';
    var error = '';
    if (count == null) {
      error = 'Enter a whole-number repeat count.';
    } else {
      try {
        output = repeatText(input, times: count, separator: separator);
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Text Repeater')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Repeat any text or line a chosen number of times with selectable '
            'newline, space, comma, semicolon, pipe, or empty separators.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Text input',
              hintText: 'Paste or type text to repeat…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _countController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Count',
              helperText: '1–10000 repetitions.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _separatorId,
            decoration: const InputDecoration(
              labelText: 'Separator',
              border: OutlineInputBorder(),
            ),
            items: textRepeaterSeparatorLabels.entries
                .map(
                  (entry) => DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _separatorId = value ?? 'newline'),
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
                          'Repeated text',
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
                    maxLines: 14,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Check settings'
                  : '${count ?? 0} repetition(s)',
              '${output.runes.length} character(s)',
            ],
          ),
        ],
      ),
    );
  }
}
