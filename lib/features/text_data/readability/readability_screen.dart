import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class ReadabilityStats {
  const ReadabilityStats({
    required this.words,
    required this.sentences,
    required this.paragraphs,
    required this.characters,
    required this.charactersNoSpaces,
    required this.letters,
    required this.syllables,
    required this.complexWords,
    required this.readingTimeSeconds,
    required this.fleschReadingEase,
    required this.fleschKincaidGrade,
    required this.gunningFog,
    required this.smogIndex,
    required this.automatedReadabilityIndex,
    required this.colemanLiauIndex,
  });

  final int words;
  final int sentences;
  final int paragraphs;
  final int characters;
  final int charactersNoSpaces;
  final int letters;
  final int syllables;
  final int complexWords;
  final double readingTimeSeconds;
  final double fleschReadingEase;
  final double fleschKincaidGrade;
  final double gunningFog;
  final double smogIndex;
  final double automatedReadabilityIndex;
  final double colemanLiauIndex;

  String get difficultyLabel {
    if (words == 0) return 'No text';
    if (fleschReadingEase >= 90) return 'Very easy';
    if (fleschReadingEase >= 80) return 'Easy';
    if (fleschReadingEase >= 70) return 'Fairly easy';
    if (fleschReadingEase >= 60) return 'Standard';
    if (fleschReadingEase >= 50) return 'Fairly difficult';
    if (fleschReadingEase >= 30) return 'Difficult';
    return 'Very difficult';
  }

  String get readingTimeLabel {
    if (words == 0) return '0 sec';
    final seconds = math.max(1, readingTimeSeconds.ceil());
    if (seconds < 60) return '$seconds sec';
    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;
    return remaining == 0 ? '$minutes min' : '$minutes min $remaining sec';
  }
}

int countSyllables(String word) {
  final lower = word.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  if (lower.isEmpty) return 1;
  var groups = RegExp(r'[aeiouy]+').allMatches(lower).length;
  if (lower.endsWith('e') &&
      !lower.endsWith('le') &&
      lower.length > 2 &&
      groups > 1) {
    groups -= 1;
  }
  return math.max(1, groups);
}

ReadabilityStats analyzeReadability(String text) {
  if (text.trim().isEmpty) {
    return const ReadabilityStats(
      words: 0,
      sentences: 0,
      paragraphs: 0,
      characters: 0,
      charactersNoSpaces: 0,
      letters: 0,
      syllables: 0,
      complexWords: 0,
      readingTimeSeconds: 0,
      fleschReadingEase: 0,
      fleschKincaidGrade: 0,
      gunningFog: 0,
      smogIndex: 0,
      automatedReadabilityIndex: 0,
      colemanLiauIndex: 0,
    );
  }
  final wordMatches = RegExp(
    r"[A-Za-zÀ-ÿ0-9]+(?:['’\-][A-Za-zÀ-ÿ0-9]+)*",
  ).allMatches(text);
  final words = [for (final match in wordMatches) match.group(0)!];
  final wordCount = words.length;
  final sentenceEnders = RegExp(
    r"""[.!?]+(?=\s|["')]|$)""",
  ).allMatches(text).length;
  final sentenceCount = wordCount == 0
      ? 0
      : (sentenceEnders == 0 ? 1 : sentenceEnders);
  final paragraphs = text
      .split(RegExp(r'\n\s*\n'))
      .where((part) => part.trim().isNotEmpty)
      .length;
  final characters = text.runes.length;
  final charactersNoSpaces = text.replaceAll(RegExp(r'\s+'), '').runes.length;
  final letters = RegExp(r'[A-Za-zÀ-ÿ0-9]').allMatches(text).length;
  var syllables = 0;
  var complexWords = 0;
  for (final word in words) {
    final count = countSyllables(word);
    syllables += count;
    if (count >= 3) complexWords++;
  }
  final wordsPerSentence = wordCount == 0 ? 0.0 : wordCount / sentenceCount;
  final syllablesPerWord = wordCount == 0 ? 0.0 : syllables / wordCount;
  final flesch = 206.835 - 1.015 * wordsPerSentence - 84.6 * syllablesPerWord;
  final fkGrade = 0.39 * wordsPerSentence + 11.8 * syllablesPerWord - 15.59;
  final gunningFog =
      0.4 *
      (wordsPerSentence +
          100 * (wordCount == 0 ? 0 : complexWords / wordCount));
  final smog =
      1.0430 *
          math.sqrt(
            sentenceCount == 0 ? 0 : complexWords * (30 / sentenceCount),
          ) +
      3.1291;
  final ari = wordCount == 0
      ? 0.0
      : 4.71 * (letters / wordCount) + 0.5 * wordsPerSentence - 21.43;
  final colemanLiau = wordCount == 0
      ? 0.0
      : 0.0588 * (letters / wordCount * 100) -
            0.296 * (sentenceCount / wordCount * 100) -
            15.8;
  return ReadabilityStats(
    words: wordCount,
    sentences: sentenceCount,
    paragraphs: paragraphs,
    characters: characters,
    charactersNoSpaces: charactersNoSpaces,
    letters: letters,
    syllables: syllables,
    complexWords: complexWords,
    readingTimeSeconds: wordCount / 200 * 60,
    fleschReadingEase: flesch,
    fleschKincaidGrade: fkGrade,
    gunningFog: gunningFog,
    smogIndex: smog,
    automatedReadabilityIndex: ari,
    colemanLiauIndex: colemanLiau,
  );
}

