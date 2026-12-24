import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const Set<String> _rstAdornmentChars = {
  '=',
  '-',
  '~',
  '^',
  '"',
  "'",
  '+',
  '#',
  '*',
};

bool _isRstAdornmentLine(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return false;
  final first = trimmed[0];
  if (!_rstAdornmentChars.contains(first)) return false;
  return trimmed.split('').every((character) => character == first);
}

int _rstIndent(String line) {
  var count = 0;
  for (final character in line.split('')) {
    if (character == ' ') {
      count++;
    } else if (character == '\t') {
      count += 4;
    } else {
      break;
    }
  }
  return count;
}

Map<String, int> _rstHeadingLevels(List<String> lines) {
  final levels = <String, int>{};
  var index = 0;
  while (index < lines.length) {
    if (_isRstAdornmentLine(lines[index])) {
      if (index + 2 < lines.length &&
          lines[index + 1].trim().isNotEmpty &&
          !_isRstAdornmentLine(lines[index + 1]) &&
          _isRstAdornmentLine(lines[index + 2]) &&
          lines[index].trim()[0] == lines[index + 2].trim()[0] &&
          lines[index + 2].trim().length >= lines[index + 1].trim().length) {
        final character = lines[index].trim()[0];
        levels.putIfAbsent(character, () => levels.length + 1);
        index += 3;
        continue;
      }
    } else if (lines[index].trim().isNotEmpty &&
        index + 1 < lines.length &&
        _isRstAdornmentLine(lines[index + 1]) &&
        _rstIndent(lines[index]) == 0 &&
        lines[index + 1].trim().length >= lines[index].trim().length) {
      final character = lines[index + 1].trim()[0];
      levels.putIfAbsent(character, () => levels.length + 1);
      index += 2;
      continue;
    }
    index++;
  }
  return levels;
}

bool _isRstHeadingAt(List<String> lines, int index, Map<String, int> levels) {
  if (index + 2 < lines.length &&
      _isRstAdornmentLine(lines[index]) &&
      lines[index + 1].trim().isNotEmpty &&
      !_isRstAdornmentLine(lines[index + 1]) &&
      _isRstAdornmentLine(lines[index + 2]) &&
      lines[index].trim()[0] == lines[index + 2].trim()[0] &&
      lines[index + 2].trim().length >= lines[index + 1].trim().length) {
    return levels.containsKey(lines[index].trim()[0]);
  }
  if (index + 1 < lines.length &&
      lines[index].trim().isNotEmpty &&
      !_isRstAdornmentLine(lines[index]) &&
      _isRstAdornmentLine(lines[index + 1]) &&
      _rstIndent(lines[index]) == 0 &&
      lines[index + 1].trim().length >= lines[index].trim().length) {
    return levels.containsKey(lines[index + 1].trim()[0]);
  }
  return false;
}

bool _isRstTransition(String line) {
  final trimmed = line.trim();
  if (trimmed.length < 4) return false;
  return _isRstAdornmentLine(trimmed);
}

bool _isRstDirective(String line) =>
    RegExp(r'^\s*\.\.\s+[A-Za-z0-9_-]+::').hasMatch(line);

bool _isRstCommentOrTarget(String line) =>
    RegExp(r'^\s*\.\.(?:\s|$)').hasMatch(line) && !_isRstDirective(line);

final RegExp _rstUnorderedItem = RegExp(r'^(\s*)[-*+]\s+(.*)$');
final RegExp _rstOrderedItem = RegExp(r'^(\s*)(\d+[.)]|#\.|\(\d+\))\s+(.*)$');

bool _isRstListItem(String line) =>
    _rstUnorderedItem.hasMatch(line) || _rstOrderedItem.hasMatch(line);

String _markdownCodeSpan(String code) {
  var longestRun = 0;
  var currentRun = 0;
  for (final character in code.split('')) {
    if (character == '`') {
      currentRun++;
      if (currentRun > longestRun) longestRun = currentRun;
    } else {
      currentRun = 0;
    }
  }
  final fence = List.filled(longestRun + 1, '`').join();
  final needsPadding =
      code.startsWith('`') ||
      code.endsWith('`') ||
      (code.startsWith(' ') && code.endsWith(' ') && code.trim().isNotEmpty);
  return needsPadding ? '$fence $code $fence' : '$fence$code$fence';
}

String _escapeMarkdownCell(String value) =>
    value.replaceAll('\n', ' ').replaceAll('|', r'\|');

