import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/shared_widgets.dart';

class MarkdownPreviewScreen extends StatefulWidget {
  const MarkdownPreviewScreen({super.key});

  @override
  State<MarkdownPreviewScreen> createState() => _MarkdownPreviewScreenState();
}

class _MarkdownPreviewScreenState extends State<MarkdownPreviewScreen> {
  String _source = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseStyle = theme.textTheme.bodyMedium ?? const TextStyle();
    final blocks = _parseBlocks(_source, baseStyle, context);
    final lineCount = _source.isEmpty
        ? 0
        : _source.replaceAll('\r\n', '\n').split('\n').length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Markdown Preview'),
        actions: [CopyButton(text: _source, label: 'Copy')],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Padding(
                padding: const EdgeInsets.all(AppTokens.spacingMd),
                child: ThemedCodeEditor(
                  initialValue: _source,
                  onChanged: (value) => setState(() => _source = value),
                  hint: '# Write Markdown…',
                  minLines: 8,
                  maxLines: 40,
                ),
              ),
              right: Container(
                padding: const EdgeInsets.all(AppTokens.spacingMd),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: blocks.isEmpty
                        ? [
                            Text(
                              'Preview will appear here.',
                              style: baseStyle.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                          ]
                        : blocks,
                  ),
                ),
              ),
            ),
          ),
          ToolStatusBar(info: ['${_source.length} chars', '$lineCount lines']),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Block parser
// ---------------------------------------------------------------------------

List<Widget> _parseBlocks(String md, TextStyle base, BuildContext context) {
  final lines = md.replaceAll('\r\n', '\n').split('\n');
  final widgets = <Widget>[];
  final n = lines.length;
  var i = 0;

  final headingRe = RegExp(r'^(#{1,6})\s+(.*)$');
  final hrRe = RegExp(r'^(?:---|\*\*\*|___)\s*$');
  final bulletRe = RegExp(r'^[-*+]\s+');
  final orderedRe = RegExp(r'^\d+[.)]\s+');
  final blockquoteRe = RegExp(r'^>\s?');

  while (i < n) {
    final trimmed = lines[i].trim();

    // Fenced code block.
    if (trimmed.startsWith('```')) {
      final language = trimmed.substring(3).trim();
      final buf = <String>[];
      i++;
      while (i < n && !lines[i].trim().startsWith('```')) {
        buf.add(lines[i]);
        i++;
      }
      i++; // Consume closing fence (if present).
      widgets.add(_codeBlock(buf.join('\n'), language, base, context));
      continue;
    }

    // Table.
    if (trimmed.contains('|') && i + 1 < n && _isTableDivider(lines[i + 1])) {
      final header = _splitTableRow(lines[i]);
      i += 2;
      final rows = <List<String>>[];
      while (i < n &&
          lines[i].trim().contains('|') &&
          lines[i].trim().isNotEmpty) {
        rows.add(_splitTableRow(lines[i]));
        i++;
      }
      widgets.add(_table(header, rows, base, context));
      continue;
    }

    // Heading.
    final hMatch = headingRe.firstMatch(trimmed);
    if (hMatch != null) {
      final level = hMatch.group(1)!.length;
      final text = hMatch.group(2)!;
      widgets.add(_heading(text, level, base, context));
      i++;
      continue;
    }

    // Horizontal rule.
    if (hrRe.hasMatch(trimmed)) {
      widgets.add(
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Divider(),
        ),
      );
      i++;
      continue;
    }

    // Blockquote.
    if (trimmed.startsWith('>')) {
      final buf = <String>[];
      while (i < n && lines[i].trim().startsWith('>')) {
        buf.add(lines[i].trim().replaceFirst(blockquoteRe, ''));
        i++;
      }
      widgets.add(_blockquote(buf.join('\n'), base, context));
      continue;
    }

    // Unordered list (including task lists).
    if (bulletRe.hasMatch(trimmed)) {
      final items = <String>[];
      while (i < n && bulletRe.hasMatch(lines[i].trim())) {
        items.add(lines[i].trim().replaceFirst(bulletRe, ''));
        i++;
      }
      widgets.add(_bulletList(items, base, context));
      continue;
    }

    // Ordered list.
    if (orderedRe.hasMatch(trimmed)) {
      final items = <String>[];
      while (i < n && orderedRe.hasMatch(lines[i].trim())) {
        items.add(lines[i].trim().replaceFirst(orderedRe, ''));
        i++;
      }
      widgets.add(_orderedList(items, base, context));
      continue;
    }

    // Blank line.
    if (trimmed.isEmpty) {
      i++;
      continue;
    }

    // Paragraph: gather consecutive non-special lines.
    final para = <String>[];
    while (i < n &&
        lines[i].trim().isNotEmpty &&
        !lines[i].trim().startsWith('```') &&
        !headingRe.hasMatch(lines[i].trim()) &&
        !hrRe.hasMatch(lines[i].trim()) &&
        !lines[i].trim().startsWith('>') &&
        !bulletRe.hasMatch(lines[i].trim()) &&
        !orderedRe.hasMatch(lines[i].trim())) {
      para.add(lines[i].trimRight());
      i++;
    }
    final joined = StringBuffer();
    for (var k = 0; k < para.length; k++) {
      final line = para[k];
      final hardBreak = line.endsWith('  ') || line.endsWith('\\');
      final clean = hardBreak
          ? line.substring(0, line.length - (line.endsWith('  ') ? 2 : 1))
          : line;
      joined.write(clean);
      if (k < para.length - 1) joined.write(hardBreak ? '\n' : ' ');
    }
    widgets.add(_paragraph(joined.toString(), base, context));
  }

  return widgets;
}

