import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class DockerRunOptions {
  const DockerRunOptions({
    this.image = 'nginx:latest',
    this.name = '',
    this.ports = const [],
    this.volumes = const [],
    this.environment = const [],
    this.restartPolicy = 'unless-stopped',
    this.detach = true,
    this.removeOnExit = false,
    this.interactive = false,
    this.privileged = false,
  });

  final String image;
  final String name;
  final List<String> ports;
  final List<String> volumes;
  final List<String> environment;
  final String restartPolicy;
  final bool detach;
  final bool removeOnExit;
  final bool interactive;
  final bool privileged;
}

const dockerRestartPolicies = <String>[
  '',
  'no',
  'always',
  'unless-stopped',
  'on-failure',
];

String _shellQuoteDockerArg(String value) {
  if (RegExp(r'^[A-Za-z0-9_@%+=:,./-]+$').hasMatch(value)) return value;
  return "'${value.replaceAll("'", "'\\''")}'";
}

bool _isValidDockerPort(String port) {
  if (port.isEmpty || RegExp(r'\s').hasMatch(port)) return false;
  var mapping = port;
  if (mapping.contains('/')) {
    final slash = mapping.lastIndexOf('/');
    final protocol = mapping.substring(slash + 1).toLowerCase();
    if (protocol != 'tcp' && protocol != 'udp') return false;
    mapping = mapping.substring(0, slash);
  }
  final lastColon = mapping.lastIndexOf(':');
  if (lastColon <= 0 || lastColon == mapping.length - 1) return false;
  final containerPort = int.tryParse(mapping.substring(lastColon + 1));
  if (containerPort == null || containerPort < 1 || containerPort > 65535) {
    return false;
  }
  final host = mapping.substring(0, lastColon);
  if (host.isEmpty) return false;
  String? hostPort;
  if (host.startsWith('[')) {
    final close = host.indexOf(']');
    if (close < 0) return false;
    final rest = host.substring(close + 1);
    if (rest.isNotEmpty) {
      if (!rest.startsWith(':') || rest.length == 1) return false;
      hostPort = rest.substring(1);
    }
  } else if (host.contains(':')) {
    final index = host.lastIndexOf(':');
    hostPort = host.substring(index + 1);
    if (int.tryParse(host.substring(0, index)) != null) return false;
  } else {
    hostPort = host;
  }
  if (hostPort != null) {
    final parsed = int.tryParse(hostPort);
    if (parsed == null) {
      if (!RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(hostPort)) return false;
    } else if (parsed < 1 || parsed > 65535) {
      return false;
    }
  }
  return true;
}

void validateDockerRunOptions(DockerRunOptions options) {
  final image = options.image.trim();
  if (image.isEmpty || RegExp(r'\s').hasMatch(image)) {
    throw ArgumentError(
      'Image name is required and cannot contain whitespace.',
    );
  }
  final name = options.name.trim();
  if (name.isNotEmpty &&
      !RegExp(r'^[A-Za-z0-9][A-Za-z0-9_.-]*$').hasMatch(name)) {
    throw ArgumentError(
      'Container name may contain letters, digits, dots, underscores, and hyphens.',
    );
  }
  if (!dockerRestartPolicies.contains(options.restartPolicy)) {
    throw ArgumentError('Invalid restart policy "${options.restartPolicy}".');
  }
  for (final rawPort in options.ports) {
    final port = rawPort.trim();
    if (!_isValidDockerPort(port)) {
      throw ArgumentError(
        'Invalid port mapping "$rawPort". Use host:container, e.g. 8080:80.',
      );
    }
  }
  for (final rawVolume in options.volumes) {
    final volume = rawVolume.trim();
    if (volume.isEmpty ||
        !volume.contains(':') ||
        volume.startsWith(':') ||
        volume.endsWith(':')) {
      throw ArgumentError(
        'Invalid volume "$rawVolume". Use host:container or named:container.',
      );
    }
  }
  for (final rawVariable in options.environment) {
    final variable = rawVariable.trim();
    final equals = variable.indexOf('=');
    if (equals <= 0) {
      throw ArgumentError(
        'Invalid environment variable "$rawVariable". Use KEY=VALUE.',
      );
    }
    final key = variable.substring(0, equals);
    if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(key)) {
      throw ArgumentError(
        'Invalid environment variable name "$key". Use letters, digits, and underscores.',
      );
    }
  }
}

