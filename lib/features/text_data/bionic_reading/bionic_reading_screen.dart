import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum BionicOutputFormat { markdown, html }

extension BionicOutputFormatLabel on BionicOutputFormat {
  String get label => switch (this) {
    BionicOutputFormat.markdown => 'Markdown',
    BionicOutputFormat.html => 'HTML',
  };
}

final _bionicWordPattern = RegExp(r"[A-Za-zÀ-ÿ0-9]+(?:['’\-][A-Za-zÀ-ÿ0-9]+)*");

int bionicFixationLength(int wordLength) {
  if (wordLength <= 0) return 0;
  if (wordLength <= 3) return 1;
  if (wordLength <= 6) return 2;
  if (wordLength <= 9) return 3;
  if (wordLength <= 12) return 4;
  return 5;
}

String _escapeHtml(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

/// Bolds the leading fixation letters of each word for bionic reading.
String toBionicReading(
  String input, {
  BionicOutputFormat format = BionicOutputFormat.markdown,
}) {
  if (input.isEmpty) return '';
  final matches = _bionicWordPattern.allMatches(input).toList(growable: false);
  final buffer = StringBuffer();
  var last = 0;
  for (final match in matches) {
    final word = match.group(0)!;
    final requested = bionicFixationLength(word.length);
    final fixation = requested > word.length ? word.length : requested;
    final bold = word.substring(0, fixation);
    final rest = word.substring(fixation);
    if (match.start > last) {
      final gap = input.substring(last, match.start);
      buffer.write(format == BionicOutputFormat.html ? _escapeHtml(gap) : gap);
    }
    if (format == BionicOutputFormat.html) {
      buffer.write('<b>${_escapeHtml(bold)}</b>${_escapeHtml(rest)}');
    } else {
      buffer.write('**$bold**$rest');
    }
    last = match.end;
  }
  if (last < input.length) {
    final tail = input.substring(last);
    buffer.write(format == BionicOutputFormat.html ? _escapeHtml(tail) : tail);
  }
  return buffer.toString();
}

class BionicReadingScreen extends StatefulWidget {
  const BionicReadingScreen({super.key});

  @override
  State<BionicReadingScreen> createState() => _BionicReadingScreenState();
}

class _BionicReadingScreenState extends State<BionicReadingScreen> {
  String _input = '';
  BionicOutputFormat _format = BionicOutputFormat.markdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final output = toBionicReading(_input, format: _format);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bionic Reading Converter'),
        actions: [
          if (output.isNotEmpty) CopyButton(text: output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: [
                Text('Output format', style: theme.textTheme.labelLarge),
                const SizedBox(width: 10),
                FilterChip(
                  label: const Text('Markdown'),
                  selected: _format == BionicOutputFormat.markdown,
                  onSelected: (_) {
                    setState(() => _format = BionicOutputFormat.markdown);
                  },
                ),
                const SizedBox(width: 6),
                FilterChip(
                  label: const Text('HTML'),
                  selected: _format == BionicOutputFormat.html,
                  onSelected: (_) {
                    setState(() => _format = BionicOutputFormat.html);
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
                          setState(() => _input = value);
                        },
                        hint: 'Paste text to convert to bionic reading...',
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
                        'Bionic output',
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
                        initialValue: output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Bionic reading output will appear here',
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
              'Bionic reading',
              _format.label,
              '${_input.length} chars',
              '${output.length} chars out',
            ],
          ),
        ],
      ),
    );
  }
}
