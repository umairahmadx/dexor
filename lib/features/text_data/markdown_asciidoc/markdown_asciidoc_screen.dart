import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _inlineAsciidoc(String input) {
  final buffer = StringBuffer();
  var index = 0;
  bool wordBoundaryBefore(int at) =>
      at == 0 || !RegExp(r'[A-Za-z0-9]').hasMatch(input[at - 1]);

  while (index < input.length) {
    final char = input[index];
    if (char == '`') {
      final end = input.indexOf('`', index + 1);
      if (end > index) {
        buffer.write('`${input.substring(index + 1, end)}`');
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
          final alt = input.substring(index + 2, altEnd).replaceAll(']', r'\]');
          final url = input.substring(altEnd + 2, urlEnd).trim();
          buffer.write('image:$url[$alt]');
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
          final label = _inlineAsciidoc(input.substring(index + 1, textEnd));
          final url = input.substring(textEnd + 2, urlEnd).trim();
          buffer.write('link:$url[$label]');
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
          buffer.write('*${_inlineAsciidoc(input.substring(index + 2, end))}*');
          index = end + 2;
          continue;
        }
      }
    }
    if (input.startsWith('~~', index)) {
      final end = input.indexOf('~~', index + 2);
      if (end > index + 1) {
        buffer.write(
          '[line-through]#${_inlineAsciidoc(input.substring(index + 2, end))}#',
        );
        index = end + 2;
        continue;
      }
    }
    if (char == '*' || char == '_') {
      if (char == '*' || wordBoundaryBefore(index)) {
        final end = input.indexOf(char, index + 1);
        if (end > index + 1 && input[index + 1] != ' ') {
          buffer.write('_${_inlineAsciidoc(input.substring(index + 1, end))}_');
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

List<String> _splitAdTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return [for (final cell in trimmed.split('|')) cell.trim()];
}

bool _isAdTableSeparator(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('-')) return false;
  final cells = _splitAdTableRow(trimmed);
  if (cells.isEmpty) return false;
  return cells.every((cell) => RegExp(r'^:?-{3,}:?$').hasMatch(cell));
}

bool _isAdTableStart(List<String> lines, int index) {
  return lines[index].contains('|') &&
      index + 1 < lines.length &&
      _isAdTableSeparator(lines[index + 1]);
}

bool _isAdUnorderedList(String line) => RegExp(r'^\s*[-*+]\s+').hasMatch(line);
bool _isAdOrderedList(String line) => RegExp(r'^\s*\d+[.)]\s+').hasMatch(line);
bool _isAdHeading(String line) => RegExp(r'^\s*#{1,6}\s+').hasMatch(line);
bool _isAdHorizontalRule(String line) =>
    RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$').hasMatch(line);
bool _isAdBlockQuote(String line) => RegExp(r'^\s*>\s?').hasMatch(line);
bool _isAdFence(String line) => RegExp(r'^\s*(?:```|~~~)').hasMatch(line);

String _adFenceMarker(String line) {
  final trimmed = line.trimLeft();
  return trimmed.startsWith('```') ? '```' : '~~~';
}

String _adCodeDelimiter(String code) {
  var delimiter = '----';
  while (code.contains(delimiter)) {
    delimiter = '$delimiter-';
  }
  return delimiter;
}

String _renderAdCodeBlock(String code, String language) {
  final delimiter = _adCodeDelimiter(code);
  final header = language.isEmpty ? '[source]' : '[source,$language]';
  return '$header\n$delimiter\n$code\n$delimiter';
}

String _renderAdTable(List<String> lines, int start, int separatorIndex) {
  final rows = <String>[];
  rows.add(
    '| ${_splitAdTableRow(lines[start]).map(_inlineAsciidoc).join(' | ')}',
  );
  var index = separatorIndex + 1;
  while (index < lines.length &&
      lines[index].trim().isNotEmpty &&
      lines[index].contains('|')) {
    rows.add(
      '| ${_splitAdTableRow(lines[index]).map(_inlineAsciidoc).join(' | ')}',
    );
    index++;
  }
  return '[options="header"]\n|===\n${rows.join('\n')}\n|===';
}

String _renderAsciidocBlocks(List<String> lines) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }
    if (_isAdFence(line)) {
      final marker = _adFenceMarker(line);
      final language = line.trimLeft().substring(3).trim();
      index++;
      final code = <String>[];
      while (index < lines.length &&
          !lines[index].trimLeft().startsWith(marker)) {
        code.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      blocks.add(_renderAdCodeBlock(code.join('\n'), language));
      continue;
    }
    final heading = RegExp(r'^\s*(#{1,6})\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final level = heading.group(1)!.length;
      final text = _inlineAsciidoc(heading.group(2)!.trim());
      blocks.add('${'=' * level} $text');
      index++;
      continue;
    }
    if (_isAdHorizontalRule(line)) {
      blocks.add("'''");
      index++;
      continue;
    }
    if (_isAdTableStart(lines, index)) {
      blocks.add(_renderAdTable(lines, index, index + 1));
      index++;
      while (index < lines.length &&
          lines[index].trim().isNotEmpty &&
          lines[index].contains('|')) {
        index++;
      }
      continue;
    }
    if (_isAdUnorderedList(line) || _isAdOrderedList(line)) {
      final ordered = _isAdOrderedList(line);
      final pattern = ordered
          ? RegExp(r'^\s*\d+[.)]\s+(.*)$')
          : RegExp(r'^\s*[-*+]\s+(.*)$');
      final listLines = <String>[];
      while (index < lines.length &&
          (ordered
              ? _isAdOrderedList(lines[index])
              : _isAdUnorderedList(lines[index]))) {
        final match = pattern.firstMatch(lines[index]);
        if (match != null) {
          final item = _inlineAsciidoc(match.group(1)!.trim());
          listLines.add('${ordered ? '.' : '*'} $item');
        }
        index++;
      }
      blocks.add(listLines.join('\n'));
      continue;
    }
    if (_isAdBlockQuote(line)) {
      final quoteLines = <String>[];
      while (index < lines.length && _isAdBlockQuote(lines[index])) {
        quoteLines.add(lines[index].replaceFirst(RegExp(r'^\s*>\s?'), ''));
        index++;
      }
      final content = _renderAsciidocBlocks(quoteLines);
      blocks.add(
        content.isEmpty
            ? '[quote]\n____\n____'
            : '[quote]\n____\n$content\n____',
      );
      continue;
    }
    final paragraphLines = <String>[];
    while (index < lines.length &&
        lines[index].trim().isNotEmpty &&
        !_isAdFence(lines[index]) &&
        !_isAdHeading(lines[index]) &&
        !_isAdHorizontalRule(lines[index]) &&
        !_isAdUnorderedList(lines[index]) &&
        !_isAdOrderedList(lines[index]) &&
        !_isAdBlockQuote(lines[index]) &&
        !_isAdTableStart(lines, index)) {
      paragraphLines.add(lines[index].trim());
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      blocks.add(_inlineAsciidoc(paragraphLines.join(' ')));
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

/// Converts Markdown headings, inline formatting, links, lists, and quotes to AsciiDoc.
String markdownToAsciidoc(String markdown) {
  if (markdown.length > 500000) {
    throw ArgumentError('Markdown input must be at most 500000 characters.');
  }
  final normalized = markdown
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  return _renderAsciidocBlocks(normalized.split('\n'));
}

class MarkdownAsciidocScreen extends StatefulWidget {
  const MarkdownAsciidocScreen({super.key});

  @override
  State<MarkdownAsciidocScreen> createState() => _MarkdownAsciidocScreenState();
}

class _MarkdownAsciidocScreenState extends State<MarkdownAsciidocScreen> {
  final _controller = TextEditingController(
    text:
        '# Project Guide\n\n'
        'Write **bold**, *italic*, `code`, and [links](https://example.com).\n\n'
        '## Features\n\n'
        '- Offline processing\n- Fast conversions\n\n'
        '1. First step\n2. Second step\n\n'
        '> Note: **AsciiDoc** is great for docs.\n',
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
      output = markdownToAsciidoc(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown to AsciiDoc')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Markdown headings, emphasis, code, links, lists, quotes, '
            'and tables into AsciiDoc markup.',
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
                          'AsciiDoc output',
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
