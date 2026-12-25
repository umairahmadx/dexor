import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/xml_json/xml_json_screen.dart';

const int _feedMaxInputCharacters = 300000;

String _localName(String name) {
  final colon = name.lastIndexOf(':');
  return colon < 0 ? name : name.substring(colon + 1);
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map) {
    return value.map((key, mapValue) => MapEntry(key.toString(), mapValue));
  }
  return <String, dynamic>{};
}

dynamic _firstValue(dynamic value) {
  if (value is List) return value.isEmpty ? null : value.first;
  return value;
}

Map<String, dynamic>? _childMap(Map<String, dynamic> node, String local) {
  final value = _childValue(node, local);
  if (value == null) return null;
  final first = _firstValue(value);
  return first is Map ? _asMap(first) : null;
}

dynamic _childValue(Map<String, dynamic> node, String local) {
  for (final entry in node.entries) {
    final key = entry.key;
    if (key.startsWith('@') || key == '#text') continue;
    if (_localName(key) == local) return entry.value;
  }
  return null;
}

List<dynamic> _childValues(Map<String, dynamic> node, String local) {
  final value = _childValue(node, local);
  if (value == null) return const [];
  if (value is List) return value;
  return [value];
}

String _attr(Map<String, dynamic> node, String name) {
  final value = node['@$name'];
  return value == null ? '' : value.toString().trim();
}

String _textOf(dynamic value) {
  if (value == null) return '';
  if (value is String) return value.trim();
  if (value is List) {
    return value.map(_textOf).where((part) => part.isNotEmpty).join(' ').trim();
  }
  if (value is Map) {
    final parts = <String>[];
    for (final entry in value.entries) {
      final key = entry.key.toString();
      if (key.startsWith('@')) continue;
      if (key == '#text') {
        final text = entry.value?.toString() ?? '';
        if (text.isNotEmpty) parts.add(text);
      } else {
        final text = _textOf(entry.value);
        if (text.isNotEmpty) parts.add(text);
      }
    }
    return parts.join(' ').trim();
  }
  return value.toString().trim();
}

String _elementText(Map<String, dynamic> node, String local) {
  final value = _childValue(node, local);
  if (value == null) return '';
  final first = _firstValue(value);
  return _textOf(first);
}