String _rstInline(String input) {
  final buffer = StringBuffer();
  var index = 0;
  while (index < input.length) {
    final char = input[index];
    if (char == '\\' && index + 1 < input.length) {
      final next = input[index + 1];
      if (!RegExp(r'[A-Za-z0-9]').hasMatch(next)) {
        if (r'\\`*_{}[]()#+-.!|<>'.contains(next)) {
          buffer.write('\\$next');
        } else {
          buffer.write(next);
        }
        index += 2;
        continue;
      }
    }
    if (char == ':' &&
        RegExp(r'^:[A-Za-z0-9_-]+:').hasMatch(input.substring(index))) {
      final roleMatch = RegExp(
        r'^:([A-Za-z0-9_-]+):',
      ).firstMatch(input.substring(index));
      if (roleMatch != null) {
        final role = roleMatch.group(1)!.toLowerCase();
        final afterRole = index + roleMatch.end;
        if (afterRole < input.length && input[afterRole] == '`') {
          final doubleTick =
              afterRole + 1 < input.length && input[afterRole + 1] == '`';
          final marker = doubleTick ? '``' : '`';
          final start = afterRole + marker.length;
          final end = input.indexOf(marker, start);
          if (end > start) {
            final content = input.substring(start, end);
            if (role == 'code') {
              buffer.write(_markdownCodeSpan(content));
            } else if (role == 'math') {
              buffer.write('\$$content\$');
            } else if (role == 'strong') {
              buffer.write('**$content**');
            } else if (role == 'emphasis' ||
                role == 'title-reference' ||
                role == 'title') {
              buffer.write('*$content*');
            } else {
              buffer.write(content);
            }
            index = end + marker.length;
            continue;
          }
        }
      }
    }
    if (input.startsWith('**', index)) {
      final end = input.indexOf('**', index + 2);
      if (end > index + 2 && input[index + 2] != ' ' && input[end - 1] != ' ') {
        buffer.write('**${_rstInline(input.substring(index + 2, end))}**');
        index = end + 2;
        continue;
      }
    }
    if (char == '*') {
      final end = input.indexOf('*', index + 1);
      if (end > index + 1 &&
          input[index + 1] != ' ' &&
          input[end - 1] != ' ' &&
          input[end - 1] != '*') {
        buffer.write('*${_rstInline(input.substring(index + 1, end))}*');
        index = end + 1;
        continue;
      }
    }
    if (char == '`') {
      if (index + 1 < input.length && input[index + 1] == '`') {
        final end = input.indexOf('``', index + 2);
        if (end > index + 2) {
          final content = input.substring(index + 2, end);
          buffer.write(_markdownCodeSpan(content));
          index = end + 2;
          continue;
        }
      }
      final end = input.indexOf('`', index + 1);
      if (end > index + 1) {
        final content = input.substring(index + 1, end);
        var after = end + 1;
        var linkSuffix = false;
        if (after < input.length && input[after] == '_') {
          linkSuffix = true;
          after++;
          if (after < input.length && input[after] == '_') after++;
        }
        if (linkSuffix) {
          final embedded = RegExp(r'^(.*?)\s*<([^<>]+)>$').firstMatch(content);
          if (embedded != null) {
            final label = embedded.group(1)!.trim();
            final url = embedded.group(2)!.trim();
            if (label.isEmpty) {
              buffer.write('<$url>');
            } else {
              buffer.write('[$label]($url)');
            }
          } else {
            buffer.write(content.trim());
          }
        } else {
          buffer.write('*${_rstInline(content)}*');
        }
        index = after;
        continue;
      }
    }
    final start = index;
    index++;
    while (index < input.length) {
      final next = input[index];
      if (next == '\\' || next == ':' || next == '*' || next == '`') break;
      index++;
    }
    buffer.write(input.substring(start, index));
  }
  return buffer.toString();
}

