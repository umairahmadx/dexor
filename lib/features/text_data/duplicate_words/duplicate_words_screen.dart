import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

final _wordPattern = RegExp(r"[A-Za-z0-9]+(?:['’][A-Za-z0-9]+)?");
final _newlinePattern = RegExp('\n');

class DuplicateWordMatch {
  const DuplicateWordMatch({
    required this.firstWord,
    required this.secondWord,
    required this.firstLine,
    required this.firstColumn,
    required this.secondLine,
    required this.secondColumn,
  });

  final String firstWord;
  final String secondWord;
  final int firstLine;
  final int firstColumn;
  final int secondLine;
  final int secondColumn;

  String get reportLine =>
      'Line $firstLine:$firstColumn "$firstWord" repeats at '
      'Line $secondLine:$secondColumn "$secondWord"';
}

class DuplicateWordResult {
  const DuplicateWordResult({required this.wordCount, required this.matches});

  final int wordCount;
  final List<DuplicateWordMatch> matches;
}

List<int> _buildLineStarts(String input) {
  final starts = <int>[0];
  for (final match in _newlinePattern.allMatches(input)) {
    starts.add(match.end);
  }
  return starts;
}

int _lineIndexForOffset(List<int> starts, int offset) {
  var low = 0;
  var high = starts.length - 1;
  while (low <= high) {
    final mid = (low + high) >> 1;
    if (starts[mid] <= offset) {
      low = mid + 1;
    } else {
      high = mid - 1;
    }
  }
  return math.max(0, high);
}

/// Finds consecutive repeated words with 1-based line and column positions.
DuplicateWordResult findDuplicateWords(String input, {bool ignoreCase = true}) {
  if (input.length > 300000) {
    throw ArgumentError('Input must be 300,000 characters or fewer.');
  }
  final words = _wordPattern.allMatches(input).toList(growable: false);
  if (words.length < 2) {
    return DuplicateWordResult(wordCount: words.length, matches: const []);
  }
  final lineStarts = _buildLineStarts(input);
  final matches = <DuplicateWordMatch>[];
  for (var index = 1; index < words.length; index++) {
    final previous = words[index - 1];
    final current = words[index];
    final between = input.substring(previous.end, current.start);
    if (!RegExp(r'^\s+$').hasMatch(between)) continue;
    final firstWord = previous.group(0)!;
    final secondWord = current.group(0)!;
    final firstKey = ignoreCase ? firstWord.toLowerCase() : firstWord;
    final secondKey = ignoreCase ? secondWord.toLowerCase() : secondWord;
    if (firstKey != secondKey) continue;
    final firstLineIndex = _lineIndexForOffset(lineStarts, previous.start);
    final secondLineIndex = _lineIndexForOffset(lineStarts, current.start);
    matches.add(
      DuplicateWordMatch(
        firstWord: firstWord,
        secondWord: secondWord,
        firstLine: firstLineIndex + 1,
        firstColumn: previous.start - lineStarts[firstLineIndex] + 1,
        secondLine: secondLineIndex + 1,
        secondColumn: current.start - lineStarts[secondLineIndex] + 1,
      ),
    );
  }
  return DuplicateWordResult(
    wordCount: words.length,
    matches: List<DuplicateWordMatch>.unmodifiable(matches),
  );
}

class DuplicateWordFinderScreen extends StatefulWidget {
  const DuplicateWordFinderScreen({super.key});

  @override
  State<DuplicateWordFinderScreen> createState() =>
      _DuplicateWordFinderScreenState();
}

class _DuplicateWordFinderScreenState extends State<DuplicateWordFinderScreen> {
  final _inputController = TextEditingController(
    text: 'The the cat sat sat.\nNo no no!\nHello, hello is fine.',
  );
  bool _ignoreCase = true;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var result = const DuplicateWordResult(wordCount: 0, matches: []);
    var error = '';
    try {
      result = findDuplicateWords(
        _inputController.text,
        ignoreCase: _ignoreCase,
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final report = result.matches.map((match) => match.reportLine).join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Duplicate Word Finder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Find consecutive repeated words such as "the the" with line and '
            'column positions to catch accidental duplicates while proofreading.',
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
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ignore case'),
            subtitle: const Text('Treat "The" and "the" as the same word.'),
            value: _ignoreCase,
            onChanged: (value) => setState(() => _ignoreCase = value),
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
                          'Duplicate words',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (result.matches.isEmpty)
                    Text(
                      'No consecutive duplicate words found.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final match in result.matches)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          match.reportLine,
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${result.wordCount} word(s)',
              '${result.matches.length} match(es)',
              _ignoreCase ? 'case-insensitive' : 'case-sensitive',
            ],
          ),
        ],
      ),
    );
  }
}
