import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class MarkdownLink {
  const MarkdownLink({
    required this.kind,
    required this.text,
    required this.url,
    this.title = '',
  });

  final String kind;
  final String text;
  final String url;
  final String title;
}

class _ReferenceDefinition {
  const _ReferenceDefinition(this.url, this.title);

  final String url;
  final String title;
}

class _LinkCandidate {
  const _LinkCandidate({
    required this.position,
    required this.order,
    required this.kind,
    required this.text,
    required this.url,
    required this.title,
  });

  final int position;
  final int order;
  final String kind;
  final String text;
  final String url;
  final String title;
}

final _fencePattern = RegExp(r'^\s*(```|~~~)');
final _inlineCodePattern = RegExp(r'`+[^`]*`+');
final _definitionPattern = RegExp(
  r'''^\s{0,3}\[([^\]]+)\]:\s*(?:<([^>\n]+)>|(\S+))(?:\s+(?:"([^"]*)"|'([^']*)'|\(([^)]*)\)))?\s*$''',
);
final _inlineLinkPattern = RegExp(
  r'''(!?)\[([^\]\n]*)\]\(\s*(<[^>\n]+>|[^\s)]+)(?:\s+(?:"([^"]*)"|'([^']*)'|\(([^)]*)\)))?\s*\)''',
);
final _referenceLinkPattern = RegExp(r'(!?)\[([^\]\n]+)\]\[([^\]\n]*)\]');
final _autolinkPattern = RegExp(
  r'<(https?://[^>\s]+|mailto:[^>\s]+)>',
  caseSensitive: false,
);

String _stripAngleBrackets(String value) {
  final trimmed = value.trim();
  if (trimmed.startsWith('<') && trimmed.endsWith('>')) {
    return trimmed.substring(1, trimmed.length - 1).trim();
  }
  return trimmed;
}

String _sanitizeCode(String input) {
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final output = <String>[];
  var inFence = false;
  for (final line in normalized.split('\n')) {
    if (_fencePattern.hasMatch(line)) {
      inFence = !inFence;
      output.add('');
      continue;
    }
    if (inFence) {
      output.add('');
      continue;
    }
    output.add(
      line.replaceAllMapped(
        _inlineCodePattern,
        (match) => List<String>.filled(match.group(0)!.length, ' ').join(),
      ),
    );
  }
  return output.join('\n');
}

