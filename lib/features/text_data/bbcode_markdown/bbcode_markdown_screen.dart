import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const Set<String> _styledInlineTags = {
  'b',
  'i',
  'u',
  's',
  'strike',
  'code',
  'url',
  'img',
  'email',
  'color',
  'size',
  'font',
  'center',
  'left',
  'right',
  'spoiler',
  'align',
};

({int start, int end})? _findMatchingBlock(
  String input,
  String name,
  int from,
) {
  final lower = input.toLowerCase();
  final closeToken = '[/$name]';
  final openPattern = RegExp('\\[$name(?:=[^\\]]*)?\\]');
  var depth = 1;
  var index = from;
  while (index < lower.length) {
    final closePos = lower.indexOf(closeToken, index);
    if (closePos < 0) return null;
    final openMatch = openPattern.firstMatch(lower.substring(index, closePos));
    if (openMatch != null) {
      depth++;
      index += openMatch.end;
      continue;
    }
    depth--;
    if (depth == 0) {
      return (start: closePos, end: closePos + closeToken.length);
    }
    index = closePos + closeToken.length;
  }
  return null;
}

String _markdownCodeSpan(String code) {
  var longest = 0;
  var current = 0;
  for (final character in code.split('')) {
    if (character == '`') {
      current++;
      if (current > longest) longest = current;
    } else {
      current = 0;
    }
  }
  final fence = List.filled(longest + 1, '`').join();
  final pad =
      code.startsWith('`') ||
      code.endsWith('`') ||
      (code.startsWith(' ') && code.endsWith(' ') && code.trim().isNotEmpty);
  return pad ? '$fence $code $fence' : '$fence$code$fence';
}

int _indexOfInlineClose(String input, String name, int from) {
  return input.toLowerCase().indexOf('[/$name]', from);
}

String _renderInline(String input) {
  final buffer = StringBuffer();
  final tagPattern = RegExp(r'^\[(/?)([a-zA-Z0-9*]+)(?:=([^\]]*))?\]');
  var index = 0;
  while (index < input.length) {
    final char = input[index];
    if (char != '[') {
      buffer.write(char);
      index++;
      continue;
    }
    final match = tagPattern.firstMatch(input.substring(index));
    if (match == null) {
      buffer.write('[');
      index++;
      continue;
    }
    final closing = match.group(1) == '/';
    final name = match.group(2)!.toLowerCase();
    final value = match.group(3);
    final openEnd = index + match.end;
    final rawTag = match.group(0)!;
    if (closing) {
      buffer.write(rawTag);
      index = openEnd;
      continue;
    }
    if (name == 'br') {
      buffer.write('\n');
      index = openEnd;
      continue;
    }
    if (name == 'hr') {
      buffer.write('\n\n---\n\n');
      index = openEnd;
      continue;
    }
    if (_styledInlineTags.contains(name)) {
      final closeIndex = _indexOfInlineClose(input, name, openEnd);
      if (closeIndex < 0) {
        buffer.write(rawTag);
        index = openEnd;
        continue;
      }
      final inner = input.substring(openEnd, closeIndex);
      final closeEnd = closeIndex + name.length + 3;
      switch (name) {
        case 'b':
          buffer.write('**${_renderInline(inner)}**');
          break;
        case 'i':
          buffer.write('*${_renderInline(inner)}*');
          break;
        case 'u':
          buffer.write('<u>${_renderInline(inner)}</u>');
          break;
        case 's':
        case 'strike':
          buffer.write('~~${_renderInline(inner)}~~');
          break;
        case 'code':
          buffer.write(_markdownCodeSpan(inner.trim()));
          break;
        case 'url':
          final innerLabel = _renderInline(inner).trim();
          final url = value?.trim() ?? '';
          if (url.isNotEmpty) {
            final label = innerLabel.isEmpty ? url : innerLabel;
            buffer.write('[$label]($url)');
          } else if (innerLabel.isNotEmpty) {
            buffer.write('[$innerLabel]($innerLabel)');
          }
          break;
        case 'img':
          final url = _renderInline(inner).trim();
          final alt = value?.trim() ?? '';
          if (url.isNotEmpty) {
            buffer.write('![${_renderInline(alt)}]($url)');
          }
          break;
        case 'email':
          final address = _renderInline(inner).trim();
          if (address.isNotEmpty) {
            buffer.write('[$address](mailto:$address)');
          }
          break;
        default:
          buffer.write(_renderInline(inner));
          break;
      }
      index = closeEnd;
      continue;
    }
    buffer.write(rawTag);
    index = openEnd;
  }
  return buffer.toString();
}

String _renderTextChunk(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return '';
  final inline = _renderInline(trimmed);
  final normalized = inline
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
  return normalized;
}

String _renderCodeBlock(String content, String? value) {
  var language = value?.trim() ?? '';
  if (language.contains(RegExp(r'\s'))) {
    language = language.split(RegExp(r'\s+')).first;
  }
  var code = content.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  if (code.startsWith('\n')) code = code.substring(1);
  if (code.endsWith('\n')) code = code.substring(0, code.length - 1);
  if (code.isEmpty) {
    return language.isEmpty ? '```\n```' : '```$language\n```';
  }
  return '```$language\n$code\n```';
}

String _renderQuoteBlock(String content, String? author) {
  final inner = _renderTopLevel(content).trim();
  final quotedLines = inner.isEmpty
      ? <String>['>']
      : inner
            .split('\n')
            .map((line) => line.isEmpty ? '>' : '> $line')
            .toList();
  final authorText = author?.trim() ?? '';
  if (authorText.isNotEmpty) {
    return [
      '> **${_renderInline(authorText)}:**',
      '>',
      ...quotedLines,
    ].join('\n');
  }
  return quotedLines.join('\n');
}