bool _isTableDivider(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('-')) return false;
  return RegExp(r'^\|?\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)*\|?$')
      .hasMatch(trimmed);
}

List<String> _splitTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return trimmed.split('|').map((cell) => cell.trim()).toList(growable: false);
}

Widget _table(
  List<String> header,
  List<List<String>> rows,
  TextStyle base,
  BuildContext context,
) {
  final theme = Theme.of(context);
  final columnCount = [
    header.length,
    ...rows.map((row) => row.length),
  ].reduce((a, b) => a > b ? a : b);
  final headerStyle = base.copyWith(fontWeight: FontWeight.bold);

  TableRow buildRow(
    List<String> cells,
    TextStyle style, {
    bool isHeader = false,
  }) {
    return TableRow(
      decoration: isHeader
          ? BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
            )
          : null,
      children: [
        for (var c = 0; c < columnCount; c++)
          Padding(
            padding: const EdgeInsets.all(8),
            child: SelectableText.rich(
              TextSpan(
                children: _parseInline(
                  c < cells.length ? cells[c] : '',
                  style,
                  context,
                ),
                style: style,
              ),
            ),
          ),
      ],
    );
  }

  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: TableBorder.all(color: theme.colorScheme.outlineVariant),
        children: [
          buildRow(header, headerStyle, isHeader: true),
          for (final row in rows) buildRow(row, base),
        ],
      ),
    ),
  );
}

Widget _heading(String text, int level, TextStyle base, BuildContext context) {
  final sizes = [28, 24, 20, 18, 16, 14];
  final size = sizes[level - 1];
  final theme = Theme.of(context);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: SelectableText.rich(
      TextSpan(
        children: _parseInline(text, base, context),
        style: base.copyWith(
          fontSize: size.toDouble(),
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurface,
        ),
      ),
    ),
  );
}

Widget _paragraph(String text, TextStyle base, BuildContext context) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: SelectableText.rich(
      TextSpan(children: _parseInline(text, base, context), style: base),
    ),
  );
}

Widget _codeBlock(
  String code,
  String language,
  TextStyle base,
  BuildContext context,
) {
  final theme = Theme.of(context);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (language.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                language,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          SelectableText(code, style: base.copyWith(fontFamily: 'monospace')),
        ],
      ),
    ),
  );
}

Widget _blockquote(String text, TextStyle base, BuildContext context) {
  final theme = Theme.of(context);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: theme.colorScheme.primary, width: 3),
        ),
      ),
      child: SelectableText.rich(
        TextSpan(
          children: _parseInline(text, base, context),
          style: base.copyWith(
            fontStyle: FontStyle.italic,
            color: theme.colorScheme.outline,
          ),
        ),
      ),
    ),
  );
}

