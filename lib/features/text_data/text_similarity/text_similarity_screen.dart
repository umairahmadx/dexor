import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class TextSimilarityResult {
  const TextSimilarityResult({
    required this.distance,
    required this.similarity,
    required this.maxLength,
  });

  final int distance;
  final double similarity;
  final int maxLength;

  String get similarityLabel => '${(similarity * 100).toStringAsFixed(1)}%';
}

/// Computes Levenshtein distance and normalized similarity between two texts.
TextSimilarityResult compareTextSimilarity(
  String first,
  String second, {
  bool ignoreCase = false,
  bool trimWhitespace = false,
}) {
  var left = trimWhitespace ? first.trim() : first;
  var right = trimWhitespace ? second.trim() : second;
  if (left.length > 5000 || right.length > 5000) {
    throw ArgumentError('Inputs must be 5,000 characters or fewer.');
  }
  if (ignoreCase) {
    left = left.toLowerCase();
    right = right.toLowerCase();
  }
  final maxLength = math.max(left.length, right.length);
  if (left == right) {
    return TextSimilarityResult(
      distance: 0,
      similarity: 1,
      maxLength: maxLength,
    );
  }
  if (left.isEmpty || right.isEmpty) {
    final distance = maxLength;
    return TextSimilarityResult(
      distance: distance,
      similarity: 0,
      maxLength: maxLength,
    );
  }
  var previous = List<int>.generate(right.length + 1, (index) => index);
  var current = List<int>.filled(right.length + 1, 0);
  for (var i = 1; i <= left.length; i++) {
    current[0] = i;
    final leftCode = left.codeUnitAt(i - 1);
    for (var j = 1; j <= right.length; j++) {
      final cost = leftCode == right.codeUnitAt(j - 1) ? 0 : 1;
      final deletion = previous[j] + 1;
      final insertion = current[j - 1] + 1;
      final substitution = previous[j - 1] + cost;
      var best = deletion < insertion ? deletion : insertion;
      if (substitution < best) best = substitution;
      current[j] = best;
    }
    final swap = previous;
    previous = current;
    current = swap;
  }
  final distance = previous[right.length];
  final similarity = 1.0 - distance / maxLength;
  return TextSimilarityResult(
    distance: distance,
    similarity: similarity.clamp(0.0, 1.0).toDouble(),
    maxLength: maxLength,
  );
}

class TextSimilarityScreen extends StatefulWidget {
  const TextSimilarityScreen({super.key});

  @override
  State<TextSimilarityScreen> createState() => _TextSimilarityScreenState();
}

class _TextSimilarityScreenState extends State<TextSimilarityScreen> {
  final _firstController = TextEditingController(text: 'kitten');
  final _secondController = TextEditingController(text: 'sitting');
  bool _ignoreCase = false;
  bool _trimWhitespace = false;

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    TextSimilarityResult? result;
    var error = '';
    try {
      result = compareTextSimilarity(
        _firstController.text,
        _secondController.text,
        ignoreCase: _ignoreCase,
        trimWhitespace: _trimWhitespace,
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final output = result == null
        ? ''
        : 'Levenshtein distance: ${result.distance}\n'
              'Similarity: ${result.similarityLabel}\n'
              'Max length: ${result.maxLength}';
    return Scaffold(
      appBar: AppBar(title: const Text('Text Similarity Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compare two texts using Levenshtein edit distance and a normalized '
            'similarity percentage for fuzzy matching and deduplication.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _firstController,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'First text',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _secondController,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Second text',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ignore case'),
            subtitle: const Text('Compares lowercase versions of both texts.'),
            value: _ignoreCase,
            onChanged: (value) => setState(() => _ignoreCase = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Trim whitespace'),
            subtitle: const Text('Removes leading and trailing whitespace.'),
            value: _trimWhitespace,
            onChanged: (value) => setState(() => _trimWhitespace = value),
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
                          'Similarity result',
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
                    minLines: 3,
                    maxLines: 6,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: result == null
                ? ['Awaiting text']
                : [
                    'Distance ${result.distance}',
                    result.similarityLabel,
                    '${result.maxLength} char(s)',
                  ],
          ),
        ],
      ),
    );
  }
}
