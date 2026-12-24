import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _inlineBbcode(String input) {
  final buffer = StringBuffer();
  var index = 0;
  bool wordBoundaryBefore(int at) =>
      at == 0 || !RegExp(r'[A-Za-z0-9]').hasMatch(input[at - 1]);

  while (index < input.length) {
    final char = input[index];
    if (char == '`') {
      final end = input.indexOf('`', index + 1);
      if (end > index) {
        buffer.write('[code]${input.substring(index + 1, end)}[/code]');
        index = end + 1;
        continue;
      }
    }
    if (char == '!' && index + 1 < input.length && input[index + 1] == '[') {
      final altEnd = input.indexOf(']', index + 2);
      if (altEnd > index + 1 &&
          altEnd + 1 < input.length &&
          input[altEnd + 1] == '(') {
        final urlEnd = input.indexOf(')', altEnd + 2);
        if (urlEnd > altEnd + 1) {
          final url = input.substring(altEnd + 2, urlEnd).trim();
          buffer.write('[img]$url[/img]');
          index = urlEnd + 1;
          continue;
        }
      }
    }
    if (char == '[') {
      final textEnd = input.indexOf(']', index + 1);
      if (textEnd > index &&
          textEnd + 1 < input.length &&
          input[textEnd + 1] == '(') {
        final urlEnd = input.indexOf(')', textEnd + 2);
        if (urlEnd > textEnd + 1) {
          final label = input.substring(index + 1, textEnd);
          final url = input.substring(textEnd + 2, urlEnd).trim();
          buffer.write('[url=$url]${_inlineBbcode(label)}[/url]');
          index = urlEnd + 1;
          continue;
        }
      }
    }
    if (input.startsWith('**', index) || input.startsWith('__', index)) {
      final marker = input.substring(index, index + 2);
      if (marker == '**' || wordBoundaryBefore(index)) {
        final end = input.indexOf(marker, index + 2);
        if (end > index + 1) {
          buffer.write(
            '[b]${_inlineBbcode(input.substring(index + 2, end))}[/b]',
          );
          index = end + 2;
          continue;
        }
      }
    }
    if (input.startsWith('~~', index)) {
      final end = input.indexOf('~~', index + 2);
      if (end > index + 1) {
        buffer.write(
          '[s]${_inlineBbcode(input.substring(index + 2, end))}[/s]',
        );
        index = end + 2;
        continue;
      }
    }
    if (char == '*' || char == '_') {
      if (char == '*' || wordBoundaryBefore(index)) {
        final end = input.indexOf(char, index + 1);
        if (end > index + 1 && input[index + 1] != ' ') {
          buffer.write(
            '[i]${_inlineBbcode(input.substring(index + 1, end))}[/i]',
          );
          index = end + 1;
          continue;
        }
      }
    }
    final start = index;
    index++;
    while (index < input.length) {
      final next = input[index];
      if (next == '`' ||
          next == '[' ||
          (next == '!' &&
              index + 1 < input.length &&
              input[index + 1] == '[') ||
          next == '*' ||
          next == '_' ||
          input.startsWith('~~', index)) {
        break;
      }
      index++;
    }
    buffer.write(input.substring(start, index));
  }
  return buffer.toString();
}

List<String> _splitBbTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return [for (final cell in trimmed.split('|')) cell.trim()];
}

bool _isBbTableSeparator(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('-')) return false;
  final cells = _splitBbTableRow(trimmed);
  if (cells.isEmpty) return false;
  return cells.every((cell) => RegExp(r'^:?-{3,}:?$').hasMatch(cell));
}

bool _isBbUnorderedList(String line) => RegExp(r'^\s*[-*+]\s+').hasMatch(line);
bool _isBbOrderedList(String line) => RegExp(r'^\s*\d+[.)]\s+').hasMatch(line);
bool _isBbHeading(String line) => RegExp(r'^\s*#{1,6}\s+').hasMatch(line);
bool _isBbHorizontalRule(String line) =>
    RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$').hasMatch(line);
bool _isBbBlockQuote(String line) => RegExp(r'^\s*>\s?').hasMatch(line);
bool _isBbFence(String line) => line.trimLeft().startsWith('```');

