import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class KubernetesManifestOptions {
  const KubernetesManifestOptions({
    this.name = 'web',
    this.image = 'nginx:1.27',
    this.namespace = '',
    this.replicas = 2,
    this.containerPort = 8080,
    this.servicePort = 80,
    this.includeService = true,
    this.env = 'APP_ENV=production\nLOG_LEVEL=info',
  });

  final String name;
  final String image;
  final String namespace;
  final int replicas;
  final int containerPort;
  final int servicePort;
  final bool includeService;
  final String env;
}

String _yamlQuoteKubernetes(String value) {
  final escaped = value.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
  return '"$escaped"';
}

void _validateKubernetesName(String value, String label) {
  if (value.isEmpty) {
    throw ArgumentError('$label is required.');
  }
  if (value.length > 63 ||
      !RegExp(r'^[a-z0-9]([-a-z0-9]*[a-z0-9])?$').hasMatch(value)) {
    throw ArgumentError(
      '$label must be a lowercase DNS label (letters, digits, hyphens) up to 63 characters.',
    );
  }
}

/// Generates Kubernetes Deployment and optional ClusterIP Service YAML.
String buildKubernetesManifest(KubernetesManifestOptions options) {
  final name = options.name.trim();
  _validateKubernetesName(name, 'Name');
  final image = options.image.trim();
  if (image.isEmpty) {
    throw ArgumentError('Container image is required.');
  }
  if (RegExp(r'\s').hasMatch(image) || image.contains('\n')) {
    throw ArgumentError(
      'Container image must be a single token without spaces.',
    );
  }
  final namespace = options.namespace.trim();
  if (namespace.isNotEmpty) {
    _validateKubernetesName(namespace, 'Namespace');
  }
  if (options.replicas < 0 || options.replicas > 1000) {
    throw ArgumentError('Replicas must be between 0 and 1000.');
  }
  if (options.containerPort < 1 || options.containerPort > 65535) {
    throw ArgumentError('Container port must be between 1 and 65535.');
  }
  if (options.servicePort < 1 || options.servicePort > 65535) {
    throw ArgumentError('Service port must be between 1 and 65535.');
  }
  final envEntries = <MapEntry<String, String>>[];
  for (final rawLine in options.env.replaceAll('\r\n', '\n').split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final separator = line.indexOf('=');
    if (separator <= 0) {
      throw ArgumentError('Env line "$line" must use KEY=value.');
    }
    final key = line.substring(0, separator).trim();
    final value = line.substring(separator + 1).trim();
    if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(key)) {
      throw ArgumentError('Invalid environment variable name "$key".');
    }
    envEntries.add(MapEntry(key, value));
  }
  final lines = <String>[
    'apiVersion: apps/v1',
    'kind: Deployment',
    'metadata:',
    '  name: $name',
    if (namespace.isNotEmpty) '  namespace: $namespace',
    'spec:',
    '  replicas: ${options.replicas}',
    '  selector:',
    '    matchLabels:',
    '      app: $name',
    '  template:',
    '    metadata:',
    '      labels:',
    '        app: $name',
    '    spec:',
    '      containers:',
    '        - name: $name',
    '          image: $image',
    '          ports:',
    '            - containerPort: ${options.containerPort}',
    if (envEntries.isNotEmpty) ...[
      '          env:',
      for (final entry in envEntries) ...[
        '            - name: ${entry.key}',
        '              value: ${_yamlQuoteKubernetes(entry.value)}',
      ],
    ],
  ];
  if (options.includeService) {
    lines.addAll([
      '---',
      'apiVersion: v1',
      'kind: Service',
      'metadata:',
      '  name: $name',
      if (namespace.isNotEmpty) '  namespace: $namespace',
      'spec:',
      '  selector:',
      '    app: $name',
      '  ports:',
      '    - port: ${options.servicePort}',
      '      targetPort: ${options.containerPort}',
      '      protocol: TCP',
      '  type: ClusterIP',
    ]);
  }
  return '${lines.join('\n')}\n';
}

class KubernetesManifestScreen extends StatefulWidget {
  const KubernetesManifestScreen({super.key});

  @override
  State<KubernetesManifestScreen> createState() =>
      _KubernetesManifestScreenState();
}

class _KubernetesManifestScreenState extends State<KubernetesManifestScreen> {
  final _nameController = TextEditingController(text: 'web');
  final _imageController = TextEditingController(text: 'nginx:1.27');
  final _namespaceController = TextEditingController();
  final _replicasController = TextEditingController(text: '2');
  final _containerPortController = TextEditingController(text: '8080');
  final _servicePortController = TextEditingController(text: '80');
  final _envController = TextEditingController(
    text: 'APP_ENV=production\nLOG_LEVEL=info',
  );
  bool _includeService = true;

  @override
  void dispose() {
    _nameController.dispose();
    _imageController.dispose();
    _namespaceController.dispose();
    _replicasController.dispose();
    _containerPortController.dispose();
    _servicePortController.dispose();
    _envController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var manifest = '';
    var error = '';
    try {
      final replicas = int.tryParse(_replicasController.text.trim());
      final containerPort = int.tryParse(_containerPortController.text.trim());
      final servicePort = int.tryParse(_servicePortController.text.trim());
      if (replicas == null) {
        throw const FormatException('Replicas must be a whole number.');
      }
      if (containerPort == null) {
        throw const FormatException('Container port must be a whole number.');
      }
      if (servicePort == null) {
        throw const FormatException('Service port must be a whole number.');
      }
      manifest = buildKubernetesManifest(
        KubernetesManifestOptions(
          name: _nameController.text,
          image: _imageController.text,
          namespace: _namespaceController.text,
          replicas: replicas,
          containerPort: containerPort,
          servicePort: servicePort,
          includeService: _includeService,
          env: _envController.text,
        ),
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = manifest.isEmpty ? 0 : manifest.trim().split('\n').length;
    final name = _nameController.text.trim().isEmpty
        ? 'manifest'
        : _nameController.text.trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Kubernetes Manifest Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a Kubernetes Deployment with an optional ClusterIP '
            'Service, ports, replica count, namespace, and environment variables.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    helperText: 'DNS label for app and resources.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _namespaceController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Namespace',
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
            controller: _imageController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Image',
              hintText: 'nginx:1.27',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _replicasController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Replicas',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _containerPortController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Container port',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _servicePortController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Service port',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include ClusterIP Service'),
            subtitle: const Text(
              'Adds a second YAML document for the service.',
            ),
            value: _includeService,
            onChanged: (value) => setState(() => _includeService = value),
          ),
          TextField(
            controller: _envController,
            minLines: 3,
            maxLines: 7,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Environment variables',
              hintText: 'KEY=value',
              helperText: 'One KEY=value pair per line.',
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
                          'Manifest',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text('$name.yaml', style: theme.textTheme.bodySmall),
                      const SizedBox(width: 8),
                      CopyButton(text: manifest),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: manifest,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 12,
                    maxLines: 28,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _includeService ? 'Deployment + Service' : 'Deployment',
              '$lineCount line(s)',
              '$name.yaml',
            ],
          ),
        ],
      ),
    );
  }
}
