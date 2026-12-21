import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _stopWords = <String>{
  'a',
  'about',
  'above',
  'after',
  'again',
  'against',
  'all',
  'also',
  'am',
  'an',
  'and',
  'any',
  'are',
  'as',
  'at',
  'be',
  'because',
  'been',
  'before',
  'being',
  'below',
  'between',
  'both',
  'but',
  'by',
  'can',
  'could',
  'did',
  'do',
  'does',
  'doing',
  'down',
  'during',
  'each',
  'few',
  'for',
  'from',
  'further',
  'had',
  'has',
  'have',
  'having',
  'he',
  'her',
  'here',
  'hers',
  'herself',
  'him',
  'himself',
  'his',
  'how',
  'i',
  'if',
  'in',
  'into',
  'is',
  'it',
  'its',
  'itself',
  'just',
  'me',
  'more',
  'most',
  'my',
  'myself',
  'no',
  'nor',
  'not',
  'now',
  'of',
  'off',
  'on',
  'once',
  'only',
  'or',
  'other',
  'our',
  'ours',
  'ourselves',
  'out',
  'over',
  'own',
  'same',
  'she',
  'should',
  'so',
  'some',
  'such',
  'than',
  'that',
  'the',
  'their',
  'theirs',
  'them',
  'themselves',
  'then',
  'there',
  'these',
  'they',
  'this',
  'those',
  'through',
  'to',
  'too',
  'under',
  'until',
  'up',
  'very',
  'was',
  'we',
  'were',
  'what',
  'when',
  'where',
  'which',
  'while',
  'who',
  'whom',
  'why',
  'will',
  'with',
  'would',
  'you',
  'your',
  'yours',
  'yourself',
  'yourselves',
};

const _abbreviations = <String>{
  'mr',
  'mrs',
  'ms',
  'dr',
  'prof',
  'sr',
  'jr',
  'st',
  'vs',
  'etc',
  'e.g',
  'i.e',
};

final _wordPattern = RegExp(r"[A-Za-z0-9']+");
final _whitespacePattern = RegExp(r'\s+');

/// Splits text into normalized sentences across punctuation and line breaks.
List<String> splitTextSentences(String input) {
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final sentences = <String>[];
  final buffer = StringBuffer();

  void flush() {
    final text = buffer.toString().trim().replaceAll(_whitespacePattern, ' ');
    if (text.isNotEmpty) sentences.add(text);
    buffer.clear();
  }

  var index = 0;
  while (index < normalized.length) {
    final char = normalized[index];
    if (char == '\n') {
      flush();
      index++;
      continue;
    }
    buffer.write(char);
    if (char == '.' || char == '!' || char == '?') {
      var cursor = index + 1;
      while (cursor < normalized.length &&
          (normalized[cursor] == '.' ||
              normalized[cursor] == '!' ||
              normalized[cursor] == '?')) {
        buffer.write(normalized[cursor]);
        cursor++;
      }
      if (char == '.') {
        final before = normalized.substring(0, index);
        final match = RegExp(r'([A-Za-z.]+)$').firstMatch(before);
        final token = match?.group(1)?.toLowerCase();
        if (token != null && _abbreviations.contains(token)) {
          index = cursor;
          continue;
        }
      }
      if (cursor >= normalized.length ||
          _whitespacePattern.hasMatch(normalized[cursor])) {
        flush();
        while (cursor < normalized.length &&
            (normalized[cursor] == ' ' || normalized[cursor] == '\t')) {
          cursor++;
        }
        index = cursor;
        continue;
      }
      index = cursor;
      continue;
    }
    index++;
  }
  flush();
  return sentences;
}

/// Extracts the highest-scoring sentences in original document order.
String summarizeText(String input, {int maxSentences = 3}) {
  if (maxSentences < 1) {
    throw ArgumentError('Maximum sentences must be at least 1.');
  }
  final sentences = splitTextSentences(input);
  if (sentences.isEmpty) return '';
  if (sentences.length <= maxSentences) return sentences.join(' ');
  final frequencies = <String, int>{};
  final sentenceTokens = <List<String>>[];
  for (final sentence in sentences) {
    final tokens = _wordPattern
        .allMatches(sentence.toLowerCase())
        .map((match) => match.group(0)!)
        .where((word) => word.length > 1 && !_stopWords.contains(word))
        .toList();
    sentenceTokens.add(tokens);
    for (final token in tokens) {
      frequencies[token] = (frequencies[token] ?? 0) + 1;
    }
  }
  if (frequencies.isEmpty) {
    return sentences.take(maxSentences).join(' ');
  }
  final scores = <int, double>{};
  for (var i = 0; i < sentences.length; i++) {
    final tokens = sentenceTokens[i];
    var sum = 0.0;
    for (final token in tokens) {
      sum += frequencies[token] ?? 0;
    }
    var score = tokens.isEmpty ? 0.0 : sum / math.sqrt(tokens.length);
    if (i == 0) score *= 1.1;
    scores[i] = score;
  }
  final order = List<int>.generate(sentences.length, (index) => index);
  order.sort((a, b) {
    final comparison = scores[b]!.compareTo(scores[a]!);
    if (comparison != 0) return comparison;
    return a.compareTo(b);
  });
  final selected = order.take(maxSentences).toList()..sort();
  return selected.map((index) => sentences[index]).join(' ');
}

class TextSummarizerScreen extends StatefulWidget {
  const TextSummarizerScreen({super.key});

  @override
  State<TextSummarizerScreen> createState() => _TextSummarizerScreenState();
}

class _TextSummarizerScreenState extends State<TextSummarizerScreen> {
  String _input =
      'Cats are popular pets that live in many homes around the world. '
      'Quantum computing uses qubits for complex calculations and simulations. '
      'Cats chase mice and enjoy sleeping in sunny spots. '
      'Bananas grow in tropical climates and are a common snack. '
      'Quantum algorithms use qubits and quantum gates for complex tasks.';
  double _maxSentences = 3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = summarizeText(_input, maxSentences: _maxSentences.round());
    final sourceWords = _input.trim().isEmpty
        ? 0
        : _input.trim().split(_whitespacePattern).length;
    final summaryWords = summary.trim().isEmpty
        ? 0
        : summary.trim().split(_whitespacePattern).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Text Summarizer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Create an offline extractive summary by scoring sentences with '
            'word frequency while preserving the original sentence order.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Text('Source text', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          ThemedCodeEditor(
            initialValue: _input,
            onChanged: (value) => setState(() => _input = value),
            minLines: 9,
            maxLines: 18,
            hint: 'Paste an article or notes here…',
          ),
          const SizedBox(height: 12),
          Text(
            'Max sentences: ${_maxSentences.round()}',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _maxSentences,
            min: 1,
            max: 10,
            divisions: 9,
            label: '${_maxSentences.round()}',
            onChanged: (value) => setState(() => _maxSentences = value),
          ),
          const SizedBox(height: 4),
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
                          'Summary',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: summary),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: summary,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 4,
                    maxLines: 10,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '$sourceWords → $summaryWords words',
              '${summary.isEmpty ? 0 : splitTextSentences(summary).length} sentence(s)',
            ],
          ),
        ],
      ),
    );
  }
}
