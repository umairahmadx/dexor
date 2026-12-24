import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

Map<String, int> get _latexHeadingLevels => const {
  'part': 1,
  'chapter': 1,
  'section': 1,
  'subsection': 2,
  'subsubsection': 3,
  'paragraph': 4,
  'subparagraph': 5,
};

String _stripLatexComment(String line) {
  final buffer = StringBuffer();
  var backslashes = 0;
  for (final character in line.split('')) {
    if (character == '%' && backslashes.isEven) break;
    buffer.write(character);
    if (character == '\\') {
      backslashes++;
    } else {
      backslashes = 0;
    }
  }
  return buffer.toString();
}

int _findLatexBrace(String input, int openIndex) {
  var depth = 0;
  var index = openIndex;
  while (index < input.length) {
    final character = input[index];
    if (character == '\\' && index + 1 < input.length) {
      index += 2;
      continue;
    }
    if (character == '{') {
      depth++;
    } else if (character == '}') {
      depth--;
      if (depth == 0) return index;
    }
    index++;
  }
  return -1;
}

({String value, int next})? _readLatexBraced(String input, int start) {
  var index = start;
  while (index < input.length &&
      (input[index] == ' ' ||
          input[index] == '\t' ||
          input[index] == '\n' ||
          input[index] == '\r')) {
    index++;
  }
  if (index >= input.length || input[index] != '{') return null;
  final end = _findLatexBrace(input, index);
  if (end < 0) return null;
  return (value: input.substring(index + 1, end), next: end + 1);
}

({String value, int next})? _readLatexOptional(String input, int start) {
  var index = start;
  while (index < input.length &&
      (input[index] == ' ' ||
          input[index] == '\t' ||
          input[index] == '\n' ||
          input[index] == '\r')) {
    index++;
  }
  if (index >= input.length || input[index] != '[') return null;
  var cursor = index + 1;
  while (cursor < input.length) {
    if (input[cursor] == '\\' && cursor + 1 < input.length) {
      cursor += 2;
      continue;
    }
    if (input[cursor] == ']') {
      return (value: input.substring(index + 1, cursor), next: cursor + 1);
    }
    cursor++;
  }
  return null;
}