String _escapeFeedText(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

String _escapeFeedAttribute(String value) =>
    _escapeFeedText(value).replaceAll('"', '&quot;').replaceAll("'", '&#39;');

Map<String, dynamic> _parseRoot(String xml, String expected) {
  if (xml.trim().isEmpty) {
    throw const FormatException('Feed XML is empty.');
  }
  if (xml.length > _feedMaxInputCharacters) {
    throw const FormatException(
      'Feed XML must be at most $_feedMaxInputCharacters characters.',
    );
  }
  final decoded = jsonDecode(xmlToJsonText(xml, pretty: false));
  if (decoded is! Map || decoded.isEmpty) {
    throw const FormatException('No root XML element found.');
  }
  final rootEntry = decoded.entries.first;
  final rootName = _localName(rootEntry.key.toString());
  if (rootName != expected) {
    if (expected == 'rss' && rootName == 'feed') {
      throw const FormatException(
        'This is an Atom feed; switch the converter direction to Atom → RSS.',
      );
    }
    if (expected == 'feed' && rootName == 'rss') {
      throw const FormatException(
        'This is an RSS feed; switch the converter direction to RSS → Atom.',
      );
    }
    throw FormatException(
      'Expected a <$expected> root element, found <$rootName>.',
    );
  }
  return _asMap(rootEntry.value);
}

DateTime? _parseRssDate(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final direct = DateTime.tryParse(trimmed);
  if (direct != null) return direct.toUtc();
  final match = RegExp(
    r'^(?:[A-Za-z]{3},\s*)?(\d{1,2})\s+([A-Za-z]{3})\s+(\d{2,4})\s+'
    r'(\d{1,2}):(\d{2})(?::(\d{2}))?(?:\s+([+-]\d{4}|[A-Za-z]{1,5}))?$',
  ).firstMatch(trimmed);
  if (match == null) return null;
  const months = {
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };
  final month = months[match.group(2)!.toLowerCase()];
  if (month == null) return null;
  final day = int.tryParse(match.group(1)!);
  var year = int.tryParse(match.group(3)!);
  final hour = int.tryParse(match.group(4)!);
  final minute = int.tryParse(match.group(5)!);
  final second = int.tryParse(match.group(6) ?? '0');
  if (day == null ||
      year == null ||
      hour == null ||
      minute == null ||
      second == null) {
    return null;
  }
  if (year < 100) year += year >= 70 ? 1900 : 2000;
  if (day < 1 || day > 31 || hour > 23 || minute > 59 || second > 60) {
    return null;
  }
  var offsetMinutes = 0;
  final zone = match.group(7);
  if (zone != null && zone.length == 5 && (zone[0] == '+' || zone[0] == '-')) {
    final sign = zone[0] == '-' ? -1 : 1;
    final hours = int.tryParse(zone.substring(1, 3));
    final minutes = int.tryParse(zone.substring(3, 5));
    if (hours == null || minutes == null || hours > 23 || minutes > 59) {
      return null;
    }
    offsetMinutes = sign * (hours * 60 + minutes);
  }
  final utc = DateTime.utc(
    year,
    month,
    day,
    hour,
    minute,
    second,
  ).subtract(Duration(minutes: offsetMinutes));
  if (utc.year != year && offsetMinutes == 0) return null;
  return utc;
}

String _isoUtc(DateTime value) {
  final utc = value.toUtc();
  String two(int part) => part.toString().padLeft(2, '0');
  return '${utc.year.toString().padLeft(4, '0')}-${two(utc.month)}-'
      '${two(utc.day)}T${two(utc.hour)}:${two(utc.minute)}:'
      '${two(utc.second)}Z';
}

String _rssDateToIso(String raw, {String fallback = ''}) {
  final parsed = _parseRssDate(raw);
  if (parsed != null) return _isoUtc(parsed);
  return raw.trim().isEmpty ? fallback : raw.trim();
}

String _rfc822(DateTime value) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final utc = value.toUtc();
  String two(int part) => part.toString().padLeft(2, '0');
  return '${weekdays[utc.weekday - 1]}, ${two(utc.day)} '
      '${months[utc.month - 1]} ${utc.year.toString().padLeft(4, '0')} '
      '${two(utc.hour)}:${two(utc.minute)}:${two(utc.second)} GMT';
}

String _atomDateToRss(String raw, {String fallback = ''}) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return fallback;
  final parsed = DateTime.tryParse(trimmed) ?? _parseRssDate(trimmed);
  if (parsed != null) return _rfc822(parsed);
  return trimmed;
}

/// Summary information extracted from an RSS or Atom feed.
class FeedSummary {
  const FeedSummary({
    required this.format,
    required this.title,
    required this.link,
    required this.description,
    required this.entryCount,
    required this.updated,
  });

  final String format;
  final String title;
  final String link;
  final String description;
  final int entryCount;
  final String updated;
}

/// Inspects an RSS 2.0 or Atom 1.0 feed and returns its key metadata.
FeedSummary inspectFeed(String xml) {
  final first = _parseRootOrFeed(xml);
  if (first.rootName == 'rss') {
    final root = first.root;
    final channel = _childMap(root, 'channel');
    if (channel == null) {
      throw const FormatException('RSS feed is missing a <channel> element.');
    }
    final items = _childValues(channel, 'item');
    final updatedRaw = _elementText(channel, 'lastBuildDate').isNotEmpty
        ? _elementText(channel, 'lastBuildDate')
        : _elementText(channel, 'pubDate');
    return FeedSummary(
      format: 'RSS',
      title: _elementText(channel, 'title'),
      link: _elementText(channel, 'link'),
      description: _elementText(channel, 'description'),
      entryCount: items.length,
      updated: _rssDateToIso(updatedRaw),
    );
  }
  final root = first.root;
  return FeedSummary(
    format: 'Atom',
    title: _elementText(root, 'title'),
    link: _preferredAtomLink(root),
    description: _elementText(root, 'subtitle'),
    entryCount: _childValues(root, 'entry').length,
    updated: _elementText(root, 'updated'),
  );
}

