import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _escapeTypstText(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    switch (rune) {
      case 0x5C: // backslash
        buffer.write(r'\\');
      case 0x23: // #
        buffer.write(r'\#');
      case 0x24: // $
        buffer.write(r'\$');
      case 0x2A: // *
        buffer.write(r'\*');
      case 0x5F: // _
        buffer.write(r'\_');
      case 0x60: // `
        buffer.write('\\`');
      case 0x3C: // <
        buffer.write(r'\<');
      case 0x3E: // >
        buffer.write(r'\>');
      case 0x40: // @
        buffer.write(r'\@');
      case 0x7E: // ~
        buffer.write(r'\~');
      case 0x5B: // [
        buffer.write(r'\[');
      case 0x5D: // ]
        buffer.write(r'\]');
      default:
        buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

String _typstString(String input) {
  final buffer = StringBuffer('"');
  for (final rune in input.runes) {
    switch (rune) {
      case 0x5C:
        buffer.write(r'\\');
      case 0x22:
        buffer.write(r'\"');
      case 0x0A:
        buffer.write(r'\n');
      case 0x0D:
        buffer.write(r'\r');
      case 0x09:
        buffer.write(r'\t');
      default:
        if (rune < 0x20 || rune == 0x7F) {
          buffer.write('\\u{${rune.toRadixString(16)}}');
        } else {
          buffer.writeCharCode(rune);
        }
    }
  }
  buffer.write('"');
  return buffer.toString();
}

String _inlineTypst(String input) {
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
        buffer.write('#raw(${_typstString(code)})');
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
          final alt = input.substring(index + 2, altEnd).trim();
          final url = input.substring(altEnd + 2, urlEnd).trim();
          buffer.write('#image(${_typstString(url)}');
          if (alt.isNotEmpty) {
            buffer.write(', alt: ${_typstString(alt)}');
          }
          buffer.write(')');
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
          final label = _inlineTypst(
            input.substring(index + 1, textEnd),
          ).trim();
          final url = input.substring(textEnd + 2, urlEnd).trim();
          if (label.isEmpty) {
            buffer.write('#link(${_typstString(url)})');
          } else {
            buffer.write('#link(${_typstString(url)})[$label]');
          }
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
          buffer.write('*${_inlineTypst(input.substring(index + 2, end))}*');
          index = end + 2;
          continue;
        }
      }
    }
    if (input.startsWith('~~', index)) {
      final end = input.indexOf('~~', index + 2);
      if (end > index + 1) {
        buffer.write(
          '#strike[${_inlineTypst(input.substring(index + 2, end))}]',
        );
        index = end + 2;
        continue;
      }
    }
    if (char == '*' || char == '_') {
      if (char == '*' || wordBoundaryBefore(index)) {
        final end = input.indexOf(char, index + 1);
        if (end > index + 1 && input[index + 1] != ' ') {
          buffer.write('_${_inlineTypst(input.substring(index + 1, end))}_');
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
    buffer.write(_escapeTypstText(input.substring(start, index)));
  }
  return buffer.toString();
}

List<String> _splitTypstTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return [for (final cell in trimmed.split('|')) cell.trim()];
}

bool _isTypstTableSeparator(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('-')) return false;
  final cells = _splitTypstTableRow(trimmed);
  if (cells.isEmpty) return false;
  return cells.every((cell) => RegExp(r'^:?-{3,}:?$').hasMatch(cell));
}

bool _isTypstTableStart(List<String> lines, int index) {
  return lines[index].contains('|') &&
      index + 1 < lines.length &&
      _isTypstTableSeparator(lines[index + 1]);
}

bool _isTypstUnorderedList(String line) =>
    RegExp(r'^\s*[-*+]\s+').hasMatch(line);
bool _isTypstOrderedList(String line) =>
    RegExp(r'^\s*\d+[.)]\s+').hasMatch(line);
bool _isTypstHeading(String line) => RegExp(r'^\s*#{1,6}\s+').hasMatch(line);
bool _isTypstHorizontalRule(String line) =>
    RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$').hasMatch(line);
bool _isTypstBlockQuote(String line) => RegExp(r'^\s*>\s?').hasMatch(line);
bool _isTypstFence(String line) => RegExp(r'^\s*(?:```|~~~)').hasMatch(line);
bool _isTypstImageLine(String line) =>
    RegExp(r'^\s*!\[([^\]]*)\]\(([^)]+)\)\s*$').hasMatch(line);

String _typstFenceMarker(String line) {
  final trimmed = line.trimLeft();
  return trimmed.startsWith('```') ? '```' : '~~~';
}

