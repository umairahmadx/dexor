import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _inlineAsciiDocToMarkdown(String input) {
  final buffer = StringBuffer();
  var index = 0;
  bool wordBoundaryBefore(int at) =>
      at == 0 || !RegExp(r'[A-Za-z0-9]').hasMatch(input[at - 1]);
  while (index < input.length) {
    if (input.startsWith('image:', index) &&
        !input.startsWith('image::', index)) {
      final bracket = input.indexOf('[', index + 6);
      final close = bracket >= 0 ? input.indexOf(']', bracket + 1) : -1;
      if (bracket > index + 6 && close > bracket) {
        final path = input.substring(index + 6, bracket).trim();
        final alt = _inlineAsciiDocToMarkdown(
          input.substring(bracket + 1, close),
        );
        buffer.write('![$alt]($path)');
        index = close + 1;
        continue;
      }
    }
    if (input.startsWith('link:', index)) {
      final bracket = input.indexOf('[', index + 5);
      final close = bracket >= 0 ? input.indexOf(']', bracket + 1) : -1;
      if (bracket > index + 5 && close > bracket) {
        final url = input.substring(index + 5, bracket).trim();
        final label = _inlineAsciiDocToMarkdown(
          input.substring(bracket + 1, close),
        );
        buffer.write(label.isEmpty ? '<$url>' : '[$label]($url)');
        index = close + 1;
        continue;
      }
    }
    if (input.startsWith('http://', index) ||
        input.startsWith('https://', index)) {
      var end = index;
      while (end < input.length && !RegExp(r'[\s\[\]]').hasMatch(input[end])) {
        end++;
      }
      final url = input.substring(index, end);
      if (end < input.length && input[end] == '[') {
        final close = input.indexOf(']', end + 1);
        if (close > end) {
          final label = _inlineAsciiDocToMarkdown(
            input.substring(end + 1, close),
          );
          buffer.write(label.isEmpty ? '<$url>' : '[$label]($url)');
          index = close + 1;
          continue;
        }
      }
      buffer.write(url);
      index = end;
      continue;
    }
    final char = input[index];
    if (char == '`') {
      final end = input.indexOf('`', index + 1);
      if (end > index + 1 && input[index + 1] != ' ') {
        final code = input.substring(index + 1, end).replaceAll('`', r'\`');
        buffer.write('`$code`');
        index = end + 1;
        continue;
      }
    }
    if (char == '*' || char == '_' || char == '+') {
      final previous = index > 0 ? input[index - 1] : '';
      final next = index + 1 < input.length ? input[index + 1] : '';
      final blockedOpen =
          previous == ':' ||
          previous == '/' ||
          previous == '\\' ||
          next == char ||
          next == '/';
      if (wordBoundaryBefore(index) && !blockedOpen) {
        final end = input.indexOf(char, index + 1);
        final after = end >= 0 && end + 1 < input.length ? input[end + 1] : '';
        final closedCleanly =
            after.isEmpty || !RegExp(r'[A-Za-z0-9]').hasMatch(after);
        if (end > index + 1 &&
            input[index + 1] != ' ' &&
            input[end - 1] != ' ' &&
            closedCleanly) {
          final inner = _inlineAsciiDocToMarkdown(
            input.substring(index + 1, end),
          );
          switch (char) {
            case '*':
              buffer.write('**$inner**');
            case '_':
              buffer.write('*$inner*');
            case '+':
              buffer.write('`$inner`');
          }
          index = end + 1;
          continue;
        }
      }
    }
    final start = index;
    index++;
    while (index < input.length) {
      final next = input[index];
      if (input.startsWith('image:', index) ||
          input.startsWith('link:', index) ||
          input.startsWith('http://', index) ||
          input.startsWith('https://', index) ||
          next == '`' ||
          next == '*' ||
          next == '_' ||
          next == '+') {
        break;
      }
      index++;
    }
    buffer.write(input.substring(start, index));
  }
  return buffer.toString();
}

List<String> _splitAsciiDocTableCells(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return [for (final cell in trimmed.split('|')) cell.trim()];
}

String _renderAsciiDocTable(List<String> tableLines) {
  final rows = <List<String>>[];
  for (final line in tableLines) {
    if (line.trim().isEmpty) continue;
    final cells = _splitAsciiDocTableCells(
      line,
    ).map(_inlineAsciiDocToMarkdown).toList();
    if (cells.length == 1 && cells.first.isEmpty) continue;
    rows.add(cells);
  }
  if (rows.isEmpty) return '';
  var columns = 0;
  for (final row in rows) {
    if (row.length > columns) columns = row.length;
  }
  if (columns == 0) return '';
  final output = <String>[];
  for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) {
    final row = rows[rowIndex];
    final cells = <String>[];
    for (var column = 0; column < columns; column++) {
      cells.add(column < row.length ? row[column] : '');
    }
    output.add('| ${cells.join(' | ')} |');
    if (rowIndex == 0) {
      output.add('| ${List.filled(columns, '---').join(' | ')} |');
    }
  }
  return output.join('\n');
}

