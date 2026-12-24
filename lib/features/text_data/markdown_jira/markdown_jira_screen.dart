import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

bool _isMdBlank(String line) => line.trim().isEmpty;

bool _mdBoundaryBefore(String input, int index) =>
    index == 0 || !RegExp(r'[A-Za-z0-9]').hasMatch(input[index - 1]);

String _mdInlineToJira(String input) {
  final buffer = StringBuffer();
  var index = 0;
  while (index < input.length) {
    final char = input[index];
    if (char == '\\' && index + 1 < input.length) {
      final next = input[index + 1];
      if (!RegExp(r'[A-Za-z0-9]').hasMatch(next)) {
        if ('*_{}[]|!+-^~'.contains(next)) {
          buffer.write('\\$next');
        } else {
          buffer.write(next);
        }
        index += 2;
        continue;
      }
    }
    if (char == '`') {
      final doubleTick = index + 1 < input.length && input[index + 1] == '`';
      final marker = doubleTick ? '``' : '`';
      final start = index + marker.length;
      final end = input.indexOf(marker, start);
      if (end > start) {
        buffer.write('{{${input.substring(start, end)}}}');
        index = end + marker.length;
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
          final alt = _mdInlineToJira(
            input.substring(index + 2, altEnd),
          ).trim();
          final url = input.substring(altEnd + 2, urlEnd).trim();
          if (url.isNotEmpty) {
            if (alt.isEmpty) {
              buffer.write('!$url!');
            } else {
              buffer.write('!$url|alt=$alt!');
            }
          }
          index = urlEnd + 1;
          continue;
        }
      }
    }
    if (char == '[') {
      final labelEnd = input.indexOf(']', index + 1);
      if (labelEnd > index &&
          labelEnd + 1 < input.length &&
          input[labelEnd + 1] == '(') {
        final urlEnd = input.indexOf(')', labelEnd + 2);
        if (urlEnd > labelEnd + 1) {
          final label = _mdInlineToJira(
            input.substring(index + 1, labelEnd),
          ).trim();
          final url = input.substring(labelEnd + 2, urlEnd).trim();
          if (url.isNotEmpty) {
            if (label.isEmpty) {
              buffer.write('[$url]');
            } else {
              buffer.write('[$label|$url]');
            }
          }
          index = urlEnd + 1;
          continue;
        }
      }
    }
    if (input.startsWith('***', index)) {
      final end = input.indexOf('***', index + 3);
      if (end > index + 3 && input[index + 3] != ' ' && input[end - 1] != ' ') {
        buffer.write('_*${_mdInlineToJira(input.substring(index + 3, end))}*_');
        index = end + 3;
        continue;
      }
    }
    if (input.startsWith('**', index) || input.startsWith('__', index)) {
      final marker = input.substring(index, index + 2);
      final end = input.indexOf(marker, index + 2);
      if (end > index + 2 && input[index + 2] != ' ' && input[end - 1] != ' ') {
        buffer.write('*${_mdInlineToJira(input.substring(index + 2, end))}*');
        index = end + 2;
        continue;
      }
    }
    if (input.startsWith('~~', index)) {
      final end = input.indexOf('~~', index + 2);
      if (end > index + 2 && input[index + 2] != ' ' && input[end - 1] != ' ') {
        buffer.write('-${_mdInlineToJira(input.substring(index + 2, end))}-');
        index = end + 2;
        continue;
      }
    }
    if ((char == '*' || char == '_') && _mdBoundaryBefore(input, index)) {
      final end = input.indexOf(char, index + 1);
      if (end > index + 1 &&
          input[index + 1] != ' ' &&
          input[end - 1] != ' ' &&
          input[end - 1] != char) {
        buffer.write('_${_mdInlineToJira(input.substring(index + 1, end))}_');
        index = end + 1;
        continue;
      }
    }
    final start = index;
    index++;
    while (index < input.length) {
      final next = input[index];
      if (next == '\\' ||
          next == '`' ||
          next == '!' ||
          next == '[' ||
          next == '*' ||
          next == '_' ||
          next == '~') {
        break;
      }
      index++;
    }
    buffer.write(input.substring(start, index));
  }
  return buffer.toString();
}

