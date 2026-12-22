import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const badgeStyles = <String>[
  'flat',
  'flat-square',
  'plastic',
  'for-the-badge',
  'social',
];

const badgeFormats = <String>['markdown', 'html', 'url'];

class BadgeOptions {
  const BadgeOptions({
    this.label = 'build',
    this.message = 'passing',
    this.color = 'brightgreen',
    this.style = 'flat',
    this.logo = '',
    this.logoColor = '',
    this.link = '',
    this.format = 'markdown',
  });

  final String label;
  final String message;
  final String color;
  final String style;
  final String logo;
  final String logoColor;
  final String link;
  final String format;
}

String _escapeBadgeText(String value) =>
    value.replaceAll('_', '__').replaceAll('-', '--').replaceAll(' ', '_');

String _normalizeBadgeColor(String value, String field) {
  final color = value.trim();
  final normalized = color.startsWith('#') ? color.substring(1) : color;
  if (normalized.isEmpty || !RegExp(r'^[A-Za-z0-9_]+$').hasMatch(normalized)) {
    throw ArgumentError(
      '$field must be a named color or hex value without spaces.',
    );
  }
  return normalized;
}

/// Builds a shields.io badge URL or snippet from the selected options.
String buildBadgeSnippet(BadgeOptions options) {
  final label = options.label.trim();
  if (label.isEmpty || !RegExp(r'^[A-Za-z0-9 ._+%#/&:@-]+$').hasMatch(label)) {
    throw ArgumentError(
      'Badge label is required and may contain letters, digits, spaces, and common punctuation.',
    );
  }
  final message = options.message.trim();
  if (message.isEmpty ||
      !RegExp(r'^[A-Za-z0-9 ._+%#/&:@-]+$').hasMatch(message)) {
    throw ArgumentError(
      'Badge message is required and may contain letters, digits, spaces, and common punctuation.',
    );
  }
  if (!badgeStyles.contains(options.style)) {
    throw ArgumentError('Invalid badge style "${options.style}".');
  }
  if (!badgeFormats.contains(options.format)) {
    throw ArgumentError('Invalid badge format "${options.format}".');
  }
  final color = _normalizeBadgeColor(options.color, 'Color');
  final logo = options.logo.trim();
  if (logo.isNotEmpty && !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(logo)) {
    throw ArgumentError('Logo must be a simple Icons slug without spaces.');
  }
  final logoColor = options.logoColor.trim().isEmpty
      ? ''
      : _normalizeBadgeColor(options.logoColor, 'Logo color');
  final link = options.link.trim();
  if (link.isNotEmpty) {
    if (link.contains('\n') ||
        link.contains('\r') ||
        RegExp(r'\s').hasMatch(link) ||
        !(link.startsWith('https://') || link.startsWith('http://'))) {
      throw ArgumentError('Link must start with http:// or https://.');
    }
  }
  final escapedLabel = Uri.encodeComponent(_escapeBadgeText(label));
  final escapedMessage = Uri.encodeComponent(_escapeBadgeText(message));
  final query = <String>['style=${options.style}'];
  if (logo.isNotEmpty) query.add('logo=$logo');
  if (logoColor.isNotEmpty) query.add('logoColor=$logoColor');
  final badgeUrl =
      'https://img.shields.io/badge/$escapedLabel-$escapedMessage-$color?${query.join('&')}';
  switch (options.format) {
    case 'url':
      return badgeUrl;
    case 'html':
      final imgUrl = badgeUrl.replaceAll('&', '&amp;');
      final img = '<img alt="$label" src="$imgUrl">';
      return link.isEmpty ? img : '<a href="$link">$img</a>';
    default:
      return link.isEmpty
          ? '![$label]($badgeUrl)'
          : '[![$label]($badgeUrl)]($link)';
  }
}

class GithubBadgeScreen extends StatefulWidget {
  const GithubBadgeScreen({super.key});

  @override
  State<GithubBadgeScreen> createState() => _GithubBadgeScreenState();
}

class _GithubBadgeScreenState extends State<GithubBadgeScreen> {
  final _labelController = TextEditingController(text: 'build');
  final _messageController = TextEditingController(text: 'passing');
  final _colorController = TextEditingController(text: 'brightgreen');
  final _logoController = TextEditingController();
  final _logoColorController = TextEditingController();
  final _linkController = TextEditingController();
  String _style = 'flat';
  String _format = 'markdown';

  @override
  void dispose() {
    _labelController.dispose();
    _messageController.dispose();
    _colorController.dispose();
    _logoController.dispose();
    _logoColorController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildBadgeSnippet(
        BadgeOptions(
          label: _labelController.text,
          message: _messageController.text,
          color: _colorController.text,
          style: _style,
          logo: _logoController.text,
          logoColor: _logoColorController.text,
          link: _linkController.text,
          format: _format,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('GitHub Badge Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate shields.io badge URLs, Markdown, or HTML snippets for '
            'README status, version, license, and custom metrics.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _labelController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Label',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _messageController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Message',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _colorController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Color',
                    helperText: 'Name or hex, e.g. brightgreen or 2ea44f.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _style,
                  decoration: const InputDecoration(
                    labelText: 'Style',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: badgeStyles
                      .map(
                        (style) =>
                            DropdownMenuItem(value: style, child: Text(style)),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _style = value ?? 'flat'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _format,
            decoration: const InputDecoration(
              labelText: 'Output format',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'markdown', child: Text('Markdown')),
              DropdownMenuItem(value: 'html', child: Text('HTML')),
              DropdownMenuItem(value: 'url', child: Text('URL only')),
            ],
            onChanged: (value) => setState(() => _format = value ?? 'markdown'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _logoController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Logo',
                    helperText: 'Simple Icons slug, e.g. github.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _logoColorController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Logo color',
                    helperText: 'Optional.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _linkController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Link URL',
              hintText: 'https://example.com',
              helperText: 'Optional click-through URL.',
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
                          'Badge',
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
                    minLines: 3,
                    maxLines: 8,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _style,
              _format,
              _linkController.text.trim().isEmpty ? 'No link' : 'Linked badge',
            ],
          ),
        ],
      ),
    );
  }
}
