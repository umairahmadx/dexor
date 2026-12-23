import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class AnagramGroup {
  const AnagramGroup(this.words);

  final List<String> words;

  String get reportLine => words.join(', ');
}

final _anagramWordPattern = RegExp(r'[A-Za-z]+');

String _anagramKey(String word, bool ignoreCase) {
  final letters = (ignoreCase ? word.toLowerCase() : word).split('');
  letters.sort();
  return letters.join();
}

/// Groups words that are anagrams of each other. Duplicate spellings are
/// counted once, and groups of fewer than two distinct words are omitted.
List<AnagramGroup> findAnagramGroups(
  String input, {
  int minLength = 2,
  bool ignoreCase = true,
}) {
  if (input.length > 100000) {
    throw ArgumentError('Anagram input must be at most 100000 characters.');
  }
  if (minLength < 1 || minLength > 50) {
    throw ArgumentError('Minimum word length must be between 1 and 50.');
  }
  final grouped = <String, List<String>>{};
  final seenWords = <String, Set<String>>{};
  for (final match in _anagramWordPattern.allMatches(input)) {
    final word = match.group(0)!;
    if (word.length < minLength) continue;
    final key = _anagramKey(word, ignoreCase);
    final normalizedWord = ignoreCase ? word.toLowerCase() : word;
    final seen = seenWords.putIfAbsent(key, () => <String>{});
    if (!seen.add(normalizedWord)) continue;
    grouped.putIfAbsent(key, () => <String>[]).add(word);
  }
  final groups = <AnagramGroup>[
    for (final words in grouped.values)
      if (words.length >= 2) AnagramGroup(List<String>.unmodifiable(words)),
  ];
  groups.sort((a, b) {
    final comparison = a.words.first.toLowerCase().compareTo(
      b.words.first.toLowerCase(),
    );
    if (comparison != 0) return comparison;
    return a.words.first.compareTo(b.words.first);
  });
  return List<AnagramGroup>.unmodifiable(groups);
}

class AnagramFinderScreen extends StatefulWidget {
  const AnagramFinderScreen({super.key});

  @override
  State<AnagramFinderScreen> createState() => _AnagramFinderScreenState();
}

class _AnagramFinderScreenState extends State<AnagramFinderScreen> {
  final _inputController = TextEditingController(
    text: 'Listen, SILENT! enlist inlets\ncat act tac\nDog god\nUnique',
  );
  final _minLengthController = TextEditingController(text: '2');
  bool _ignoreCase = true;

  @override
  void dispose() {
    _inputController.dispose();
    _minLengthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final minLength = int.tryParse(_minLengthController.text.trim());
    var groups = const <AnagramGroup>[];
    String? error;
    if (minLength == null) {
      error = 'Minimum length must be a whole number.';
    } else {
      try {
        groups = findAnagramGroups(
          _inputController.text,
          minLength: minLength,
          ignoreCase: _ignoreCase,
        );
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final wordCount = _anagramWordPattern
        .allMatches(_inputController.text)
        .length;
    final report = groups.map((group) => group.reportLine).join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Anagram Finder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Find groups of words that use exactly the same letters, ignoring '
            'punctuation and optionally letter case.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Words',
              helperText:
                  'Paste words separated by spaces, commas, or newlines.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minLengthController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Minimum length',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ignore case'),
                  value: _ignoreCase,
                  onChanged: (value) => setState(() => _ignoreCase = value),
                ),
              ),
            ],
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
                          'Anagram groups',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (groups.isEmpty)
                    Text(
                      'No anagram groups found.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final group in groups)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: SelectableText(
                          group.reportLine,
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
              '$wordCount word(s)',
              '${groups.length} group(s)',
              _ignoreCase ? 'case-insensitive' : 'case-sensitive',
            ],
          ),
        ],
      ),
    );
  }
}
