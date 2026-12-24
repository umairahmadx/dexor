import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _inlineOrg(String input) {
  final buffer = StringBuffer();
  var index = 0;
  bool wordBoundaryBefore(int at) =>
      at == 0 || !RegExp(r'[A-Za-z0-9]').hasMatch(input[at - 1]);
  while (index < input.length) {
    final char = input[index];
    if (char == '`') {
      final end = input.indexOf('`', index + 1);
      if (end > index) {
        final code = input.substring(index + 1, end);
        final marker = code.contains('=') ? '~' : '=';
        buffer.write('$marker$code$marker');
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
          final alt = _inlineOrg(input.substring(index + 2, altEnd)).trim();
          final url = input.substring(altEnd + 2, urlEnd).trim();
          buffer.write(alt.isEmpty ? '[[$url]]' : '[[$url][$alt]]');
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
          final label = _inlineOrg(input.substring(index + 1, textEnd)).trim();
          final url = input.substring(textEnd + 2, urlEnd).trim();
          buffer.write(label.isEmpty ? '[[$url]]' : '[[$url][$label]]');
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
          buffer.write('*${_inlineOrg(input.substring(index + 2, end))}*');
          index = end + 2;
          continue;
        }
      }
    }
    if (input.startsWith('~~', index)) {
      final end = input.indexOf('~~', index + 2);
      if (end > index + 1) {
        buffer.write('+${_inlineOrg(input.substring(index + 2, end))}+');
        index = end + 2;
        continue;
      }
    }
    if (char == '*' || char == '_') {
      if (char == '*' || wordBoundaryBefore(index)) {
        final end = input.indexOf(char, index + 1);
        if (end > index + 1 && input[index + 1] != ' ') {
          buffer.write('/${_inlineOrg(input.substring(index + 1, end))}/');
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

List<String> _splitOrgTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return [for (final cell in trimmed.split('|')) cell.trim()];
}

bool _isOrgTableSeparator(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('-')) return false;
  final cells = _splitOrgTableRow(trimmed);
  if (cells.isEmpty) return false;
  return cells.every((cell) => RegExp(r'^:?-{3,}:?$').hasMatch(cell));
}

bool _isOrgTableStart(List<String> lines, int index) {
  return lines[index].contains('|') &&
      index + 1 < lines.length &&
      _isOrgTableSeparator(lines[index + 1]);
}

bool _isOrgUnorderedList(String line) => RegExp(r'^\s*[-*+]\s+').hasMatch(line);
bool _isOrgOrderedList(String line) => RegExp(r'^\s*\d+[.)]\s+').hasMatch(line);
bool _isOrgHeading(String line) => RegExp(r'^\s*#{1,6}\s+').hasMatch(line);
bool _isOrgHorizontalRule(String line) =>
    RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$').hasMatch(line);
bool _isOrgBlockQuote(String line) => RegExp(r'^\s*>\s?').hasMatch(line);
bool _isOrgFence(String line) => RegExp(r'^\s*(?:```|~~~)').hasMatch(line);
bool _isOrgImageLine(String line) =>
    RegExp(r'^\s*!\[([^\]]*)\]\(([^)]+)\)\s*$').hasMatch(line);

String _orgFenceMarker(String line) {
  final trimmed = line.trimLeft();
  return trimmed.startsWith('```') ? '```' : '~~~';
}

String _renderOrgImage(String line) {
  final match = RegExp(r'^\s*!\[([^\]]*)\]\(([^)]+)\)\s*$').firstMatch(line)!;
  final alt = match.group(1)!.trim();
  final url = match.group(2)!.trim();
  if (alt.isEmpty) return '[[$url]]';
  return '#+CAPTION: ${_inlineOrg(alt)}\n[[$url]]';
}

String _renderOrgTable(List<String> lines, int start) {
  final cells = <List<String>>[];
  var index = start;
  var headerIndex = 0;
  while (index < lines.length &&
      lines[index].trim().isNotEmpty &&
      lines[index].contains('|')) {
    if (!_isOrgTableSeparator(lines[index])) {
      cells.add([
        for (final cell in _splitOrgTableRow(lines[index]))
          _inlineOrg(cell.trim()),
      ]);
    } else if (cells.isNotEmpty && headerIndex == 0) {
      headerIndex = cells.length;
    }
    index++;
  }
  if (cells.isEmpty) return '';
  var columns = 0;
  for (final row in cells) {
    if (row.length > columns) columns = row.length;
  }
  if (columns == 0) return '';
  final widths = List<int>.filled(columns, 0);
  for (final row in cells) {
    for (var column = 0; column < row.length; column++) {
      if (row[column].length > widths[column]) {
        widths[column] = row[column].length;
      }
    }
  }
  String formatRow(List<String> row) {
    final parts = <String>[];
    for (var column = 0; column < columns; column++) {
      final value = column < row.length ? row[column] : '';
      parts.add(value.padRight(widths[column]));
    }
    return '| ${parts.join(' | ')} |';
  }

  final output = <String>[formatRow(cells.first)];
  final separator =
      '|${[for (final width in widths) List.filled(width + 2, '-').join()].join('+')}|';
  output.add(separator);
  for (final row in cells.skip(1)) {
    output.add(formatRow(row));
  }
  return output.join('\n');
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
    if (_isOrgFence(line)) {
      final marker = _orgFenceMarker(line);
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
      blocks.add('#+BEGIN_SRC $label\n${code.join('\n')}\n#+END_SRC');
      continue;
    }
    final heading = RegExp(r'^\s*(#{1,6})\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final level = heading.group(1)!.length;
      final prefix = List.filled(level, '*').join();
      blocks.add('$prefix ${_inlineOrg(heading.group(2)!.trim())}');
      index++;
      continue;
    }
    if (_isOrgHorizontalRule(line)) {
      blocks.add('-----');
      index++;
      continue;
    }
    if (_isOrgImageLine(line)) {
      blocks.add(_renderOrgImage(line));
      index++;
      continue;
    }
    if (_isOrgTableStart(lines, index)) {
      blocks.add(_renderOrgTable(lines, index));
      index += 2;
      while (index < lines.length &&
          lines[index].trim().isNotEmpty &&
          lines[index].contains('|')) {
        index++;
      }
      continue;
    }
    if (_isOrgUnorderedList(line) || _isOrgOrderedList(line)) {
      final ordered = _isOrgOrderedList(line);
      final items = <String>[];
      while (index < lines.length &&
          (ordered
              ? _isOrgOrderedList(lines[index])
              : _isOrgUnorderedList(lines[index]))) {
        final current = lines[index];
        final indentMatch = RegExp(r'^(\s*)').firstMatch(current);
        final indent = indentMatch?.group(1) ?? '';
        if (ordered) {
          final match = RegExp(r'^\s*(\d+)([.)])\s+(.*)$').firstMatch(current);
          if (match != null) {
            items.add(
              '$indent${match.group(1)}${match.group(2)} '
              '${_inlineOrg(match.group(3)!.trim())}',
            );
          }
        } else {
          final match = RegExp(r'^\s*[-*+]\s+(.*)$').firstMatch(current);
          if (match != null) {
            items.add('$indent- ${_inlineOrg(match.group(1)!.trim())}');
          }
        }
        index++;
      }
      blocks.add(items.join('\n'));
      continue;
    }
    if (_isOrgBlockQuote(line)) {
      final quoteLines = <String>[];
      while (index < lines.length && _isOrgBlockQuote(lines[index])) {
        quoteLines.add(lines[index].replaceFirst(RegExp(r'^\s*>\s?'), ''));
        index++;
      }
      final content = _renderOrgBlocks(quoteLines);
      blocks.add(
        content.isEmpty
            ? '#+BEGIN_QUOTE\n#+END_QUOTE'
            : '#+BEGIN_QUOTE\n$content\n#+END_QUOTE',
      );
      continue;
    }
    final paragraphLines = <String>[];
    while (index < lines.length &&
        lines[index].trim().isNotEmpty &&
        !_isOrgFence(lines[index]) &&
        !_isOrgHeading(lines[index]) &&
        !_isOrgHorizontalRule(lines[index]) &&
        !_isOrgImageLine(lines[index]) &&
        !_isOrgUnorderedList(lines[index]) &&
        !_isOrgOrderedList(lines[index]) &&
        !_isOrgBlockQuote(lines[index]) &&
        !_isOrgTableStart(lines, index)) {
      paragraphLines.add(lines[index].trim());
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      blocks.add(_inlineOrg(paragraphLines.join(' ')));
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

/// Converts Markdown headings, inline markup, code, lists, quotes, and tables
/// into Emacs Org mode markup.
String markdownToOrg(String markdown) {
  if (markdown.length > 500000) {
    throw ArgumentError('Markdown input must be at most 500000 characters.');
  }
  final normalized = markdown
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  return _renderOrgBlocks(normalized.split('\n'));
}

const String _defaultOrgMarkdown =
    '# Project Guide\n\n'
    'Write **bold**, *italic*, `code`, ~~strike~~, and '
    '[links](https://example.com).\n\n'
    '## Features\n\n'
    '- Offline processing\n'
    '- Fast conversions\n\n'
    '1. First step\n'
    '2. Second step\n\n'
    '> Note: **Org mode** is great for notes.\n\n'
    '```dart\n'
    'void main() {}\n'
    '```';

class MarkdownOrgScreen extends StatefulWidget {
  const MarkdownOrgScreen({super.key});

  @override
  State<MarkdownOrgScreen> createState() => _MarkdownOrgScreenState();
}

class _MarkdownOrgScreenState extends State<MarkdownOrgScreen> {
  final _controller = TextEditingController(text: _defaultOrgMarkdown);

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
      output = markdownToOrg(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown to Org Mode')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Markdown headings, emphasis, code, links, images, lists, '
            'quotes, and tables into Emacs Org mode markup.',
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
                          'Org mode output',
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