({Map<String, String> options, List<String> body, int next})
_rstDirectiveContent(List<String> lines, int start, int baseIndent) {
  final raw = <String>[];
  var index = start;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      var lookahead = index;
      while (lookahead < lines.length && lines[lookahead].trim().isEmpty) {
        lookahead++;
      }
      if (lookahead < lines.length &&
          _rstIndent(lines[lookahead]) > baseIndent) {
        raw.addAll(lines.sublist(index, lookahead));
        index = lookahead;
        continue;
      }
      break;
    }
    if (_rstIndent(line) <= baseIndent) break;
    raw.add(line);
    index++;
  }
  var minIndent = raw.isEmpty
      ? 0
      : raw
            .where((line) => line.trim().isNotEmpty)
            .map(_rstIndent)
            .reduce((first, second) => first < second ? first : second);
  if (raw.every((line) => line.trim().isEmpty)) minIndent = 0;
  final dedented = [
    for (final line in raw)
      line.trim().isEmpty
          ? ''
          : line.substring(
              line.length - (line.length - minIndent).clamp(0, line.length),
            ),
  ];
  final options = <String, String>{};
  var cursor = 0;
  while (cursor < dedented.length) {
    final line = dedented[cursor];
    if (line.trim().isEmpty) {
      cursor++;
      continue;
    }
    final option = RegExp(
      r'^:([A-Za-z0-9_-]+):\s*(.*)$',
    ).firstMatch(line.trim());
    if (option == null) break;
    options[option.group(1)!.toLowerCase()] = option.group(2)!.trim();
    cursor++;
  }
  while (cursor < dedented.length && dedented[cursor].trim().isEmpty) {
    cursor++;
  }
  final body = dedented.sublist(cursor);
  while (body.isNotEmpty && body.last.trim().isEmpty) {
    body.removeLast();
  }
  return (options: options, body: body, next: index);
}

String _rstCodeBlock(String language, List<String> body) {
  var lang = language.trim();
  final attr = RegExp(r'^\{\.?([^}]+)\}$').firstMatch(lang);
  if (attr != null) {
    lang = attr.group(1)!.trim().split(RegExp(r'[,\s]+')).first;
  } else if (lang.contains(RegExp(r'[\s,]'))) {
    lang = lang.split(RegExp(r'[,\s]+')).first;
  }
  final buffer = StringBuffer('```$lang\n');
  if (body.isNotEmpty) {
    buffer
      ..write(body.join('\n'))
      ..write('\n');
  }
  buffer.write('```');
  return buffer.toString();
}

String _renderRstListTable(Map<String, String> options, List<String> body) {
  final rows = <List<String>>[];
  for (final line in body) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;
    if (trimmed.startsWith('* -')) {
      final cell = trimmed.length > 3 ? trimmed.substring(3).trim() : '';
      rows.add([cell]);
    } else if (trimmed.startsWith('- ') || trimmed == '-') {
      if (rows.isEmpty) continue;
      rows.last.add(trimmed.length > 2 ? trimmed.substring(2).trim() : '');
    } else if (rows.isNotEmpty && rows.last.isNotEmpty) {
      rows.last[rows.last.length - 1] = '${rows.last.last} $trimmed'.trim();
    }
  }
  if (rows.isEmpty) return '';
  final headerRows = int.tryParse(options['header-rows'] ?? '') ?? 1;
  final columnCount = rows.fold<int>(
    0,
    (count, row) => row.length > count ? row.length : count,
  );
  if (columnCount == 0) return '';
  List<String> padRow(List<String> row) => [
    for (var index = 0; index < columnCount; index++)
      index < row.length ? _escapeMarkdownCell(row[index]) : '',
  ];
  final List<String> header;
  final List<List<String>> dataRows;
  if (headerRows > 0) {
    header = padRow(rows.first);
    dataRows = rows.skip(1).map(padRow).toList();
  } else {
    header = List.filled(columnCount, '');
    dataRows = rows.map(padRow).toList();
  }
  final lines = <String>[
    '| ${header.join(' | ')} |',
    '| ${List.filled(columnCount, '---').join(' | ')} |',
    for (final row in dataRows) '| ${row.join(' | ')} |',
  ];
  return lines.join('\n');
}

String _renderRstAdmonition(String label, List<String> body) {
  final inner = _renderRstBlocks(body, const {});
  if (inner.isEmpty) return '> **$label:**';
  final innerLines = inner.split('\n');
  final output = <String>['> **$label:** ${innerLines.first}'];
  for (final line in innerLines.skip(1)) {
    output.add(line.isEmpty ? '>' : '> $line');
  }
  return output.join('\n');
}

List<String> _dedentLines(List<String> lines) {
  var minIndent = -1;
  for (final line in lines) {
    if (line.trim().isEmpty) continue;
    final indent = _rstIndent(line);
    if (minIndent < 0 || indent < minIndent) minIndent = indent;
  }
  if (minIndent <= 0) return lines;
  return [
    for (final line in lines)
      line.trim().isEmpty
          ? ''
          : line.substring(
              line.length - (line.length - minIndent).clamp(0, line.length),
            ),
  ];
}

