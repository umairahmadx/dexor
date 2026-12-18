import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class LoremIpsumScreen extends StatefulWidget {
  const LoremIpsumScreen({super.key});

  @override
  State<LoremIpsumScreen> createState() => _LoremIpsumScreenState();
}

class _LoremIpsumScreenState extends State<LoremIpsumScreen> {
  static const String _openingSentence =
      'Lorem ipsum dolor sit amet, consectetur adipiscing elit, '
      'sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.';

  static const List<String> _sentencePool = [
    'Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.',
    'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur.',
    'Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.',
    'Sed ut perspiciatis unde omnis iste natus error sit voluptatem accusantium doloremque laudantium.',
    'Totam rem aperiam, eaque ipsa quae ab illo inventore veritatis et quasi architecto beatae vitae dicta sunt explicabo.',
    'Nemo enim ipsam voluptatem quia voluptas sit aspernatur aut odit aut fugit.',
    'Neque porro quisquam est, qui dolorem ipsum quia dolor sit amet, consectetur, adipisci velit.',
    'Ut enim ad minima veniam, quis nostrum exercitationem ullam corporis suscipit laboriosam.',
    'Quis autem vel eum iure reprehenderit qui in ea voluptate velit esse quam nihil molestiae consequatur.',
    'At vero eos et accusamus et iusto odio dignissimos ducimus qui blanditiis praesentium voluptatum deleniti atque corrupti.',
    'Et harum quidem rerum facilis est et expedita distinctio.',
    'Nam libero tempore, cum soluta nobis est eligendi optio cumque nihil impedit quo minus id quod maxime placeat facere possimus.',
    'Temporibus autem quibusdam et aut officiis debitis aut rerum necessitatibus saepe eveniet.',
    'Itaque earum rerum hic tenetur a sapiente delectus, ut aut reiciendis voluptatibus maiores alias consequatur.',
  ];

  final Random _random = Random();
  int _paragraphs = 3;
  int _sentencesPerParagraph = 4;
  bool _startWithLorem = true;
  String _generated = '';

  void _generate() {
    final result = <String>[];
    for (var p = 0; p < _paragraphs; p++) {
      final sentences = <String>[];
      if (p == 0 && _startWithLorem) {
        sentences.add(_openingSentence);
      }
      while (sentences.length < _sentencesPerParagraph) {
        final candidate = _sentencePool[_random.nextInt(_sentencePool.length)];
        if (sentences.isEmpty || sentences.last != candidate) {
          sentences.add(candidate);
        }
      }
      result.add(sentences.join(' '));
    }
    setState(() => _generated = result.join('\n\n'));
  }

  int get _wordCount => _generated
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .length;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lorem Ipsum'),
        actions: [
          IconButton(
            tooltip: 'Regenerate',
            onPressed: _generate,
            icon: const Icon(Icons.refresh),
          ),
          CopyButton(text: _generated, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Paragraphs',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text('$_paragraphs'),
                  ],
                ),
                Slider(
                  value: _paragraphs.toDouble(),
                  min: 1,
                  max: 50,
                  divisions: 49,
                  label: '$_paragraphs',
                  onChanged: (value) => setState(() {
                    _paragraphs = value.round();
                    _generate();
                  }),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Sentences per paragraph',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text('$_sentencesPerParagraph'),
                  ],
                ),
                Slider(
                  value: _sentencesPerParagraph.toDouble(),
                  min: 1,
                  max: 12,
                  divisions: 11,
                  label: '$_sentencesPerParagraph',
                  onChanged: (value) => setState(() {
                    _sentencesPerParagraph = value.round();
                    _generate();
                  }),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Start with “Lorem ipsum dolor sit amet”'),
                  value: _startWithLorem,
                  onChanged: (value) {
                    setState(() => _startWithLorem = value);
                    _generate();
                  },
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _generate,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Generate'),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: ThemedCodeEditor(
                initialValue: _generated,
                onChanged: (_) {},
                readOnly: true,
                minLines: 10,
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              '$_paragraphs paragraphs',
              '$_sentencesPerParagraph sentences each',
              '$_wordCount words',
            ],
          ),
        ],
      ),
    );
  }
}