String _markdownCodeSpanLatex(String code) {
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

const Set<String> _latexSilentCommands = {
  'label',
  'index',
  'vspace',
  'hspace',
  'bibliography',
  'bibliographystyle',
  'addcontentsline',
  'setlength',
  'thispagestyle',
  'pagestyle',
  'tableofcontents',
  'listoffigures',
  'listoftables',
  'maketitle',
  'centering',
  'noindent',
  'indent',
  'smallskip',
  'medskip',
  'bigskip',
  'raggedright',
  'raggedleft',
  'bfseries',
  'itshape',
  'rmfamily',
  'sffamily',
  'ttfamily',
  'normalfont',
  'tiny',
  'scriptsize',
  'footnotesize',
  'small',
  'normalsize',
  'large',
  'Large',
  'LARGE',
  'huge',
  'Huge',
  'fontsize',
  'selectfont',
  'protect',
  'relax',
};

const Map<String, String> _latexSymbolCommands = {
  'ldots': '...',
  'dots': '...',
  'textellipsis': '…',
  'textendash': '–',
  'textemdash': '—',
  'textquotesingle': "'",
  'textquotedbl': '"',
  'texttrademark': '™',
  'textregistered': '®',
  'textdegree': '°',
  'copyright': '©',
  'pounds': '£',
  'euro': '€',
  'S': '§',
  'P': '¶',
  'LaTeX': 'LaTeX',
  'TeX': 'TeX',
  'XeTeX': 'XeTeX',
  'XeLaTeX': 'XeLaTeX',
  'LuaTeX': 'LuaTeX',
  'LuaLaTeX': 'LuaLaTeX',
  'BibTeX': 'BibTeX',
  'textbackslash': r'\',
  'textasciitilde': '~',
  'textasciicircum': '^',
  'times': '×',
  'div': '÷',
  'pm': '±',
  'mp': '∓',
  'le': '≤',
  'ge': '≥',
  'ne': '≠',
  'approx': '≈',
  'infty': '∞',
  'alpha': 'α',
  'beta': 'β',
  'gamma': 'γ',
  'delta': 'δ',
  'pi': 'π',
  'mu': 'μ',
  'lambda': 'λ',
  'sigma': 'σ',
  'omega': 'ω',
};

String _renderLatexInline(String input) {
  final buffer = StringBuffer();
  var index = 0;
  while (index < input.length) {
    final character = input[index];
    if (character == '\\') {
      if (index + 1 >= input.length) {
        buffer.write('\\');
        break;
      }
      final next = input[index + 1];
      if (next == '\\') {
        buffer.write('\n');
        index += 2;
        continue;
      }
      if (next == '(') {
        final end = input.indexOf('\\)', index + 2);
        if (end >= 0) {
          buffer.write('\$${input.substring(index + 2, end)}\$');
          index = end + 2;
          continue;
        }
      }
      if (next == '[') {
        final end = input.indexOf('\\]', index + 2);
        if (end >= 0) {
          buffer.write('\$\$${input.substring(index + 2, end)}\$\$');
          index = end + 2;
          continue;
        }
      }
      if ('%_&\$#{}'.contains(next)) {
        buffer.write(next);
        index += 2;
        continue;
      }
      if (next == ',' || next == ';' || next == ':' || next == ' ') {
        buffer.write(' ');
        index += 2;
        continue;
      }
      if (next == '!') {
        index += 2;
        continue;
      }
      var nameStart = index + 1;
      var nameEnd = nameStart;
      if (RegExp(r'[A-Za-z]').hasMatch(next)) {
        while (nameEnd < input.length &&
            RegExp(r'[A-Za-z]').hasMatch(input[nameEnd])) {
          nameEnd++;
        }
      } else {
        nameEnd = nameStart + 1;
      }
      final name = input.substring(nameStart, nameEnd);
      var pos = nameEnd;
      if (pos < input.length && input[pos] == '*') pos++;
      final optional = _readLatexOptional(input, pos);
      if (optional != null) pos = optional.next;
      final first = _readLatexBraced(input, pos);
      if (first != null) pos = first.next;
      final arg1 = first?.value;
      switch (name) {
        case 'textbf':
          if (arg1 != null) {
            buffer.write('**${_renderLatexInline(arg1)}**');
          }
          break;
        case 'textit':
        case 'emph':
        case 'textsl':
          if (arg1 != null) {
            buffer.write('*${_renderLatexInline(arg1)}*');
          }
          break;
        case 'texttt':
          if (arg1 != null) {
            buffer.write(
              _markdownCodeSpanLatex(_renderLatexInline(arg1).trim()),
            );
          }
          break;
        case 'underline':
          if (arg1 != null) {
            buffer.write('<u>${_renderLatexInline(arg1)}</u>');
          }
          break;
        case 'textsuperscript':
          if (arg1 != null) {
            buffer.write('<sup>${_renderLatexInline(arg1)}</sup>');
          }
          break;
        case 'textsubscript':
          if (arg1 != null) {
            buffer.write('<sub>${_renderLatexInline(arg1)}</sub>');
          }
          break;
        case 'href':
          final hrefSecond = _readLatexBraced(input, pos);
          if (arg1 != null && hrefSecond != null) {
            pos = hrefSecond.next;
            buffer.write(
              '[${_renderLatexInline(hrefSecond.value)}](${arg1.trim()})',
            );
          } else if (arg1 != null) {
            buffer.write('<${arg1.trim()}>');
          }
          break;
        case 'url':
          if (arg1 != null) buffer.write('<${arg1.trim()}>');
          break;
        case 'includegraphics':
          if (arg1 != null) buffer.write('![](${arg1.trim()})');
          break;
        case 'footnote':
          if (arg1 != null) {
            buffer.write(' (${_renderLatexInline(arg1)})');
          }
          break;
        case 'textcolor':
        case 'colorbox':
          final colorSecond = _readLatexBraced(input, pos);
          if (colorSecond != null) {
            pos = colorSecond.next;
            buffer.write(_renderLatexInline(colorSecond.value));
          }
          break;
        case 'fcolorbox':
          final boxSecond = _readLatexBraced(input, pos);
          final boxThird = boxSecond == null
              ? null
              : _readLatexBraced(input, boxSecond.next);
          if (boxThird != null) {
            pos = boxThird.next;
            buffer.write(_renderLatexInline(boxThird.value));
          }
          break;
        case 'ref':
        case 'pageref':
        case 'cite':
          if (arg1 != null) buffer.write('[${arg1.trim()}]');
          break;
        case 'newline':
        case 'linebreak':
          buffer.write('\n');
          break;
        case 'par':
          buffer.write('\n\n');
          break;
        case 'quad':
        case 'qquad':
          buffer.write(' ');
          break;
        case 'begin':
        case 'end':
          break;
        default:
          if (_latexHeadingLevels.containsKey(name)) {
            if (arg1 != null) {
              final level = _latexHeadingLevels[name]!;
              buffer.write(
                '${List.filled(level, '#').join()} '
                '${_renderLatexInline(arg1)}',
              );
            }
          } else if (_latexSilentCommands.contains(name)) {
            // Deliberately omitted formatting/style command.
          } else if (_latexSymbolCommands.containsKey(name)) {
            buffer.write(_latexSymbolCommands[name]);
          } else if (arg1 != null) {
            buffer.write(_renderLatexInline(arg1));
          }
          break;
      }
      index = pos;
      continue;
    }
    if (character == '{') {
      final end = _findLatexBrace(input, index);
      if (end >= 0) {
        buffer.write(_renderLatexInline(input.substring(index + 1, end)));
        index = end + 1;
        continue;
      }
    }
    if (character == '\$') {
      if (index + 1 < input.length && input[index + 1] == '\$') {
        final end = input.indexOf('\$\$', index + 2);
        if (end >= 0) {
          buffer.write(input.substring(index, end + 2));
          index = end + 2;
          continue;
        }
      } else {
        final end = input.indexOf('\$', index + 1);
        if (end >= 0) {
          buffer.write(input.substring(index, end + 1));
          index = end + 1;
          continue;
        }
      }
    }
    if (character == '~') {
      buffer.write(' ');
      index++;
      continue;
    }
    if (character == ' ' ||
        character == '\t' ||
        character == '\n' ||
        character == '\r') {
      while (index < input.length &&
          (input[index] == ' ' ||
              input[index] == '\t' ||
              input[index] == '\n' ||
              input[index] == '\r')) {
        index++;
      }
      buffer.write(' ');
      continue;
    }
    if (input.startsWith('---', index)) {
      buffer.write('—');
      index += 3;
      continue;
    }
    if (input.startsWith('--', index)) {
      buffer.write('–');
      index += 2;
      continue;
    }
    if (input.startsWith('``', index)) {
      buffer.write('“');
      index += 2;
      continue;
    }
    if (input.startsWith("''", index)) {
      buffer.write('”');
      index += 2;
      continue;
    }
    buffer.write(character);
    index++;
  }
  return buffer.toString();
}

int _findLatexEnvEndLines(List<String> lines, int startLine, String env) {
  var depth = 1;
  final beginPattern = RegExp('\\\\begin\\s*\\{$env\\}');
  final endPattern = RegExp('\\\\end\\s*\\{$env\\}');
  for (var index = startLine; index < lines.length; index++) {
    final line = lines[index];
    depth += beginPattern.allMatches(line).length;
    depth -= endPattern.allMatches(line).length;
    if (depth <= 0) return index;
  }
  return -1;
}

({int start, int end})? _findLatexEnvEndString(
  String content,
  String env,
  int from,
) {
  final pattern = RegExp('\\\\(begin|end)\\s*\\{$env\\}');
  var depth = 1;
  var offset = from;
  while (offset < content.length) {
    final match = pattern.firstMatch(content.substring(offset));
    if (match == null) return null;
    final position = offset + match.start;
    if (match.group(1) == 'begin') {
      depth++;
    } else {
      depth--;
      if (depth == 0) {
        return (start: position, end: position + match.end);
      }
    }
    offset += match.end;
  }
  return null;
}

List<String> _renderLatexList(
  String content, {
  required bool ordered,
  required int depth,
  bool description = false,
}) {
  final entries = <({String text, String? label, List<String> nested})>[];
  final current = StringBuffer();
  var currentNested = <String>[];
  String? currentLabel;
  var hasItem = false;
  void flush() {
    final text = current.toString().trim();
    if (hasItem || text.isNotEmpty || currentNested.isNotEmpty) {
      entries.add((text: text, label: currentLabel, nested: currentNested));
    }
    current.clear();
    currentNested = <String>[];
    currentLabel = null;
    hasItem = false;
  }

  var index = 0;
  while (index < content.length) {
    if (content.startsWith('\\item', index) &&
        (index + 5 >= content.length ||
            !RegExp(r'[A-Za-z]').hasMatch(content[index + 5]))) {
      flush();
      hasItem = true;
      index += 5;
      while (index < content.length &&
          (content[index] == ' ' || content[index] == '\n')) {
        index++;
      }
      if (index < content.length && content[index] == '[') {
        final labelEnd = content.indexOf(']', index + 1);
        if (labelEnd > index + 1) {
          currentLabel = content.substring(index + 1, labelEnd);
          index = labelEnd + 1;
        }
      }
      continue;
    }
    final envMatch = RegExp(
      r'^\\begin\s*\{(itemize|enumerate|description)\}',
    ).firstMatch(content.substring(index));
    if (envMatch != null) {
      final nestedEnv = envMatch.group(1)!;
      final openEnd = index + envMatch.end;
      final close = _findLatexEnvEndString(content, nestedEnv, openEnd);
      if (close != null) {
        final nestedContent = content.substring(openEnd, close.start);
        currentNested.addAll(
          _renderLatexList(
            nestedContent,
            ordered: nestedEnv == 'enumerate',
            depth: depth + 1,
            description: nestedEnv == 'description',
          ),
        );
        if (!hasItem) hasItem = true;
        index = close.end;
        continue;
      }
    }
    if (RegExp(
      r'^\\end\s*\{(itemize|enumerate|description)\}',
    ).hasMatch(content.substring(index))) {
      break;
    }
    current.write(content[index]);
    index++;
  }
  flush();
  final lines = <String>[];
  final indent = List.filled(depth * 2, ' ').join();
  for (final entry in entries) {
    final textPart = entry.text.isEmpty
        ? ''
        : _renderLatexInline(
            entry.text.replaceAll(RegExp(r'\s+'), ' ').trim(),
          ).trim();
    final labelText = entry.label == null || entry.label!.trim().isEmpty
        ? ''
        : '**${_renderLatexInline(entry.label!.trim())}**: ';
    final marker = ordered ? '1. ' : '- ';
    if (textPart.isNotEmpty || labelText.isNotEmpty || entry.nested.isEmpty) {
      lines.add('$indent$marker$labelText$textPart');
    }
    lines.addAll(entry.nested);
  }
  return lines;
}

List<String> _splitLatexTableRow(String row) {
  final cells = <String>[];
  final field = StringBuffer();
  var index = 0;
  while (index < row.length) {
    if (row[index] == '\\' && index + 1 < row.length && row[index + 1] == '&') {
      field.write(r'\&');
      index += 2;
      continue;
    }
    if (row[index] == '&') {
      cells.add(field.toString().trim());
      field.clear();
      index++;
      continue;
    }
    field.write(row[index]);
    index++;
  }
  cells.add(field.toString().trim());
  return cells;
}

String _escapeLatexCell(String value) =>
    value.replaceAll('|', r'\|').replaceAll('\n', ' ');

String _renderLatexTable(String content) {
  var cleaned = content
      .replaceAll(RegExp(r'\\hline\b'), '')
      .replaceAll(RegExp(r'\\(?:toprule|midrule|bottomrule)\b'), '')
      .replaceAll(RegExp(r'\\cline\s*\{[^}]*\}'), '')
      .replaceAll(RegExp(r'\\cmidrule(?:\([^)]*\))?\s*\{[^}]*\}'), '');
  final rows = <List<String>>[];
  for (final row in cleaned.split(RegExp(r'\\\\'))) {
    final trimmed = row.trim();
    if (trimmed.isEmpty) continue;
    final cells = _splitLatexTableRow(trimmed);
    if (cells.every((cell) => cell.trim().isEmpty)) continue;
    rows.add([
      for (final cell in cells)
        _escapeLatexCell(_renderLatexInline(cell.trim()).trim()),
    ]);
  }
  if (rows.isEmpty) return '';
  final columns = rows.fold<int>(
    0,
    (count, row) => row.length > count ? row.length : count,
  );
  if (columns == 0) return '';
  List<String> pad(List<String> row) => [
    for (var index = 0; index < columns; index++)
      index < row.length ? row[index] : '',
  ];
  final header = pad(rows.first);
  final output = <String>[
    '| ${header.join(' | ')} |',
    '| ${List.filled(columns, '---').join(' | ')} |',
    for (final row in rows.skip(1)) '| ${pad(row).join(' | ')} |',
  ];
  return output.join('\n');
}

String _quoteLatex(String inner) {
  if (inner.isEmpty) return '>';
  return inner
      .split('\n')
      .map((line) => line.isEmpty ? '>' : '> $line')
      .join('\n');
}

List<String> _trimBlankLines(List<String> lines) {
  var start = 0;
  var end = lines.length;
  while (start < end && lines[start].trim().isEmpty) {
    start++;
  }
  while (end > start && lines[end - 1].trim().isEmpty) {
    end--;
  }
  return lines.sublist(start, end);
}

String? _parseLatexHeadingLine(String line) {
  final match = RegExp(
    r'^\\(part|chapter|section|subsection|subsubsection|paragraph|subparagraph)\*?\s*(?:\[[^\]]*\])?\s*\{',
  ).firstMatch(line.trim());
  if (match == null) return null;
  final trimmed = line.trim();
  final braceIndex = match.end - 1;
  final end = _findLatexBrace(trimmed, braceIndex);
  if (end < 0) return null;
  final level = _latexHeadingLevels[match.group(1)!]!;
  final title = _renderLatexInline(
    trimmed.substring(braceIndex + 1, end),
  ).trim();
  final rest = trimmed.substring(end + 1).trim();
  final heading = '${List.filled(level, '#').join()} $title';
  if (rest.isEmpty) return heading;
  return '$heading\n\n${_renderLatexInline(rest).trim()}';
}

String _renderLatexBlocks(List<String> lines) {
  final blocks = <String>[];
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      index++;
      continue;
    }
    final envMatch = RegExp(
      r'^\\begin\s*\{([A-Za-z0-9*]+)\}',
    ).firstMatch(trimmed);
    if (envMatch != null) {
      final env = envMatch.group(1)!;
      final endLine = _findLatexEnvEndLines(lines, index + 1, env);
      if (endLine >= 0) {
        final contentLines = lines.sublist(index + 1, endLine);
        final lower = env.toLowerCase();
        if (lower == 'verbatim' || lower == 'lstlisting' || lower == 'minted') {
          final trimmedCode = _trimBlankLines(contentLines);
          var language = '';
          final languageMatch = RegExp(
            r'language\s*=\s*([A-Za-z0-9_+#.-]+)',
          ).firstMatch(trimmed);
          if (languageMatch != null) {
            language = languageMatch.group(1)!.toLowerCase();
          } else if (lower == 'minted') {
            final afterEnv = trimmed.substring(envMatch.end).trim();
            final langMatch = RegExp(r'^\{([^}]+)\}').firstMatch(afterEnv);
            if (langMatch != null) {
              language = langMatch.group(1)!.trim().toLowerCase();
            }
          }
          if (trimmedCode.isEmpty) {
            blocks.add('```\n```');
          } else {
            blocks.add('```$language\n${trimmedCode.join('\n')}\n```');
          }
        } else if (lower == 'itemize' ||
            lower == 'enumerate' ||
            lower == 'description') {
          final list = _renderLatexList(
            contentLines.join('\n'),
            ordered: lower == 'enumerate',
            depth: 0,
            description: lower == 'description',
          );
          if (list.isNotEmpty) blocks.add(list.join('\n'));
        } else if (lower == 'quote' || lower == 'quotation') {
          final inner = _renderLatexBlocks(contentLines);
          blocks.add(_quoteLatex(inner));
        } else if (lower == 'tabular' ||
            lower == 'tabular*' ||
            lower == 'longtable') {
          final table = _renderLatexTable(contentLines.join('\n'));
          if (table.isNotEmpty) blocks.add(table);
        } else if (lower == 'abstract') {
          final inner = _renderLatexBlocks(contentLines);
          if (inner.isNotEmpty) blocks.add(inner);
        } else {
          final inner = _renderLatexBlocks(contentLines);
          if (inner.isNotEmpty) blocks.add(inner);
        }
        index = endLine + 1;
        continue;
      }
    }
    final heading = _parseLatexHeadingLine(line);
    if (heading != null) {
      blocks.add(heading);
      index++;
      continue;
    }
    if (trimmed.startsWith(r'\caption{')) {
      final braceIndex = trimmed.indexOf('{');
      final end = _findLatexBrace(trimmed, braceIndex);
      if (end > braceIndex) {
        blocks.add(
          '*${_renderLatexInline(trimmed.substring(braceIndex + 1, end)).trim()}*',
        );
        index++;
        continue;
      }
    }
    final paragraphLines = <String>[];
    while (index < lines.length) {
      final current = lines[index];
      final currentTrimmed = current.trim();
      if (currentTrimmed.isEmpty ||
          currentTrimmed.startsWith(r'\begin{') ||
          currentTrimmed.startsWith(r'\caption{') ||
          _parseLatexHeadingLine(current) != null) {
        break;
      }
      paragraphLines.add(currentTrimmed);
      index++;
    }
    if (paragraphLines.isNotEmpty) {
      final paragraph = _renderLatexInline(paragraphLines.join(' ')).trim();
      if (paragraph.isNotEmpty) blocks.add(paragraph);
    } else {
      index++;
    }
  }
  return blocks.join('\n\n');
}