/// Builds a copy-ready `docker run` command from the selected options.
String buildDockerRunCommand(DockerRunOptions options) {
  validateDockerRunOptions(options);
  final parts = <String>['docker', 'run'];
  if (options.detach) parts.add('-d');
  if (options.interactive) parts.add('-it');
  if (options.removeOnExit) parts.add('--rm');
  if (options.privileged) parts.add('--privileged');
  final name = options.name.trim();
  if (name.isNotEmpty) {
    parts.add('--name');
    parts.add(_shellQuoteDockerArg(name));
  }
  if (options.restartPolicy.isNotEmpty) {
    parts.add('--restart');
    parts.add(_shellQuoteDockerArg(options.restartPolicy));
  }
  for (final rawPort in options.ports) {
    parts.add('-p');
    parts.add(_shellQuoteDockerArg(rawPort.trim()));
  }
  for (final rawVolume in options.volumes) {
    parts.add('-v');
    parts.add(_shellQuoteDockerArg(rawVolume.trim()));
  }
  for (final rawVariable in options.environment) {
    parts.add('-e');
    parts.add(_shellQuoteDockerArg(rawVariable.trim()));
  }
  parts.add(_shellQuoteDockerArg(options.image.trim()));
  return parts.join(' ');
}

class DockerRunScreen extends StatefulWidget {
  const DockerRunScreen({super.key});

  @override
  State<DockerRunScreen> createState() => _DockerRunScreenState();
}

class _DockerRunScreenState extends State<DockerRunScreen> {
  final _imageController = TextEditingController(text: 'nginx:latest');
  final _nameController = TextEditingController(text: 'web');
  final _portsController = TextEditingController(text: '8080:80');
  final _volumesController = TextEditingController(
    text: './html:/usr/share/nginx/html:ro',
  );
  final _environmentController = TextEditingController(text: 'TZ=UTC');
  String _restartPolicy = 'unless-stopped';
  bool _detach = true;
  bool _removeOnExit = false;
  bool _interactive = false;
  bool _privileged = false;

  @override
  void dispose() {
    _imageController.dispose();
    _nameController.dispose();
    _portsController.dispose();
    _volumesController.dispose();
    _environmentController.dispose();
    super.dispose();
  }

  List<String> _parseLines(String value) => value
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var command = '';
    var error = '';
    try {
      command = buildDockerRunCommand(
        DockerRunOptions(
          image: _imageController.text,
          name: _nameController.text,
          ports: _parseLines(_portsController.text),
          volumes: _parseLines(_volumesController.text),
          environment: _parseLines(_environmentController.text),
          restartPolicy: _restartPolicy,
          detach: _detach,
          removeOnExit: _removeOnExit,
          interactive: _interactive,
          privileged: _privileged,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Docker Run Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Build a copy-ready docker run command with container name, ports, '
            'volumes, environment variables, restart policy, and flags.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _imageController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Image',
              helperText: 'Repository and tag, e.g. nginx:latest.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Container name',
              helperText: 'Optional; leave blank for an auto-generated name.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _portsController,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Ports',
              helperText: 'One port mapping per line, e.g. 8080:80.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _volumesController,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Volumes',
              helperText: 'One volume mount per line, e.g. ./data:/data.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _environmentController,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Environment variables',
              helperText: 'One KEY=VALUE pair per line.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _restartPolicy,
            decoration: const InputDecoration(
              labelText: 'Restart policy',
              border: OutlineInputBorder(),
            ),
            items: dockerRestartPolicies
                .map(
                  (policy) => DropdownMenuItem(
                    value: policy,
                    child: Text(policy.isEmpty ? 'No policy' : policy),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _restartPolicy = value ?? 'unless-stopped'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Detached (-d)'),
            value: _detach,
            onChanged: (value) => setState(() => _detach = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Auto-remove (--rm)'),
            value: _removeOnExit,
            onChanged: (value) => setState(() => _removeOnExit = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Interactive TTY (-it)'),
            value: _interactive,
            onChanged: (value) => setState(() => _interactive = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Privileged (--privileged)'),
            value: _privileged,
            onChanged: (value) => setState(() => _privileged = value),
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
                          'Docker command',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: command),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: command,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 4,
                    maxLines: 10,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _imageController.text.trim().isEmpty
                  ? 'No image'
                  : _imageController.text.trim(),
              _detach ? 'Detached' : 'Foreground',
              _restartPolicy.isEmpty ? 'No restart' : _restartPolicy,
            ],
          ),
        ],
      ),
    );
  }
}