String _renderRstBlocks(List<String> lines, Map<String, int> headingLevels) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }
    final directiveMatch = RegExp(
      r'^(\s*)\.\.\s+([A-Za-z0-9_-]+)::\s*(.*)$',
    ).firstMatch(line);
    if (directiveMatch != null) {
      final baseIndent = directiveMatch.group(1)!.length;
      final name = directiveMatch.group(2)!.toLowerCase();
      final argument = directiveMatch.group(3)!.trim();
      final content = _rstDirectiveContent(lines, index + 1, baseIndent);
      index = content.next;
      if (name == 'code-block' || name == 'code' || name == 'sourcecode') {
        blocks.add(_rstCodeBlock(argument, content.body));
      } else if (name == 'image' || name == 'figure') {
        final url = argument;
        final alt = content.options['alt'] ?? '';
        if (url.isNotEmpty) {
          final buffer = StringBuffer('![$alt]($url)');
          if (name == 'figure' && content.body.isNotEmpty) {
            final caption = content.body
                .where((entry) => entry.trim().isNotEmpty)
                .map((entry) => entry.trim())
                .join(' ');
            if (caption.isNotEmpty) {
              buffer.write('\n\n*${_rstInline(caption)}*');
            }
          }
          blocks.add(buffer.toString());
        }
      } else if (name == 'list-table') {
        final table = _renderRstListTable(content.options, content.body);
        if (table.isNotEmpty) blocks.add(table);
      } else if (const {
        'note',
        'warning',
        'tip',
        'important',
        'caution',
        'attention',
        'danger',
        'error',
        'hint',
      }.contains(name)) {
        final label = name[0].toUpperCase() + name.substring(1);
        final body = <String>[
          if (argument.isNotEmpty) argument,
          ...content.body,
        ];
        blocks.add(_renderRstAdmonition(label, body));
      } else if (name == 'admonition') {
        final label = argument.isEmpty ? 'Note' : argument;
        blocks.add(_renderRstAdmonition(label, content.body));
      } else if (name == 'math') {
        final body = <String>[
          if (argument.isNotEmpty) argument,
          ...content.body,
        ].join('\n');
        if (body.trim().isNotEmpty) blocks.add('\$\$\n${body.trim()}\n\$\$');
      }
      continue;
    }
    if (_isRstCommentOrTarget(line)) {
      final baseIndent = _rstIndent(line);
      index++;
      while (index < lines.length) {
        if (lines[index].trim().isEmpty) {
          var lookahead = index;
          while (lookahead < lines.length && lines[lookahead].trim().isEmpty) {
            lookahead++;
          }
          if (lookahead < lines.length &&
              _rstIndent(lines[lookahead]) > baseIndent) {
            index = lookahead;
            continue;
          }
          break;
        }
        if (_rstIndent(lines[index]) <= baseIndent) break;
        index++;
      }
      continue;
    }
    if (_isRstHeadingAt(lines, index, headingLevels)) {
      String headingText;
      String character;
      if (_isRstAdornmentLine(line)) {
        headingText = lines[index + 1].trim();
        character = line.trim()[0];
        index += 3;
      } else {
        headingText = line.trim();
        character = lines[index + 1].trim()[0];
        index += 2;
      }
      final level = (headingLevels[character] ?? 1).clamp(1, 6);
      blocks.add(
        '${List.filled(level, '#').join()} '
        '${_rstInline(headingText)}',
      );
      continue;
    }
    if (_isRstTransition(line)) {
      blocks.add('---');
      index++;
      continue;
    }
    if (_isRstListItem(line)) {
      final listLines = <String>[];
      final indents = <int>[_rstIndent(line)];
      while (index < lines.length && _isRstListItem(lines[index])) {
        final current = lines[index];
        final indent = _rstIndent(current);
        while (indents.length > 1 && indent < indents.last) {
          indents.removeLast();
        }
        if (indent > indents.last) indents.add(indent);
        final depth = indents.length - 1;
        final unordered = _rstUnorderedItem.firstMatch(current);
        final ordered = _rstOrderedItem.firstMatch(current);
        final markerText = unordered != null
            ? '-'
            : ordered!.group(2) == '#.'
            ? '1.'
            : ordered.group(2)!.startsWith('(')
            ? '${ordered.group(2)!.substring(1).replaceAll(')', '')}.'
            : ordered.group(2)!;
        final itemText = unordered != null
            ? unordered.group(2)!
            : ordered!.group(3)!;
        listLines.add(
          '${List.filled(depth * 2, ' ').join()}$markerText '
          '${_rstInline(itemText.trim())}',
        );
        index++;
      }
      blocks.add(listLines.join('\n'));
      continue;
    }
    if (_rstIndent(line) > 0) {
      final raw = <String>[];
      while (index < lines.length) {
        if (lines[index].trim().isEmpty) {
          var lookahead = index;
          while (lookahead < lines.length && lines[lookahead].trim().isEmpty) {
            lookahead++;
          }
          if (lookahead < lines.length && _rstIndent(lines[lookahead]) > 0) {
            raw.addAll(lines.sublist(index, lookahead));
            index = lookahead;
            continue;
          }
          break;
        }
        if (_rstIndent(lines[index]) == 0) break;
        raw.add(lines[index]);
        index++;
      }
      final dedented = _dedentLines(raw);
      if (dedented.isNotEmpty) {
        blocks.add(
          dedented
              .map(
                (entry) => entry.trim().isEmpty
                    ? '>'
                    : '> ${_rstInline(entry.trim())}',
              )
              .join('\n'),
        );
      }
      continue;
    }
    final paragraphLines = <String>[];
    while (index < lines.length) {
      final current = lines[index];
      if (current.trim().isEmpty ||
          _rstIndent(current) > 0 ||
          _isRstDirective(current) ||
          _isRstCommentOrTarget(current) ||
          _isRstTransition(current) ||
          _isRstListItem(current) ||
          (index > 0 && _isRstHeadingAt(lines, index, headingLevels))) {
        break;
      }
      paragraphLines.add(current.trim());
      index++;
    }
    if (paragraphLines.isEmpty) {
      index++;
      continue;
    }
    var paragraph = paragraphLines.join(' ');
    final wantsLiteral = paragraph.trim().endsWith('::');
    if (wantsLiteral) {
      final trimmed = paragraph.trim();
      if (trimmed == '::') {
        paragraph = '';
      } else if (trimmed.endsWith(' ::')) {
        paragraph = trimmed.substring(0, trimmed.length - 3).trimRight();
      } else {
        paragraph = '${trimmed.substring(0, trimmed.length - 2)}:';
      }
    }
    if (paragraph.isNotEmpty) blocks.add(_rstInline(paragraph));
    if (wantsLiteral) {
      var lookahead = index;
      while (lookahead < lines.length && lines[lookahead].trim().isEmpty) {
        lookahead++;
      }
      if (lookahead < lines.length && _rstIndent(lines[lookahead]) > 0) {
        final raw = <String>[];
        var cursor = lookahead;
        while (cursor < lines.length) {
          if (lines[cursor].trim().isEmpty) {
            var next = cursor;
            while (next < lines.length && lines[next].trim().isEmpty) {
              next++;
            }
            if (next < lines.length && _rstIndent(lines[next]) > 0) {
              raw.addAll(lines.sublist(cursor, next));
              cursor = next;
              continue;
            }
            break;
          }
          if (_rstIndent(lines[cursor]) == 0) break;
          raw.add(lines[cursor]);
          cursor++;
        }
        final dedented = _dedentLines(raw);
        blocks.add(_rstCodeBlock('', dedented));
        index = cursor;
      }
    }
  }
  return blocks.join('\n\n');
}

