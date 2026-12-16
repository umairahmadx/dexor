import 'package:flutter/material.dart';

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
          ToolStatusBar(
            info: ['${_source.length} chars', '$lineCount lines'],
          ),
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
  final bulletRe = RegExp(r'^[-*]\s+');
  final orderedRe = RegExp(r'^\d+\.\s+');
  final blockquoteRe = RegExp(r'^>\s?');

  while (i < n) {
    final trimmed = lines[i].trim();

    // Fenced code block.
    if (trimmed.startsWith('```')) {
      final buf = <String>[];
      i++;
      while (i < n && !lines[i].trim().startsWith('```')) {
        buf.add(lines[i]);
        i++;
      }
      i++; // Consume closing fence (if present).
      widgets.add(_codeBlock(buf.join('\n'), context));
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
      widgets.add(const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Divider(),
      ));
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

    // Unordered list.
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
      para.add(lines[i].trim());
      i++;
    }
    widgets.add(_paragraph(para.join(' '), base, context));
  }

  return widgets;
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

Widget _codeBlock(String code, BuildContext context) {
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
      child: SelectableText(
        code,
        style: base(context).copyWith(fontFamily: 'monospace'),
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
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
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

TextStyle base(BuildContext context) =>
    Theme.of(context).textTheme.bodyMedium ?? const TextStyle();

// ---------------------------------------------------------------------------
// Inline parser (code, bold, italic, links)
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

  final spans = <TextSpan>[];
  final n = src.length;
  var pos = 0;

  while (pos < n) {
    final c = src[pos];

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

    // Link [text](url).
    if (c == '[') {
      final closeBracket = src.indexOf(']', pos);
      if (closeBracket != -1 &&
          closeBracket + 1 < n &&
          src[closeBracket + 1] == '(') {
        final closeParen = src.indexOf(')', closeBracket + 1);
        if (closeParen != -1) {
          final text = src.substring(pos + 1, closeBracket);
          spans.add(TextSpan(text: text, style: linkStyle));
          pos = closeParen + 1;
          continue;
        }
      }
    }

    // Bold **text**.
    if (pos + 1 < n && c == '*' && src[pos + 1] == '*') {
      final end = src.indexOf('**', pos + 2);
      if (end != -1) {
        spans.add(TextSpan(
          text: src.substring(pos + 2, end),
          style: boldStyle,
        ));
        pos = end + 2;
        continue;
      }
    }

    // Italic *text*.
    if (c == '*') {
      final end = src.indexOf('*', pos + 1);
      if (end != -1) {
        spans.add(TextSpan(
          text: src.substring(pos + 1, end),
          style: italicStyle,
        ));
        pos = end + 1;
        continue;
      }
    }

    // Literal run up to the next special character.
    var next = pos + 1;
    while (next < n) {
      final ch = src[next];
      if (ch == '`' || ch == '[' || ch == '*') break;
      next++;
    }
    spans.add(TextSpan(text: src.substring(pos, next), style: base));
    pos = next;
  }

  return spans;
}
