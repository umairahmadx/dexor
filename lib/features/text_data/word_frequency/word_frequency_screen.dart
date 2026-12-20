import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const commonEnglishStopWords = <String>{
  'a',
  'an',
  'and',
  'are',
  'as',
  'at',
  'be',
  'but',
  'by',
  'for',
  'from',
  'has',
  'have',
  'he',
  'her',
  'his',
  'i',
  'in',
  'is',
  'it',
  'its',
  'of',
  'on',
  'or',
  'that',
  'the',
  'their',
  'them',
  'they',
  'this',
  'to',
  'was',
  'were',
  'will',
  'with',
  'you',
  'your',
  'we',
  'our',
  'us',
  'not',
  'no',
  'so',
  'if',
  'then',
  'than',
  'too',
  'can',
  'could',
  'should',
  'would',
  'about',
  'into',
  'over',
  'after',
  'before',
  'up',
  'down',
  'out',
  'all',
  'any',
  'each',
  'more',
  'most',
  'some',
  'such',
  'only',
  'own',
  'same',
  'very',
  'just',
  'do',
  'does',
  'did',
  'done',
  'been',
  'being',
  'had',
  'having',
  'which',
  'who',
  'whom',
  'whose',
  'what',
  'when',
  'where',
  'why',
  'how',
  'also',
};

class WordFrequency {
  const WordFrequency({
    required this.word,
    required this.count,
    required this.percentage,
  });

  final String word;
  final int count;
  final double percentage;
}

class WordFrequencyResult {
  const WordFrequencyResult({
    required this.entries,
    required this.totalWords,
    required this.uniqueWords,
  });

  final List<WordFrequency> entries;
  final int totalWords;
  final int uniqueWords;

  String asText() => entries
      .map(
        (entry) =>
            '${entry.word}: ${entry.count} (${entry.percentage.toStringAsFixed(1)}%)',
      )
      .join('\n');
}

final _wordPattern = RegExp(
  r"[A-Za-zÀ-ÖØ-öø-ÿ0-9]+(?:['’][A-Za-zÀ-ÖØ-öø-ÿ0-9]+)*",
);

/// Counts word frequencies with optional case folding, minimum length, stop
/// words, and entry limit.
WordFrequencyResult analyzeWordFrequency(
  String text, {
  bool caseSensitive = false,
  int minLength = 1,
  Set<String> stopWords = const {},
  int? limit,
}) {
  if (minLength < 1) {
    throw ArgumentError.value(minLength, 'minLength', 'Must be at least 1.');
  }
  final normalize = caseSensitive
      ? (String value) => value
      : (String value) => value.toLowerCase();
  final stops = stopWords.map(normalize).toSet();
  final counts = <String, int>{};
  var total = 0;
  for (final match in _wordPattern.allMatches(text)) {
    final raw = match.group(0)!;
    if (raw.length < minLength) continue;
    final key = normalize(raw);
    if (stops.contains(key)) continue;
    counts[key] = (counts[key] ?? 0) + 1;
    total++;
  }
  final allEntries =
      counts.entries
          .map(
            (entry) => WordFrequency(
              word: entry.key,
              count: entry.value,
              percentage: total == 0 ? 0 : entry.value * 100 / total,
            ),
          )
          .toList()
        ..sort((a, b) {
          final byCount = b.count.compareTo(a.count);
          if (byCount != 0) return byCount;
          return a.word.compareTo(b.word);
        });
  final entries = limit != null && limit > 0 && limit < allEntries.length
      ? allEntries.sublist(0, limit)
      : allEntries;
  return WordFrequencyResult(
    entries: entries,
    totalWords: total,
    uniqueWords: allEntries.length,
  );
}

class WordFrequencyScreen extends StatefulWidget {
  const WordFrequencyScreen({super.key});

  @override
  State<WordFrequencyScreen> createState() => _WordFrequencyScreenState();
}

class _WordFrequencyScreenState extends State<WordFrequencyScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _caseSensitive = false;
  bool _ignoreStopWords = true;
  int _minLength = 2;
  int _limit = 25;
  WordFrequencyResult? _result;

  void _analyze() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _result = null;
      });
      return;
    }
    try {
      final result = analyzeWordFrequency(
        _input,
        caseSensitive: _caseSensitive,
        minLength: _minLength,
        stopWords: _ignoreStopWords ? commonEnglishStopWords : const {},
        limit: _limit == 0 ? null : _limit,
      );
      setState(() {
        _result = result;
        _output = result.asText();
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _result = null;
        _error = 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Word Frequency Analyzer'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 150,
                  child: DropdownButtonFormField<int>(
                    initialValue: _limit,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Top words',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 10, child: Text('Top 10')),
                      DropdownMenuItem(value: 25, child: Text('Top 25')),
                      DropdownMenuItem(value: 50, child: Text('Top 50')),
                      DropdownMenuItem(value: 0, child: Text('All words')),
                    ],
                    onChanged: (value) {
                      setState(() => _limit = value ?? 25);
                      _analyze();
                    },
                  ),
                ),
                SizedBox(
                  width: 165,
                  child: DropdownButtonFormField<int>(
                    initialValue: _minLength,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Min word length',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('1 character')),
                      DropdownMenuItem(value: 2, child: Text('2 characters')),
                      DropdownMenuItem(value: 3, child: Text('3 characters')),
                      DropdownMenuItem(value: 4, child: Text('4 characters')),
                      DropdownMenuItem(value: 5, child: Text('5 characters')),
                    ],
                    onChanged: (value) {
                      setState(() => _minLength = value ?? 2);
                      _analyze();
                    },
                  ),
                ),
                FilterChip(
                  label: const Text('Ignore stop words'),
                  selected: _ignoreStopWords,
                  onSelected: (value) {
                    setState(() => _ignoreStopWords = value);
                    _analyze();
                  },
                ),
                FilterChip(
                  label: const Text('Case sensitive'),
                  selected: _caseSensitive,
                  onSelected: (value) {
                    setState(() => _caseSensitive = value);
                    _analyze();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Text input',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _input,
                        onChanged: (value) {
                          _input = value;
                          _analyze();
                        },
                        hint:
                            'Paste text to count word frequencies, top terms, and coverage.',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Word frequencies',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Word counts will appear here',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              if (_result == null)
                'Waiting for text'
              else
                '${_result!.totalWords} words · ${_result!.uniqueWords} unique',
              if (_result != null && _limit > 0) 'Top $_limit',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
