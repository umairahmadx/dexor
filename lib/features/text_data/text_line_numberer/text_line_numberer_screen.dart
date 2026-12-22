import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Prefixes each line of [input] with sequential line numbers.
String numberTextLines(
  String input, {
  int start = 1,
  int step = 1,
  int padding = 0,
  String separator = ': ',
  bool skipBlankLines = false,
  bool zeroPad = false,
}) {
  if (start < 0 || start > 1000000) {
    throw ArgumentError('Start number must be between 0 and 1,000,000.');
  }
  if (step < 1 || step > 10000) {
    throw ArgumentError('Step must be between 1 and 10,000.');
  }
  if (padding < 0 || padding > 12) {
    throw ArgumentError('Minimum digits must be between 0 and 12.');
  }
  if (separator.contains('\n') || separator.contains('\r')) {
    throw ArgumentError('Separator cannot contain line breaks.');
  }
  if (separator.length > 10) {
    throw ArgumentError('Separator must be 10 characters or fewer.');
  }
  if (input.isEmpty) return '';
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n');
  if (normalized.endsWith('\n') && lines.isNotEmpty) {
    lines.removeLast();
  }
  final numbers = <int>[];
  final contents = <String>[];
  var current = start;
  for (final line in lines) {
    if (skipBlankLines && line.trim().isEmpty) continue;
    numbers.add(current);
    contents.add(line);
    current += step;
  }
  if (numbers.isEmpty) return '';
  final width = padding == 0 ? numbers.last.toString().length : padding;
  final output = <String>[];
  for (var index = 0; index < numbers.length; index++) {
    final label = zeroPad
        ? numbers[index].toString().padLeft(width, '0')
        : numbers[index].toString().padLeft(width);
    output.add('$label$separator${contents[index]}');
  }
  return output.join('\n');
}

class TextLineNumbererScreen extends StatefulWidget {
  const TextLineNumbererScreen({super.key});

  @override
  State<TextLineNumbererScreen> createState() => _TextLineNumbererScreenState();
}

class _TextLineNumbererScreenState extends State<TextLineNumbererScreen> {
  final _inputController = TextEditingController(
    text: 'Alpha\nBeta\nGamma\nDelta',
  );
  final _startController = TextEditingController(text: '1');
  final _stepController = TextEditingController(text: '1');
  final _paddingController = TextEditingController(text: '0');
  final _separatorController = TextEditingController(text: ': ');
  bool _skipBlankLines = false;
  bool _zeroPad = false;

  @override
  void dispose() {
    _inputController.dispose();
    _startController.dispose();
    _stepController.dispose();
    _paddingController.dispose();
    _separatorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = int.tryParse(_startController.text.trim());
    final step = int.tryParse(_stepController.text.trim());
    final padding = int.tryParse(_paddingController.text.trim());
    var output = '';
    var error = '';
    if (start == null || step == null || padding == null) {
      error = 'Start, step, and minimum digits must be whole numbers.';
    } else {
      try {
        output = numberTextLines(
          _inputController.text,
          start: start,
          step: step,
          padding: padding,
          separator: _separatorController.text,
          skipBlankLines: _skipBlankLines,
          zeroPad: _zeroPad,
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final lineCount = output.isEmpty ? 0 : output.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Text Line Numberer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Prefix each line with sequential numbers for logs, code excerpts, '
            'and numbered lists with configurable start, step, and padding.',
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
              hintText: 'Paste or type lines to number…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _startController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Start number',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _stepController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Step',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _paddingController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Minimum digits',
                    helperText: '0 auto-sizes; otherwise 1–12.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _separatorController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Separator',
                    helperText: 'Text placed after each number.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Skip blank lines'),
            subtitle: const Text(
              'Drops empty lines and does not increment their numbers.',
            ),
            value: _skipBlankLines,
            onChanged: (value) => setState(() => _skipBlankLines = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Zero-pad numbers'),
            subtitle: const Text(
              'Uses leading zeros instead of leading spaces.',
            ),
            value: _zeroPad,
            onChanged: (value) => setState(() => _zeroPad = value),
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
                          'Numbered text',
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
              '$lineCount line(s)',
              'Start ${start ?? '?'}',
              'Step ${step ?? '?'}',
              _zeroPad ? 'Zero-padded' : 'Space-padded',
            ],
          ),
        ],
      ),
    );
  }
}