/// Converts reStructuredText headings, inline markup, directives, code blocks,
/// lists, quotes, images, and list-tables into Markdown.
String restructuredTextToMarkdown(String input) {
  if (input.length > 500000) {
    throw ArgumentError(
      'reStructuredText input must be at most 500000 characters.',
    );
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  final lines = normalized.split('\n');
  final levels = _rstHeadingLevels(lines);
  return _renderRstBlocks(lines, levels);
}

class RstMarkdownScreen extends StatefulWidget {
  const RstMarkdownScreen({super.key});

  @override
  State<RstMarkdownScreen> createState() => _RstMarkdownScreenState();
}

class _RstMarkdownScreenState extends State<RstMarkdownScreen> {
  final _controller = TextEditingController(
    text:
        'Project Guide\n'
        '=============\n\n'
        'Features\n'
        '--------\n\n'
        'Write **bold**, *italic*, ``code``, and '
        '`links <https://example.com>`_.\n\n'
        '* Offline processing\n'
        '* Fast conversions\n\n'
        '.. code-block:: dart\n\n'
        '   final value = 1;\n',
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
      output = restructuredTextToMarkdown(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('reStructuredText to Markdown')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert reStructuredText headings, inline markup, links, images, '
            'lists, quotes, code blocks, and list-table directives into '
            'Markdown.',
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
              labelText: 'reStructuredText input',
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
