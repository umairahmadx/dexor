import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _inlineMediaWiki(String input) {
  final buffer = StringBuffer();
  var index = 0;
  bool wordBoundaryBefore(int at) =>
      at == 0 || !RegExp(r'[A-Za-z0-9]').hasMatch(input[at - 1]);
  while (index < input.length) {
    final char = input[index];
    if (char == '`') {
      final end = input.indexOf('`', index + 1);
      if (end > index) {
        buffer.write('<code>${input.substring(index + 1, end)}</code>');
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
          final alt = _inlineMediaWiki(
            input.substring(index + 2, altEnd),
          ).trim();
          final url = input.substring(altEnd + 2, urlEnd).trim();
          buffer.write(alt.isEmpty ? '[[File:$url]]' : '[[File:$url|$alt]]');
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
          final label = _inlineMediaWiki(
            input.substring(index + 1, textEnd),
          ).trim();
          final url = input.substring(textEnd + 2, urlEnd).trim();
          buffer.write(label.isEmpty ? '[$url]' : '[$url $label]');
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
            "'''${_inlineMediaWiki(input.substring(index + 2, end))}'''",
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
          '<s>${_inlineMediaWiki(input.substring(index + 2, end))}</s>',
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
            "''${_inlineMediaWiki(input.substring(index + 1, end))}''",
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

List<String> _splitWikiTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return [for (final cell in trimmed.split('|')) cell.trim()];
}

bool _isWikiTableSeparator(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('-')) return false;
  final cells = _splitWikiTableRow(trimmed);
  if (cells.isEmpty) return false;
  return cells.every((cell) => RegExp(r'^:?-{3,}:?$').hasMatch(cell));
}

bool _isWikiTableStart(List<String> lines, int index) {
  return lines[index].contains('|') &&
      index + 1 < lines.length &&
      _isWikiTableSeparator(lines[index + 1]);
}

bool _isWikiUnorderedList(String line) =>
    RegExp(r'^\s*[-*+]\s+').hasMatch(line);
bool _isWikiOrderedList(String line) =>
    RegExp(r'^\s*\d+[.)]\s+').hasMatch(line);
bool _isWikiHeading(String line) => RegExp(r'^\s*#{1,6}\s+').hasMatch(line);
bool _isWikiHorizontalRule(String line) =>
    RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$').hasMatch(line);
bool _isWikiBlockQuote(String line) => RegExp(r'^\s*>\s?').hasMatch(line);
bool _isWikiFence(String line) => RegExp(r'^\s*(?:```|~~~)').hasMatch(line);
bool _isWikiImageLine(String line) =>
    RegExp(r'^\s*!\[([^\]]*)\]\(([^)]+)\)\s*$').hasMatch(line);

String _wikiFenceMarker(String line) {
  final trimmed = line.trimLeft();
  return trimmed.startsWith('```') ? '```' : '~~~';
}

int _wikiIndentDepth(String line) {
  var spaces = 0;
  for (final codeUnit in line.codeUnits) {
    if (codeUnit == 0x20) {
      spaces++;
    } else if (codeUnit == 0x09) {
      spaces += 4;
    } else {
      break;
    }
  }
  final depth = spaces ~/ 2;
  return depth > 5 ? 5 : depth;
}

String _renderWikiImage(String line) {
  final match = RegExp(r'^\s*!\[([^\]]*)\]\(([^)]+)\)\s*$').firstMatch(line)!;
  final alt = _inlineMediaWiki(match.group(1)!.trim()).trim();
  final url = match.group(2)!.trim();
  return alt.isEmpty ? '[[File:$url]]' : '[[File:$url|$alt]]';
}

String _renderWikiTable(List<String> lines, int start) {
  final rows = <List<String>>[];
  var index = start + 2;
  while (index < lines.length &&
      lines[index].trim().isNotEmpty &&
      lines[index].contains('|')) {
    rows.add([
      for (final cell in _splitWikiTableRow(lines[index]))
        _inlineMediaWiki(cell.trim()),
    ]);
    index++;
  }
  final output = <String>[
    '{| class="wikitable"',
    '|-',
    '! ${[for (final cell in _splitWikiTableRow(lines[start])) _inlineMediaWiki(cell.trim())].join(' !! ')}',
  ];
  for (final row in rows) {
    output.add('|-');
    output.add('| ${row.join(' || ')}');
  }
  output.add('|}');
  return output.join('\n');
}

String _renderWikiBlocks(List<String> lines) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }
    if (_isWikiFence(line)) {
      final marker = _wikiFenceMarker(line);
      final language = line.trimLeft().substring(3).trim();
      index++;
      final code = <String>[];
      while (index < lines.length &&
          !lines[index].trimLeft().startsWith(marker)) {
        code.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      final label = language.isEmpty ? 'text' : language;
      blocks.add(
        '<syntaxhighlight lang="$label">\n${code.join('\n')}\n'
        '</syntaxhighlight>',
      );
      continue;
    }
    final heading = RegExp(r'^\s*(#{1,6})\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final level = heading.group(1)!.length;
      final marker = List.filled(level, '=').join();
      final text = _inlineMediaWiki(heading.group(2)!.trim());
      blocks.add('$marker $text $marker');
      index++;
      continue;
    }
    if (_isWikiHorizontalRule(line)) {
      blocks.add('----');
      index++;
      continue;
    }
    if (_isWikiImageLine(line)) {
      blocks.add(_renderWikiImage(line));
      index++;
      continue;
    }
    if (_isWikiTableStart(lines, index)) {
      blocks.add(_renderWikiTable(lines, index));
      index += 2;
      while (index < lines.length &&
          lines[index].trim().isNotEmpty &&
          lines[index].contains('|')) {
        index++;
      }
      continue;
    }
    if (_isWikiUnorderedList(line) || _isWikiOrderedList(line)) {
      final ordered = _isWikiOrderedList(line);
      final items = <String>[];
      while (index < lines.length &&
          (ordered
              ? _isWikiOrderedList(lines[index])
              : _isWikiUnorderedList(lines[index]))) {
        final current = lines[index];
        final depth = _wikiIndentDepth(current);
        final marker = List.filled(depth + 1, ordered ? '#' : '*').join();
        if (ordered) {
          final match = RegExp(r'^\s*\d+[.)]\s+(.*)$').firstMatch(current);
          if (match != null) {
            items.add('$marker ${_inlineMediaWiki(match.group(1)!.trim())}');
          }
        } else {
          final match = RegExp(r'^\s*[-*+]\s+(.*)$').firstMatch(current);
          if (match != null) {
            items.add('$marker ${_inlineMediaWiki(match.group(1)!.trim())}');
          }
        }
        index++;
      }
      blocks.add(items.join('\n'));
      continue;
    }
    if (_isWikiBlockQuote(line)) {
      final quoteLines = <String>[];
      while (index < lines.length && _isWikiBlockQuote(lines[index])) {
        quoteLines.add(lines[index].replaceFirst(RegExp(r'^\s*>\s?'), ''));
        index++;
      }
      final content = _renderWikiBlocks(quoteLines);
      blocks.add(
        content.isEmpty
            ? '<blockquote>\n</blockquote>'
            : '<blockquote>\n$content\n</blockquote>',
      );
      continue;
    }
    final paragraphLines = <String>[];
    while (index < lines.length &&
        lines[index].trim().isNotEmpty &&
        !_isWikiFence(lines[index]) &&
        !_isWikiHeading(lines[index]) &&
        !_isWikiHorizontalRule(lines[index]) &&
        !_isWikiImageLine(lines[index]) &&
        !_isWikiUnorderedList(lines[index]) &&
        !_isWikiOrderedList(lines[index]) &&
        !_isWikiBlockQuote(lines[index]) &&
        !_isWikiTableStart(lines, index)) {
      paragraphLines.add(lines[index].trim());
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      blocks.add(_inlineMediaWiki(paragraphLines.join(' ')));
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

/// Converts Markdown headings, inline markup, links, lists, quotes, code
/// blocks, and tables into MediaWiki markup.
String markdownToMediaWiki(String markdown) {
  if (markdown.length > 500000) {
    throw ArgumentError('Markdown input must be at most 500000 characters.');
  }
  final normalized = markdown
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  return _renderWikiBlocks(normalized.split('\n'));
}

const String _defaultWikiMarkdown =
    '# Project Guide\n\n'
    'Write **bold**, *italic*, `code`, ~~strike~~, and '
    '[links](https://example.com).\n\n'
    '## Features\n\n'
    '- Offline processing\n'
    '- Fast conversions\n\n'
    '1. First step\n'
    '2. Second step\n\n'
    '> Note: **MediaWiki** is great for docs.\n';

class MarkdownMediaWikiScreen extends StatefulWidget {
  const MarkdownMediaWikiScreen({super.key});

  @override
  State<MarkdownMediaWikiScreen> createState() =>
      _MarkdownMediaWikiScreenState();
}

class _MarkdownMediaWikiScreenState extends State<MarkdownMediaWikiScreen> {
  final _controller = TextEditingController(text: _defaultWikiMarkdown);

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
      output = markdownToMediaWiki(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown to MediaWiki')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Markdown headings, emphasis, code, links, images, lists, '
            'quotes, and tables into MediaWiki wikitext.',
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
                          'MediaWiki output',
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
