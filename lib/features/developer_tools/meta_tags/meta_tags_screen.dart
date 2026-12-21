import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String escapeMetaHtml(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

String? _cleanMetaValue(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Generates common HTML meta, Open Graph, and Twitter card tags.
String generateMetaTags({
  String title = '',
  String description = '',
  String url = '',
  String imageUrl = '',
  String siteName = '',
  String author = '',
  String robots = 'index, follow',
  String twitterCard = 'summary_large_image',
  String themeColor = '',
  String pageType = 'website',
}) {
  final cleanTitle = _cleanMetaValue(title);
  final cleanDescription = _cleanMetaValue(description);
  final cleanUrl = _cleanMetaValue(url);
  final cleanImageUrl = _cleanMetaValue(imageUrl);
  final cleanSiteName = _cleanMetaValue(siteName);
  final cleanAuthor = _cleanMetaValue(author);
  final cleanRobots = _cleanMetaValue(robots);
  final cleanTwitterCard = _cleanMetaValue(twitterCard);
  final cleanThemeColor = _cleanMetaValue(themeColor);
  final cleanPageType = _cleanMetaValue(pageType);
  String esc(String value) => escapeMetaHtml(value);
  final lines = <String>[
    '<meta charset="utf-8">',
    '<meta name="viewport" content="width=device-width, initial-scale=1">',
  ];
  if (cleanTitle != null) lines.add('<title>${esc(cleanTitle)}</title>');
  if (cleanDescription != null) {
    lines.add('<meta name="description" content="${esc(cleanDescription)}">');
  }
  if (cleanAuthor != null) {
    lines.add('<meta name="author" content="${esc(cleanAuthor)}">');
  }
  if (cleanRobots != null) {
    lines.add('<meta name="robots" content="${esc(cleanRobots)}">');
  }
  if (cleanUrl != null) {
    lines.add('<link rel="canonical" href="${esc(cleanUrl)}">');
  }
  if (cleanThemeColor != null) {
    lines.add('<meta name="theme-color" content="${esc(cleanThemeColor)}">');
  }
  if (cleanTitle != null) {
    lines.add('<meta property="og:title" content="${esc(cleanTitle)}">');
  }
  if (cleanDescription != null) {
    lines.add(
      '<meta property="og:description" content="${esc(cleanDescription)}">',
    );
  }
  if (cleanUrl != null) {
    lines.add('<meta property="og:url" content="${esc(cleanUrl)}">');
  }
  if (cleanImageUrl != null) {
    lines.add('<meta property="og:image" content="${esc(cleanImageUrl)}">');
  }
  if (cleanSiteName != null) {
    lines.add('<meta property="og:site_name" content="${esc(cleanSiteName)}">');
  }
  if (cleanPageType != null) {
    lines.add('<meta property="og:type" content="${esc(cleanPageType)}">');
  }
  if (cleanTwitterCard != null) {
    lines.add('<meta name="twitter:card" content="${esc(cleanTwitterCard)}">');
    if (cleanTitle != null) {
      lines.add('<meta name="twitter:title" content="${esc(cleanTitle)}">');
    }
    if (cleanDescription != null) {
      lines.add(
        '<meta name="twitter:description" content="${esc(cleanDescription)}">',
      );
    }
    if (cleanImageUrl != null) {
      lines.add('<meta name="twitter:image" content="${esc(cleanImageUrl)}">');
    }
  }
  return lines.join('\n');
}

class MetaTagsScreen extends StatefulWidget {
  const MetaTagsScreen({super.key});

  @override
  State<MetaTagsScreen> createState() => _MetaTagsScreenState();
}

class _MetaTagsScreenState extends State<MetaTagsScreen> {
  final _titleController = TextEditingController(text: 'My Page');
  final _descriptionController = TextEditingController(
    text: 'A short description of this page.',
  );
  final _urlController = TextEditingController(text: 'https://example.com/');
  final _imageController = TextEditingController();
  final _siteNameController = TextEditingController();
  final _authorController = TextEditingController();
  final _themeColorController = TextEditingController(text: '#2563eb');
  String _robots = 'index, follow';
  String _twitterCard = 'summary_large_image';

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _urlController.dispose();
    _imageController.dispose();
    _siteNameController.dispose();
    _authorController.dispose();
    _themeColorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final output = generateMetaTags(
      title: _titleController.text,
      description: _descriptionController.text,
      url: _urlController.text,
      imageUrl: _imageController.text,
      siteName: _siteNameController.text,
      author: _authorController.text,
      robots: _robots,
      twitterCard: _twitterCard,
      themeColor: _themeColorController.text,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('HTML Meta Tag Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate SEO meta tags, Open Graph tags, and Twitter card tags '
            'from page details, with automatic HTML attribute escaping.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Page title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Description',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Canonical URL',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _imageController,
            keyboardType: TextInputType.url,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Social image URL',
              hintText: 'https://example.com/og-image.png',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _siteNameController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Site name',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _authorController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Author',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _themeColorController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Theme color',
              helperText: 'Optional CSS color, e.g. #2563eb.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _robots,
                  decoration: const InputDecoration(
                    labelText: 'Robots',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'index, follow',
                      child: Text('index, follow'),
                    ),
                    DropdownMenuItem(
                      value: 'index, nofollow',
                      child: Text('index, nofollow'),
                    ),
                    DropdownMenuItem(
                      value: 'noindex, follow',
                      child: Text('noindex, follow'),
                    ),
                    DropdownMenuItem(
                      value: 'noindex, nofollow',
                      child: Text('noindex, nofollow'),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _robots = value ?? 'index, follow'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _twitterCard,
                  decoration: const InputDecoration(
                    labelText: 'Twitter card',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'summary_large_image',
                      child: Text('Large image'),
                    ),
                    DropdownMenuItem(value: 'summary', child: Text('Summary')),
                    DropdownMenuItem(value: 'player', child: Text('Player')),
                    DropdownMenuItem(value: 'app', child: Text('App')),
                  ],
                  onChanged: (value) => setState(
                    () => _twitterCard = value ?? 'summary_large_image',
                  ),
                ),
              ),
            ],
          ),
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
                          'Generated meta tags',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 6,
                    maxLines: 16,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${output.split('\n').length} tag line(s)',
              'OG + Twitter cards included',
            ],
          ),
        ],
      ),
    );
  }
}