class _ListEntry {
  const _ListEntry({required this.text, required this.nested});

  final String text;
  final List<String> nested;
}

List<String> _buildListLines(
  String content, {
  required bool ordered,
  required int depth,
}) {
  final entries = <_ListEntry>[];
  final current = StringBuffer();
  var currentNested = <String>[];
  var hasEntry = false;
  void flush() {
    final text = current.toString().trim();
    if (hasEntry || text.isNotEmpty || currentNested.isNotEmpty) {
      entries.add(_ListEntry(text: text, nested: List.of(currentNested)));
    }
    current.clear();
    currentNested = <String>[];
    hasEntry = false;
  }

  var index = 0;
  final lower = content.toLowerCase();
  while (index < content.length) {
    if (content.startsWith('[*]', index)) {
      flush();
      hasEntry = true;
      index += 3;
      continue;
    }
    if (lower.startsWith('[list', index)) {
      final match = RegExp(
        r'^\[list(?:=([^\]]*))?\]',
      ).firstMatch(content.substring(index));
      if (match != null) {
        final openEnd = index + match.end;
        final close = _findMatchingBlock(content, 'list', openEnd);
        if (close != null) {
          final nestedContent = content.substring(openEnd, close.start);
          final nestedValue = match.group(1)?.trim().toLowerCase() ?? '';
          final nestedOrdered = nestedValue.isNotEmpty && nestedValue != 'disc';
          currentNested.addAll(
            _buildListLines(
              nestedContent,
              ordered: nestedOrdered,
              depth: depth + 1,
            ),
          );
          if (!hasEntry) hasEntry = true;
          index = close.end;
          continue;
        }
      }
    }
    if (lower.startsWith('[/list]', index)) break;
    current.write(content[index]);
    index++;
  }
  flush();
  final lines = <String>[];
  final indent = List.filled(depth * 2, ' ').join();
  final marker = ordered ? '1. ' : '- ';
  for (final entry in entries) {
    final text = entry.text.isEmpty
        ? ''
        : _renderInline(entry.text).replaceAll(RegExp(r'\s*\n\s*'), ' ').trim();
    if (text.isNotEmpty || entry.nested.isEmpty) {
      lines.add('$indent$marker$text');
    }
    lines.addAll(entry.nested);
  }
  return lines;
}

String _renderListBlock(String content, String? value) {
  final trimmedValue = value?.trim().toLowerCase() ?? '';
  final ordered = trimmedValue.isNotEmpty && trimmedValue != 'disc';
  return _buildListLines(content, ordered: ordered, depth: 0).join('\n');
}

String _renderTopLevel(String input) {
  final blocks = <String>[];
  final pending = StringBuffer();
  var index = 0;
  final openPattern = RegExp(
    r'\[(code|quote|list)(?:=([^\]]*))?\]',
    caseSensitive: false,
  );
  while (index < input.length) {
    final match = openPattern.firstMatch(input.substring(index));
    if (match == null) {
      pending.write(input.substring(index));
      break;
    }
    final start = index + match.start;
    final name = match.group(1)!.toLowerCase();
    final openEnd = index + match.end;
    final close = _findMatchingBlock(input, name, openEnd);
    if (close == null) {
      pending.write(input.substring(index, openEnd));
      index = openEnd;
      continue;
    }
    if (name == 'code') {
      final lineStart = start == 0 ? 0 : input.lastIndexOf('\n', start - 1) + 1;
      final before = input.substring(lineStart, start);
      final nextNewline = input.indexOf('\n', close.end);
      final lineEnd = nextNewline < 0 ? input.length : nextNewline;
      final after = input.substring(close.end, lineEnd);
      if (before.trim().isNotEmpty || after.trim().isNotEmpty) {
        pending.write(input.substring(index, openEnd));
        index = openEnd;
        continue;
      }
    }
    pending.write(input.substring(index, start));
    final beforeBlock = _renderTextChunk(pending.toString());
    pending.clear();
    if (beforeBlock.isNotEmpty) blocks.add(beforeBlock);
    final content = input.substring(openEnd, close.start);
    final value = match.group(2);
    final String block;
    switch (name) {
      case 'code':
        block = _renderCodeBlock(content, value);
        break;
      case 'quote':
        block = _renderQuoteBlock(content, value);
        break;
      default:
        block = _renderListBlock(content, value);
        break;
    }
    if (block.isNotEmpty) blocks.add(block);
    index = close.end;
  }
  final tail = _renderTextChunk(pending.toString());
  if (tail.isNotEmpty) blocks.add(tail);
  return blocks.isEmpty ? '' : blocks.join('\n\n');
}

/// Converts common BBCode markup into Markdown.
String bbcodeToMarkdown(String input) {
  if (input.length > 500000) {
    throw ArgumentError('BBCode input must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  return _renderTopLevel(normalized).trim();
}

class BbcodeMarkdownScreen extends StatefulWidget {
  const BbcodeMarkdownScreen({super.key});

  @override
  State<BbcodeMarkdownScreen> createState() => _BbcodeMarkdownScreenState();
}

class _BbcodeMarkdownScreenState extends State<BbcodeMarkdownScreen> {
  final _controller = TextEditingController(
    text:
        '[b]Bold[/b] and [url=https://example.com]Example[/url].\n\n'
        '[list]\n'
        '[*]Offline processing\n'
        '[*]Fast conversions\n'
        '[/list]\n',
  );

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
      output = bbcodeToMarkdown(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('BBCode to Markdown')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert common BBCode tags for bold, italic, underline, code, '
            'links, images, quotes, lists, and colors into Markdown.',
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
              labelText: 'BBCode input',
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
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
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
