import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class KubernetesSecretOptions {
  const KubernetesSecretOptions({
    this.name = 'my-secret',
    this.namespace = '',
    this.type = 'Opaque',
    this.data = 'API_KEY=change-me\nDB_PASSWORD=secret',
  });

  final String name;
  final String namespace;
  final String type;
  final String data;
}

String _validateDnsName(String value, String label) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) {
    throw FormatException('$label is required.');
  }
  if (trimmed.length > 253 ||
      trimmed.contains('..') ||
      !RegExp(r'^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$').hasMatch(trimmed)) {
    throw FormatException(
      '$label must be a lowercase DNS-1123 name using letters, digits, dots, or hyphens.',
    );
  }
  return trimmed;
}

Map<String, String> _parseSecretData(String input) {
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final data = <String, String>{};
  final lines = normalized.split('\n');
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index].trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final separator = line.indexOf('=');
    if (separator <= 0) {
      throw FormatException(
        'Data line ${index + 1} must use KEY=value format.',
      );
    }
    final key = line.substring(0, separator).trim();
    if (!RegExp(r'^[-._a-zA-Z0-9]+$').hasMatch(key)) {
      throw FormatException(
        'Secret key "$key" may contain letters, digits, -, _, and . only.',
      );
    }
    if (data.containsKey(key)) {
      throw FormatException('Duplicate secret key "$key".');
    }
    data[key] = line.substring(separator + 1);
  }
  if (data.isEmpty) {
    throw ArgumentError('Add at least one KEY=value data entry.');
  }
  return data;
}

String _yamlKey(String key) {
  if (RegExp(r'^[A-Za-z_][A-Za-z0-9._-]*$').hasMatch(key)) return key;
  return '"$key"';
}

/// Builds a Kubernetes v1 Secret manifest with base64-encoded data values.
String buildKubernetesSecret(KubernetesSecretOptions options) {
  if (options.data.length > 100000) {
    throw ArgumentError('Secret data must be at most 100000 characters.');
  }
  final name = _validateDnsName(options.name, 'Secret name');
  final namespace = options.namespace.trim().isEmpty
      ? ''
      : _validateDnsName(options.namespace, 'Namespace');
  final type = options.type.trim();
  if (type.contains('\n') || type.contains('\r')) {
    throw const FormatException('Secret type must be a single line.');
  }
  final data = _parseSecretData(options.data);
  final lines = <String>[
    'apiVersion: v1',
    'kind: Secret',
    'metadata:',
    '  name: $name',
  ];
  if (namespace.isNotEmpty) lines.add('  namespace: $namespace');
  if (type.isNotEmpty) lines.add('type: $type');
  lines.add('data:');
  for (final entry in data.entries) {
    final encoded = base64.encode(utf8.encode(entry.value));
    lines.add('  ${_yamlKey(entry.key)}: "$encoded"');
  }
  return '${lines.join('\n')}\n';
}

class KubernetesSecretScreen extends StatefulWidget {
  const KubernetesSecretScreen({super.key});

  @override
  State<KubernetesSecretScreen> createState() => _KubernetesSecretScreenState();
}

class _KubernetesSecretScreenState extends State<KubernetesSecretScreen> {
  final _nameController = TextEditingController(text: 'my-secret');
  final _namespaceController = TextEditingController();
  final _typeController = TextEditingController(text: 'Opaque');
  final _dataController = TextEditingController(
    text: 'API_KEY=change-me\nDB_PASSWORD=secret',
  );

  @override
  void dispose() {
    _nameController.dispose();
    _namespaceController.dispose();
    _typeController.dispose();
    _dataController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildKubernetesSecret(
        KubernetesSecretOptions(
          name: _nameController.text,
          namespace: _namespaceController.text,
          type: _typeController.text,
          data: _dataController.text,
        ),
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final entryCount = _dataController.text
        .split('\n')
        .where((line) => line.trim().isNotEmpty && !line.trim().startsWith('#'))
        .length;
    return Scaffold(
      appBar: AppBar(title: const Text('Kubernetes Secret Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a Kubernetes v1 Secret manifest with base64-encoded '
            'KEY=value data entries and metadata.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Secret name',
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
                  decoration: const InputDecoration(
                    labelText: 'Namespace',
                    helperText: 'Optional',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _typeController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Secret type',
              helperText: 'e.g. Opaque, kubernetes.io/tls, or custom type.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dataController,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Data (KEY=value)',
              helperText: 'One entry per line; # starts a comment.',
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
                          'Secret YAML',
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
                    minLines: 8,
                    maxLines: 22,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(info: ['$entryCount data entry(ies)']),
        ],
      ),
    );
  }
}