({String rootName, Map<String, dynamic> root}) _parseRootOrFeed(String xml) {
  if (xml.trim().isEmpty) {
    throw const FormatException('Feed XML is empty.');
  }
  if (xml.length > _feedMaxInputCharacters) {
    throw const FormatException(
      'Feed XML must be at most $_feedMaxInputCharacters characters.',
    );
  }
  final decoded = jsonDecode(xmlToJsonText(xml, pretty: false));
  if (decoded is! Map || decoded.isEmpty) {
    throw const FormatException('No root XML element found.');
  }
  final rootEntry = decoded.entries.first;
  final rootName = _localName(rootEntry.key.toString());
  if (rootName != 'rss' && rootName != 'feed') {
    throw FormatException(
      'Expected an RSS <rss> or Atom <feed> document, found <$rootName>.',
    );
  }
  return (rootName: rootName, root: _asMap(rootEntry.value));
}

String _preferredAtomLink(Map<String, dynamic> node) {
  final links = _childValues(node, 'link');
  String? firstHref;
  for (final value in links) {
    final link = _asMap(value);
    final href = _attr(link, 'href');
    final resolved = href.isNotEmpty ? href : _textOf(link);
    if (resolved.isEmpty) continue;
    firstHref ??= resolved;
    final rel = _attr(link, 'rel');
    if (rel.isEmpty || rel == 'alternate') return resolved;
  }
  return firstHref ?? '';
}

String _atomEnclosureLink(Map<String, dynamic> node) {
  for (final value in _childValues(node, 'link')) {
    final link = _asMap(value);
    if (_attr(link, 'rel') == 'enclosure') {
      final href = _attr(link, 'href');
      return href.isNotEmpty ? href : _textOf(link);
    }
  }
  return '';
}

String _buildAtomEntry(Map<String, dynamic> item, int index, String feedId) {
  final buffer = StringBuffer();
  final title = _elementText(item, 'title');
  final link = _elementText(item, 'link');
  final guidValue = _childValue(item, 'guid');
  final guid = _textOf(guidValue);
  final description = _elementText(item, 'description');
  final author = _elementText(item, 'author');
  final pubDate = _elementText(item, 'pubDate');
  final id = guid.isNotEmpty
      ? guid
      : link.isNotEmpty
      ? link
      : '$feedId#entry-$index';
  final updated = _rssDateToIso(pubDate, fallback: '1970-01-01T00:00:00Z');
  buffer.writeln('  <entry>');
  buffer.writeln('    <title>${_escapeFeedText(title)}</title>');
  if (link.isNotEmpty) {
    buffer.writeln(
      '    <link href="${_escapeFeedAttribute(link)}" rel="alternate"/>',
    );
  }
  buffer.writeln('    <id>${_escapeFeedText(id)}</id>');
  buffer.writeln('    <updated>${_escapeFeedText(updated)}</updated>');
  if (description.isNotEmpty) {
    buffer.writeln(
      '    <summary type="html">${_escapeFeedText(description)}</summary>',
    );
  }
  if (author.isNotEmpty) {
    buffer.writeln('    <author>');
    buffer.writeln('      <name>${_escapeFeedText(author)}</name>');
    buffer.writeln('    </author>');
  }
  for (final categoryValue in _childValues(item, 'category')) {
    final category = _textOf(categoryValue);
    if (category.isNotEmpty) {
      buffer.writeln(
        '    <category term="${_escapeFeedAttribute(category)}"/>',
      );
    }
  }
  final enclosure = _childMap(item, 'enclosure');
  if (enclosure != null) {
    final url = _attr(enclosure, 'url');
    if (url.isNotEmpty) {
      final length = _attr(enclosure, 'length');
      final type = _attr(enclosure, 'type');
      final attrs = StringBuffer('href="${_escapeFeedAttribute(url)}"');
      attrs.write(' rel="enclosure"');
      if (length.isNotEmpty) {
        attrs.write(' length="${_escapeFeedAttribute(length)}"');
      }
      if (type.isNotEmpty) {
        attrs.write(' type="${_escapeFeedAttribute(type)}"');
      }
      buffer.writeln('    <link $attrs/>');
    }
  }
  buffer.writeln('  </entry>');
  return buffer.toString();
}

