import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Strips common Markdown syntax and returns readable plain text.
String markdownToPlainText(String input) {
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n');
  final output = <String>[];
  var inFence = false;
  final horizontalRule = RegExp(r'^\s*([-*_])(\s*\1){2,}\s*$');
  final tableSeparator = RegExp(
    r'^\s*\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)*\|?\s*$',
  );
  final referenceDefinition = RegExp(r'^\s*\[[^\]]+\]:\s+\S+.*$');
  for (final line in lines) {
    if (RegExp(r'^\s*(```|~~~)').hasMatch(line)) {
      inFence = !inFence;
      continue;
    }
    if (inFence) {
      output.add(line);
      continue;
    }
    if (horizontalRule.hasMatch(line) ||
        tableSeparator.hasMatch(line) ||
        referenceDefinition.hasMatch(line)) {
      continue;
    }
    final codeSpans = <String>[];
    var text = line.replaceAllMapped(RegExp(r'`([^`]*)`'), (match) {
      codeSpans.add(match[1]!);
      return '\u0000${codeSpans.length - 1}\u0000';
    });
    final escapedCharacters = <String>[];
    text = text.replaceAllMapped(RegExp(r'\\([\\`*_{}\[\]()#+\-.!>])'), (
      match,
    ) {
      escapedCharacters.add(match[1]!);
      return '\u0001${escapedCharacters.length - 1}\u0001';
    });
    text = text.replaceAllMapped(
      RegExp(r'!\[([^\]]*)\]\([^)]*\)'),
      (match) => match[1]!,
    );
    text = text.replaceAllMapped(
      RegExp(r'\[([^\]]+)\]\([^)]*\)'),
      (match) => match[1]!,
    );
    text = text.replaceAllMapped(
      RegExp(r'\[([^\]]+)\]\[[^\]]*\]'),
      (match) => match[1]!,
    );
    text = text.replaceAllMapped(
      RegExp(r'<(https?://[^>]+)>'),
      (match) => match[1]!,
    );
    text = text.replaceFirst(RegExp(r'^\s{0,3}#{1,6}\s+'), '');
    text = text.replaceFirst(RegExp(r'^\s*(?:>\s?)+'), '');
    text = text.replaceFirst(RegExp(r'^\s*(?:[-*+]|\d+[.)])\s+'), '');
    text = text.replaceFirst(RegExp(r'^\[[ xX]\]\s+'), '');
    text = text.replaceAll('|', ' ');
    text = text.replaceAllMapped(
      RegExp(r'\*\*([^*]+)\*\*'),
      (match) => match[1]!,
    );
    text = text.replaceAllMapped(RegExp(r'__([^_]+)__'), (match) => match[1]!);
    text = text.replaceAllMapped(RegExp(r'~~([^~]+)~~'), (match) => match[1]!);
    text = text.replaceAllMapped(
      RegExp(r'(^|[^*])\*([^*\n]+)\*(?!\*)'),
      (match) => '${match[1]}${match[2]}',
    );
    text = text.replaceAllMapped(
      RegExp(r'(^|[^A-Za-z0-9_])_([^_\n]+)_(?![A-Za-z0-9_])'),
      (match) => '${match[1]}${match[2]}',
    );
    text = text.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
    text = text.replaceAllMapped(
      RegExp('\u0001(\\d+)\u0001'),
      (match) => escapedCharacters[int.parse(match[1]!)],
    );
    text = text.replaceAllMapped(
      RegExp('\u0000(\\d+)\u0000'),
      (match) => codeSpans[int.parse(match[1]!)],
    );
    output.add(text);
  }
  final joined = output.join('\n');
  return joined.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
}

class MarkdownPlainScreen extends StatefulWidget {
  const MarkdownPlainScreen({super.key});

  @override
  State<MarkdownPlainScreen> createState() => _MarkdownPlainScreenState();
}

class _MarkdownPlainScreenState extends State<MarkdownPlainScreen> {
  String _input =
      '# Hello\n\nSome **bold** and *italic* text with a [link](https://example.com).';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final output = markdownToPlainText(_input);
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown to Plain Text')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Strip Markdown headings, emphasis, links, list markers, blockquotes, '
            'tables, and code fences into clean plain text.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Text('Markdown input', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          ThemedCodeEditor(
            initialValue: _input,
            onChanged: (value) => setState(() => _input = value),
            minLines: 7,
            maxLines: 14,
            hint: 'Paste Markdown here…',
          ),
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
                          'Plain text',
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
                    minLines: 5,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${_input.length} → ${output.length} chars',
              '${output.isEmpty ? 0 : output.split('\n').length} plain line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