List<String> _splitMdJiraTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) {
    trimmed = trimmed.substring(0, trimmed.length - 1);
  }
  final cells = <String>[];
  final field = StringBuffer();
  for (var index = 0; index < trimmed.length; index++) {
    final char = trimmed[index];
    if (char == '\\' &&
        index + 1 < trimmed.length &&
        trimmed[index + 1] == '|') {
      field.write('|');
      index++;
    } else if (char == '|') {
      cells.add(field.toString().trim());
      field.clear();
    } else {
      field.write(char);
    }
  }
  cells.add(field.toString().trim());
  return cells;
}

bool _isMdJiraTableSeparator(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('-') || !trimmed.contains('|')) return false;
  final cells = _splitMdJiraTableRow(trimmed);
  return cells.isNotEmpty &&
      cells.every((cell) => RegExp(r'^:?-{3,}:?$').hasMatch(cell));
}

bool _isMdJiraTableStart(List<String> lines, int index) =>
    lines[index].contains('|') &&
    index + 1 < lines.length &&
    _isMdJiraTableSeparator(lines[index + 1]);

String _jiraCell(String value) => value.replaceAll('|', r'\|');

String _renderMdTableToJira(List<String> lines, int start) {
  final header = _splitMdJiraTableRow(
    lines[start],
  ).map((cell) => _jiraCell(_mdInlineToJira(cell)));
  final output = <String>['||${header.join('||')}||'];
  var index = start + 2;
  while (index < lines.length &&
      lines[index].trim().isNotEmpty &&
      lines[index].contains('|')) {
    final cells = _splitMdJiraTableRow(
      lines[index],
    ).map((cell) => _jiraCell(_mdInlineToJira(cell)));
    output.add('|${cells.join('|')}|');
    index++;
  }
  return output.join('\n');
}

