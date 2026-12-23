import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum TextShuffleMode { lines, words, characters }

List<T> _shuffledCopy<T>(List<T> items, int seed) {
  final result = List<T>.of(items);
  var state = (seed & 0x7fffffff) + 1;
  int nextIndex(int bound) {
    state = (state * 1103515245 + 12345) & 0x7fffffff;
    return state % bound;
  }

  for (var index = result.length - 1; index > 0; index--) {
    final swapIndex = nextIndex(index + 1);
    final temporary = result[index];
    result[index] = result[swapIndex];
    result[swapIndex] = temporary;
  }
  return result;
}

/// Deterministically shuffles lines, whitespace-separated words, or Unicode
/// characters using a seeded Fisher-Yates shuffle.
String shuffleText(
  String input, {
  TextShuffleMode mode = TextShuffleMode.lines,
  int seed = 42,
  bool removeEmptyLines = true,
}) {
  if (input.length > 200000) {
    throw ArgumentError('Shuffle input must be at most 200000 characters.');
  }
  if (input.isEmpty) return '';
  switch (mode) {
    case TextShuffleMode.lines:
      final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
      var lines = normalized.split('\n');
      if (removeEmptyLines) {
        lines = lines.where((line) => line.trim().isNotEmpty).toList();
      }
      return _shuffledCopy(lines, seed).join('\n');
    case TextShuffleMode.words:
      final words = input
          .split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty)
          .toList();
      return _shuffledCopy(words, seed).join(' ');
    case TextShuffleMode.characters:
      final characters = <String>[
        for (final rune in input.runes) String.fromCharCode(rune),
      ];
      return _shuffledCopy(characters, seed).join();
  }
}

class TextShuffleScreen extends StatefulWidget {
  const TextShuffleScreen({super.key});

  @override
  State<TextShuffleScreen> createState() => _TextShuffleScreenState();
}

class _TextShuffleScreenState extends State<TextShuffleScreen> {
  final _inputController = TextEditingController(
    text: 'First line\nSecond line\nThird line\nFourth line\nFifth line',
  );
  final _seedController = TextEditingController(text: '42');
  TextShuffleMode _mode = TextShuffleMode.lines;
  bool _removeEmptyLines = true;

  @override
  void dispose() {
    _inputController.dispose();
    _seedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final seed = int.tryParse(_seedController.text.trim());
    String? output;
    String? error;
    if (seed == null) {
      error = 'Seed must be a whole number.';
    } else {
      try {
        output = shuffleText(
          _inputController.text,
          mode: _mode,
          seed: seed,
          removeEmptyLines: _removeEmptyLines,
        );
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Text Shuffler')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Randomize lists reproducibly by shuffling lines, words, or '
            'characters with a seed you can share.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<TextShuffleMode>(
            segments: const [
              ButtonSegment(value: TextShuffleMode.lines, label: Text('Lines')),
              ButtonSegment(value: TextShuffleMode.words, label: Text('Words')),
              ButtonSegment(
                value: TextShuffleMode.characters,
                label: Text('Characters'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) =>
                setState(() => _mode = selection.first),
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
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _seedController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Seed',
              helperText: 'Same seed produces the same order.',
              border: OutlineInputBorder(),
            ),
          ),
          if (_mode == TextShuffleMode.lines)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Remove empty lines'),
              value: _removeEmptyLines,
              onChanged: (value) => setState(() => _removeEmptyLines = value),
            ),
          if (error != null) ...[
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
                          'Shuffled text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output ?? '',
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 6,
                    maxLines: 18,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _mode.name,
              'seed $seed',
              '${(output?.length ?? 0)} char(s)',
            ],
          ),
        ],
      ),
    );
  }
}
