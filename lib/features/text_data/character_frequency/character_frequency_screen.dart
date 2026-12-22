import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class CharacterFrequencyEntry {
  const CharacterFrequencyEntry({
    required this.character,
    required this.codePoint,
    required this.count,
    required this.percentage,
  });

  final String character;
  final int codePoint;
  final int count;
  final double percentage;
}

class CharacterFrequencyStats {
  const CharacterFrequencyStats({
    required this.totalCharacters,
    required this.uniqueCharacters,
    required this.letterCount,
    required this.digitCount,
    required this.whitespaceCount,
    required this.symbolCount,
    required this.frequencies,
  });

  final int totalCharacters;
  final int uniqueCharacters;
  final int letterCount;
  final int digitCount;
  final int whitespaceCount;
  final int symbolCount;
  final List<CharacterFrequencyEntry> frequencies;
}

String characterFrequencyLabel(String character) => switch (character) {
  ' ' => '(space)',
  '\t' => '\\t',
  '\n' => '\\n',
  '\r' => '\\r',
  _ => character,
};

/// Counts every character, category, and frequency percentage in [input].
CharacterFrequencyStats analyzeCharacterFrequencies(
  String input, {
  bool ignoreCase = false,
  bool ignoreWhitespace = false,
}) {
  if (input.length > 200000) {
    throw ArgumentError('Input must be 200,000 characters or fewer.');
  }
  final counts = <int, int>{};
  var total = 0;
  var letters = 0;
  var digits = 0;
  var whitespace = 0;
  var symbols = 0;
  for (final rune in input.runes) {
    var character = String.fromCharCode(rune);
    if (ignoreWhitespace && RegExp(r'\s').hasMatch(character)) continue;
    if (ignoreCase) character = character.toLowerCase();
    final codePoint = character.runes.first;
    total++;
    if ((codePoint >= 65 && codePoint <= 90) ||
        (codePoint >= 97 && codePoint <= 122)) {
      letters++;
    } else if (codePoint >= 48 && codePoint <= 57) {
      digits++;
    } else if (RegExp(r'\s').hasMatch(character)) {
      whitespace++;
    } else {
      symbols++;
    }
    counts[codePoint] = (counts[codePoint] ?? 0) + 1;
  }
  final frequencies =
      [
        for (final entry in counts.entries)
          CharacterFrequencyEntry(
            character: String.fromCharCode(entry.key),
            codePoint: entry.key,
            count: entry.value,
            percentage: total == 0 ? 0 : entry.value / total * 100,
          ),
      ]..sort(
        (a, b) => a.count != b.count
            ? b.count.compareTo(a.count)
            : a.codePoint.compareTo(b.codePoint),
      );
  return CharacterFrequencyStats(
    totalCharacters: total,
    uniqueCharacters: counts.length,
    letterCount: letters,
    digitCount: digits,
    whitespaceCount: whitespace,
    symbolCount: symbols,
    frequencies: frequencies,
  );
}

class CharacterFrequencyScreen extends StatefulWidget {
  const CharacterFrequencyScreen({super.key});

  @override
  State<CharacterFrequencyScreen> createState() =>
      _CharacterFrequencyScreenState();
}

class _CharacterFrequencyScreenState extends State<CharacterFrequencyScreen> {
  final _inputController = TextEditingController(text: 'Hello World! 123');
  bool _ignoreCase = false;
  bool _ignoreWhitespace = false;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    CharacterFrequencyStats? stats;
    var error = '';
    try {
      stats = analyzeCharacterFrequencies(
        _inputController.text,
        ignoreCase: _ignoreCase,
        ignoreWhitespace: _ignoreWhitespace,
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final output = stats == null
        ? ''
        : stats.frequencies
              .map(
                (entry) =>
                    '${characterFrequencyLabel(entry.character)}: '
                    '${entry.count} (${entry.percentage.toStringAsFixed(1)}%)',
              )
              .join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Character Frequency Analyzer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Count character occurrences, percentages, and letter, digit, '
            'whitespace, and symbol totals for text analysis.',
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
              hintText: 'Paste text to analyze…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ignore case'),
            subtitle: const Text('Merges uppercase and lowercase letters.'),
            value: _ignoreCase,
            onChanged: (value) => setState(() => _ignoreCase = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ignore whitespace'),
            subtitle: const Text('Skips spaces, tabs, and newlines.'),
            value: _ignoreWhitespace,
            onChanged: (value) => setState(() => _ignoreWhitespace = value),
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
                          'Character frequencies',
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
                    maxLines: 20,
                  ),
                ],
              ),
            ),
          ),
          if (stats != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Summary',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _FrequencySummaryRow(
                      label: 'Total characters',
                      value: '${stats.totalCharacters}',
                    ),
                    _FrequencySummaryRow(
                      label: 'Unique characters',
                      value: '${stats.uniqueCharacters}',
                    ),
                    _FrequencySummaryRow(
                      label: 'Letters',
                      value: '${stats.letterCount}',
                    ),
                    _FrequencySummaryRow(
                      label: 'Digits',
                      value: '${stats.digitCount}',
                    ),
                    _FrequencySummaryRow(
                      label: 'Whitespace',
                      value: '${stats.whitespaceCount}',
                    ),
                    _FrequencySummaryRow(
                      label: 'Symbols',
                      value: '${stats.symbolCount}',
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          ToolStatusBar(
            info: stats == null
                ? ['Awaiting text']
                : [
                    '${stats.totalCharacters} char(s)',
                    '${stats.uniqueCharacters} unique',
                    '${stats.frequencies.length} entries',
                  ],
          ),
        ],
      ),
    );
  }
}

class _FrequencySummaryRow extends StatelessWidget {
  const _FrequencySummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
