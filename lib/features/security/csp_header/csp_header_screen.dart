import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Builds a Content-Security-Policy header value from directive values.
String buildContentSecurityPolicy(
  Map<String, String> directives, {
  bool upgradeInsecureRequests = false,
}) {
  final namePattern = RegExp(r'^[a-z][a-z0-9-]*$');
  final parts = <String>[];
  directives.forEach((name, value) {
    final directive = name.trim().toLowerCase();
    if (!namePattern.hasMatch(directive)) {
      throw ArgumentError('Invalid CSP directive name: "$name".');
    }
    final cleaned = value.trim();
    if (cleaned.contains('\n') || cleaned.contains('\r')) {
      throw ArgumentError('CSP directive values must not contain line breaks.');
    }
    if (cleaned.isEmpty) return;
    parts.add('$directive $cleaned');
  });
  if (upgradeInsecureRequests) parts.add('upgrade-insecure-requests');
  return parts.join('; ');
}

/// Wraps a Content-Security-Policy value in an HTML meta tag.
String buildCspMetaTag(String policy) {
  final cleaned = policy.trim();
  if (cleaned.isEmpty) return '';
  return '<meta http-equiv="Content-Security-Policy" '
      'content="${cleaned.replaceAll('"', '&quot;')}">';
}

class CspHeaderScreen extends StatefulWidget {
  const CspHeaderScreen({super.key});

  @override
  State<CspHeaderScreen> createState() => _CspHeaderScreenState();
}

class _CspHeaderScreenState extends State<CspHeaderScreen> {
  final _controllers = <String, TextEditingController>{
    'default-src': TextEditingController(text: "'self'"),
    'script-src': TextEditingController(text: "'self'"),
    'style-src': TextEditingController(text: "'self' 'unsafe-inline'"),
    'img-src': TextEditingController(text: "'self' data:"),
    'font-src': TextEditingController(text: "'self'"),
    'connect-src': TextEditingController(text: "'self'"),
    'object-src': TextEditingController(text: "'none'"),
    'frame-ancestors': TextEditingController(text: "'none'"),
    'base-uri': TextEditingController(text: "'self'"),
    'form-action': TextEditingController(text: "'self'"),
  };
  bool _upgradeInsecureRequests = true;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var policy = '';
    var error = '';
    try {
      policy = buildContentSecurityPolicy({
        for (final entry in _controllers.entries) entry.key: entry.value.text,
      }, upgradeInsecureRequests: _upgradeInsecureRequests);
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final headerLine = policy.isEmpty ? '' : 'Content-Security-Policy: $policy';
    final metaTag = error.isEmpty ? buildCspMetaTag(policy) : '';
    return Scaffold(
      appBar: AppBar(title: const Text('CSP Header Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Build a Content-Security-Policy header and matching meta tag from '
            'directive values, with optional upgrade-insecure-requests.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          for (final entry in _controllers.entries) ...[
            TextField(
              controller: entry.value,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: entry.key,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Upgrade insecure requests'),
            subtitle: const Text('Adds upgrade-insecure-requests'),
            value: _upgradeInsecureRequests,
            onChanged: (value) =>
                setState(() => _upgradeInsecureRequests = value),
          ),
          if (error.isNotEmpty) ...[
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 12),
          ],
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
                          'Content-Security-Policy',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: headerLine, label: 'Header'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: headerLine,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 3,
                    maxLines: 8,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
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
                          'Meta tag',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: metaTag, label: 'Meta'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: metaTag,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 2,
                    maxLines: 5,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${policy.isEmpty ? 0 : policy.split('; ').length} directives',
              '${policy.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
