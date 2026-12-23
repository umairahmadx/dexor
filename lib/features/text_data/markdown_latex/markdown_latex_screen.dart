import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _escapeLatex(String text) {
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    switch (char) {
      case '\\':
        buffer.write(r'\textbackslash{}');
      case '{':
        buffer.write(r'\{');
      case '}':
        buffer.write(r'\}');
      case r'$':
        buffer.write(r'\$');
      case '&':
        buffer.write(r'\&');
      case '#':
        buffer.write(r'\#');
      case '^':
        buffer.write(r'\^{}');
      case '_':
        buffer.write(r'\_');
      case '%':
        buffer.write(r'\%');
      case '~':
        buffer.write(r'\~{}');
      default:
        buffer.write(char);
    }
  }
  return buffer.toString();
}

String _inlineLatex(String input) {
  final buffer = StringBuffer();
  var index = 0;
  void writeEscaped(String text) {
    buffer.write(_escapeLatex(text));
  }

  bool wordBoundaryBefore(int at) =>
      at == 0 || !RegExp(r'[A-Za-z0-9]').hasMatch(input[at - 1]);

  while (index < input.length) {
    final char = input[index];
    if (char == '`') {
      final end = input.indexOf('`', index + 1);
      if (end > index) {
        buffer.write(r'\texttt{');
        buffer.write(_escapeLatex(input.substring(index + 1, end)));
        buffer.write('}');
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
          buffer.write(r'\includegraphics{');
          buffer.write(_escapeLatex(url));
          buffer.write('}');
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
          buffer.write(r'\href{');
          buffer.write(_escapeLatex(url));
          buffer.write('}{');
          buffer.write(_inlineLatex(label));
          buffer.write('}');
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
          final inner = input.substring(index + 2, end);
          buffer.write(r'\textbf{');
          buffer.write(_inlineLatex(inner));
          buffer.write('}');
          index = end + 2;
          continue;
        }
      }
    }
    if (char == '*' || char == '_') {
      if (char == '*' || wordBoundaryBefore(index)) {
        final end = input.indexOf(char, index + 1);
        if (end > index + 1 && input[index + 1] != ' ') {
          final inner = input.substring(index + 1, end);
          buffer.write(r'\emph{');
          buffer.write(_inlineLatex(inner));
          buffer.write('}');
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
          next == '_') {
        break;
      }
      index++;
    }
    writeEscaped(input.substring(start, index));
  }
  return buffer.toString();
}

List<String> _splitTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return [for (final cell in trimmed.split('|')) cell.trim()];
}

bool _isTableSeparator(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('-')) return false;
  final cells = _splitTableRow(trimmed);
  if (cells.isEmpty) return false;
  for (final cell in cells) {
    if (!RegExp(r'^:?-{3,}:?$').hasMatch(cell)) return false;
  }
  return true;
}

String _renderLatexTable(
  List<String> header,
  List<String> separator,
  List<List<String>> rows,
) {
  final alignments = <String>[];
  for (final cell in separator) {
    final trimmed = cell.trim();
    final left = trimmed.startsWith(':');
    final right = trimmed.endsWith(':');
    if (left && right) {
      alignments.add('c');
    } else if (right) {
      alignments.add('r');
    } else {
      alignments.add('l');
    }
  }
  final lines = <String>[
    '\\begin{tabular}{${alignments.join()}}',
    '\\hline',
    '${header.map((cell) => '\\textbf{${_inlineLatex(cell)}}').join(' & ')} \\\\',
    '\\hline',
  ];
  for (final row in rows) {
    final padded = List<String>.generate(
      header.length,
      (index) => index < row.length ? row[index] : '',
    );
    lines.add('${padded.map(_inlineLatex).join(' & ')} \\\\');
  }
  lines
    ..add('\\hline')
    ..add('\\end{tabular}');
  return lines.join('\n');
}

bool _isUnorderedList(String line) => RegExp(r'^\s*[-*+]\s+').hasMatch(line);
bool _isOrderedList(String line) => RegExp(r'^\s*\d+[.)]\s+').hasMatch(line);
bool _isHeading(String line) => RegExp(r'^\s*#{1,6}\s+').hasMatch(line);
bool _isHorizontalRule(String line) =>
    RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$').hasMatch(line);
bool _isBlockQuote(String line) => RegExp(r'^\s*>\s?').hasMatch(line);
bool _isFence(String line) => line.trimLeft().startsWith('```');

