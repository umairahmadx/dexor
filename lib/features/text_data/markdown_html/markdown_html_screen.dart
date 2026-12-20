import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _escapeHtml(String value) {
  return value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');
}

String _safeUrl(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return '#';
  final lower = trimmed.toLowerCase();
  final allowed =
      lower.startsWith('http://') ||
      lower.startsWith('https://') ||
      lower.startsWith('mailto:') ||
      lower.startsWith('tel:') ||
      lower.startsWith('/') ||
      lower.startsWith('#') ||
      lower.startsWith('./') ||
      lower.startsWith('../') ||
      !trimmed.contains(':');
  return allowed ? trimmed : '#';
}

String _renderInline(String input) {
  final codeSpans = <String>[];
  var working = input.replaceAllMapped(RegExp(r'`([^`]+)`'), (match) {
    final index = codeSpans.length;
    codeSpans.add('<code>${_escapeHtml(match.group(1) ?? '')}</code>');
    return '\u0000$index\u0000';
  });
  working = _escapeHtml(working);

  working = working.replaceAllMapped(
    RegExp(r'!\[([^\]]*)\]\(([^)\s]+)(?:\s+&quot;([^&]*)&quot;)?\)'),
    (match) {
      final alt = match.group(1) ?? '';
      final url = _safeUrl(match.group(2) ?? '');
      final title = match.group(3);
      final titleAttr = title == null || title.isEmpty ? '' : ' title="$title"';
      return '<img src="$url" alt="$alt"$titleAttr>';
    },
  );
  working = working.replaceAllMapped(
    RegExp(r'\[([^\]]+)\]\(([^)\s]+)(?:\s+&quot;([^&]*)&quot;)?\)'),
    (match) {
      final label = match.group(1) ?? '';
      final url = _safeUrl(match.group(2) ?? '');
      final title = match.group(3);
      final titleAttr = title == null || title.isEmpty ? '' : ' title="$title"';
      return '<a href="$url"$titleAttr>$label</a>';
    },
  );
  working = working.replaceAllMapped(
    RegExp(r'\*\*\*(.+?)\*\*\*'),
    (match) => '<strong><em>${match.group(1)}</em></strong>',
  );
  working = working.replaceAllMapped(
    RegExp(r'\*\*(.+?)\*\*'),
    (match) => '<strong>${match.group(1)}</strong>',
  );
  working = working.replaceAllMapped(
    RegExp(r'__(.+?)__'),
    (match) => '<strong>${match.group(1)}</strong>',
  );
  working = working.replaceAllMapped(
    RegExp(r'\*([^*\n]+)\*'),
    (match) => '<em>${match.group(1)}</em>',
  );
  working = working.replaceAllMapped(
    RegExp(r'_([^_\n]+)_'),
    (match) => '<em>${match.group(1)}</em>',
  );
  working = working.replaceAllMapped(
    RegExp(r'~~(.+?)~~'),
    (match) => '<del>${match.group(1)}</del>',
  );

  for (var index = 0; index < codeSpans.length; index++) {
    working = working.replaceAll('\u0000$index\u0000', codeSpans[index]);
  }
  return working;
}

bool _isTableDivider(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('-') || !trimmed.contains('|')) return false;
  return RegExp(
    r'^\s*\|?\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)*\|?\s*$',
  ).hasMatch(trimmed);
}

List<String> _splitTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return trimmed.split('|').map((cell) => cell.trim()).toList();
}

bool _startsBlock(List<String> lines, int index) {
  final trimmed = lines[index].trim();
  return trimmed.startsWith('```') ||
      trimmed.startsWith('~~~') ||
      RegExp(r'^#{1,6}\s+').hasMatch(trimmed) ||
      RegExp(r'^(\*{3,}|-{3,}|_{3,})\s*$').hasMatch(trimmed) ||
      RegExp(r'^[-*+]\s+').hasMatch(trimmed) ||
      RegExp(r'^\d+[.)]\s+').hasMatch(trimmed) ||
      trimmed.startsWith('>') ||
      (trimmed.contains('|') &&
          index + 1 < lines.length &&
          _isTableDivider(lines[index + 1]));
}

