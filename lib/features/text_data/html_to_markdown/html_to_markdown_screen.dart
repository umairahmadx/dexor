import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _voidHtmlTags = {
  'area',
  'base',
  'br',
  'col',
  'embed',
  'hr',
  'img',
  'input',
  'link',
  'meta',
  'param',
  'source',
  'track',
  'wbr',
};

const _skipHtmlTags = {
  'head',
  'script',
  'style',
  'noscript',
  'template',
  'svg',
};

const _blockHtmlTags = {
  'p',
  'div',
  'section',
  'article',
  'main',
  'header',
  'footer',
  'aside',
  'nav',
  'figure',
  'figcaption',
  'address',
  'blockquote',
  'pre',
  'ul',
  'ol',
  'li',
  'table',
  'hr',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'body',
  'html',
  'form',
  'fieldset',
  'details',
  'summary',
};

String _decodeHtmlEntities(String input) {
  const named = {
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'nbsp': ' ',
    'copy': '©',
    'reg': '®',
    'trade': '™',
    'hellip': '…',
    'mdash': '—',
    'ndash': '–',
    'lsquo': '‘',
    'rsquo': '’',
    'ldquo': '“',
    'rdquo': '”',
    'bull': '•',
    'middot': '·',
    'deg': '°',
    'times': '×',
    'divide': '÷',
    'euro': '€',
    'pound': '£',
    'yen': '¥',
  };
  return input.replaceAllMapped(
    RegExp(r'&(#x[0-9a-fA-F]+|#[0-9]+|[A-Za-z]+);'),
    (match) {
      final entity = match.group(1)!;
      if (entity.startsWith('#x') || entity.startsWith('#X')) {
        final code = int.tryParse(entity.substring(2), radix: 16);
        return code == null ? match.group(0)! : String.fromCharCode(code);
      }
      if (entity.startsWith('#')) {
        final code = int.tryParse(entity.substring(1));
        return code == null ? match.group(0)! : String.fromCharCode(code);
      }
      return named[entity] ?? match.group(0)!;
    },
  );
}

sealed class _HtmlNode {
  const _HtmlNode();
}

class _HtmlText extends _HtmlNode {
  const _HtmlText(this.text);
  final String text;
}

class _HtmlElement extends _HtmlNode {
  _HtmlElement(this.tag, this.attributes) : children = <_HtmlNode>[];
  final String tag;
  final Map<String, String> attributes;
  final List<_HtmlNode> children;
}

int _findHtmlTagEnd(String input, int start) {
  var quote = '';
  for (var index = start; index < input.length; index++) {
    final char = input[index];
    if (quote.isNotEmpty) {
      if (char == quote) quote = '';
    } else if (char == '"' || char == "'") {
      quote = char;
    } else if (char == '>') {
      return index;
    }
  }
  return -1;
}

Map<String, String> _parseHtmlAttributes(String input) {
  final attributes = <String, String>{};
  final pattern = RegExp(
    r'''([A-Za-z_:][A-Za-z0-9_.:-]*)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+)))?''',
  );
  for (final match in pattern.allMatches(input)) {
    final name = match.group(1)!.toLowerCase();
    final value = match.group(2) ?? match.group(3) ?? match.group(4) ?? '';
    attributes[name] = _decodeHtmlEntities(value);
  }
  return attributes;
}