String _renderBlocks(List<String> lines) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }
    if (_isFence(line)) {
      index++;
      final code = <String>[];
      while (index < lines.length && !_isFence(lines[index])) {
        code.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      blocks.add('\\begin{verbatim}\n${code.join('\n')}\n\\end{verbatim}');
      continue;
    }
    final heading = RegExp(r'^\s*(#{1,6})\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final level = heading.group(1)!.length;
      final command = switch (level) {
        1 => 'section',
        2 => 'subsection',
        3 => 'subsubsection',
        4 => 'paragraph',
        5 => 'subparagraph',
        _ => 'subparagraph',
      };
      blocks.add('\\$command{${_inlineLatex(heading.group(2)!.trim())}}');
      index++;
      continue;
    }
    if (_isHorizontalRule(line)) {
      blocks.add('\\noindent\\rule{\\linewidth}{0.4pt}');
      index++;
      continue;
    }
    if (line.contains('|') &&
        index + 1 < lines.length &&
        _isTableSeparator(lines[index + 1])) {
      final header = _splitTableRow(line);
      final separator = _splitTableRow(lines[index + 1]);
      index += 2;
      final rows = <List<String>>[];
      while (index < lines.length &&
          lines[index].trim().isNotEmpty &&
          lines[index].contains('|')) {
        rows.add(_splitTableRow(lines[index]));
        index++;
      }
      blocks.add(_renderLatexTable(header, separator, rows));
      continue;
    }
    if (_isUnorderedList(line) || _isOrderedList(line)) {
      final ordered = _isOrderedList(line);
      final pattern = ordered
          ? RegExp(r'^\s*\d+[.)]\s+(.*)$')
          : RegExp(r'^\s*[-*+]\s+(.*)$');
      final items = <String>[];
      while (index < lines.length &&
          (ordered
              ? _isOrderedList(lines[index])
              : _isUnorderedList(lines[index]))) {
        final match = pattern.firstMatch(lines[index]);
        if (match != null) items.add(match.group(1)!.trim());
        index++;
      }
      final environment = ordered ? 'enumerate' : 'itemize';
      final listLines = <String>[
        '\\begin{$environment}',
        for (final item in items) '\\item ${_inlineLatex(item)}',
        '\\end{$environment}',
      ];
      blocks.add(listLines.join('\n'));
      continue;
    }
    if (_isBlockQuote(line)) {
      final quoteLines = <String>[];
      while (index < lines.length && _isBlockQuote(lines[index])) {
        quoteLines.add(lines[index].replaceFirst(RegExp(r'^\s*>\s?'), ''));
        index++;
      }
      blocks.add('\\begin{quote}\n${_renderBlocks(quoteLines)}\n\\end{quote}');
      continue;
    }
    final paragraphLines = <String>[];
    while (index < lines.length &&
        lines[index].trim().isNotEmpty &&
        !_isFence(lines[index]) &&
        !_isHeading(lines[index]) &&
        !_isHorizontalRule(lines[index]) &&
        !_isUnorderedList(lines[index]) &&
        !_isOrderedList(lines[index]) &&
        !_isBlockQuote(lines[index]) &&
        !(lines[index].contains('|') &&
            index + 1 < lines.length &&
            _isTableSeparator(lines[index + 1]))) {
      paragraphLines.add(lines[index].trim());
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      blocks.add(_inlineLatex(paragraphLines.join(' ')));
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

/// Converts Markdown into a LaTeX document body or full compilable document.
String markdownToLatex(String markdown, {bool fullDocument = true}) {
  if (markdown.length > 500000) {
    throw ArgumentError('Markdown input must be at most 500000 characters.');
  }
  final normalized = markdown
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  final body = _renderBlocks(normalized.split('\n'));
  if (!fullDocument) return '$body\n';
  return [
    r'\documentclass{article}',
    r'\usepackage[utf8]{inputenc}',
    r'\usepackage[T1]{fontenc}',
    r'\usepackage{hyperref}',
    r'\usepackage{graphicx}',
    '',
    r'\begin{document}',
    '',
    body,
    '',
    r'\end{document}',
    '',
  ].join('\n');
}

class MarkdownLatexScreen extends StatefulWidget {
  const MarkdownLatexScreen({super.key});

  @override
  State<MarkdownLatexScreen> createState() => _MarkdownLatexScreenState();
}

class _MarkdownLatexScreenState extends State<MarkdownLatexScreen> {
  final _controller = TextEditingController(
    text:
        '# Project Notes\n\n'
        'Hello **world** with `inline_code` and a [link](https://example.com).\n\n'
        '- First item\n- Second item\n\n'
        '| Name | Value |\n| --- | ---: |\n| Alpha | 1 |\n',
  );
  bool _fullDocument = true;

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
      output = markdownToLatex(_controller.text, fullDocument: _fullDocument);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown to LaTeX')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Markdown headings, emphasis, code, links, lists, quotes, '
            'and tables into LaTeX source.',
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
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Full LaTeX document'),
            value: _fullDocument,
            onChanged: (value) => setState(() => _fullDocument = value),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 8),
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
                          'LaTeX output',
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