Widget _bulletList(List<String> items, TextStyle base, BuildContext context) {
  final taskRe = RegExp(r'^\[([ xX])\]\s+(.*)$');
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Builder(
              builder: (context) {
                final task = taskRe.firstMatch(item);
                if (task != null) {
                  final checked = task.group(1)!.toLowerCase() == 'x';
                  final text = task.group(2)!;
                  final style = checked
                      ? base.copyWith(
                          decoration: TextDecoration.lineThrough,
                          color: Theme.of(context).colorScheme.outline,
                        )
                      : base;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        checked
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SelectableText.rich(
                          TextSpan(
                            children: _parseInline(text, style, context),
                            style: style,
                          ),
                        ),
                      ),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•  '),
                    Expanded(
                      child: SelectableText.rich(
                        TextSpan(
                          children: _parseInline(item, base, context),
                          style: base,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    ),
  );
}

Widget _orderedList(List<String> items, TextStyle base, BuildContext context) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var idx = 0; idx < items.length; idx++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${idx + 1}.  '),
                Expanded(
                  child: SelectableText.rich(
                    TextSpan(
                      children: _parseInline(items[idx], base, context),
                      style: base,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Inline parser (code, bold, italic, strikethrough, links, images)
// ---------------------------------------------------------------------------

List<TextSpan> _parseInline(String src, TextStyle base, BuildContext context) {
  final theme = Theme.of(context);
  final codeStyle = base.copyWith(
    fontFamily: 'monospace',
    backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.08),
  );
  final linkStyle = base.copyWith(
    color: AppColors.blue,
    decoration: TextDecoration.underline,
  );
  final boldStyle = base.copyWith(fontWeight: FontWeight.bold);
  final italicStyle = base.copyWith(fontStyle: FontStyle.italic);
  final strikeStyle = base.copyWith(decoration: TextDecoration.lineThrough);

  final spans = <TextSpan>[];
  final n = src.length;
  var pos = 0;

  void addLink(String text, String url, TextStyle style) {
    final recognizer = TapGestureRecognizer()
      ..onTap = () {
        if (url.isEmpty) return;
        Clipboard.setData(ClipboardData(text: url));
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('URL copied: $url')));
      };
    spans.add(
      TextSpan(
        text: text,
        style: linkStyle.merge(style),
        recognizer: recognizer,
      ),
    );
  }

  while (pos < n) {
    final c = src[pos];

    // Backslash escape.
    if (c == '\\' && pos + 1 < n) {
      spans.add(TextSpan(text: src[pos + 1], style: base));
      pos += 2;
      continue;
    }

    // Inline code.
    if (c == '`') {
      final end = src.indexOf('`', pos + 1);
      if (end == -1) {
        spans.add(TextSpan(text: src[pos], style: base));
        pos++;
        continue;
      }
      spans.add(TextSpan(text: src.substring(pos + 1, end), style: codeStyle));
      pos = end + 1;
      continue;
    }

    // Image ![alt](url) — rendered as a labelled placeholder (offline-safe).
    if (src.startsWith('![', pos)) {
      final closeBracket = src.indexOf(']', pos + 2);
      if (closeBracket != -1 &&
          closeBracket + 1 < n &&
          src[closeBracket + 1] == '(') {
        final closeParen = src.indexOf(')', closeBracket + 1);
        if (closeParen != -1) {
          final alt = src.substring(pos + 2, closeBracket);
          final url = src.substring(closeBracket + 2, closeParen);
          addLink('🖼 ${alt.isEmpty ? url : alt}', url, italicStyle);
          pos = closeParen + 1;
          continue;
        }
      }
    }

    // Link [text](url).
    if (c == '[') {
      final closeBracket = src.indexOf(']', pos);
      if (closeBracket != -1 &&
          closeBracket + 1 < n &&
          src[closeBracket + 1] == '(') {
        final closeParen = src.indexOf(')', closeBracket + 1);
        if (closeParen != -1) {
          final text = src.substring(pos + 1, closeBracket);
          final url = src.substring(closeBracket + 2, closeParen);
          addLink(text, url, base);
          pos = closeParen + 1;
          continue;
        }
      }
    }

    // Autolink <https://...> or <mailto:...>.
    if (c == '<') {
      final match = RegExp(r'^<((?:https?|mailto):[^>\s]+)>')
          .firstMatch(src.substring(pos));
      if (match != null) {
        final url = match.group(1)!;
        addLink(url, url, base);
        pos += match.group(0)!.length;
        continue;
      }
    }

    // Bold **text** or __text__.
    if (src.startsWith('**', pos) || src.startsWith('__', pos)) {
      final marker = src.substring(pos, pos + 2);
      final end = src.indexOf(marker, pos + 2);
      if (end != -1) {
        final inner = src.substring(pos + 2, end);
        spans.addAll(_parseInline(inner, boldStyle, context));
        pos = end + 2;
        continue;
      }
    }

    // Strikethrough ~~text~~.
    if (src.startsWith('~~', pos)) {
      final end = src.indexOf('~~', pos + 2);
      if (end != -1) {
        final inner = src.substring(pos + 2, end);
        spans.addAll(_parseInline(inner, strikeStyle, context));
        pos = end + 2;
        continue;
      }
    }

    // Italic *text* or _text_.
    if (c == '*' || c == '_') {
      final end = src.indexOf(c, pos + 1);
      if (end != -1 && end > pos + 1) {
        final inner = src.substring(pos + 1, end);
        spans.addAll(_parseInline(inner, italicStyle, context));
        pos = end + 1;
        continue;
      }
    }

    // Literal run up to the next special character.
    var next = pos + 1;
    while (next < n) {
      final ch = src[next];
      if (ch == '`' ||
          ch == '[' ||
          ch == '*' ||
          ch == '_' ||
          ch == '~' ||
          ch == '<' ||
          ch == '\\') {
        break;
      }
      next++;
    }
    spans.add(TextSpan(text: src.substring(pos, next), style: base));
    pos = next;
  }

  return spans;
}