List<_HtmlNode> _parseHtml(String input) {
  final root = _HtmlElement('#root', <String, String>{});
  final stack = <_HtmlElement>[root];
  var index = 0;
  while (index < input.length) {
    if (input.startsWith('<!--', index)) {
      final end = input.indexOf('-->', index + 4);
      index = end < 0 ? input.length : end + 3;
      continue;
    }
    if (input.startsWith('<!', index) || input.startsWith('<?', index)) {
      final end = _findHtmlTagEnd(input, index + 2);
      index = end < 0 ? input.length : end + 1;
      continue;
    }
    if (input.startsWith('</', index)) {
      final end = _findHtmlTagEnd(input, index + 2);
      if (end < 0) break;
      final name = input
          .substring(index + 2, end)
          .trim()
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .first;
      for (var position = stack.length - 1; position > 0; position--) {
        if (stack[position].tag == name) {
          stack.removeRange(position, stack.length);
          break;
        }
      }
      index = end + 1;
      continue;
    }
    if (input[index] == '<' &&
        index + 1 < input.length &&
        RegExp(r'[A-Za-z]').hasMatch(input[index + 1])) {
      final end = _findHtmlTagEnd(input, index + 1);
      if (end < 0) break;
      final inner = input.substring(index + 1, end);
      final trimmedRight = inner.trimRight();
      final explicitSelfClosing = trimmedRight.endsWith('/');
      final body = explicitSelfClosing
          ? trimmedRight.substring(0, trimmedRight.length - 1)
          : trimmedRight;
      final nameMatch = RegExp(
        r'^\s*([A-Za-z][A-Za-z0-9:-]*)',
      ).firstMatch(body);
      if (nameMatch == null) {
        index = end + 1;
        continue;
      }
      final tag = nameMatch.group(1)!.toLowerCase();
      final attributeText = body.substring(nameMatch.end);
      index = end + 1;
      if ((tag == 'script' || tag == 'style') && !explicitSelfClosing) {
        final closePattern = RegExp('</\\s*$tag\\s*>', caseSensitive: false);
        final match = closePattern.firstMatch(input.substring(index));
        if (match != null) index += match.end;
        continue;
      }
      if ((tag == 'pre' || tag == 'textarea') && !explicitSelfClosing) {
        final closePattern = RegExp('</\\s*$tag\\s*>', caseSensitive: false);
        final match = closePattern.firstMatch(input.substring(index));
        final contentEnd = match == null ? input.length : index + match.start;
        final content = input.substring(index, contentEnd);
        final element = _HtmlElement(tag, _parseHtmlAttributes(attributeText));
        if (tag == 'pre') {
          final codeOpen = RegExp(
            r'^\s*<code\b([^>]*)>',
            caseSensitive: false,
          ).firstMatch(content);
          if (codeOpen != null) {
            final codeClose = RegExp(
              r'</code>\s*$',
              caseSensitive: false,
            ).firstMatch(content);
            final codeElement = _HtmlElement(
              'code',
              _parseHtmlAttributes(codeOpen.group(1) ?? ''),
            );
            final inner = content.substring(
              codeOpen.end,
              codeClose?.start ?? content.length,
            );
            codeElement.children.add(_HtmlText(_decodeHtmlEntities(inner)));
            element.children.add(codeElement);
          } else {
            element.children.add(_HtmlText(_decodeHtmlEntities(content)));
          }
        } else {
          element.children.add(_HtmlText(_decodeHtmlEntities(content)));
        }
        stack.last.children.add(element);
        index = match == null ? input.length : index + match.end;
        continue;
      }
      final element = _HtmlElement(tag, _parseHtmlAttributes(attributeText));
      stack.last.children.add(element);
      final isVoid = _voidHtmlTags.contains(tag);
      if (!isVoid && !explicitSelfClosing) {
        stack.add(element);
      }
      continue;
    }
    final nextTag = input.indexOf('<', index);
    final end = nextTag < 0 ? input.length : nextTag;
    final text = _decodeHtmlEntities(input.substring(index, end));
    if (text.isNotEmpty && stack.isNotEmpty) {
      stack.last.children.add(_HtmlText(text));
    }
    index = end;
  }
  return root.children;
}

String _normalizeInlineText(String input) {
  return input.replaceAll(RegExp(r'\s+'), ' ');
}

String _plainText(_HtmlNode node) {
  if (node is _HtmlText) return node.text;
  if (node is _HtmlElement) {
    if (node.tag == 'br') return '\n';
    final buffer = StringBuffer();
    for (final child in node.children) {
      buffer.write(_plainText(child));
    }
    return buffer.toString();
  }
  return '';
}