/// Converts an RSS 2.0 document into an Atom 1.0 feed.
String rssToAtom(String rssXml) {
  final root = _parseRoot(rssXml, 'rss');
  final channel = _childMap(root, 'channel');
  if (channel == null) {
    throw const FormatException('RSS feed is missing a <channel> element.');
  }
  final title = _elementText(channel, 'title');
  final link = _elementText(channel, 'link');
  final description = _elementText(channel, 'description');
  final language = _elementText(channel, 'language');
  final rawUpdated = _elementText(channel, 'lastBuildDate').isNotEmpty
      ? _elementText(channel, 'lastBuildDate')
      : _elementText(channel, 'pubDate');
  final updated = _rssDateToIso(rawUpdated, fallback: '1970-01-01T00:00:00Z');
  final feedId = link.isNotEmpty ? link : 'urn:uuid:dexor-rss-feed';
  final buffer = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..write('<feed xmlns="http://www.w3.org/2005/Atom"');
  if (language.isNotEmpty) {
    buffer.write(' xml:lang="${_escapeFeedAttribute(language)}"');
  }
  buffer
    ..writeln('>')
    ..writeln('  <title>${_escapeFeedText(title)}</title>');
  if (link.isNotEmpty) {
    buffer.writeln(
      '  <link href="${_escapeFeedAttribute(link)}" rel="alternate"/>',
    );
  }
  if (description.isNotEmpty) {
    buffer.writeln('  <subtitle>${_escapeFeedText(description)}</subtitle>');
  }
  buffer
    ..writeln('  <id>${_escapeFeedText(feedId)}</id>')
    ..writeln('  <updated>${_escapeFeedText(updated)}</updated>');
  final items = _childValues(channel, 'item');
  for (var index = 0; index < items.length; index++) {
    final item = _asMap(items[index]);
    buffer.write(_buildAtomEntry(item, index + 1, feedId));
  }
  buffer.writeln('</feed>');
  return buffer.toString().trimRight();
}

/// Converts an Atom 1.0 feed into an RSS 2.0 document.
String atomToRss(String atomXml) {
  final root = _parseRoot(atomXml, 'feed');
  final title = _elementText(root, 'title');
  final link = _preferredAtomLink(root);
  final subtitle = _elementText(root, 'subtitle');
  final language = _attr(root, 'xml:lang').isNotEmpty
      ? _attr(root, 'xml:lang')
      : _attr(root, 'lang');
  final updated = _elementText(root, 'updated');
  final buffer = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<rss version="2.0">')
    ..writeln('  <channel>')
    ..writeln('    <title>${_escapeFeedText(title)}</title>')
    ..writeln('    <link>${_escapeFeedText(link)}</link>')
    ..writeln(
      '    <description>${_escapeFeedText(subtitle.isEmpty ? title : subtitle)}</description>',
    );
  if (language.isNotEmpty) {
    buffer.writeln('    <language>${_escapeFeedText(language)}</language>');
  }
  if (updated.isNotEmpty) {
    buffer.writeln(
      '    <lastBuildDate>${_escapeFeedText(_atomDateToRss(updated))}</lastBuildDate>',
    );
  }
  final entries = _childValues(root, 'entry');
  for (var index = 0; index < entries.length; index++) {
    final entry = _asMap(entries[index]);
    final entryTitle = _elementText(entry, 'title');
    final entryLink = _preferredAtomLink(entry);
    final id = _elementText(entry, 'id');
    final summary = _elementText(entry, 'summary');
    final content = _elementText(entry, 'content');
    final description = summary.isNotEmpty ? summary : content;
    final published = _elementText(entry, 'published').isNotEmpty
        ? _elementText(entry, 'published')
        : _elementText(entry, 'updated');
    final authorNode = _childMap(entry, 'author');
    final author = authorNode == null
        ? ''
        : _elementText(authorNode, 'name').isNotEmpty
        ? _elementText(authorNode, 'name')
        : _elementText(authorNode, 'email');
    final guid = id.isNotEmpty
        ? id
        : entryLink.isNotEmpty
        ? entryLink
        : 'urn:uuid:dexor-entry-$index';
    buffer
      ..writeln('    <item>')
      ..writeln('      <title>${_escapeFeedText(entryTitle)}</title>');
    if (entryLink.isNotEmpty) {
      buffer.writeln('      <link>${_escapeFeedText(entryLink)}</link>');
    }
    buffer
      ..writeln(
        '      <guid isPermaLink="false">${_escapeFeedText(guid)}</guid>',
      )
      ..writeln(
        '      <description>${_escapeFeedText(description)}</description>',
      );
    if (published.isNotEmpty) {
      buffer.writeln(
        '      <pubDate>${_escapeFeedText(_atomDateToRss(published))}</pubDate>',
      );
    }
    if (author.isNotEmpty) {
      buffer.writeln('      <author>${_escapeFeedText(author)}</author>');
    }
    for (final categoryValue in _childValues(entry, 'category')) {
      final category = _asMap(categoryValue);
      final term = _attr(category, 'term').isNotEmpty
          ? _attr(category, 'term')
          : _textOf(categoryValue);
      if (term.isNotEmpty) {
        buffer.writeln('      <category>${_escapeFeedText(term)}</category>');
      }
    }
    final enclosureUrl = _atomEnclosureLink(entry);
    if (enclosureUrl.isNotEmpty) {
      String length = '0';
      String type = 'application/octet-stream';
      for (final value in _childValues(entry, 'link')) {
        final candidate = _asMap(value);
        if (_attr(candidate, 'rel') == 'enclosure') {
          final candidateLength = _attr(candidate, 'length');
          final candidateType = _attr(candidate, 'type');
          if (candidateLength.isNotEmpty) length = candidateLength;
          if (candidateType.isNotEmpty) type = candidateType;
          break;
        }
      }
      buffer.writeln(
        '      <enclosure url="${_escapeFeedAttribute(enclosureUrl)}" '
        'length="${_escapeFeedAttribute(length)}" '
        'type="${_escapeFeedAttribute(type)}"/>',
      );
    }
    buffer.writeln('    </item>');
  }
  buffer
    ..writeln('  </channel>')
    ..writeln('</rss>');
  return buffer.toString().trimRight();
}