/// Converts common LaTeX document markup into Markdown.
String latexToMarkdown(String input) {
  if (input.length > 500000) {
    throw ArgumentError('LaTeX input must be at most 500000 characters.');
  }
  var normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  final beginDocument = RegExp(
    r'\\begin\s*\{document\}',
  ).firstMatch(normalized);
  if (beginDocument != null) {
    normalized = normalized.substring(beginDocument.end);
    final endDocument = RegExp(r'\\end\s*\{document\}').firstMatch(normalized);
    if (endDocument != null) {
      normalized = normalized.substring(0, endDocument.start);
    }
  }
  final lines = normalized.split('\n');
  final processed = <String>[];
  var inVerbatim = false;
  final verbatimBegin = RegExp(r'\\begin\s*\{(verbatim|lstlisting|minted)\}');
  final verbatimEnd = RegExp(r'\\end\s*\{(verbatim|lstlisting|minted)\}');
  for (final line in lines) {
    if (inVerbatim) {
      processed.add(line);
      if (verbatimEnd.hasMatch(line)) inVerbatim = false;
      continue;
    }
    if (verbatimBegin.hasMatch(line)) {
      processed.add(line);
      if (!verbatimEnd.hasMatch(line)) inVerbatim = true;
      continue;
    }
    processed.add(_stripLatexComment(line));
  }
  final output = _renderLatexBlocks(processed);
  return output.trim();
}

class LatexMarkdownScreen extends StatefulWidget {
  const LatexMarkdownScreen({super.key});

  @override
  State<LatexMarkdownScreen> createState() => _LatexMarkdownScreenState();
}

class _LatexMarkdownScreenState extends State<LatexMarkdownScreen> {
  final _controller = TextEditingController(
    text:
        r'\section{Introduction}'
        '\n'
        r'This is \textbf{bold}, \textit{italic}, and \texttt{code}.'
        '\n'
        r'Visit \href{https://example.com}{Example}.'
        '\n\n'
        r'\begin{itemize}'
        '\n'
        r'\item First item'
        '\n'
        r'\item Second item'
        '\n'
        r'\end{itemize}'
        '\n',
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
      output = latexToMarkdown(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('LaTeX to Markdown')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert LaTeX sections, inline formatting, links, images, '
            'lists, quotes, code blocks, and simple tabular environments into '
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
              labelText: 'LaTeX input',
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