String htmlToMarkdown(String html) {
  if (html.trim().isEmpty) return '';
  final nodes = _parseHtml(html);
  final renderer = _MarkdownRenderer();
  return renderer
      .renderBlocks(nodes)
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

class _MarkdownRenderer {
  String renderBlocks(List<_HtmlNode> nodes) {
    final blocks = <String>[];
    final inlineBuffer = StringBuffer();

    void flushInline() {
      final text = inlineBuffer.toString().trim();
      inlineBuffer.clear();
      if (text.isNotEmpty) blocks.add(text);
    }

    for (final node in nodes) {
      if (node is _HtmlText) {
        inlineBuffer.write(_normalizeInlineText(node.text));
        continue;
      }
      if (node is! _HtmlElement) continue;
      if (_skipHtmlTags.contains(node.tag)) continue;
      if (_blockHtmlTags.contains(node.tag)) {
        flushInline();
        final rendered = _renderBlockElement(node).trim();
        if (rendered.isNotEmpty) blocks.add(rendered);
      } else {
        inlineBuffer.write(renderInline(node));
      }
    }
    flushInline();
    return blocks.join('\n\n');
  }

  String renderInlineChildren(_HtmlElement element) {
    final buffer = StringBuffer();
    for (final child in element.children) {
      if (child is _HtmlText) {
        buffer.write(_normalizeInlineText(child.text));
      } else if (child is _HtmlElement) {
        if (_skipHtmlTags.contains(child.tag)) continue;
        buffer.write(renderInline(child));
      }
    }
    return buffer.toString();
  }

  String renderInline(_HtmlElement element) {
    switch (element.tag) {
      case 'br':
        return '  \n';
      case 'img':
        final src = element.attributes['src'] ?? '';
        if (src.isEmpty) return '';
        final alt = element.attributes['alt'] ?? '';
        return '![$alt]($src)';
      case 'a':
        final href = element.attributes['href'] ?? '';
        var text = renderInlineChildren(element).trim();
        if (href.isEmpty) return text;
        if (text.isEmpty) text = href;
        final title = element.attributes['title'];
        final titlePart = title == null || title.isEmpty
            ? ''
            : ' "${title.replaceAll('"', r'\"')}"';
        return '[$text]($href$titlePart)';
      case 'code':
        final text = _plainText(element).replaceAll('\n', ' ').trim();
        if (text.isEmpty) return '';
        final ticks = text.contains('`') ? '``' : '`';
        return ticks == '``' ? '`` $text ``' : '`$text`';
      case 'strong':
      case 'b':
        final text = renderInlineChildren(element).trim();
        return text.isEmpty ? '' : '**$text**';
      case 'em':
      case 'i':
        final text = renderInlineChildren(element).trim();
        return text.isEmpty ? '' : '*$text*';
      case 'del':
      case 's':
      case 'strike':
        final text = renderInlineChildren(element).trim();
        return text.isEmpty ? '' : '~~$text~~';
      case 'q':
        final text = renderInlineChildren(element).trim();
        return text.isEmpty ? '' : '"$text"';
      default:
        return renderInlineChildren(element);
    }
  }

  String _renderBlockElement(_HtmlElement element) {
    switch (element.tag) {
      case 'h1':
      case 'h2':
      case 'h3':
      case 'h4':
      case 'h5':
      case 'h6':
        final level = int.parse(element.tag.substring(1));
        final text = renderInlineChildren(element).replaceAll('\n', ' ').trim();
        if (text.isEmpty) return '';
        return '${'#' * level} $text';
      case 'p':
      case 'figcaption':
      case 'summary':
      case 'address':
        return renderInlineChildren(element).trim();
      case 'hr':
        return '---';
      case 'ul':
        return _renderList(element, ordered: false);
      case 'ol':
        return _renderList(element, ordered: true);
      case 'blockquote':
        final inner = renderBlocks(element.children).trim();
        if (inner.isEmpty) return '';
        return inner
            .split('\n')
            .map((line) => line.trim().isEmpty ? '>' : '> $line')
            .join('\n');
      case 'pre':
        return _renderPre(element);
      case 'table':
        return _renderTable(element);
      case 'div':
      case 'section':
      case 'article':
      case 'main':
      case 'header':
      case 'footer':
      case 'aside':
      case 'nav':
      case 'figure':
      case 'body':
      case 'html':
      case 'form':
      case 'fieldset':
      case 'details':
        return renderBlocks(element.children);
      default:
        return renderInlineChildren(element).trim();
    }
  }

  String _renderList(_HtmlElement list, {required bool ordered}) {
    final lines = <String>[];
    var itemNumber = 1;
    final indent = ordered ? '   ' : '  ';
    for (final child in list.children) {
      if (child is! _HtmlElement || child.tag != 'li') continue;
      final inlineBuffer = StringBuffer();
      final nestedBlocks = <String>[];
      for (final grandChild in child.children) {
        if (grandChild is _HtmlText) {
          inlineBuffer.write(_normalizeInlineText(grandChild.text));
        } else if (grandChild is _HtmlElement) {
          if (_skipHtmlTags.contains(grandChild.tag)) continue;
          if (grandChild.tag == 'ul' || grandChild.tag == 'ol') {
            final nested = _renderBlockElement(grandChild).trim();
            if (nested.isNotEmpty) nestedBlocks.add(nested);
          } else if (grandChild.tag == 'pre' || grandChild.tag == 'table') {
            final nested = _renderBlockElement(grandChild).trim();
            if (nested.isNotEmpty) nestedBlocks.add(nested);
          } else if (grandChild.tag == 'p') {
            inlineBuffer.write(renderInlineChildren(grandChild));
          } else if (_blockHtmlTags.contains(grandChild.tag)) {
            final nested = _renderBlockElement(grandChild).trim();
            if (nested.isNotEmpty) nestedBlocks.add(nested);
          } else {
            inlineBuffer.write(renderInline(grandChild));
          }
        }
      }
      final text = inlineBuffer.toString().trim();
      final marker = ordered ? '${itemNumber++}.' : '-';
      if (text.isNotEmpty) {
        lines.add('$marker $text');
      } else if (nestedBlocks.isEmpty) {
        lines.add(marker);
      }
      for (final block in nestedBlocks) {
        for (final line in block.split('\n')) {
          lines.add('$indent$line');
        }
      }
    }
    return lines.join('\n');
  }

  String _renderPre(_HtmlElement element) {
    var language = '';
    for (final child in element.children) {
      if (child is _HtmlElement && child.tag == 'code') {
        final className = child.attributes['class'] ?? '';
        final match = RegExp(
          r'(?:language|lang)-([A-Za-z0-9_+-]+)',
        ).firstMatch(className);
        if (match != null) language = match.group(1)!;
        break;
      }
    }
    var content = _plainText(element);
    content = content.replaceFirst(RegExp(r'^\r?\n'), '');
    content = content.replaceFirst(RegExp(r'\r?\n$'), '');
    if (content.trim().isEmpty) return '';
    var fence = '```';
    while (content.contains(fence)) {
      fence = '$fence`';
    }
    return '$fence$language\n$content\n$fence';
  }

  String _renderTable(_HtmlElement table) {
    final rows = <List<String>>[];
    void collectRows(_HtmlElement parent) {
      for (final child in parent.children) {
        if (child is! _HtmlElement) continue;
        if (child.tag == 'tr') {
          final cells = <String>[];
          for (final cell in child.children) {
            if (cell is! _HtmlElement) continue;
            if (cell.tag == 'th' || cell.tag == 'td') {
              var text = renderInlineChildren(cell).trim();
              text = text
                  .replaceAll(RegExp(r'\s*\n\s*'), '<br>')
                  .replaceAll('|', r'\|');
              cells.add(text);
            }
          }
          if (cells.isNotEmpty) rows.add(cells);
        } else if (child.tag == 'thead' ||
            child.tag == 'tbody' ||
            child.tag == 'tfoot') {
          collectRows(child);
        }
      }
    }

    collectRows(table);
    if (rows.isEmpty) return '';
    final columnCount = rows
        .map((row) => row.length)
        .reduce((a, b) => a > b ? a : b);
    if (columnCount == 0) return '';
    final normalized = rows
        .map(
          (row) => [
            for (var index = 0; index < columnCount; index++)
              index < row.length ? row[index] : '',
          ],
        )
        .toList();
    final lines = <String>[];
    lines.add('| ${normalized.first.join(' | ')} |');
    lines.add('| ${List.filled(columnCount, '---').join(' | ')} |');
    for (var index = 1; index < normalized.length; index++) {
      lines.add('| ${normalized[index].join(' | ')} |');
    }
    return lines.join('\n');
  }
}

class HtmlToMarkdownScreen extends StatefulWidget {
  const HtmlToMarkdownScreen({super.key});

  @override
  State<HtmlToMarkdownScreen> createState() => _HtmlToMarkdownScreenState();
}

class _HtmlToMarkdownScreenState extends State<HtmlToMarkdownScreen> {
  String _input = '';
  String _output = '';

  void _convert() {
    setState(() => _output = htmlToMarkdown(_input));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('HTML to Markdown'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'HTML input',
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
                        onChanged: (value) {
                          _input = value;
                          _convert();
                        },
                        hint:
                            '<h1>Title</h1><p>Hello <strong>world</strong></p>',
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
                        'Markdown output',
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
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Converted Markdown will appear here',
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
              'HTML → Markdown',
              '${_input.length} chars',
              '${_output.length} chars out',
            ],
          ),
        ],
      ),
    );
  }
}
