import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Removes common inline Markdown syntax from heading text.
String stripInlineMarkdown(String text) {
  var value = text;
  value = value.replaceAllMapped(
    RegExp(r'!\[([^\]]*)\]\([^)]*\)'),
    (match) => match.group(1) ?? '',
  );
  value = value.replaceAllMapped(
    RegExp(r'\[([^\]]*)\]\([^)]*\)'),
    (match) => match.group(1) ?? '',
  );
  value = value.replaceAllMapped(
    RegExp(r'`+([^`]*)`+'),
    (match) => match.group(1) ?? '',
  );
  value = value.replaceAll(RegExp(r'<[^>]+>'), '');
  value = value.replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m.group(1)!);
  value = value.replaceAllMapped(RegExp(r'__(.+?)__'), (m) => m.group(1)!);
  value = value.replaceAllMapped(RegExp(r'~~(.+?)~~'), (m) => m.group(1)!);
  value = value.replaceAllMapped(RegExp(r'\*(.+?)\*'), (m) => m.group(1)!);
  value = value.replaceAllMapped(
    RegExp(r'(^|[^A-Za-z0-9])_([^_\n]+)_(?=[^A-Za-z0-9]|$)'),
    (m) => '${m.group(1)}${m.group(2)}',
  );
  value = value.replaceAll(RegExp(r'[*~]+'), '');
  return value.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Creates a GitHub-style anchor slug from heading text.
String markdownHeadingSlug(String text) {
  final plain = stripInlineMarkdown(text).toLowerCase();
  final buffer = StringBuffer();
  var lastWasDash = false;
  for (final rune in plain.runes) {
    final char = String.fromCharCode(rune);
    if (RegExp(r'[a-z0-9]').hasMatch(char) || char == '_') {
      buffer.write(char);
      lastWasDash = false;
    } else if (char == ' ' || char == '-') {
      if (!lastWasDash && buffer.isNotEmpty) {
        buffer.write('-');
        lastWasDash = true;
      }
    }
  }
  return buffer
      .toString()
      .replaceAll(RegExp(r'^-+'), '')
      .replaceAll(RegExp(r'-+$'), '');
}

class _TocEntry {
  const _TocEntry(this.level, this.title, this.slug);
  final int level;
  final String title;
  final String slug;
}

List<_TocEntry> _parseTocEntries(
  String markdown, {
  int minLevel = 1,
  int maxLevel = 6,
}) {
  if (minLevel < 1 || maxLevel > 6 || minLevel > maxLevel) {
    throw ArgumentError('Invalid heading level range.');
  }
  final slugCounts = <String, int>{};
  final entries = <_TocEntry>[];
  var fence = '';
  for (final line in markdown.split(RegExp(r'\r?\n'))) {
    final trimmedLeft = line.trimLeft();
    if (fence.isNotEmpty) {
      if (trimmedLeft.startsWith(fence) &&
          trimmedLeft.substring(fence.length).trim().isEmpty) {
        fence = '';
      }
      continue;
    }
    if (trimmedLeft.startsWith('```') || trimmedLeft.startsWith('~~~')) {
      final char = trimmedLeft[0];
      var count = 0;
      while (count < trimmedLeft.length && trimmedLeft[count] == char) {
        count++;
      }
      if (count >= 3) {
        fence = char * count;
        continue;
      }
    }
    final match = RegExp(r'^(#{1,6})[ \t]+(.*)$').firstMatch(trimmedLeft);
    if (match == null) continue;
    final level = match.group(1)!.length;
    var rawTitle = match.group(2)!;
    rawTitle = rawTitle.replaceFirst(RegExp(r'[ \t]+#+[ \t]*$'), '').trim();
    if (rawTitle.isEmpty) continue;
    final title = stripInlineMarkdown(rawTitle);
    if (title.isEmpty) continue;
    final baseSlug = markdownHeadingSlug(rawTitle);
    final slugBase = baseSlug.isEmpty ? 'section' : baseSlug;
    final seen = slugCounts[slugBase] ?? 0;
    slugCounts[slugBase] = seen + 1;
    final slug = seen == 0 ? slugBase : '$slugBase-$seen';
    if (level < minLevel || level > maxLevel) continue;
    entries.add(_TocEntry(level, title, slug));
  }
  return entries;
}

/// Generates a nested Markdown table of contents from headings.
String generateMarkdownToc(
  String markdown, {
  int minLevel = 1,
  int maxLevel = 6,
  String bullet = '-',
}) {
  final entries = _parseTocEntries(
    markdown,
    minLevel: minLevel,
    maxLevel: maxLevel,
  );
  if (entries.isEmpty) return '';
  final actualBullet = bullet.trim().isEmpty ? '-' : bullet.trim();
  final levelStack = <int>[];
  final lines = <String>[];
  for (final entry in entries) {
    while (levelStack.isNotEmpty && levelStack.last >= entry.level) {
      levelStack.removeLast();
    }
    final indent = '  ' * levelStack.length;
    levelStack.add(entry.level);
    final title = entry.title.replaceAll('[', r'\[').replaceAll(']', r'\]');
    lines.add('$indent$actualBullet [$title](#${entry.slug})');
  }
  return lines.join('\n');
}

class MarkdownTocScreen extends StatefulWidget {
  const MarkdownTocScreen({super.key});

  @override
  State<MarkdownTocScreen> createState() => _MarkdownTocScreenState();
}

class _MarkdownTocScreenState extends State<MarkdownTocScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  int _maxLevel = 6;
  int _headingCount = 0;

  void _generate() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _headingCount = 0;
      });
      return;
    }
    try {
      final entries = _parseTocEntries(_input, maxLevel: _maxLevel);
      setState(() {
        _output = generateMarkdownToc(_input, maxLevel: _maxLevel);
        _headingCount = entries.length;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _headingCount = 0;
        _error = 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Markdown TOC Generator'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _maxLevel,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Max heading level',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 2, child: Text('H1–H2')),
                      DropdownMenuItem(value: 3, child: Text('H1–H3')),
                      DropdownMenuItem(value: 4, child: Text('H1–H4')),
                      DropdownMenuItem(value: 5, child: Text('H1–H5')),
                      DropdownMenuItem(value: 6, child: Text('H1–H6')),
                    ],
                    onChanged: (value) {
                      setState(() => _maxLevel = value ?? 6);
                      _generate();
                    },
                  ),
                ),
                const Spacer(),
                Text('GitHub-style anchors', style: theme.textTheme.bodySmall),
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
                        'Markdown input',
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
                          _generate();
                        },
                        hint:
                            '# Project\n## Installation\n## Usage\n### Examples',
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
                        'Table of contents',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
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
                        hint: 'Generated Markdown TOC will appear here',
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
              if (_error.isNotEmpty) 'Error' else '$_headingCount headings',
              'Max H$_maxLevel',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
