import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _truncateSingle(
  String text, {
  required int maxLength,
  required String suffix,
  required bool wordBoundary,
}) {
  if (text.length <= maxLength) return text;
  final cutoff = maxLength - suffix.length;
  if (cutoff <= 0) return suffix;
  var slice = text.substring(0, cutoff);
  if (wordBoundary &&
      cutoff < text.length &&
      !RegExp(r'\s').hasMatch(text[cutoff])) {
    final lastWhitespace = slice.lastIndexOf(RegExp(r'\s'));
    if (lastWhitespace > 0) {
      slice = slice.substring(0, lastWhitespace).trimRight();
    }
  }
  return '$slice$suffix';
}

/// Shortens text to [maxLength] code units with [suffix] at the cut point.
String truncateText(
  String input, {
  int maxLength = 80,
  String suffix = '…',
  bool wordBoundary = true,
  bool perLine = false,
}) {
  if (maxLength < 1 || maxLength > 10000) {
    throw ArgumentError('Max length must be between 1 and 10,000.');
  }
  if (suffix.length > maxLength) {
    throw ArgumentError('Suffix must be no longer than the max length.');
  }
  if (suffix.contains('\n') || suffix.contains('\r')) {
    throw ArgumentError('Suffix cannot contain line breaks.');
  }
  if (input.isEmpty) return '';
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  if (perLine) {
    return normalized
        .split('\n')
        .map(
          (line) => _truncateSingle(
            line,
            maxLength: maxLength,
            suffix: suffix,
            wordBoundary: wordBoundary,
          ),
        )
        .join('\n');
  }
  return _truncateSingle(
    normalized,
    maxLength: maxLength,
    suffix: suffix,
    wordBoundary: wordBoundary,
  );
}

class TextTruncatorScreen extends StatefulWidget {
  const TextTruncatorScreen({super.key});

  @override
  State<TextTruncatorScreen> createState() => _TextTruncatorScreenState();
}

class _TextTruncatorScreenState extends State<TextTruncatorScreen> {
  final _inputController = TextEditingController(
    text:
        'Dexor is an offline-first toolbox for developers, designers, and '
        'everyday data tasks. Every tool runs locally on your device.',
  );
  final _maxLengthController = TextEditingController(text: '80');
  final _suffixController = TextEditingController(text: '…');
  bool _wordBoundary = true;
  bool _perLine = false;

  @override
  void dispose() {
    _inputController.dispose();
    _maxLengthController.dispose();
    _suffixController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxLength = int.tryParse(_maxLengthController.text.trim());
    var output = '';
    var error = '';
    if (maxLength == null) {
      error = 'Max length must be a whole number.';
    } else {
      try {
        output = truncateText(
          _inputController.text,
          maxLength: maxLength,
          suffix: _suffixController.text,
          wordBoundary: _wordBoundary,
          perLine: _perLine,
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final lineCount = output.isEmpty ? 0 : output.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Text Truncator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Shorten text to a maximum length with a custom suffix, optional '
            'word-boundary trimming, and per-line truncation.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Text input',
              hintText: 'Paste text to truncate…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _maxLengthController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Max length',
                    helperText: '1–10,000 characters.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _suffixController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Suffix',
                    helperText: 'Appended when text is cut.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Respect word boundaries'),
            subtitle: const Text('Avoids cutting a word in the middle.'),
            value: _wordBoundary,
            onChanged: (value) => setState(() => _wordBoundary = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Truncate each line'),
            subtitle: const Text('Applies the limit to every line separately.'),
            value: _perLine,
            onChanged: (value) => setState(() => _perLine = value),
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
                          'Truncated text',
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
              '${output.length} char(s)',
              '$lineCount line(s)',
              output.length < _inputController.text.length
                  ? 'Truncated'
                  : 'Unchanged',
            ],
          ),
        ],
      ),
    );
  }
}