int _asciiDocIndentDepth(String line) {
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

bool _isAsciiDocHeading(String line) => RegExp(r'^={1,6}\s+').hasMatch(line);
bool _isAsciiDocUnorderedList(String line) =>
    RegExp(r'^\s*[-*]\s+').hasMatch(line);
bool _isAsciiDocOrderedList(String line) =>
    RegExp(r'^\s*(?:\d+\.|\.)\s+').hasMatch(line);
bool _isAsciiDocDelimiter(String line) =>
    RegExp(r'^\s*-{4,}\s*$').hasMatch(line);
bool _isAsciiDocQuoteDelimiter(String line) =>
    RegExp(r'^\s*_{4,}\s*$').hasMatch(line);
bool _isAsciiDocTableStart(String line) =>
    RegExp(r'^\s*\|={3,}\s*$').hasMatch(line);
bool _isAsciiDocComment(String line) {
  final trimmed = line.trimLeft();
  return trimmed.startsWith('//') || RegExp(r'^:[^:]+:\s*').hasMatch(trimmed);
}

bool _matchesDelimiter(String line, String delimiter) {
  return line.trim() == delimiter;
}

String _renderAsciiDocBlocks(List<String> lines) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }
    final trimmed = line.trim();
    if (_isAsciiDocComment(line)) {
      index++;
      continue;
    }
    final imageBlock = RegExp(
      r'^image::([^\[]+)\[([^\]]*)\]\s*$',
    ).firstMatch(trimmed);
    if (imageBlock != null) {
      blocks.add(
        '![${_inlineAsciiDocToMarkdown(imageBlock.group(2)!.trim())}]'
        '(${imageBlock.group(1)!.trim()})',
      );
      index++;
      continue;
    }
    final heading = RegExp(r'^(={1,6})\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final level = heading.group(1)!.length;
      final marker = List.filled(level, '#').join();
      blocks.add(
        '$marker ${_inlineAsciiDocToMarkdown(heading.group(2)!.trim())}',
      );
      index++;
      continue;
    }
    if (RegExp(r"^\s*'{3,}\s*$").hasMatch(line)) {
      blocks.add('---');
      index++;
      continue;
    }
    if (_isAsciiDocTableStart(line)) {
      index++;
      final tableLines = <String>[];
      while (index < lines.length && !_isAsciiDocTableStart(lines[index])) {
        tableLines.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      final table = _renderAsciiDocTable(tableLines);
      if (table.isNotEmpty) blocks.add(table);
      continue;
    }
    final sourceAttribute = RegExp(
      r'^\[source(?:,([^\]]+))?\]\s*$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    final quoteAttribute = RegExp(
      r'^\[quote(?:,([^\]]+))?\]\s*$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (sourceAttribute != null) {
      final languageRaw = (sourceAttribute.group(1) ?? '').trim();
      final language = languageRaw.isEmpty
          ? ''
          : languageRaw.split(RegExp(r'[\s,]+')).first;
      if (index + 1 < lines.length &&
          (_isAsciiDocDelimiter(lines[index + 1]) ||
              RegExp(r'^\s*\.{4,}\s*$').hasMatch(lines[index + 1]))) {
        final delimiter = lines[index + 1].trim();
        index += 2;
        final code = <String>[];
        while (index < lines.length &&
            !_matchesDelimiter(lines[index], delimiter)) {
          code.add(lines[index]);
          index++;
        }
        if (index < lines.length) index++;
        blocks.add('```$language\n${code.join('\n')}\n```');
        continue;
      }
      index++;
      continue;
    }
    if (quoteAttribute != null) {
      if (index + 1 < lines.length &&
          _isAsciiDocQuoteDelimiter(lines[index + 1])) {
        index += 2;
        final quoteLines = <String>[];
        while (index < lines.length &&
            !_isAsciiDocQuoteDelimiter(lines[index])) {
          quoteLines.add(lines[index]);
          index++;
        }
        if (index < lines.length) index++;
        final content = _renderAsciiDocBlocks(quoteLines);
        blocks.add(
          content.isEmpty
              ? '>'
              : [
                  for (final quoteLine in content.split('\n'))
                    quoteLine.isEmpty ? '>' : '> $quoteLine',
                ].join('\n'),
        );
        continue;
      }
      index++;
      continue;
    }
    if (_isAsciiDocDelimiter(line) || _isAsciiDocQuoteDelimiter(line)) {
      final delimiter = trimmed;
      final quote = _isAsciiDocQuoteDelimiter(line);
      index++;
      final contentLines = <String>[];
      while (index < lines.length &&
          !_matchesDelimiter(lines[index], delimiter)) {
        contentLines.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      if (quote) {
        final content = _renderAsciiDocBlocks(contentLines);
        blocks.add(
          content.isEmpty
              ? '>'
              : [
                  for (final quoteLine in content.split('\n'))
                    quoteLine.isEmpty ? '>' : '> $quoteLine',
                ].join('\n'),
        );
      } else {
        blocks.add('```\n${contentLines.join('\n')}\n```');
      }
      continue;
    }
    if (_isAsciiDocUnorderedList(line) || _isAsciiDocOrderedList(line)) {
      final items = <String>[];
      while (index < lines.length &&
          (_isAsciiDocUnorderedList(lines[index]) ||
              _isAsciiDocOrderedList(lines[index]))) {
        final current = lines[index];
        final depth = _asciiDocIndentDepth(current);
        final indent = List.filled(depth, '  ').join();
        final orderedMatch = RegExp(
          r'^\s*(?:(\d+)\.|\.)\s+(.*)$',
        ).firstMatch(current);
        if (orderedMatch != null) {
          final number = orderedMatch.group(1) ?? '1';
          items.add(
            '$indent$number. '
            '${_inlineAsciiDocToMarkdown(orderedMatch.group(2)!.trim())}',
          );
        } else {
          final bulletMatch = RegExp(r'^\s*[-*]\s+(.*)$').firstMatch(current);
          if (bulletMatch != null) {
            items.add(
              '$indent- '
              '${_inlineAsciiDocToMarkdown(bulletMatch.group(1)!.trim())}',
            );
          }
        }
        index++;
      }
      blocks.add(items.join('\n'));
      continue;
    }
    final paragraphLines = <String>[];
    while (index < lines.length &&
        lines[index].trim().isNotEmpty &&
        !_isAsciiDocComment(lines[index]) &&
        !_isAsciiDocHeading(lines[index]) &&
        !_isAsciiDocDelimiter(lines[index]) &&
        !_isAsciiDocQuoteDelimiter(lines[index]) &&
        !_isAsciiDocTableStart(lines[index]) &&
        !_isAsciiDocUnorderedList(lines[index]) &&
        !_isAsciiDocOrderedList(lines[index]) &&
        !RegExp(r"^\s*'{3,}\s*$").hasMatch(lines[index]) &&
        !RegExp(
          r'^\[source|^\[quote',
          caseSensitive: false,
        ).hasMatch(lines[index].trim()) &&
        !RegExp(r'^image::').hasMatch(lines[index].trim())) {
      paragraphLines.add(lines[index].trim());
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      blocks.add(_inlineAsciiDocToMarkdown(paragraphLines.join(' ')));
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

/// Converts AsciiDoc headings, inline markup, links, lists, tables, source
/// blocks, quotes, and images into Markdown.
String asciidocToMarkdown(String input) {
  if (input.length > 500000) {
    throw ArgumentError('AsciiDoc input must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  return _renderAsciiDocBlocks(normalized.split('\n'));
}

const String _defaultAsciiDocInput =
    '= Project Guide\n\n'
    '== Features\n\n'
    'Write *bold*, _italic_, +monospace+, and '
    'https://example.com[links].\n\n'
    '- Offline processing\n'
    '- Fast conversions\n\n'
    '[source,dart]\n'
    '----\n'
    'final value = 1;\n'
    '----\n';

class AsciiDocMarkdownScreen extends StatefulWidget {
  const AsciiDocMarkdownScreen({super.key});

  @override
  State<AsciiDocMarkdownScreen> createState() => _AsciiDocMarkdownScreenState();
}

class _AsciiDocMarkdownScreenState extends State<AsciiDocMarkdownScreen> {
  final _controller = TextEditingController(text: _defaultAsciiDocInput);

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
      output = asciidocToMarkdown(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('AsciiDoc to Markdown')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert AsciiDoc headings, emphasis, links, lists, tables, source '
            'blocks, quotes, and images into Markdown.',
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
              labelText: 'AsciiDoc input',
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
                          'Markdown output',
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