/// Extracts inline links, images, reference links, definitions, and autolinks
/// from Markdown while ignoring code spans and fenced code blocks.
List<MarkdownLink> extractMarkdownLinks(String input, {bool unique = false}) {
  if (input.trim().isEmpty) return const [];
  final sanitized = _sanitizeCode(input);
  final lines = sanitized.split('\n');
  final references = <String, _ReferenceDefinition>{};
  final candidates = <_LinkCandidate>[];
  final blockedRanges = <List<int>>[];
  var offset = 0;
  for (final line in lines) {
    final match = _definitionPattern.firstMatch(line);
    if (match != null) {
      final id = match.group(1)!.trim();
      final rawUrl = (match.group(2) ?? match.group(3) ?? '').trim();
      final title = match.group(4) ?? match.group(5) ?? match.group(6) ?? '';
      final url = _stripAngleBrackets(rawUrl);
      if (id.isNotEmpty && url.isNotEmpty) {
        references[id.toLowerCase()] = _ReferenceDefinition(url, title);
        blockedRanges.add([offset + match.start, offset + match.end]);
        candidates.add(
          _LinkCandidate(
            position: offset + match.start,
            order: 0,
            kind: 'reference-definition',
            text: id,
            url: url,
            title: title,
          ),
        );
      }
    }
    offset += line.length + 1;
  }
  for (final match in _inlineLinkPattern.allMatches(sanitized)) {
    final isImage = match.group(1) == '!';
    final text = match.group(2) ?? '';
    final url = _stripAngleBrackets(match.group(3) ?? '');
    final title = match.group(4) ?? match.group(5) ?? match.group(6) ?? '';
    if (url.isEmpty) continue;
    candidates.add(
      _LinkCandidate(
        position: match.start,
        order: 1,
        kind: isImage ? 'image' : 'inline-link',
        text: text,
        url: url,
        title: title,
      ),
    );
    blockedRanges.add([match.start, match.end]);
  }
  for (final match in _referenceLinkPattern.allMatches(sanitized)) {
    final start = match.start;
    final end = match.end;
    if (blockedRanges.any((range) => start < range[1] && end > range[0])) {
      continue;
    }
    final isImage = match.group(1) == '!';
    final text = match.group(2) ?? '';
    final label = match.group(3) ?? '';
    final id = (label.trim().isEmpty ? text : label).trim().toLowerCase();
    final definition = references[id];
    if (definition == null) continue;
    candidates.add(
      _LinkCandidate(
        position: start,
        order: 2,
        kind: isImage ? 'image' : 'reference-link',
        text: text,
        url: definition.url,
        title: definition.title,
      ),
    );
  }
  for (final match in _autolinkPattern.allMatches(sanitized)) {
    final start = match.start;
    final end = match.end;
    if (blockedRanges.any((range) => start < range[1] && end > range[0])) {
      continue;
    }
    final url = match.group(1)!;
    candidates.add(
      _LinkCandidate(
        position: start,
        order: 3,
        kind: 'autolink',
        text: url,
        url: url,
        title: '',
      ),
    );
  }
  candidates.sort((a, b) {
    final positionComparison = a.position.compareTo(b.position);
    if (positionComparison != 0) return positionComparison;
    return a.order.compareTo(b.order);
  });
  final links = <MarkdownLink>[];
  final seen = <String>{};
  for (final candidate in candidates) {
    if (unique && !seen.add(candidate.url)) continue;
    links.add(
      MarkdownLink(
        kind: candidate.kind,
        text: candidate.text,
        url: candidate.url,
        title: candidate.title,
      ),
    );
  }
  return links;
}

String _formatMarkdownLink(MarkdownLink link) {
  final title = link.title.isEmpty ? '' : ' "${link.title}"';
  switch (link.kind) {
    case 'image':
      return '![${link.text}](${link.url}$title)';
    case 'reference-definition':
      return '[${link.text}]: ${link.url}$title';
    case 'autolink':
      return '<${link.url}>';
    default:
      return '[${link.text}](${link.url}$title)';
  }
}

class MarkdownLinksScreen extends StatefulWidget {
  const MarkdownLinksScreen({super.key});

  @override
  State<MarkdownLinksScreen> createState() => _MarkdownLinksScreenState();
}

class _MarkdownLinksScreenState extends State<MarkdownLinksScreen> {
  String _input =
      '# Links\n\n'
      'See [Example](https://example.com "Example Site") and '
      '![Logo](https://example.com/logo.png).\n\n'
      'Read the [docs][docs] and visit <https://dexor.app>.\n\n'
      '[docs]: https://docs.example.com "Documentation"';
  bool _unique = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final links = extractMarkdownLinks(_input, unique: _unique);
    final copyText = links.map(_formatMarkdownLink).join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown Link Extractor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Extract inline links, images, reference links, definitions, and '
            'autolinks from Markdown while ignoring code blocks and code spans.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Text('Markdown input', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          ThemedCodeEditor(
            initialValue: _input,
            onChanged: (value) => setState(() => _input = value),
            minLines: 8,
            maxLines: 16,
            hint: 'Paste Markdown here…',
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Unique URLs only'),
            subtitle: const Text('Keep only the first occurrence of each URL.'),
            value: _unique,
            onChanged: (value) => setState(() => _unique = value),
          ),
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
                          'Extracted links',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: copyText),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (links.isEmpty)
                    Text('No links found.', style: theme.textTheme.bodyMedium)
                  else
                    for (final link in links)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Chip(
                                  label: Text(
                                    link.kind,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    link.text.isEmpty ? link.url : link.text,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 4, top: 2),
                              child: SelectableText(
                                link.url,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                            if (link.title.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Text(
                                  'Title: ${link.title}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${links.length} link(s)',
              _unique ? 'Unique URLs' : 'All occurrences',
            ],
          ),
        ],
      ),
    );
  }
}
