import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SentenceSplitResult {
  const SentenceSplitResult({required this.sentences, required this.wordCount});

  final List<String> sentences;
  final int wordCount;

  double get averageWordsPerSentence =>
      sentences.isEmpty ? 0 : wordCount / sentences.length;

  String get spacedText => sentences.join('\n');
}

const _sentenceAbbreviations = <String>{
  'mr',
  'mrs',
  'ms',
  'dr',
  'prof',
  'sr',
  'jr',
  'st',
  'vs',
  'fig',
  'no',
  'vol',
  'inc',
  'ltd',
  'co',
  'e.g',
  'i.e',
  'u.s',
  'u.k',
};

const _terminalAbbreviations = <String>{'p.m', 'a.m', 'etc'};

bool _isSentenceWhitespace(String character) =>
    character == ' ' ||
    character == '\t' ||
    character == '\n' ||
    character == '\r' ||
    character == '\f';

/// Splits prose into sentences while respecting common abbreviations and quotes.
SentenceSplitResult splitSentences(String input) {
  if (input.length > 300000) {
    throw ArgumentError('Input must be 300,000 characters or fewer.');
  }
  final text = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final sentences = <String>[];
  final buffer = StringBuffer();
  var index = 0;

  bool dotSuppressesSplit(int dotIndex, int afterPunctuation) {
    var start = dotIndex - 1;
    while (start >= 0 && RegExp(r'[A-Za-z.]').hasMatch(text[start])) {
      start--;
    }
    final token = text.substring(start + 1, dotIndex);
    if (token.isEmpty) return false;
    final lower = token.toLowerCase();
    if (_terminalAbbreviations.contains(lower)) {
      var next = afterPunctuation;
      while (next < text.length && _isSentenceWhitespace(text[next])) {
        next++;
      }
      if (next >= text.length) return false;
      final nextCharacter = text[next];
      return !(nextCharacter.codeUnitAt(0) >= 65 &&
          nextCharacter.codeUnitAt(0) <= 90);
    }
    if (_sentenceAbbreviations.contains(lower)) return true;
    if (token.replaceAll('.', '').length == 1) return true;
    return false;
  }

  while (index < text.length) {
    final character = text[index];
    if (character == '.' || character == '!' || character == '?') {
      final punctuationStart = index;
      var punctuationEnd = index;
      while (punctuationEnd < text.length &&
          (text[punctuationEnd] == '.' ||
              text[punctuationEnd] == '!' ||
              text[punctuationEnd] == '?')) {
        punctuationEnd++;
      }
      final punctuation = text.substring(punctuationStart, punctuationEnd);
      var end = punctuationEnd;
      while (end < text.length && '"\')]”’'.contains(text[end])) {
        end++;
      }
      final nextIsBoundary =
          end >= text.length || _isSentenceWhitespace(text[end]);
      final dotOnly = punctuation.split('').every((char) => char == '.');
      var shouldSplit = nextIsBoundary;
      if (shouldSplit && dotOnly && punctuation.length == 1) {
        if (dotSuppressesSplit(punctuationStart, end)) shouldSplit = false;
      }
      buffer.write(text.substring(index, end));
      index = end;
      if (shouldSplit) {
        final sentence = buffer.toString().trim();
        if (sentence.isNotEmpty) sentences.add(sentence);
        buffer.clear();
        while (index < text.length && _isSentenceWhitespace(text[index])) {
          index++;
        }
      }
      continue;
    }
    buffer.write(character);
    index++;
  }
  final tail = buffer.toString().trim();
  if (tail.isNotEmpty) sentences.add(tail);
  final wordCount = sentences.fold<int>(
    0,
    (total, sentence) =>
        total +
        RegExp(
          r"[A-Za-z0-9]+(?:['’][A-Za-z0-9]+)?",
        ).allMatches(sentence).length,
  );
  return SentenceSplitResult(
    sentences: List<String>.unmodifiable(sentences),
    wordCount: wordCount,
  );
}

class SentenceSplitterScreen extends StatefulWidget {
  const SentenceSplitterScreen({super.key});

  @override
  State<SentenceSplitterScreen> createState() => _SentenceSplitterScreenState();
}

class _SentenceSplitterScreenState extends State<SentenceSplitterScreen> {
  final _inputController = TextEditingController(
    text:
        'Dr. Smith went to the store. He bought 3.14 pounds of apples! '
        '"Are these fresh?" she asked.\nThe end.',
  );

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var result = const SentenceSplitResult(sentences: [], wordCount: 0);
    var error = '';
    try {
      result = splitSentences(_inputController.text);
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final output = result.spacedText;
    return Scaffold(
      appBar: AppBar(title: const Text('Sentence Splitter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Split prose into one sentence per line with abbreviation, '
            'decimal, ellipsis, and closing-quote awareness.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 6,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Text input',
              hintText: 'Paste paragraphs to split into sentences…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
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
                          'Sentences',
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
                    maxLines: 18,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${result.sentences.length} sentence(s)',
              '${result.wordCount} word(s)',
              'avg ${result.averageWordsPerSentence.toStringAsFixed(1)} words',
            ],
          ),
        ],
      ),
    );
  }
}
