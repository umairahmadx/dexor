import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const composeRestartPolicies = <String>[
  '',
  'no',
  'always',
  'on-failure',
  'unless-stopped',
];

class DockerComposeOptions {
  const DockerComposeOptions({
    this.serviceName = 'web',
    this.image = 'nginx:latest',
    this.containerName = '',
    this.ports = const [],
    this.volumes = const [],
    this.environment = const [],
    this.restart = 'unless-stopped',
  });

  final String serviceName;
  final String image;
  final String containerName;
  final List<String> ports;
  final List<String> volumes;
  final List<String> environment;
  final String restart;
}

bool _isValidComposePort(String raw) {
  final value = raw.trim();
  if (value.isEmpty || RegExp(r'\s').hasMatch(value)) return false;
  var mapping = value;
  if (mapping.contains('/')) {
    final slash = mapping.lastIndexOf('/');
    final protocol = mapping.substring(slash + 1).toLowerCase();
    if (protocol != 'tcp' && protocol != 'udp') return false;
    mapping = mapping.substring(0, slash);
  }
  final lastColon = mapping.lastIndexOf(':');
  if (lastColon < 0) {
    final port = int.tryParse(mapping);
    return port != null && port >= 1 && port <= 65535;
  }
  final containerPort = int.tryParse(mapping.substring(lastColon + 1));
  if (containerPort == null || containerPort < 1 || containerPort > 65535) {
    return false;
  }
  final hostPart = mapping.substring(0, lastColon);
  if (hostPart.isEmpty) return false;
  if (hostPart.startsWith('[')) {
    final close = hostPart.indexOf(']');
    if (close < 0) return false;
    final rest = hostPart.substring(close + 1);
    if (rest.isEmpty) return true;
    if (!rest.startsWith(':') || rest.length == 1) return false;
    final hostPort = int.tryParse(rest.substring(1));
    return hostPort != null && hostPort >= 1 && hostPort <= 65535;
  }
  final hostLastColon = hostPart.lastIndexOf(':');
  if (hostLastColon >= 0) {
    final address = hostPart.substring(0, hostLastColon);
    final hostPort = int.tryParse(hostPart.substring(hostLastColon + 1));
    if (address.isEmpty || hostPort == null) return false;
    return hostPort >= 1 && hostPort <= 65535;
  }
  final hostPort = int.tryParse(hostPart);
  return hostPort != null && hostPort >= 1 && hostPort <= 65535;
}

String _quoteComposeYaml(String value) {
  final escaped = value.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
  return '"$escaped"';
}

/// Builds a Docker Compose v2 service definition.
String buildDockerCompose(DockerComposeOptions options) {
  final serviceName = options.serviceName.trim();
  if (serviceName.isEmpty ||
      !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(serviceName)) {
    throw ArgumentError(
      'Service name may contain letters, digits, dots, underscores, and hyphens.',
    );
  }
  final image = options.image.trim();
  if (image.isEmpty ||
      RegExp(r'\s').hasMatch(image) ||
      image.contains('\n') ||
      image.contains('\r')) {
    throw ArgumentError('Image is required and cannot contain spaces.');
  }
  final containerName = options.containerName.trim();
  if (containerName.isNotEmpty &&
      !RegExp(r'^[A-Za-z0-9][A-Za-z0-9_.-]*$').hasMatch(containerName)) {
    throw ArgumentError(
      'Container name may contain letters, digits, dots, underscores, and hyphens.',
    );
  }
  if (!composeRestartPolicies.contains(options.restart)) {
    throw ArgumentError('Invalid restart policy "${options.restart}".');
  }
  for (final rawPort in options.ports) {
    if (!_isValidComposePort(rawPort)) {
      throw ArgumentError(
        'Invalid port mapping "$rawPort". Use 8080:80 or 80.',
      );
    }
  }
  for (final rawVolume in options.volumes) {
    final volume = rawVolume.trim();
    if (volume.isEmpty ||
        volume.contains('\n') ||
        volume.contains('\r') ||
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
    if (variable.isEmpty) continue;
    if (variable.contains('\n') || variable.contains('\r')) {
      throw ArgumentError('Environment variables must be single lines.');
    }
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
  final lines = <String>['services:', '  $serviceName:', '    image: $image'];
  if (containerName.isNotEmpty) {
    lines.add('    container_name: $containerName');
  }
  if (options.restart.isNotEmpty) {
    lines.add('    restart: ${options.restart}');
  }
  if (options.ports.isNotEmpty) {
    lines.add('    ports:');
    for (final rawPort in options.ports) {
      lines.add('      - ${_quoteComposeYaml(rawPort.trim())}');
    }
  }
  if (options.volumes.isNotEmpty) {
    lines.add('    volumes:');
    for (final rawVolume in options.volumes) {
      lines.add('      - ${_quoteComposeYaml(rawVolume.trim())}');
    }
  }
  final environment = options.environment
      .map((variable) => variable.trim())
      .where((variable) => variable.isNotEmpty)
      .toList(growable: false);
  if (environment.isNotEmpty) {
    lines.add('    environment:');
    for (final variable in environment) {
      lines.add('      - ${_quoteComposeYaml(variable)}');
    }
  }
  return lines.join('\n');
}

class DockerComposeScreen extends StatefulWidget {
  const DockerComposeScreen({super.key});

  @override
  State<DockerComposeScreen> createState() => _DockerComposeScreenState();
}

class _DockerComposeScreenState extends State<DockerComposeScreen> {
  final _serviceController = TextEditingController(text: 'web');
  final _imageController = TextEditingController(text: 'nginx:latest');
  final _containerController = TextEditingController();
  final _portsController = TextEditingController(text: '8080:80');
  final _volumesController = TextEditingController(
    text: './html:/usr/share/nginx/html:ro',
  );
  final _environmentController = TextEditingController(text: 'TZ=UTC');
  String _restart = 'unless-stopped';

  @override
  void dispose() {
    _serviceController.dispose();
    _imageController.dispose();
    _containerController.dispose();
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
    final ports = _parseLines(_portsController.text);
    var yaml = '';
    var error = '';
    try {
      yaml = buildDockerCompose(
        DockerComposeOptions(
          serviceName: _serviceController.text,
          image: _imageController.text,
          containerName: _containerController.text,
          ports: ports,
          volumes: _parseLines(_volumesController.text),
          environment: _parseLines(_environmentController.text),
          restart: _restart,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = yaml.isEmpty ? 0 : yaml.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Docker Compose Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a Docker Compose v2 service definition with image, '
            'container name, ports, volumes, environment variables, and restart policy.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _serviceController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Service name',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _imageController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Image',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _containerController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Container name',
              helperText: 'Optional.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _restart,
            decoration: const InputDecoration(
              labelText: 'Restart policy',
              border: OutlineInputBorder(),
            ),
            items: composeRestartPolicies
                .map(
                  (policy) => DropdownMenuItem(
                    value: policy,
                    child: Text(policy.isEmpty ? 'None' : policy),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _restart = value ?? 'unless-stopped'),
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
              hintText: '8080:80',
              helperText: 'One mapping per line.',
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
              hintText: './html:/usr/share/nginx/html:ro',
              helperText: 'One host:container mapping per line.',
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
              hintText: 'TZ=UTC',
              helperText: 'KEY=VALUE per line.',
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
                          'Docker Compose file',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: yaml),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: yaml,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 10,
                    maxLines: 22,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              'Service ${_serviceController.text.trim()}',
              '${ports.length} port(s)',
              'Restart ${_restart.isEmpty ? 'none' : _restart}',
              '$lineCount line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