String _renderBbcodeBlocks(List<String> lines) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }
    if (_isBbFence(line)) {
      index++;
      final code = <String>[];
      while (index < lines.length && !_isBbFence(lines[index])) {
        code.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      blocks.add('[code]${code.join('\n')}[/code]');
      continue;
    }
    final heading = RegExp(r'^\s*(#{1,6})\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final level = heading.group(1)!.length;
      final size = switch (level) {
        1 => 6,
        2 => 5,
        3 => 4,
        4 => 3,
        5 => 2,
        _ => 2,
      };
      final text = _inlineBbcode(heading.group(2)!.trim());
      blocks.add('[size=$size][b]$text[/b][/size]');
      index++;
      continue;
    }
    if (_isBbHorizontalRule(line)) {
      blocks.add('[hr]');
      index++;
      continue;
    }
    if (line.contains('|') &&
        index + 1 < lines.length &&
        _isBbTableSeparator(lines[index + 1])) {
      final tableLines = <String>[];
      tableLines.add(_splitBbTableRow(line).join(' | '));
      index += 2;
      while (index < lines.length &&
          lines[index].trim().isNotEmpty &&
          lines[index].contains('|')) {
        tableLines.add(_splitBbTableRow(lines[index]).join(' | '));
        index++;
      }
      blocks.add('[code]${tableLines.join('\n')}[/code]');
      continue;
    }
    if (_isBbUnorderedList(line) || _isBbOrderedList(line)) {
      final ordered = _isBbOrderedList(line);
      final pattern = ordered
          ? RegExp(r'^\s*\d+[.)]\s+(.*)$')
          : RegExp(r'^\s*[-*+]\s+(.*)$');
      final items = <String>[];
      while (index < lines.length &&
          (ordered
              ? _isBbOrderedList(lines[index])
              : _isBbUnorderedList(lines[index]))) {
        final match = pattern.firstMatch(lines[index]);
        if (match != null) items.add(_inlineBbcode(match.group(1)!.trim()));
        index++;
      }
      final listLines = <String>[
        ordered ? '[list=1]' : '[list]',
        for (final item in items) '[*]$item',
        '[/list]',
      ];
      blocks.add(listLines.join('\n'));
      continue;
    }
    if (_isBbBlockQuote(line)) {
      final quoteLines = <String>[];
      while (index < lines.length && _isBbBlockQuote(lines[index])) {
        quoteLines.add(lines[index].replaceFirst(RegExp(r'^\s*>\s?'), ''));
        index++;
      }
      blocks.add('[quote]\n${_renderBbcodeBlocks(quoteLines)}\n[/quote]');
      continue;
    }
    final paragraphLines = <String>[];
    while (index < lines.length &&
        lines[index].trim().isNotEmpty &&
        !_isBbFence(lines[index]) &&
        !_isBbHeading(lines[index]) &&
        !_isBbHorizontalRule(lines[index]) &&
        !_isBbUnorderedList(lines[index]) &&
        !_isBbOrderedList(lines[index]) &&
        !_isBbBlockQuote(lines[index]) &&
        !(lines[index].contains('|') &&
            index + 1 < lines.length &&
            _isBbTableSeparator(lines[index + 1]))) {
      paragraphLines.add(lines[index].trim());
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      blocks.add(_inlineBbcode(paragraphLines.join(' ')));
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

/// Converts Markdown headings, inline formatting, links, lists, and quotes to BBCode.
String markdownToBbcode(String markdown) {
  if (markdown.length > 500000) {
    throw ArgumentError('Markdown input must be at most 500000 characters.');
  }
  final normalized = markdown
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  return _renderBbcodeBlocks(normalized.split('\n'));
}

class MarkdownBbcodeScreen extends StatefulWidget {
  const MarkdownBbcodeScreen({super.key});

  @override
  State<MarkdownBbcodeScreen> createState() => _MarkdownBbcodeScreenState();
}

class _MarkdownBbcodeScreenState extends State<MarkdownBbcodeScreen> {
  final _controller = TextEditingController(
    text:
        '# Forum Post\n\n'
        'Hello **world** with `inline_code` and a [link](https://example.com).\n\n'
        '- First item\n- Second item\n',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = markdownToBbcode(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown to BBCode')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Markdown headings, emphasis, code, links, lists, quotes, '
            'and tables into forum-friendly BBCode.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 20,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Markdown input',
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
                          'BBCode output',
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
        ],
      ),
    );
  }
}
