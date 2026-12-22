import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const htaccessRedirectStatusCodes = <int>[301, 302, 303, 307, 308];

class HtaccessRedirect {
  const HtaccessRedirect({
    required this.source,
    required this.target,
    this.statusCode = 301,
  });

  final String source;
  final String target;
  final int statusCode;
}

class HtaccessOptions {
  const HtaccessOptions({
    this.forceHttps = true,
    this.hostMode = 'none',
    this.redirects = const [],
  });

  final bool forceHttps;

  /// One of `none`, `www`, or `non-www`.
  final String hostMode;
  final List<HtaccessRedirect> redirects;
}

String _validatedRedirect(HtaccessRedirect redirect) {
  final source = redirect.source.trim();
  if (source.isEmpty ||
      !source.startsWith('/') ||
      RegExp(r'\s').hasMatch(source)) {
    throw ArgumentError(
      'Redirect source must start with "/" and contain no whitespace.',
    );
  }
  final target = redirect.target.trim();
  if (target.isEmpty ||
      RegExp(r'\s').hasMatch(target) ||
      !(target.startsWith('http://') ||
          target.startsWith('https://') ||
          target.startsWith('/'))) {
    throw ArgumentError(
      'Redirect target must be an absolute path or http(s) URL.',
    );
  }
  if (!htaccessRedirectStatusCodes.contains(redirect.statusCode)) {
    throw ArgumentError(
      'Redirect status code must be one of: '
      '${htaccessRedirectStatusCodes.join(', ')}.',
    );
  }
  return 'Redirect ${redirect.statusCode} $source $target';
}

/// Builds Apache .htaccess redirect and canonical-host rewrite rules.
String buildHtaccessRedirects(HtaccessOptions options) {
  if (!const {'none', 'www', 'non-www'}.contains(options.hostMode)) {
    throw ArgumentError("Host mode must be 'none', 'www', or 'non-www'.");
  }
  final blocks = <String>[];
  if (options.forceHttps) {
    blocks.add(
      'RewriteCond %{HTTPS} off\n'
      'RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]',
    );
  }
  if (options.hostMode == 'www') {
    blocks.add(
      r'RewriteCond %{HTTP_HOST} !^www\. [NC]'
      '\n'
      r'RewriteRule ^ https://www.%{HTTP_HOST}%{REQUEST_URI} [L,R=301]',
    );
  } else if (options.hostMode == 'non-www') {
    blocks.add(
      r'RewriteCond %{HTTP_HOST} ^www\.(.+)$ [NC]'
      '\n'
      'RewriteRule ^ https://%1%{REQUEST_URI} [L,R=301]',
    );
  }
  if (blocks.isNotEmpty) {
    blocks[0] = 'RewriteEngine On\n${blocks[0]}';
  }
  if (options.redirects.isNotEmpty) {
    final redirectLines = <String>[];
    for (final redirect in options.redirects) {
      redirectLines.add(_validatedRedirect(redirect));
    }
    blocks.add(redirectLines.join('\n'));
  }
  return blocks.join('\n\n');
}

class HtaccessRedirectScreen extends StatefulWidget {
  const HtaccessRedirectScreen({super.key});

  @override
  State<HtaccessRedirectScreen> createState() => _HtaccessRedirectScreenState();
}

class _HtaccessRedirectScreenState extends State<HtaccessRedirectScreen> {
  final _sourceController = TextEditingController();
  final _targetController = TextEditingController();
  bool _forceHttps = true;
  String _hostMode = 'none';
  String _statusCode = '301';
  final _redirects = <HtaccessRedirect>[];
  String _error = '';

  @override
  void dispose() {
    _sourceController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  void _addRedirect() {
    final code = int.tryParse(_statusCode) ?? 301;
    final redirect = HtaccessRedirect(
      source: _sourceController.text,
      target: _targetController.text,
      statusCode: code,
    );
    try {
      _validatedRedirect(redirect);
      setState(() {
        _redirects.add(redirect);
        _sourceController.clear();
        _targetController.clear();
        _statusCode = '301';
        _error = '';
      });
    } on ArgumentError catch (exception) {
      setState(() => _error = '${exception.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = _error;
    try {
      output = buildHtaccessRedirects(
        HtaccessOptions(
          forceHttps: _forceHttps,
          hostMode: _hostMode,
          redirects: _redirects,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('.htaccess Redirect Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Apache mod_rewrite HTTPS and canonical-host redirects plus '
            'custom Redirect directives for .htaccess files.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Force HTTPS'),
            subtitle: const Text('Redirect HTTP requests to HTTPS.'),
            value: _forceHttps,
            onChanged: (value) => setState(() => _forceHttps = value),
          ),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _hostMode,
            decoration: const InputDecoration(
              labelText: 'Host canonicalization',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'none', child: Text('None')),
              DropdownMenuItem(value: 'www', child: Text('Force www')),
              DropdownMenuItem(value: 'non-www', child: Text('Remove www')),
            ],
            onChanged: (value) => setState(() => _hostMode = value ?? 'none'),
          ),
          const SizedBox(height: 16),
          Text('Custom redirects', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          TextField(
            controller: _sourceController,
            onChanged: (_) => setState(() => _error = ''),
            decoration: const InputDecoration(
              labelText: 'Source path',
              helperText: 'e.g. /old-page',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _targetController,
            onChanged: (_) => setState(() => _error = ''),
            decoration: const InputDecoration(
              labelText: 'Target URL',
              helperText: 'e.g. https://example.com/new-page or /new-page',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _statusCode,
            decoration: const InputDecoration(
              labelText: 'Status code',
              border: OutlineInputBorder(),
            ),
            items: htaccessRedirectStatusCodes
                .map(
                  (code) =>
                      DropdownMenuItem(value: '$code', child: Text('$code')),
                )
                .toList(),
            onChanged: (value) => setState(() => _statusCode = value ?? '301'),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _addRedirect,
              icon: const Icon(Icons.add),
              label: const Text('Add redirect'),
            ),
          ),
          if (_redirects.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (var index = 0; index < _redirects.length; index++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  '${_redirects[index].statusCode} ${_redirects[index].source} '
                  '→ ${_redirects[index].target}',
                ),
                trailing: IconButton(
                  tooltip: 'Remove redirect',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(() {
                    _redirects.removeAt(index);
                    _error = '';
                  }),
                ),
              ),
          ],
          if (error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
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
                          '.htaccess rules',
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
                    maxLines: 14,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${_redirects.length} custom redirect(s)',
              _forceHttps ? 'HTTPS enforced' : 'HTTPS optional',
            ],
          ),
        ],
      ),
    );
  }
}