String _renderBlocks(String markdown) {
  final lines = markdown.replaceAll('\r\n', '\n').split('\n');
  final out = StringBuffer();
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      index++;
      continue;
    }
    if (trimmed.startsWith('```') || trimmed.startsWith('~~~')) {
      final fence = trimmed.startsWith('```') ? '```' : '~~~';
      final language = trimmed.substring(3).trim();
      final code = <String>[];
      index++;
      while (index < lines.length && !lines[index].trim().startsWith(fence)) {
        code.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      final languageAttr = language.isEmpty
          ? ''
          : ' class="language-${_escapeHtml(language)}"';
      out.writeln(
        '<pre><code$languageAttr>${_escapeHtml(code.join('\n'))}</code></pre>',
      );
      continue;
    }
    final heading = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(trimmed);
    if (heading != null) {
      final level = heading.group(1)!.length;
      out.writeln(
        '<h$level>${_renderInline(heading.group(2)!.trim())}</h$level>',
      );
      index++;
      continue;
    }
    if (RegExp(r'^(\*{3,}|-{3,}|_{3,})\s*$').hasMatch(trimmed)) {
      out.writeln('<hr>');
      index++;
      continue;
    }
    if (trimmed.contains('|') &&
        index + 1 < lines.length &&
        _isTableDivider(lines[index + 1])) {
      final header = _splitTableRow(lines[index]);
      index += 2;
      final rows = <List<String>>[];
      while (index < lines.length &&
          lines[index].trim().contains('|') &&
          lines[index].trim().isNotEmpty) {
        rows.add(_splitTableRow(lines[index]));
        index++;
      }
      out.writeln('<table>');
      out.writeln('<thead><tr>');
      for (final cell in header) {
        out.writeln('<th>${_renderInline(cell)}</th>');
      }
      out.writeln('</tr></thead>');
      if (rows.isNotEmpty) {
        out.writeln('<tbody>');
        for (final row in rows) {
          out.writeln('<tr>');
          for (var cellIndex = 0; cellIndex < header.length; cellIndex++) {
            final cell = cellIndex < row.length ? row[cellIndex] : '';
            out.writeln('<td>${_renderInline(cell)}</td>');
          }
          out.writeln('</tr>');
        }
        out.writeln('</tbody>');
      }
      out.writeln('</table>');
      continue;
    }
    if (trimmed.startsWith('>')) {
      final quoteLines = <String>[];
      while (index < lines.length && lines[index].trim().startsWith('>')) {
        quoteLines.add(lines[index].trim().replaceFirst(RegExp(r'^>\s?'), ''));
        index++;
      }
      out.writeln('<blockquote>');
      final inner = _renderBlocks(quoteLines.join('\n'));
      if (inner.isNotEmpty) out.write(inner);
      out.writeln('</blockquote>');
      continue;
    }
    if (RegExp(r'^[-*+]\s+').hasMatch(trimmed)) {
      out.writeln('<ul>');
      while (index < lines.length &&
          RegExp(r'^[-*+]\s+').hasMatch(lines[index].trim())) {
        final item = lines[index].trim().replaceFirst(RegExp(r'^[-*+]\s+'), '');
        out.writeln('<li>${_renderInline(item)}</li>');
        index++;
      }
      out.writeln('</ul>');
      continue;
    }
    if (RegExp(r'^\d+[.)]\s+').hasMatch(trimmed)) {
      out.writeln('<ol>');
      while (index < lines.length &&
          RegExp(r'^\d+[.)]\s+').hasMatch(lines[index].trim())) {
        final item = lines[index].trim().replaceFirst(
          RegExp(r'^\d+[.)]\s+'),
          '',
        );
        out.writeln('<li>${_renderInline(item)}</li>');
        index++;
      }
      out.writeln('</ol>');
      continue;
    }
    final paragraph = <String>[];
    while (index < lines.length &&
        lines[index].trim().isNotEmpty &&
        (paragraph.isEmpty || !_startsBlock(lines, index))) {
      paragraph.add(lines[index].trim());
      index++;
    }
    out.writeln('<p>${_renderInline(paragraph.join('\n'))}</p>');
  }
  return out.toString().trimRight();
}

/// Converts Markdown text to an HTML fragment or standalone document.
String markdownToHtml(
  String markdown, {
  String title = 'Document',
  bool fullDocument = true,
}) {
  final body = _renderBlocks(markdown);
  if (!fullDocument) return body;
  return '<!DOCTYPE html>\n'
      '<html lang="en">\n'
      '<head>\n'
      '  <meta charset="utf-8">\n'
      '  <meta name="viewport" content="width=device-width, initial-scale=1">\n'
      '  <title>${_escapeHtml(title)}</title>\n'
      '</head>\n'
      '<body>\n'
      '${body.isEmpty ? '' : '$body\n'}'
      '</body>\n'
      '</html>';
}

class MarkdownHtmlScreen extends StatefulWidget {
  const MarkdownHtmlScreen({super.key});

  @override
  State<MarkdownHtmlScreen> createState() => _MarkdownHtmlScreenState();
}

class _MarkdownHtmlScreenState extends State<MarkdownHtmlScreen> {
  final _titleController = TextEditingController(text: 'Document');
  String _input = '';
  bool _fullDocument = true;

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_rebuild);
  }

  @override
  void dispose() {
    _titleController.removeListener(_rebuild);
    _titleController.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final output = _input.trim().isEmpty
        ? ''
        : markdownToHtml(
            _input,
            title: _titleController.text,
            fullDocument: _fullDocument,
          );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Markdown to HTML'),
        actions: [
          if (output.isNotEmpty) CopyButton(text: output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'HTML title',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                FilterChip(
                  label: const Text('Full HTML document'),
                  selected: _fullDocument,
                  onSelected: (value) => setState(() => _fullDocument = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Markdown',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _input,
                        onChanged: (value) => setState(() => _input = value),
                        hint: '# Heading\n\nSome **bold** text.',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'HTML',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Generated HTML will appear here',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              _fullDocument ? 'Full document' : 'HTML fragment',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