class ReadabilityScreen extends StatefulWidget {
  const ReadabilityScreen({super.key});

  @override
  State<ReadabilityScreen> createState() => _ReadabilityScreenState();
}

class _ReadabilityScreenState extends State<ReadabilityScreen> {
  final _controller = TextEditingController();
  ReadabilityStats? _stats;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _analyze(String value) {
    setState(() {
      _stats = value.trim().isEmpty ? null : analyzeReadability(value);
    });
  }

  String _report(ReadabilityStats stats) => [
    'Words: ${stats.words}',
    'Sentences: ${stats.sentences}',
    'Paragraphs: ${stats.paragraphs}',
    'Syllables: ${stats.syllables}',
    'Reading time: ${stats.readingTimeLabel}',
    'Flesch Reading Ease: ${stats.fleschReadingEase.toStringAsFixed(1)}',
    'Flesch-Kincaid Grade: ${stats.fleschKincaidGrade.toStringAsFixed(1)}',
    'Gunning Fog: ${stats.gunningFog.toStringAsFixed(1)}',
    'SMOG Index: ${stats.smogIndex.toStringAsFixed(1)}',
    'ARI: ${stats.automatedReadabilityIndex.toStringAsFixed(1)}',
    'Coleman-Liau: ${stats.colemanLiauIndex.toStringAsFixed(1)}',
    'Difficulty: ${stats.difficultyLabel}',
  ].join('\n');

  String _score(double value) => math.max(0, value).toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = _stats;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Readability Analyzer'),
        actions: [
          if (stats != null) CopyButton(text: _report(stats), label: 'Report'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Measure word and syllable counts, reading time, Flesch scores, '
            'and grade-level readability estimates.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 6,
            maxLines: 12,
            onChanged: _analyze,
            decoration: const InputDecoration(
              labelText: 'Text input',
              hintText: 'Paste or type text to analyze...',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (stats == null)
            Text(
              'Enter some text to see readability scores.',
              style: theme.textTheme.bodySmall,
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _MetricRow(label: 'Words', value: '${stats.words}'),
                    _MetricRow(label: 'Sentences', value: '${stats.sentences}'),
                    _MetricRow(
                      label: 'Paragraphs',
                      value: '${stats.paragraphs}',
                    ),
                    _MetricRow(
                      label: 'Characters',
                      value: '${stats.characters}',
                    ),
                    _MetricRow(label: 'Syllables', value: '${stats.syllables}'),
                    _MetricRow(
                      label: 'Reading time',
                      value: stats.readingTimeLabel,
                    ),
                    _MetricRow(
                      label: 'Difficulty',
                      value: stats.difficultyLabel,
                    ),
                    _MetricRow(
                      label: 'Flesch Reading Ease',
                      value: stats.fleschReadingEase
                          .clamp(0, 100)
                          .toStringAsFixed(1),
                    ),
                    _MetricRow(
                      label: 'Flesch-Kincaid Grade',
                      value: _score(stats.fleschKincaidGrade),
                    ),
                    _MetricRow(
                      label: 'Gunning Fog',
                      value: _score(stats.gunningFog),
                    ),
                    _MetricRow(
                      label: 'SMOG Index',
                      value: _score(stats.smogIndex),
                    ),
                    _MetricRow(
                      label: 'ARI',
                      value: _score(stats.automatedReadabilityIndex),
                    ),
                    _MetricRow(
                      label: 'Coleman-Liau',
                      value: _score(stats.colemanLiauIndex),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