String _renderMarkdownToJiraBlocks(List<String> lines) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (_isMdBlank(line)) {
      index++;
      continue;
    }
    final fence = RegExp(r'^\s*(```|~~~)').firstMatch(line);
    if (fence != null) {
      final marker = fence.group(1)!;
      final language = line.trimLeft().substring(3).trim();
      index++;
      final code = <String>[];
      while (index < lines.length &&
          !lines[index].trimLeft().startsWith(marker)) {
        code.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      final buffer = StringBuffer(
        language.isEmpty ? '{code}\n' : '{code:$language}\n',
      );
      if (code.isNotEmpty) {
        buffer
          ..write(code.join('\n'))
          ..write('\n');
      }
      buffer.write('{code}');
      blocks.add(buffer.toString());
      continue;
    }
    final heading = RegExp(r'^\s*(#{1,6})\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final level = heading.group(1)!.length;
      blocks.add('h$level. ${_mdInlineToJira(heading.group(2)!.trim())}');
      index++;
      continue;
    }
    if (RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$').hasMatch(line)) {
      blocks.add('----');
      index++;
      continue;
    }
    if (_isMdJiraTableStart(lines, index)) {
      blocks.add(_renderMdTableToJira(lines, index));
      index += 2;
      while (index < lines.length &&
          lines[index].trim().isNotEmpty &&
          lines[index].contains('|')) {
        index++;
      }
      continue;
    }
    final unordered = RegExp(r'^(\s*)[-*+]\s+(.*)$').firstMatch(line);
    final ordered = RegExp(r'^(\s*)\d+[.)]\s+(.*)$').firstMatch(line);
    if (unordered != null || ordered != null) {
      final isOrdered = ordered != null;
      final listLines = <String>[];
      final indents = <int>[_mdLeadingSpaces(line)];
      while (index < lines.length) {
        final match = isOrdered
            ? RegExp(r'^(\s*)\d+[.)]\s+(.*)$').firstMatch(lines[index])
            : RegExp(r'^(\s*)[-*+]\s+(.*)$').firstMatch(lines[index]);
        if (match == null) break;
        final indent = _mdLeadingSpaces(lines[index]);
        while (indents.length > 1 && indent < indents.last) {
          indents.removeLast();
        }
        if (indent > indents.last) indents.add(indent);
        final depth = indents.length - 1;
        final marker = List.filled(depth + 1, isOrdered ? '#' : '*').join();
        listLines.add('$marker ${_mdInlineToJira(match.group(2)!.trim())}');
        index++;
      }
      blocks.add(listLines.join('\n'));
      continue;
    }
    if (RegExp(r'^\s*>\s?').hasMatch(line)) {
      final quoteLines = <String>[];
      while (index < lines.length &&
          RegExp(r'^\s*>\s?').hasMatch(lines[index])) {
        quoteLines.add(
          _mdInlineToJira(
            lines[index].replaceFirst(RegExp(r'^\s*>\s?'), '').trim(),
          ),
        );
        index++;
      }
      blocks.add('{quote}\n${quoteLines.join('\n')}\n{quote}');
      continue;
    }
    final paragraphLines = <String>[];
    while (index < lines.length) {
      final current = lines[index];
      if (_isMdBlank(current) ||
          RegExp(r'^\s*(```|~~~)').hasMatch(current) ||
          RegExp(r'^\s*#{1,6}\s+').hasMatch(current) ||
          RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$').hasMatch(current) ||
          _isMdJiraTableStart(lines, index) ||
          RegExp(r'^(\s*)[-*+]\s+').hasMatch(current) ||
          RegExp(r'^(\s*)\d+[.)]\s+').hasMatch(current) ||
          RegExp(r'^\s*>\s?').hasMatch(current)) {
        break;
      }
      paragraphLines.add(current.trim());
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      blocks.add(_mdInlineToJira(paragraphLines.join(' ')));
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

int _mdLeadingSpaces(String line) {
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

/// Converts Markdown headings, emphasis, code, links, images, lists, quotes,
/// tables, and fenced code blocks into Jira wiki markup.
String markdownToJiraWiki(String markdown) {
  if (markdown.length > 500000) {
    throw ArgumentError('Markdown input must be at most 500000 characters.');
  }
  final normalized = markdown
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  return _renderMarkdownToJiraBlocks(normalized.split('\n'));
}

bool _jiraBoundaryBefore(String input, int index) =>
    index == 0 || !RegExp(r'[A-Za-z0-9]').hasMatch(input[index - 1]);

int _findJiraClosing(String input, String marker, int from) {
  var index = input.indexOf(marker, from);
  while (index > from) {
    final beforeOk = input[index - 1] != ' ';
    final after = index + marker.length;
    final afterOk =
        after >= input.length || !RegExp(r'[A-Za-z0-9]').hasMatch(input[after]);
    if (beforeOk && afterOk) return index;
    index = input.indexOf(marker, index + marker.length);
  }
  return -1;
}

String _markdownCodeSpanFromJira(String code) {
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

String _jiraInlineToMarkdown(String input) {
  final buffer = StringBuffer();
  var index = 0;
  while (index < input.length) {
    final char = input[index];
    if (char == '\\' && index + 1 < input.length) {
      final next = input[index + 1];
      if (!RegExp(r'[A-Za-z0-9]').hasMatch(next)) {
        if (r'\`*_{}[]()#+-.!|<>~^'.contains(next)) {
          buffer.write('\\$next');
        } else {
          buffer.write(next);
        }
        index += 2;
        continue;
      }
    }
    if (input.startsWith('{{', index)) {
      final end = input.indexOf('}}', index + 2);
      if (end > index + 2) {
        buffer.write(
          _markdownCodeSpanFromJira(input.substring(index + 2, end)),
        );
        index = end + 2;
        continue;
      }
    }
    if (char == '!') {
      final image = RegExp(
        r'^!([^!\s|]+)(?:\|([^!]*))?!',
      ).firstMatch(input.substring(index));
      if (image != null) {
        final url = image.group(1)!;
        final params = image.group(2) ?? '';
        final altMatch = RegExp(r'(?:^|\|)alt=([^|]*)').firstMatch(params);
        final alt = altMatch?.group(1)?.trim() ?? '';
        buffer.write('![$alt]($url)');
        index += image.end;
        continue;
      }
    }
    if (char == '[') {
      final piped = RegExp(
        r'^\[([^\]|]*)\|([^\]]+)\]',
      ).firstMatch(input.substring(index));
      if (piped != null) {
        final label = piped.group(1)!.trim();
        final url = piped.group(2)!.trim();
        if (url.isNotEmpty) {
          buffer.write(label.isEmpty ? '[$url]($url)' : '[$label]($url)');
          index += piped.end;
          continue;
        }
      }
      final plain = RegExp(
        r'^\[((?:https?://|mailto:)[^\]]+)\]',
      ).firstMatch(input.substring(index));
      if (plain != null) {
        final url = plain.group(1)!.trim();
        buffer.write('[$url]($url)');
        index += plain.end;
        continue;
      }
    }
    if (char == '*') {
      final end = _findJiraClosing(input, '*', index + 1);
      if (end > index + 1 &&
          _jiraBoundaryBefore(input, index) &&
          input[index + 1] != ' ') {
        buffer.write(
          '**${_jiraInlineToMarkdown(input.substring(index + 1, end))}**',
        );
        index = end + 1;
        continue;
      }
    }
    if (char == '_') {
      final end = _findJiraClosing(input, '_', index + 1);
      if (end > index + 1 &&
          _jiraBoundaryBefore(input, index) &&
          input[index + 1] != ' ') {
        buffer.write(
          '*${_jiraInlineToMarkdown(input.substring(index + 1, end))}*',
        );
        index = end + 1;
        continue;
      }
    }
    if (char == '-') {
      final end = _findJiraClosing(input, '-', index + 1);
      if (end > index + 1 &&
          _jiraBoundaryBefore(input, index) &&
          input[index + 1] != ' ') {
        buffer.write(
          '~~${_jiraInlineToMarkdown(input.substring(index + 1, end))}~~',
        );
        index = end + 1;
        continue;
      }
    }
    if (char == '+') {
      final end = _findJiraClosing(input, '+', index + 1);
      if (end > index + 1 &&
          _jiraBoundaryBefore(input, index) &&
          input[index + 1] != ' ') {
        buffer.write(
          '<u>${_jiraInlineToMarkdown(input.substring(index + 1, end))}</u>',
        );
        index = end + 1;
        continue;
      }
    }
    if (char == '^') {
      final end = _findJiraClosing(input, '^', index + 1);
      if (end > index + 1 && input[index + 1] != ' ') {
        buffer.write(
          '<sup>${_jiraInlineToMarkdown(input.substring(index + 1, end))}</sup>',
        );
        index = end + 1;
        continue;
      }
    }
    if (char == '~') {
      final end = _findJiraClosing(input, '~', index + 1);
      if (end > index + 1 && input[index + 1] != ' ') {
        buffer.write(
          '<sub>${_jiraInlineToMarkdown(input.substring(index + 1, end))}</sub>',
        );
        index = end + 1;
        continue;
      }
    }
    final start = index;
    index++;
    while (index < input.length) {
      final next = input[index];
      if (next == '\\' ||
          (next == '{' && input.startsWith('{{', index)) ||
          next == '!' ||
          next == '[' ||
          next == '*' ||
          next == '_' ||
          next == '-' ||
          next == '+' ||
          next == '^' ||
          next == '~') {
        break;
      }
      index++;
    }
    buffer.write(input.substring(start, index));
  }
  return buffer.toString();
}

List<String> _splitJiraTableRow(String line) {
  final trimmed = line.trim();
  final isHeader = trimmed.startsWith('||');
  final separator = isHeader ? '||' : '|';
  final start = isHeader ? 2 : 1;
  final end = trimmed.length - (isHeader ? 2 : 1);
  final content = end > start ? trimmed.substring(start, end) : '';
  final cells = <String>[];
  final field = StringBuffer();
  var index = 0;
  while (index < content.length) {
    if (content[index] == '\\' &&
        index + 1 < content.length &&
        content[index + 1] == '|') {
      field.write('\\|');
      index += 2;
      continue;
    }
    if (content.startsWith(separator, index)) {
      cells.add(field.toString().trim());
      field.clear();
      index += separator.length;
      continue;
    }
    field.write(content[index]);
    index++;
  }
  cells.add(field.toString().trim());
  return cells;
}

String _escapeMarkdownCellJira(String value) {
  final buffer = StringBuffer();
  for (var index = 0; index < value.length; index++) {
    final char = value[index];
    if (char == '|' && (index == 0 || value[index - 1] != '\\')) {
      buffer.write('\\');
    }
    buffer.write(char);
  }
  return buffer.toString();
}

String _renderJiraTable(List<String> lines) {
  List<String>? header;
  final body = <List<String>>[];
  for (final line in lines) {
    final isHeader = line.trim().startsWith('||');
    final cells = _splitJiraTableRow(line);
    if (isHeader && header == null) {
      header = cells;
    } else {
      body.add(cells);
    }
  }
  final allRows = [?header, ...body];
  if (allRows.isEmpty) return '';
  final columnCount = allRows.fold<int>(
    0,
    (count, row) => row.length > count ? row.length : count,
  );
  if (columnCount == 0) return '';
  List<String> padCells(List<String> row) => [
    for (var index = 0; index < columnCount; index++)
      _escapeMarkdownCellJira(
        _jiraInlineToMarkdown(index < row.length ? row[index] : ''),
      ),
  ];
  final safeHeader = padCells(header ?? List.filled(columnCount, ''));
  final output = <String>[
    '| ${safeHeader.join(' | ')} |',
    '| ${List.filled(columnCount, '---').join(' | ')} |',
    for (final row in body) '| ${padCells(row).join(' | ')} |',
  ];
  return output.join('\n');
}

String _quoteMarkdown(String inner) {
  if (inner.isEmpty) return '>';
  return inner
      .split('\n')
      .map((line) => line.isEmpty ? '>' : '> $line')
      .join('\n');
}

String _renderJiraAdmonition(String label, List<String> innerLines) {
  final inner = _renderJiraToMarkdownBlocks(innerLines);
  if (inner.isEmpty) return '> **$label:**';
  final lines = inner.split('\n');
  final output = <String>['> **$label:** ${lines.first}'];
  for (final line in lines.skip(1)) {
    output.add(line.isEmpty ? '>' : '> $line');
  }
  return output.join('\n');
}

String _renderJiraToMarkdownBlocks(List<String> lines) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }
    final codeStart = RegExp(
      r'^\{code(?::([^}]+))?\}\s*$',
      caseSensitive: false,
    ).firstMatch(line.trim());
    if (codeStart != null) {
      final language = (codeStart.group(1) ?? '').split('|').first.trim();
      index++;
      final code = <String>[];
      while (index < lines.length &&
          !RegExp(
            r'^\{code\}\s*$',
            caseSensitive: false,
          ).hasMatch(lines[index].trim())) {
        code.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      final buffer = StringBuffer('```$language\n');
      if (code.isNotEmpty) {
        buffer
          ..write(code.join('\n'))
          ..write('\n');
      }
      buffer.write('```');
      blocks.add(buffer.toString());
      continue;
    }
    final noformatStart = RegExp(
      r'^\{noformat(?::[^}]*)?\}\s*$',
      caseSensitive: false,
    ).hasMatch(line.trim());
    if (noformatStart) {
      index++;
      final code = <String>[];
      while (index < lines.length &&
          !RegExp(
            r'^\{noformat\}\s*$',
            caseSensitive: false,
          ).hasMatch(lines[index].trim())) {
        code.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      final buffer = StringBuffer('```\n');
      if (code.isNotEmpty) {
        buffer
          ..write(code.join('\n'))
          ..write('\n');
      }
      buffer.write('```');
      blocks.add(buffer.toString());
      continue;
    }
    final quoteStart = RegExp(
      r'^\{quote(?::[^}]*)?\}\s*$',
      caseSensitive: false,
    ).hasMatch(line.trim());
    if (quoteStart) {
      index++;
      final innerLines = <String>[];
      while (index < lines.length &&
          !RegExp(
            r'^\{quote\}\s*$',
            caseSensitive: false,
          ).hasMatch(lines[index].trim())) {
        innerLines.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      blocks.add(_quoteMarkdown(_renderJiraToMarkdownBlocks(innerLines)));
      continue;
    }
    final panelMatch = RegExp(
      r'^\{(panel|info|note|warning|tip)(?::([^}]*))?\}\s*$',
      caseSensitive: false,
    ).firstMatch(line.trim());
    if (panelMatch != null) {
      final name = panelMatch.group(1)!.toLowerCase();
      final params = panelMatch.group(2) ?? '';
      final titleMatch = RegExp(r'title=([^|]+)').firstMatch(params);
      final label = name == 'panel'
          ? (titleMatch?.group(1)?.trim().isNotEmpty ?? false
                ? titleMatch!.group(1)!.trim()
                : 'Panel')
          : name[0].toUpperCase() + name.substring(1);
      final closing = RegExp('^\\{$name\\}\\s*\$', caseSensitive: false);
      index++;
      final innerLines = <String>[];
      while (index < lines.length && !closing.hasMatch(lines[index].trim())) {
        innerLines.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      blocks.add(_renderJiraAdmonition(label, innerLines));
      continue;
    }
    final heading = RegExp(
      r'^h([1-6])\.\s+(.*)$',
      caseSensitive: false,
    ).firstMatch(line.trim());
    if (heading != null) {
      final level = int.parse(heading.group(1)!);
      blocks.add(
        '${List.filled(level, '#').join()} '
        '${_jiraInlineToMarkdown(heading.group(2)!.trim())}',
      );
      index++;
      continue;
    }
    if (RegExp(r'^-{4,}\s*$').hasMatch(line.trim())) {
      blocks.add('---');
      index++;
      continue;
    }
    if (line.trim().startsWith('|')) {
      final tableLines = <String>[];
      while (index < lines.length && lines[index].trim().startsWith('|')) {
        tableLines.add(lines[index]);
        index++;
      }
      final table = _renderJiraTable(tableLines);
      if (table.isNotEmpty) blocks.add(table);
      continue;
    }
    if (RegExp(r'^\*+\s+').hasMatch(line.trim())) {
      final listLines = <String>[];
      while (index < lines.length &&
          RegExp(r'^\*+\s+').hasMatch(lines[index].trim())) {
        final match = RegExp(
          r'^(\*+)\s+(.*)$',
        ).firstMatch(lines[index].trim())!;
        final depth = match.group(1)!.length - 1;
        listLines.add(
          '${List.filled(depth * 2, ' ').join()}- '
          '${_jiraInlineToMarkdown(match.group(2)!.trim())}',
        );
        index++;
      }
      blocks.add(listLines.join('\n'));
      continue;
    }
    if (RegExp(r'^#+\s+').hasMatch(line.trim())) {
      final listLines = <String>[];
      while (index < lines.length &&
          RegExp(r'^#+\s+').hasMatch(lines[index].trim())) {
        final match = RegExp(r'^(#+)\s+(.*)$').firstMatch(lines[index].trim())!;
        final depth = match.group(1)!.length - 1;
        listLines.add(
          '${List.filled(depth * 2, ' ').join()}1. '
          '${_jiraInlineToMarkdown(match.group(2)!.trim())}',
        );
        index++;
      }
      blocks.add(listLines.join('\n'));
      continue;
    }
    if (RegExp(r'^bq\.\s?', caseSensitive: false).hasMatch(line.trim())) {
      final quoteLines = <String>[];
      while (index < lines.length &&
          RegExp(
            r'^bq\.\s?',
            caseSensitive: false,
          ).hasMatch(lines[index].trim())) {
        quoteLines.add(
          _jiraInlineToMarkdown(
            lines[index]
                .trim()
                .replaceFirst(RegExp(r'^bq\.\s?', caseSensitive: false), '')
                .trim(),
          ),
        );
        index++;
      }
      blocks.add(quoteLines.map((entry) => '> $entry').join('\n'));
      continue;
    }
    final paragraphLines = <String>[];
    while (index < lines.length) {
      final current = lines[index];
      final trimmed = current.trim();
      if (trimmed.isEmpty ||
          RegExp(
            r'^\{code(?::[^}]+)?\}\s*$',
            caseSensitive: false,
          ).hasMatch(trimmed) ||
          RegExp(
            r'^\{noformat(?::[^}]*)?\}\s*$',
            caseSensitive: false,
          ).hasMatch(trimmed) ||
          RegExp(
            r'^\{quote(?::[^}]*)?\}\s*$',
            caseSensitive: false,
          ).hasMatch(trimmed) ||
          RegExp(
            r'^\{(panel|info|note|warning|tip)(?::[^}]*)?\}\s*$',
            caseSensitive: false,
          ).hasMatch(trimmed) ||
          RegExp(r'^h[1-6]\.\s+', caseSensitive: false).hasMatch(trimmed) ||
          RegExp(r'^-{4,}\s*$').hasMatch(trimmed) ||
          trimmed.startsWith('|') ||
          RegExp(r'^\*+\s+').hasMatch(trimmed) ||
          RegExp(r'^#+\s+').hasMatch(trimmed) ||
          RegExp(r'^bq\.\s?', caseSensitive: false).hasMatch(trimmed)) {
        break;
      }
      paragraphLines.add(trimmed);
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      blocks.add(_jiraInlineToMarkdown(paragraphLines.join(' ')));
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

/// Converts Jira wiki headings, inline markup, links, images, lists, tables,
/// quotes, panels, and code blocks into Markdown.
String jiraWikiToMarkdown(String input) {
  if (input.length > 500000) {
    throw ArgumentError('Jira wiki input must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  return _renderJiraToMarkdownBlocks(normalized.split('\n'));
}

class MarkdownJiraScreen extends StatefulWidget {
  const MarkdownJiraScreen({super.key});

  @override
  State<MarkdownJiraScreen> createState() => _MarkdownJiraScreenState();
}

class _MarkdownJiraScreenState extends State<MarkdownJiraScreen> {
  static const _sample =
      '# Project Guide\n\n'
      'Write **bold**, *italic*, `code`, and '
      '[links](https://example.com).\n\n'
      '- Offline processing\n'
      '- Fast conversions\n\n'
      '```dart\n'
      'final value = 1;\n'
      '```\n';
  final _markdownController = TextEditingController(text: _sample);
  final _jiraController = TextEditingController(
    text:
        'h1. Project Guide\n\n'
        'Write *bold* _italic_ {{code}} and [links|https://example.com].\n\n'
        '* Offline processing\n'
        '* Fast conversions\n\n'
        '{code:dart}\n'
        'final value = 1;\n'
        '{code}\n',
  );
  bool _toJira = true;

  @override
  void dispose() {
    _markdownController.dispose();
    _jiraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = _toJira
          ? markdownToJiraWiki(_markdownController.text)
          : jiraWikiToMarkdown(_jiraController.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown ↔ Jira Wiki')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Markdown headings, emphasis, code, links, images, lists, '
            'quotes, tables, and fenced code blocks to Jira wiki markup, or '
            'convert Jira wiki markup back to Markdown.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Markdown → Jira')),
              ButtonSegment(value: false, label: Text('Jira → Markdown')),
            ],
            selected: {_toJira},
            onSelectionChanged: (selection) =>
                setState(() => _toJira = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _toJira ? _markdownController : _jiraController,
            minLines: 10,
            maxLines: 18,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: _toJira ? 'Markdown input' : 'Jira wiki input',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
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
                          _toJira ? 'Jira wiki output' : 'Markdown output',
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
