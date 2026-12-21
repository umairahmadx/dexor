import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _normalizeRobotsPath(String path) {
  final trimmed = path.trim();
  if (trimmed.isEmpty) return '';
  return trimmed.startsWith('/') ? trimmed : '/$trimmed';
}

/// Generates a robots.txt file from user-agent, allow/disallow, and metadata.
String generateRobotsTxt({
  List<String> userAgents = const ['*'],
  List<String> allow = const [],
  List<String> disallow = const [],
  String crawlDelay = '',
  String sitemap = '',
  String host = '',
}) {
  final agents = userAgents
      .map((agent) => agent.trim())
      .where((agent) => agent.isNotEmpty)
      .toList(growable: false);
  if (agents.isEmpty) {
    throw ArgumentError('At least one user-agent is required.');
  }
  final allowPaths = allow
      .map(_normalizeRobotsPath)
      .where((path) => path.isNotEmpty)
      .toList(growable: false);
  final disallowPaths = disallow
      .map(_normalizeRobotsPath)
      .where((path) => path.isNotEmpty)
      .toList(growable: false);
  final delay = crawlDelay.trim();
  if (delay.isNotEmpty) {
    final parsed = double.tryParse(delay);
    if (parsed == null || !parsed.isFinite || parsed < 0) {
      throw ArgumentError('Crawl-delay must be a non-negative number.');
    }
  }
  final lines = <String>[
    for (final agent in agents) 'User-agent: $agent',
    for (final path in disallowPaths) 'Disallow: $path',
    for (final path in allowPaths) 'Allow: $path',
    if (delay.isNotEmpty) 'Crawl-delay: $delay',
  ];
  final extras = <String>[
    if (sitemap.trim().isNotEmpty) 'Sitemap: ${sitemap.trim()}',
    if (host.trim().isNotEmpty) 'Host: ${host.trim()}',
  ];
  if (extras.isNotEmpty) {
    lines.add('');
    lines.addAll(extras);
  }
  return '${lines.join('\n')}\n';
}

class RobotsGeneratorScreen extends StatefulWidget {
  const RobotsGeneratorScreen({super.key});

  @override
  State<RobotsGeneratorScreen> createState() => _RobotsGeneratorScreenState();
}

class _RobotsGeneratorScreenState extends State<RobotsGeneratorScreen> {
  final _agentsController = TextEditingController(text: '*');
  final _disallowController = TextEditingController(text: '/admin/\n/private/');
  final _allowController = TextEditingController(text: '/public/');
  final _crawlDelayController = TextEditingController();
  final _sitemapController = TextEditingController(
    text: 'https://example.com/sitemap.xml',
  );
  final _hostController = TextEditingController();

  @override
  void dispose() {
    _agentsController.dispose();
    _disallowController.dispose();
    _allowController.dispose();
    _crawlDelayController.dispose();
    _sitemapController.dispose();
    _hostController.dispose();
    super.dispose();
  }

  List<String> _splitLines(String input, {bool splitCommas = false}) => input
      .split(splitCommas ? RegExp(r'[\r\n,]+') : RegExp(r'\r?\n'))
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = generateRobotsTxt(
        userAgents: _splitLines(_agentsController.text, splitCommas: true),
        allow: _splitLines(_allowController.text),
        disallow: _splitLines(_disallowController.text),
        crawlDelay: _crawlDelayController.text,
        sitemap: _sitemapController.text,
        host: _hostController.text,
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Robots.txt Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Build a robots.txt file with user-agent rules, allow/disallow '
            'paths, crawl-delay, sitemap, and host directives.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _agentsController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'User agents',
              helperText: 'One per line or comma-separated; * means all bots.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _disallowController,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Disallow paths',
              hintText: '/admin/\n/private/',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _allowController,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Allow paths',
              hintText: '/public/',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _crawlDelayController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Crawl-delay (seconds)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _hostController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Host',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _sitemapController,
            keyboardType: TextInputType.url,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Sitemap URL',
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
                          'Generated robots.txt',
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
                    minLines: 5,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Invalid robots.txt input'
                  : '${output.trim().split('\n').length} line(s) generated',
            ],
          ),
        ],
      ),
    );
  }
}
