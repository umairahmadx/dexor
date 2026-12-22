import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class CorsOptions {
  const CorsOptions({
    this.allowOrigin = 'https://example.com',
    this.allowMethods = const ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    this.allowHeaders = const ['Content-Type', 'Authorization'],
    this.exposeHeaders = const [],
    this.allowCredentials = true,
    this.maxAgeSeconds = 86400,
    this.varyOrigin = true,
  });

  final String allowOrigin;
  final List<String> allowMethods;
  final List<String> allowHeaders;
  final List<String> exposeHeaders;
  final bool allowCredentials;
  final int maxAgeSeconds;
  final bool varyOrigin;
}

const corsHttpMethods = <String>[
  'GET',
  'POST',
  'PUT',
  'PATCH',
  'DELETE',
  'HEAD',
  'OPTIONS',
];

List<String> parseCorsHeaderList(String input) => input
    .split(RegExp(r'[,\n]'))
    .map((value) => value.trim())
    .where((value) => value.isNotEmpty)
    .toList(growable: false);

List<String> _normalizeCorsMethods(List<String> methods) {
  if (methods.isEmpty) {
    throw ArgumentError('Select at least one allowed method.');
  }
  final seen = <String>{};
  final normalized = <String>[];
  for (final rawMethod in methods) {
    final method = rawMethod.trim().toUpperCase();
    if (!corsHttpMethods.contains(method)) {
      throw ArgumentError('Invalid CORS method "$rawMethod".');
    }
    if (seen.add(method)) normalized.add(method);
  }
  return normalized;
}

List<String> _normalizeCorsHeaders(List<String> headers) {
  final seen = <String>{};
  final normalized = <String>[];
  for (final rawHeader in headers) {
    final header = rawHeader.trim();
    if (header.isEmpty || RegExp(r'[\s,;:]').hasMatch(header)) {
      throw ArgumentError('Invalid header name "$rawHeader".');
    }
    if (seen.add(header)) normalized.add(header);
  }
  return normalized;
}

void validateCorsOptions(CorsOptions options) {
  final origin = options.allowOrigin.trim();
  if (origin.isEmpty || RegExp(r'\s').hasMatch(origin)) {
    throw ArgumentError('Allowed origin must be a single origin or *.');
  }
  if (options.allowCredentials && origin == '*') {
    throw ArgumentError(
      'Credentials cannot be enabled with a wildcard origin.',
    );
  }
  _normalizeCorsMethods(options.allowMethods);
  _normalizeCorsHeaders(options.allowHeaders);
  _normalizeCorsHeaders(options.exposeHeaders);
  if (options.maxAgeSeconds < 0 || options.maxAgeSeconds > 31536000) {
    throw ArgumentError('Max age must be between 0 and 31536000 seconds.');
  }
}

List<String> buildCorsHeaderLines(CorsOptions options) {
  validateCorsOptions(options);
  final origin = options.allowOrigin.trim();
  final methods = _normalizeCorsMethods(options.allowMethods);
  final allowedHeaders = _normalizeCorsHeaders(options.allowHeaders);
  final exposedHeaders = _normalizeCorsHeaders(options.exposeHeaders);
  final lines = <String>['Access-Control-Allow-Origin: $origin'];
  lines.add('Access-Control-Allow-Methods: ${methods.join(', ')}');
  if (allowedHeaders.isNotEmpty) {
    lines.add('Access-Control-Allow-Headers: ${allowedHeaders.join(', ')}');
  }
  if (options.allowCredentials) {
    lines.add('Access-Control-Allow-Credentials: true');
  }
  if (exposedHeaders.isNotEmpty) {
    lines.add('Access-Control-Expose-Headers: ${exposedHeaders.join(', ')}');
  }
  if (options.maxAgeSeconds > 0) {
    lines.add('Access-Control-Max-Age: ${options.maxAgeSeconds}');
  }
  if (options.varyOrigin && origin != '*') {
    lines.add('Vary: Origin');
  }
  return lines;
}

String buildCorsHeaders(CorsOptions options) =>
    buildCorsHeaderLines(options).join('\n');

class CorsHeaderGeneratorScreen extends StatefulWidget {
  const CorsHeaderGeneratorScreen({super.key});

  @override
  State<CorsHeaderGeneratorScreen> createState() =>
      _CorsHeaderGeneratorScreenState();
}

class _CorsHeaderGeneratorScreenState extends State<CorsHeaderGeneratorScreen> {
  final _originController = TextEditingController(text: 'https://example.com');
  final _allowedHeadersController = TextEditingController(
    text: 'Content-Type, Authorization',
  );
  final _exposedHeadersController = TextEditingController();
  final _maxAgeController = TextEditingController(text: '86400');
  final Set<String> _methods = {'GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'};
  bool _allowCredentials = true;
  bool _varyOrigin = true;

  @override
  void dispose() {
    _originController.dispose();
    _allowedHeadersController.dispose();
    _exposedHeadersController.dispose();
    _maxAgeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxAge = int.tryParse(_maxAgeController.text.trim());
    var headers = '';
    var error = '';
    if (maxAge == null) {
      error = 'Enter a whole-number max age in seconds.';
    } else {
      try {
        headers = buildCorsHeaders(
          CorsOptions(
            allowOrigin: _originController.text,
            allowMethods: [
              for (final method in corsHttpMethods)
                if (_methods.contains(method)) method,
            ],
            allowHeaders: parseCorsHeaderList(_allowedHeadersController.text),
            exposeHeaders: parseCorsHeaderList(_exposedHeadersController.text),
            allowCredentials: _allowCredentials,
            maxAgeSeconds: maxAge,
            varyOrigin: _varyOrigin,
          ),
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final headerCount = headers.isEmpty ? 0 : headers.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('CORS Header Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Access-Control response headers for cross-origin API '
            'requests, including methods, headers, credentials, and max age.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _originController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Allowed origin',
              helperText: 'A single origin such as https://example.com or *.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _allowedHeadersController,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Allowed headers',
              helperText: 'Comma- or newline-separated request headers.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _exposedHeadersController,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Exposed headers',
              helperText: 'Optional response headers browsers may read.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _maxAgeController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Max age (seconds)',
              helperText: '0–31536000; 0 omits the header.',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow credentials'),
            subtitle: const Text('Cannot be combined with a wildcard origin.'),
            value: _allowCredentials,
            onChanged: (value) => setState(() => _allowCredentials = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include Vary: Origin'),
            value: _varyOrigin,
            onChanged: (value) => setState(() => _varyOrigin = value),
          ),
          const SizedBox(height: 8),
          Text('Allowed methods', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final method in corsHttpMethods)
                FilterChip(
                  label: Text(method),
                  selected: _methods.contains(method),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _methods.add(method);
                      } else {
                        _methods.remove(method);
                      }
                    });
                  },
                ),
            ],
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
                          'CORS headers',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: headers),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: headers,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 6,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '$headerCount header(s)',
              _allowOriginLabel(_originController.text),
            ],
          ),
        ],
      ),
    );
  }

  String _allowOriginLabel(String origin) {
    final trimmed = origin.trim();
    return trimmed.isEmpty ? 'No origin' : trimmed;
  }
}