int _typstIndentDepth(String line) {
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

String _renderTypstImage(String line) {
  final match = RegExp(r'^\s*!\[([^\]]*)\]\(([^)]+)\)\s*$').firstMatch(line)!;
  final alt = match.group(1)!.trim();
  final url = match.group(2)!.trim();
  if (alt.isEmpty) return '#image(${_typstString(url)})';
  return '#image(${_typstString(url)}, alt: ${_typstString(alt)})';
}

String _renderTypstTable(List<String> lines, int start) {
  final rows = <List<String>>[];
  var index = start;
  while (index < lines.length &&
      lines[index].trim().isNotEmpty &&
      lines[index].contains('|')) {
    if (!_isTypstTableSeparator(lines[index])) {
      rows.add([
        for (final cell in _splitTypstTableRow(lines[index]))
          _inlineTypst(cell.trim()),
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
  final output = <String>['#table(', '  columns: $columns,'];
  for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) {
    final row = rows[rowIndex];
    final cells = <String>[];
    for (var column = 0; column < columns; column++) {
      cells.add('[${column < row.length ? row[column] : ''}]');
    }
    final separator = rowIndex == rows.length - 1 ? '' : ',';
    output.add('  ${cells.join(', ')}$separator');
  }
  output.add(')');
  return output.join('\n');
}

String _renderTypstBlocks(List<String> lines) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }
    if (_isTypstFence(line)) {
      final marker = _typstFenceMarker(line);
      final language = line.trimLeft().substring(3).trim();
      index++;
      final code = <String>[];
      while (index < lines.length &&
          !lines[index].trimLeft().startsWith(marker)) {
        code.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      final arguments = <String>[
        _typstString(code.join('\n')),
        'block: true',
        if (language.isNotEmpty) 'lang: ${_typstString(language)}',
      ];
      blocks.add('#raw(${arguments.join(', ')})');
      continue;
    }
    final heading = RegExp(r'^\s*(#{1,6})\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final level = heading.group(1)!.length;
      final marker = List.filled(level, '=').join();
      final text = _inlineTypst(heading.group(2)!.trim());
      blocks.add('$marker $text');
      index++;
      continue;
    }
    if (_isTypstHorizontalRule(line)) {
      blocks.add('#line(length: 100%)');
      index++;
      continue;
    }
    if (_isTypstImageLine(line)) {
      blocks.add(_renderTypstImage(line));
      index++;
      continue;
    }
    if (_isTypstTableStart(lines, index)) {
      blocks.add(_renderTypstTable(lines, index));
      index += 2;
      while (index < lines.length &&
          lines[index].trim().isNotEmpty &&
          lines[index].contains('|')) {
        index++;
      }
      continue;
    }
    if (_isTypstUnorderedList(line) || _isTypstOrderedList(line)) {
      final items = <String>[];
      while (index < lines.length &&
          (_isTypstUnorderedList(lines[index]) ||
              _isTypstOrderedList(lines[index]))) {
        final current = lines[index];
        final depth = _typstIndentDepth(current);
        final indent = List.filled(depth, '  ').join();
        final orderedMatch = RegExp(r'^\s*\d+[.)]\s+(.*)$').firstMatch(current);
        if (orderedMatch != null) {
          items.add('$indent+ ${_inlineTypst(orderedMatch.group(1)!.trim())}');
        } else {
          final bulletMatch = RegExp(r'^\s*[-*+]\s+(.*)$').firstMatch(current);
          if (bulletMatch != null) {
            items.add('$indent- ${_inlineTypst(bulletMatch.group(1)!.trim())}');
          }
        }
        index++;
      }
      blocks.add(items.join('\n'));
      continue;
    }
    if (_isTypstBlockQuote(line)) {
      final quoteLines = <String>[];
      while (index < lines.length && _isTypstBlockQuote(lines[index])) {
        quoteLines.add(lines[index].replaceFirst(RegExp(r'^\s*>\s?'), ''));
        index++;
      }
      final content = _renderTypstBlocks(quoteLines);
      blocks.add(
        content.isEmpty
            ? '#quote(block: true)[]'
            : '#quote(block: true)[\n$content\n]',
      );
      continue;
    }
    final paragraphLines = <String>[];
    while (index < lines.length &&
        lines[index].trim().isNotEmpty &&
        !_isTypstFence(lines[index]) &&
        !_isTypstHeading(lines[index]) &&
        !_isTypstHorizontalRule(lines[index]) &&
        !_isTypstImageLine(lines[index]) &&
        !_isTypstUnorderedList(lines[index]) &&
        !_isTypstOrderedList(lines[index]) &&
        !_isTypstBlockQuote(lines[index]) &&
        !_isTypstTableStart(lines, index)) {
      paragraphLines.add(lines[index].trim());
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      blocks.add(_inlineTypst(paragraphLines.join(' ')));
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

/// Converts Markdown headings, inline markup, links, lists, quotes, code
/// blocks, and tables into Typst markup.
String markdownToTypst(String markdown) {
  if (markdown.length > 500000) {
    throw ArgumentError('Markdown input must be at most 500000 characters.');
  }
  final normalized = markdown
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  return _renderTypstBlocks(normalized.split('\n'));
}

const String _defaultTypstMarkdown =
    '# Project Guide\n\n'
    'Write **bold**, *italic*, `code`, ~~strike~~, and '
    '[links](https://example.com).\n\n'
    '## Features\n\n'
    '- Offline processing\n'
    '- Fast conversions\n\n'
    '1. First step\n'
    '2. Second step\n\n'
    '> Note: **Typst** is great for docs.\n';

class MarkdownTypstScreen extends StatefulWidget {
  const MarkdownTypstScreen({super.key});

  @override
  State<MarkdownTypstScreen> createState() => _MarkdownTypstScreenState();
}

class _MarkdownTypstScreenState extends State<MarkdownTypstScreen> {
  final _controller = TextEditingController(text: _defaultTypstMarkdown);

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
      output = markdownToTypst(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown to Typst')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Markdown headings, emphasis, code, links, images, lists, '
            'quotes, and tables into Typst markup.',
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
                          'Typst output',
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