class RssAtomScreen extends StatefulWidget {
  const RssAtomScreen({super.key});

  @override
  State<RssAtomScreen> createState() => _RssAtomScreenState();
}

class _RssAtomScreenState extends State<RssAtomScreen> {
  final _controller = TextEditingController(
    text:
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<rss version="2.0">\n'
        '  <channel>\n'
        '    <title>Dexor Notes</title>\n'
        '    <link>https://example.com/</link>\n'
        '    <description>Offline utilities and release notes</description>\n'
        '    <language>en-us</language>\n'
        '    <pubDate>Tue, 10 Jun 2025 12:00:00 GMT</pubDate>\n'
        '    <item>\n'
        '      <title>Batch 19</title>\n'
        '      <link>https://example.com/batch-19</link>\n'
        '      <guid>https://example.com/batch-19</guid>\n'
        '      <description>New offline tools &amp; converters.</description>\n'
        '      <pubDate>Tue, 10 Jun 2025 12:00:00 GMT</pubDate>\n'
        '      <author>editor@example.com</author>\n'
        '      <category>tools</category>\n'
        '    </item>\n'
        '  </channel>\n'
        '</rss>',
  );
  bool _rssToAtom = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    try {
      final input = _controller.text;
      output = _rssToAtom ? rssToAtom(input) : atomToRss(input);
      final summary = inspectFeed(input);
      details =
          'Source: ${summary.format} · ${summary.entryCount} '
          '${summary.entryCount == 1 ? 'entry' : 'entries'} · '
          'Title: ${summary.title}';
    } on FormatException catch (caught) {
      error = caught.message;
    } catch (caught) {
      error = 'Could not parse feed: $caught';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('RSS ↔ Atom Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert RSS 2.0 feeds to Atom 1.0 or Atom feeds back to RSS 2.0, '
            'normalizing titles, links, dates, authors, categories, and '
            'enclosures. Paste a feed below to inspect and convert it.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('RSS → Atom')),
              ButtonSegment(value: false, label: Text('Atom → RSS')),
            ],
            selected: {_rssToAtom},
            onSelectionChanged: (selection) =>
                setState(() => _rssToAtom = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 8,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: _rssToAtom ? 'Source RSS XML' : 'Source Atom XML',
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
                          _rssToAtom ? 'Atom output' : 'RSS output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(details, style: theme.textTheme.bodySmall),
                  ],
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
