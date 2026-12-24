import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _inlineRst(String input) {
  final buffer = StringBuffer();
  var index = 0;
  bool wordBoundaryBefore(int at) =>
      at == 0 || !RegExp(r'[A-Za-z0-9]').hasMatch(input[at - 1]);
  while (index < input.length) {
    final char = input[index];
    if (char == '`') {
      final end = input.indexOf('`', index + 1);
      if (end > index) {
        buffer.write('``${input.substring(index + 1, end)}``');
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
          final alt = _inlineRst(input.substring(index + 2, altEnd)).trim();
          final url = input.substring(altEnd + 2, urlEnd).trim();
          final label = alt.isEmpty ? url : alt;
          buffer.write('`$label <$url>`_');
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
          final label = _inlineRst(input.substring(index + 1, textEnd)).trim();
          final url = input.substring(textEnd + 2, urlEnd).trim();
          final display = label.isEmpty ? url : label;
          buffer.write('`$display <$url>`_');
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
          buffer.write('**${_inlineRst(input.substring(index + 2, end))}**');
          index = end + 2;
          continue;
        }
      }
    }
    if (input.startsWith('~~', index)) {
      final end = input.indexOf('~~', index + 2);
      if (end > index + 1) {
        buffer.write(_inlineRst(input.substring(index + 2, end)));
        index = end + 2;
        continue;
      }
    }
    if (char == '*' || char == '_') {
      if (char == '*' || wordBoundaryBefore(index)) {
        final end = input.indexOf(char, index + 1);
        if (end > index + 1 && input[index + 1] != ' ') {
          buffer.write('*${_inlineRst(input.substring(index + 1, end))}*');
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

List<String> _splitMdTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return [for (final cell in trimmed.split('|')) cell.trim()];
}

bool _isMdTableSeparator(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('-')) return false;
  final cells = _splitMdTableRow(trimmed);
  if (cells.isEmpty) return false;
  return cells.every((cell) => RegExp(r'^:?-{3,}:?$').hasMatch(cell));
}

bool _isRstTableStart(List<String> lines, int index) {
  return lines[index].contains('|') &&
      index + 1 < lines.length &&
      _isMdTableSeparator(lines[index + 1]);
}

bool _isRstUnorderedList(String line) => RegExp(r'^\s*[-*+]\s+').hasMatch(line);
bool _isRstOrderedList(String line) => RegExp(r'^\s*\d+[.)]\s+').hasMatch(line);
bool _isRstHeading(String line) => RegExp(r'^\s*#{1,6}\s+').hasMatch(line);
bool _isRstHorizontalRule(String line) =>
    RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$').hasMatch(line);
bool _isRstBlockQuote(String line) => RegExp(r'^\s*>\s?').hasMatch(line);
bool _isRstFence(String line) => RegExp(r'^\s*(?:```|~~~)').hasMatch(line);
bool _isRstImageLine(String line) =>
    RegExp(r'^\s*!\[[^\]]*\]\([^)]+\)\s*$').hasMatch(line);

String _rstFenceMarker(String line) {
  final trimmed = line.trimLeft();
  return trimmed.startsWith('```') ? '```' : '~~~';
}

String _renderRstImage(String line) {
  final match = RegExp(r'^\s*!\[([^\]]*)\]\(([^)]+)\)\s*$').firstMatch(line)!;
  final alt = match.group(1)!.trim();
  final url = match.group(2)!.trim();
  final buffer = StringBuffer('.. image:: $url');
  if (alt.isNotEmpty) {
    buffer.write('\n   :alt: ${_inlineRst(alt)}');
  }
  return buffer.toString();
}

void _addRstTableRow(List<String> lines, List<String> cells) {
  if (cells.isEmpty) return;
  lines.add('   * - ${_inlineRst(cells.first)}');
  for (final cell in cells.skip(1)) {
    lines.add('     - ${_inlineRst(cell)}');
  }
}

String _renderRstTable(List<String> lines, int start) {
  final output = <String>['.. list-table::', '   :header-rows: 1', ''];
  _addRstTableRow(output, _splitMdTableRow(lines[start]));
  var index = start + 2;
  while (index < lines.length &&
      lines[index].trim().isNotEmpty &&
      lines[index].contains('|')) {
    _addRstTableRow(output, _splitMdTableRow(lines[index]));
    index++;
  }
  return output.join('\n');
}

void _addIndented(StringBuffer buffer, String content) {
  for (final line in content.split('\n')) {
    buffer.writeln('   $line');
  }
}

String _renderRstBlocks(List<String> lines) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }
    if (_isRstFence(line)) {
      final marker = _rstFenceMarker(line);
      final language = line.trimLeft().substring(3).trim();
      index++;
      final code = <String>[];
      while (index < lines.length &&
          !lines[index].trimLeft().startsWith(marker)) {
        code.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      final buffer = StringBuffer(
        '.. code-block:: ${language.isEmpty ? 'text' : language}\n\n',
      );
      _addIndented(buffer, code.join('\n'));
      blocks.add(buffer.toString().trimRight());
      continue;
    }
    final heading = RegExp(r'^\s*(#{1,6})\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final level = heading.group(1)!.length;
      final text = _inlineRst(heading.group(2)!.trim());
      final adornments = ['=', '-', '~', '^', '"', "'"];
      final character = adornments[(level - 1).clamp(0, 5)];
      final underline = List.filled(
        text.isEmpty ? 1 : text.length,
        character,
      ).join();
      blocks.add('$text\n$underline');
      index++;
      continue;
    }
    if (_isRstHorizontalRule(line)) {
      blocks.add('----');
      index++;
      continue;
    }
    if (_isRstImageLine(line)) {
      blocks.add(_renderRstImage(line));
      index++;
      continue;
    }
    if (_isRstTableStart(lines, index)) {
      blocks.add(_renderRstTable(lines, index));
      index += 2;
      while (index < lines.length &&
          lines[index].trim().isNotEmpty &&
          lines[index].contains('|')) {
        index++;
      }
      continue;
    }
    if (_isRstUnorderedList(line) || _isRstOrderedList(line)) {
      final ordered = _isRstOrderedList(line);
      final pattern = ordered
          ? RegExp(r'^\s*\d+[.)]\s+(.*)$')
          : RegExp(r'^\s*[-*+]\s+(.*)$');
      final listLines = <String>[];
      while (index < lines.length &&
          (ordered
              ? _isRstOrderedList(lines[index])
              : _isRstUnorderedList(lines[index]))) {
        final match = pattern.firstMatch(lines[index]);
        if (match != null) {
          final item = _inlineRst(match.group(1)!.trim());
          listLines.add('${ordered ? '#.' : '*'} $item');
        }
        index++;
      }
      blocks.add(listLines.join('\n'));
      continue;
    }
    if (_isRstBlockQuote(line)) {
      final quoteLines = <String>[];
      while (index < lines.length && _isRstBlockQuote(lines[index])) {
        quoteLines.add(lines[index].replaceFirst(RegExp(r'^\s*>\s?'), ''));
        index++;
      }
      final content = _renderRstBlocks(quoteLines);
      if (content.isEmpty) {
        blocks.add('   ');
      } else {
        final buffer = StringBuffer();
        _addIndented(buffer, content);
        blocks.add(buffer.toString().trimRight());
      }
      continue;
    }
    final paragraphLines = <String>[];
    while (index < lines.length &&
        lines[index].trim().isNotEmpty &&
        !_isRstFence(lines[index]) &&
        !_isRstHeading(lines[index]) &&
        !_isRstHorizontalRule(lines[index]) &&
        !_isRstImageLine(lines[index]) &&
        !_isRstUnorderedList(lines[index]) &&
        !_isRstOrderedList(lines[index]) &&
        !_isRstBlockQuote(lines[index]) &&
        !_isRstTableStart(lines, index)) {
      paragraphLines.add(lines[index].trim());
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      blocks.add(_inlineRst(paragraphLines.join(' ')));
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

/// Converts Markdown headings, inline markup, code, lists, quotes, and tables
/// into reStructuredText.
String markdownToRst(String markdown) {
  if (markdown.length > 500000) {
    throw ArgumentError('Markdown input must be at most 500000 characters.');
  }
  final normalized = markdown
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  return _renderRstBlocks(normalized.split('\n'));
}

class MarkdownRstScreen extends StatefulWidget {
  const MarkdownRstScreen({super.key});

  @override
  State<MarkdownRstScreen> createState() => _MarkdownRstScreenState();
}

class _MarkdownRstScreenState extends State<MarkdownRstScreen> {
  final _controller = TextEditingController(
    text:
        '# Project Guide\n\n'
        'Write **bold**, *italic*, `code`, and [links](https://example.com).\n\n'
        '## Features\n\n'
        '- Offline processing\n- Fast conversions\n\n'
        '1. First step\n2. Second step\n\n'
        '> Note: **reStructuredText** is great for docs.\n',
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
      output = markdownToRst(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown to reStructuredText')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Markdown headings, emphasis, code, links, images, lists, '
            'quotes, and tables into reStructuredText markup.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 18,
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
                          'reStructuredText output',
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
