import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _inlineOrgToMarkdown(String input) {
  final buffer = StringBuffer();
  var index = 0;
  bool wordBoundaryBefore(int at) =>
      at == 0 || !RegExp(r'[A-Za-z0-9]').hasMatch(input[at - 1]);
  while (index < input.length) {
    if (input.startsWith('[[', index)) {
      final close = input.indexOf(']]', index + 2);
      if (close > index + 1) {
        final inside = input.substring(index + 2, close);
        final split = inside.indexOf('][');
        final url = split >= 0
            ? inside.substring(0, split).trim()
            : inside.trim();
        final label = split >= 0 ? inside.substring(split + 2).trim() : url;
        if (label.isEmpty) {
          buffer.write('<${url.replaceAll('>', '%3E')}>');
        } else {
          final convertedLabel = _inlineOrgToMarkdown(label);
          buffer.write('[$convertedLabel]($url)');
        }
        index = close + 2;
        continue;
      }
    }
    final char = input[index];
    if (char == '=' || char == '~') {
      final end = input.indexOf(char, index + 1);
      if (end > index + 1 && input[index + 1] != ' ' && input[end - 1] != ' ') {
        final code = input.substring(index + 1, end).replaceAll('`', r'\`');
        buffer.write('`$code`');
        index = end + 1;
        continue;
      }
    }
    if (char == '*' || char == '/' || char == '_' || char == '+') {
      final previous = index > 0 ? input[index - 1] : '';
      final next = index + 1 < input.length ? input[index + 1] : '';
      final blockedOpen =
          previous == ':' || previous == '/' || previous == '\\' || next == '/';
      if (wordBoundaryBefore(index) && !blockedOpen) {
        final end = input.indexOf(char, index + 1);
        final after = end >= 0 && end + 1 < input.length ? input[end + 1] : '';
        final closedCleanly =
            after.isEmpty || !RegExp(r'[A-Za-z0-9]').hasMatch(after);
        if (end > index + 1 &&
            input[index + 1] != ' ' &&
            input[end - 1] != ' ' &&
            closedCleanly) {
          final inner = _inlineOrgToMarkdown(input.substring(index + 1, end));
          switch (char) {
            case '*':
              buffer.write('**$inner**');
            case '/':
              buffer.write('*$inner*');
            case '_':
              buffer.write('<u>$inner</u>');
            case '+':
              buffer.write('~~$inner~~');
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
      if (next == '[' ||
          next == '=' ||
          next == '~' ||
          next == '*' ||
          next == '/' ||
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

List<String> _splitOrgTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return [for (final cell in trimmed.split('|')) cell.trim()];
}

bool _isOrgTableSeparator(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('-')) return false;
  return RegExp(r'^\|?[-+|:\s]+\|?$').hasMatch(trimmed) &&
      trimmed.contains('-');
}

bool _isOrgTableRow(String line) =>
    line.contains('|') && line.trim().startsWith('|');

bool _isOrgHeading(String line) => RegExp(r'^\*+\s+').hasMatch(line);
bool _isOrgUnorderedList(String line) => RegExp(r'^\s*[-+]\s+').hasMatch(line);
bool _isOrgOrderedList(String line) => RegExp(r'^\s*\d+[.)]\s+').hasMatch(line);
bool _isOrgHorizontalRule(String line) =>
    RegExp(r'^\s*-{5,}\s*$').hasMatch(line);
bool _isOrgDirective(String line) => line.trimLeft().startsWith('#+');

String _renderOrgTable(List<String> lines, int start) {
  final rows = <List<String>>[];
  var index = start;
  while (index < lines.length &&
      lines[index].trim().isNotEmpty &&
      _isOrgTableRow(lines[index])) {
    if (!_isOrgTableSeparator(lines[index])) {
      rows.add([
        for (final cell in _splitOrgTableRow(lines[index]))
          _inlineOrgToMarkdown(cell),
      ]);
    }
    index++;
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

int _orgIndentDepth(String line) {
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

String _renderOrgBlocks(List<String> lines) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }
    final trimmed = line.trimLeft();
    if (trimmed.startsWith('#+')) {
      final beginSrc = RegExp(
        r'^#\+BEGIN_SRC(?:\s+(.*))?$',
        caseSensitive: false,
      ).firstMatch(trimmed);
      final beginExample = RegExp(
        r'^#\+BEGIN_EXAMPLE(?:\s+(.*))?$',
        caseSensitive: false,
      ).firstMatch(trimmed);
      final beginQuote = RegExp(
        r'^#\+BEGIN_QUOTE(?:\s+(.*))?$',
        caseSensitive: false,
      ).firstMatch(trimmed);
      if (beginSrc != null || beginExample != null) {
        final rawLanguage = (beginSrc?.group(1) ?? '').trim();
        final language = rawLanguage.isEmpty
            ? ''
            : rawLanguage.split(RegExp(r'\s+')).first;
        final isSource = beginSrc != null;
        index++;
        final code = <String>[];
        while (index < lines.length) {
          final current = lines[index].trimLeft();
          final isEnd = isSource
              ? RegExp(
                  r'^#\+END_SRC\s*$',
                  caseSensitive: false,
                ).hasMatch(current)
              : RegExp(
                  r'^#\+END_EXAMPLE\s*$',
                  caseSensitive: false,
                ).hasMatch(current);
          if (isEnd) {
            index++;
            break;
          }
          code.add(lines[index]);
          index++;
        }
        blocks.add('```$language\n${code.join('\n')}\n```');
        continue;
      }
      if (beginQuote != null) {
        index++;
        final quoteLines = <String>[];
        while (index < lines.length) {
          final isEnd = RegExp(
            r'^#\+END_QUOTE\s*$',
            caseSensitive: false,
          ).hasMatch(lines[index].trimLeft());
          if (isEnd) {
            index++;
            break;
          }
          quoteLines.add(lines[index]);
          index++;
        }
        final content = _renderOrgBlocks(quoteLines);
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
      if (trimmed.startsWith('# ') || trimmed == '#') {
        index++;
        continue;
      }
      index++;
      continue;
    }
    if (RegExp(r'^#\s').hasMatch(trimmed) || trimmed == '#') {
      index++;
      continue;
    }
    final heading = RegExp(r'^(\*+)\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final level = heading.group(1)!.length.clamp(1, 6).toInt();
      final marker = List.filled(level, '#').join();
      blocks.add('$marker ${_inlineOrgToMarkdown(heading.group(2)!.trim())}');
      index++;
      continue;
    }
    if (_isOrgHorizontalRule(line)) {
      blocks.add('---');
      index++;
      continue;
    }
    if (_isOrgTableRow(line)) {
      final table = _renderOrgTable(lines, index);
      if (table.isNotEmpty) blocks.add(table);
      index++;
      while (index < lines.length &&
          lines[index].trim().isNotEmpty &&
          _isOrgTableRow(lines[index])) {
        index++;
      }
      continue;
    }
    if (_isOrgUnorderedList(line) || _isOrgOrderedList(line)) {
      final items = <String>[];
      while (index < lines.length &&
          (_isOrgUnorderedList(lines[index]) ||
              _isOrgOrderedList(lines[index]))) {
        final current = lines[index];
        final depth = _orgIndentDepth(current);
        final indent = List.filled(depth, '  ').join();
        final orderedMatch = RegExp(
          r'^\s*(\d+)[.)]\s+(.*)$',
        ).firstMatch(current);
        if (orderedMatch != null) {
          items.add(
            '$indent${orderedMatch.group(1)}. '
            '${_inlineOrgToMarkdown(orderedMatch.group(2)!.trim())}',
          );
        } else {
          final bulletMatch = RegExp(r'^\s*[-+]\s+(.*)$').firstMatch(current);
          if (bulletMatch != null) {
            items.add(
              '$indent- ${_inlineOrgToMarkdown(bulletMatch.group(1)!.trim())}',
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
        !_isOrgDirective(lines[index]) &&
        !_isOrgHeading(lines[index]) &&
        !_isOrgHorizontalRule(lines[index]) &&
        !_isOrgTableRow(lines[index]) &&
        !_isOrgUnorderedList(lines[index]) &&
        !_isOrgOrderedList(lines[index]) &&
        !RegExp(r'^\s*#\s').hasMatch(lines[index]) &&
        lines[index].trim() != '#') {
      paragraphLines.add(lines[index].trim());
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      blocks.add(_inlineOrgToMarkdown(paragraphLines.join(' ')));
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

/// Converts Emacs Org mode headings, inline markup, links, lists, code blocks,
/// quotes, and tables into Markdown.
String orgToMarkdown(String input) {
  if (input.length > 500000) {
    throw ArgumentError('Org input must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  return _renderOrgBlocks(normalized.split('\n'));
}

const String _defaultOrgInput =
    '#+TITLE: Project Guide\n\n'
    '* Overview\n\n'
    'Write *bold*, /italic/, =code=, ~verbatim~, +strike+, and '
    '[[https://example.com][links]].\n\n'
    '** Features\n\n'
    '- Offline processing\n'
    '- Fast conversions\n\n'
    '1. First step\n'
    '2. Second step\n\n'
    '#+BEGIN_SRC dart\n'
    'final value = 1;\n'
    '#+END_SRC\n';

class OrgMarkdownScreen extends StatefulWidget {
  const OrgMarkdownScreen({super.key});

  @override
  State<OrgMarkdownScreen> createState() => _OrgMarkdownScreenState();
}

class _OrgMarkdownScreenState extends State<OrgMarkdownScreen> {
  final _controller = TextEditingController(text: _defaultOrgInput);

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
      output = orgToMarkdown(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Org Mode to Markdown')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Emacs Org mode headings, emphasis, links, lists, source '
            'blocks, quotes, and tables into Markdown.',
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
              labelText: 'Org input',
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
