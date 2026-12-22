import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const sitemapChangeFrequencies = <String>[
  'always',
  'hourly',
  'daily',
  'weekly',
  'monthly',
  'yearly',
  'never',
];

class SitemapEntry {
  const SitemapEntry({
    required this.url,
    this.lastmod,
    this.changefreq,
    this.priority,
  });

  final String url;
  final String? lastmod;
  final String? changefreq;
  final double? priority;
}

/// Parses one URL per line with optional `| lastmod | changefreq | priority`.
List<SitemapEntry> parseSitemapLines(String input) {
  final entries = <SitemapEntry>[];
  final lines = input
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index].trim();
    if (line.isEmpty) continue;
    final lineNumber = index + 1;
    final parts = line.split('|');
    if (parts.length > 4) {
      throw FormatException(
        'Line $lineNumber: use URL | lastmod | changefreq | priority.',
      );
    }
    final url = parts[0].trim();
    if (url.isEmpty) {
      throw FormatException('Line $lineNumber: URL is required.');
    }
    final uri = Uri.tryParse(url);
    if (RegExp(r'\s').hasMatch(url) ||
        uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      throw FormatException(
        'Line $lineNumber: invalid URL "$url". Use http:// or https://.',
      );
    }
    String? lastmod;
    if (parts.length > 1) {
      final value = parts[1].trim();
      if (value.isNotEmpty) {
        if (DateTime.tryParse(value) == null) {
          throw FormatException(
            'Line $lineNumber: invalid lastmod date "$value".',
          );
        }
        lastmod = value;
      }
    }
    String? changefreq;
    if (parts.length > 2) {
      final value = parts[2].trim().toLowerCase();
      if (value.isNotEmpty) {
        if (!sitemapChangeFrequencies.contains(value)) {
          throw FormatException(
            'Line $lineNumber: invalid changefreq "$value".',
          );
        }
        changefreq = value;
      }
    }
    double? priority;
    if (parts.length > 3) {
      final value = parts[3].trim();
      if (value.isNotEmpty) {
        final parsed = double.tryParse(value);
        if (parsed == null || !parsed.isFinite || parsed < 0 || parsed > 1) {
          throw FormatException(
            'Line $lineNumber: priority must be between 0 and 1.',
          );
        }
        priority = parsed;
      }
    }
    entries.add(
      SitemapEntry(
        url: url,
        lastmod: lastmod,
        changefreq: changefreq,
        priority: priority,
      ),
    );
  }
  return entries;
}

String escapeSitemapXml(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

String _formatSitemapPriority(double value) {
  var text = value.toStringAsFixed(2);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  if (!text.contains('.')) text = '$text.0';
  return text;
}

/// Builds a sitemap 0.9 XML document from URL entry lines.
String generateSitemapXml(String input) {
  final entries = parseSitemapLines(input);
  if (entries.isEmpty) {
    throw ArgumentError('Add at least one URL to generate a sitemap.');
  }
  final lines = <String>[
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
  ];
  for (final entry in entries) {
    lines.add('  <url>');
    lines.add('    <loc>${escapeSitemapXml(entry.url)}</loc>');
    if (entry.lastmod != null) {
      lines.add('    <lastmod>${escapeSitemapXml(entry.lastmod!)}</lastmod>');
    }
    if (entry.changefreq != null) {
      lines.add('    <changefreq>${entry.changefreq}</changefreq>');
    }
    if (entry.priority != null) {
      lines.add(
        '    <priority>${_formatSitemapPriority(entry.priority!)}</priority>',
      );
    }
    lines.add('  </url>');
  }
  lines.add('</urlset>');
  return lines.join('\n');
}

class SitemapGeneratorScreen extends StatefulWidget {
  const SitemapGeneratorScreen({super.key});

  @override
  State<SitemapGeneratorScreen> createState() => _SitemapGeneratorScreenState();
}

class _SitemapGeneratorScreenState extends State<SitemapGeneratorScreen> {
  final _urlsController = TextEditingController(
    text:
        'https://example.com/\n'
        'https://example.com/about | 2026-01-15 | monthly | 0.7\n'
        'https://example.com/blog | 2026-02-01 | weekly | 0.9',
  );

  @override
  void dispose() {
    _urlsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var xml = '';
    var error = '';
    var count = 0;
    try {
      final entries = parseSitemapLines(_urlsController.text);
      count = entries.length;
      xml = generateSitemapXml(_urlsController.text);
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Sitemap Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a sitemap.xml document from URL lines. Optionally append '
            '| lastmod | changefreq | priority after each URL.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _urlsController,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'URL entries',
              hintText: 'https://example.com/ | 2026-01-15 | weekly | 0.8',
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
                          'Sitemap XML',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: xml),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: xml,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 8,
                    maxLines: 18,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(info: ['$count URL(s)', 'Sitemap 0.9']),
        ],
      ),
    );
  }
}
