import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class NginxProxyOptions {
  const NginxProxyOptions({
    this.serverName = 'example.com',
    this.listenPort = 80,
    this.upstreamHost = '127.0.0.1',
    this.upstreamPort = 3000,
    this.clientMaxBodyMb = 10,
    this.enableWebSocket = true,
    this.forceHttps = false,
  });

  final String serverName;
  final int listenPort;
  final String upstreamHost;
  final int upstreamPort;
  final int clientMaxBodyMb;
  final bool enableWebSocket;
  final bool forceHttps;
}

void validateNginxProxyOptions(NginxProxyOptions options) {
  final serverName = options.serverName.trim();
  if (serverName.isEmpty ||
      !RegExp(r'^[A-Za-z0-9.*_-]+$').hasMatch(serverName)) {
    throw ArgumentError(
      'Server name must be a domain or wildcard such as example.com or *.example.com.',
    );
  }
  if (options.listenPort < 1 || options.listenPort > 65535) {
    throw ArgumentError('Listen port must be between 1 and 65535.');
  }
  final upstreamHost = options.upstreamHost.trim();
  if (upstreamHost.isEmpty ||
      !RegExp(r'^[A-Za-z0-9._:\[\]-]+$').hasMatch(upstreamHost)) {
    throw ArgumentError('Upstream host must be a hostname or IP address.');
  }
  if (options.upstreamPort < 1 || options.upstreamPort > 65535) {
    throw ArgumentError('Upstream port must be between 1 and 65535.');
  }
  if (options.clientMaxBodyMb < 0 || options.clientMaxBodyMb > 1024) {
    throw ArgumentError('Max body size must be between 0 and 1024 MB.');
  }
}

List<String> _nginxLocationLines(NginxProxyOptions options) {
  final host = options.upstreamHost.trim();
  return [
    '    location / {',
    '        proxy_pass http://$host:${options.upstreamPort};',
    '        proxy_http_version 1.1;',
    r'        proxy_set_header Host $host;',
    r'        proxy_set_header X-Real-IP $remote_addr;',
    r'        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;',
    r'        proxy_set_header X-Forwarded-Proto $scheme;',
    if (options.enableWebSocket) ...[
      r'        proxy_set_header Upgrade $http_upgrade;',
      r'        proxy_set_header Connection "upgrade";',
    ],
    '    }',
  ];
}

/// Builds an nginx reverse-proxy server block (and optional HTTPS redirect).
String buildNginxConfig(NginxProxyOptions options) {
  validateNginxProxyOptions(options);
  final serverName = options.serverName.trim();
  final lines = <String>[];
  if (options.forceHttps) {
    lines.addAll([
      'server {',
      '    listen 80;',
      '    server_name $serverName;',
      '',
      r'    return 301 https://$host$request_uri;',
      '}',
      '',
      'server {',
      '    listen 443 ssl;',
      '    http2 on;',
      '    server_name $serverName;',
      '',
      '    # ssl_certificate     /etc/ssl/certs/$serverName.crt;',
      '    # ssl_certificate_key /etc/ssl/private/$serverName.key;',
    ]);
  } else {
    lines.addAll([
      'server {',
      '    listen ${options.listenPort};',
      '    server_name $serverName;',
    ]);
  }
  if (options.clientMaxBodyMb > 0) {
    lines.add('');
    lines.add('    client_max_body_size ${options.clientMaxBodyMb}m;');
  }
  lines.add('');
  lines.addAll(_nginxLocationLines(options));
  lines.add('}');
  return lines.join('\n');
}

class NginxConfigScreen extends StatefulWidget {
  const NginxConfigScreen({super.key});

  @override
  State<NginxConfigScreen> createState() => _NginxConfigScreenState();
}

class _NginxConfigScreenState extends State<NginxConfigScreen> {
  final _serverNameController = TextEditingController(text: 'example.com');
  final _listenPortController = TextEditingController(text: '80');
  final _upstreamHostController = TextEditingController(text: '127.0.0.1');
  final _upstreamPortController = TextEditingController(text: '3000');
  final _bodySizeController = TextEditingController(text: '10');
  bool _enableWebSocket = true;
  bool _forceHttps = false;

  @override
  void dispose() {
    _serverNameController.dispose();
    _listenPortController.dispose();
    _upstreamHostController.dispose();
    _upstreamPortController.dispose();
    _bodySizeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listenPort = int.tryParse(_listenPortController.text.trim());
    final upstreamPort = int.tryParse(_upstreamPortController.text.trim());
    final bodySize = int.tryParse(_bodySizeController.text.trim());
    var config = '';
    var error = '';
    if (listenPort == null || upstreamPort == null || bodySize == null) {
      error = 'Enter whole numbers for ports and max body size.';
    } else {
      try {
        config = buildNginxConfig(
          NginxProxyOptions(
            serverName: _serverNameController.text,
            listenPort: listenPort,
            upstreamHost: _upstreamHostController.text,
            upstreamPort: upstreamPort,
            clientMaxBodyMb: bodySize,
            enableWebSocket: _enableWebSocket,
            forceHttps: _forceHttps,
          ),
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Nginx Config Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate an nginx reverse-proxy server block with optional '
            'WebSocket headers and an HTTP-to-HTTPS redirect.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _serverNameController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Server name',
              helperText: 'Domain or wildcard, e.g. example.com.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _listenPortController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Listen port',
              helperText: 'Used for HTTP unless HTTPS redirect is enabled.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _upstreamHostController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Upstream host',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _upstreamPortController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Upstream port',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bodySizeController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Max body size (MB)',
              helperText: '0 omits client_max_body_size.',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('WebSocket proxy headers'),
            subtitle: const Text('Adds Upgrade and Connection headers.'),
            value: _enableWebSocket,
            onChanged: (value) => setState(() => _enableWebSocket = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Force HTTPS redirect'),
            subtitle: const Text(
              'Adds a port 80 redirect and a port 443 SSL server block.',
            ),
            value: _forceHttps,
            onChanged: (value) => setState(() => _forceHttps = value),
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
                          'Nginx config',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: config),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: config,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 10,
                    maxLines: 24,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _serverNameController.text.trim().isEmpty
                  ? 'No server name'
                  : _serverNameController.text.trim(),
              _forceHttps ? 'HTTPS redirect' : 'HTTP :${listenPort ?? 0}',
              _enableWebSocket ? 'WebSocket' : 'No WebSocket',
            ],
          ),
        ],
      ),
    );
  }
}
