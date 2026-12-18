import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/shared_widgets.dart';

class UrlParserScreen extends StatefulWidget {
  const UrlParserScreen({super.key});

  @override
  State<UrlParserScreen> createState() => _UrlParserScreenState();
}

class _UrlParserScreenState extends State<UrlParserScreen> {
  final _controller = TextEditingController();
  Uri? _parsed;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _parse(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _parsed = null;
        _error = null;
      });
      return;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null) {
      setState(() {
        _parsed = null;
        _error = 'Could not parse this URL.';
      });
      return;
    }
    if (!uri.hasScheme && uri.host.isEmpty) {
      setState(() {
        _parsed = null;
        _error =
            'Missing scheme or host. Try something like https://example.com';
      });
      return;
    }
    setState(() {
      _parsed = uri;
      _error = null;
    });
  }

  String _safeOrigin(Uri uri) {
    try {
      return uri.origin;
    } catch (_) {
      return '';
    }
  }

  String _safeDecodeQuery(String query) {
    try {
      return Uri.decodeQueryComponent(query);
    } catch (_) {
      return query;
    }
  }

  void _loadSample() {
    const sample =
        'https://user:pass@example.com:8443/path/to/page?q=hello%20world&tag=a&tag=b#section-1';
    _controller.text = sample;
    _parse(sample);
  }

  String _summary(Uri uri) {
    final buffer = StringBuffer();
    buffer.writeln('URL: ${_controller.text.trim()}');
    buffer.writeln('Scheme: ${uri.scheme}');
    if (uri.userInfo.isNotEmpty) buffer.writeln('User info: ${uri.userInfo}');
    buffer.writeln('Host: ${uri.host}');
    if (uri.hasPort) buffer.writeln('Port: ${uri.port}');
    buffer.writeln('Path: ${uri.path}');
    if (uri.query.isNotEmpty) buffer.writeln('Query: ${uri.query}');
    if (uri.fragment.isNotEmpty) buffer.writeln('Fragment: ${uri.fragment}');
    final origin = _safeOrigin(uri);
    if (origin.isNotEmpty) buffer.writeln('Origin: $origin');
    if (uri.queryParametersAll.isNotEmpty) {
      buffer.writeln('Query parameters:');
      uri.queryParametersAll.forEach((key, values) {
        for (final value in values) {
          buffer.writeln('  $key = $value');
        }
      });
    }
    return buffer.toString().trimRight();
  }

  Widget _bit(String label, String value, {String? decoded}) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Copy $label',
                    icon: const Icon(Icons.copy, size: 16),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: value));
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('$label copied!')));
                    },
                  ),
                ],
              ),
              SelectableText(
                value,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontFamily: 'monospace'),
              ),
              if (decoded != null && decoded != value) ...[
                const SizedBox(height: 6),
                Text(
                  'Decoded: $decoded',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uri = _parsed;
    final Map<String, List<String>> queryParams =
        uri?.queryParametersAll ?? const <String, List<String>>{};
    final pathSegments = uri?.pathSegments ?? const <String>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('URL Parser'),
        actions: [
          IconButton(
            tooltip: 'Load sample URL',
            onPressed: _loadSample,
            icon: const Icon(Icons.science_outlined),
          ),
          if (uri != null)
            CopyButton(text: _summary(uri), label: 'Copy parsed'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _controller,
            onChanged: _parse,
            decoration: InputDecoration(
              hintText: 'Paste URL here...',
              prefixIcon: const Icon(Icons.link),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controller.clear();
                        _parse('');
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
          const SizedBox(height: 16),
          if (_error != null)
            Card(
              color: Colors.red.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.red,
                  ),
                ),
              ),
            )
          else if (uri != null) ...[
            _bit('Scheme', uri.scheme),
            _bit('Host', uri.host),
            _bit('Port', uri.hasPort ? uri.port.toString() : ''),
            _bit('User info', uri.userInfo),
            _bit(
              'Path',
              uri.path,
              decoded: pathSegments.isEmpty ? null : pathSegments.join(' / '),
            ),
            _bit(
              'Query',
              uri.query,
              decoded: uri.query.isEmpty ? null : _safeDecodeQuery(uri.query),
            ),
            _bit('Fragment', uri.fragment),
            _bit('Origin', _safeOrigin(uri)),
            if (uri.pathSegments.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Path Segments',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < pathSegments.length; i++)
                _QueryBit(param: '#${i + 1}', value: pathSegments[i]),
              const SizedBox(height: 8),
            ],
            if (queryParams.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Query Parameters',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final entry in queryParams.entries)
                for (final value in entry.value)
                  _QueryBit(param: entry.key, value: value),
            ],
          ] else
            Center(
              child: Text(
                'Enter a URL to parse',
                style: theme.textTheme.bodyMedium,
              ),
            ),
        ],
      ),
    );
  }
}

class _QueryBit extends StatelessWidget {
  const _QueryBit({required this.param, required this.value});

  final String param;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SelectableText(
              param,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          Expanded(
            flex: 2,
            child: SelectableText(
              value,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}
