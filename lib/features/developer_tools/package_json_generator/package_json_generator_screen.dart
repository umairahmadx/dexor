import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class PackageJsonOptions {
  const PackageJsonOptions({
    this.name = 'my-package',
    this.version = '1.0.0',
    this.description = 'A helpful offline utility package.',
    this.entryPoint = 'index.js',
    this.moduleType = 'commonjs',
    this.license = 'MIT',
    this.author = 'Your Name',
    this.keywords = 'utility, offline',
    this.scripts = 'build=tsc\nstart=node index.js',
    this.dependencies = '',
  });

  final String name;
  final String version;
  final String description;
  final String entryPoint;
  final String moduleType;
  final String license;
  final String author;
  final String keywords;
  final String scripts;
  final String dependencies;
}

Map<String, String> _parsePackageEntries(
  String input,
  String label, {
  bool allowDuplicateCheck = true,
}) {
  final entries = <String, String>{};
  final lines = input
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index].trim();
    if (line.isEmpty) continue;
    final separator = line.indexOf('=');
    if (separator <= 0 || separator == line.length - 1) {
      throw FormatException(
        '$label line ${index + 1} must use name=value format: "$line"',
      );
    }
    final key = line.substring(0, separator).trim();
    final value = line.substring(separator + 1).trim();
    if (key.isEmpty || value.isEmpty) {
      throw FormatException(
        '$label line ${index + 1} must have a non-empty name and value.',
      );
    }
    if (!RegExp(r'^[A-Za-z0-9@/_.-]+$').hasMatch(key)) {
      throw FormatException('$label name "$key" contains invalid characters.');
    }
    if (allowDuplicateCheck && entries.containsKey(key)) {
      throw FormatException('Duplicate $label entry "$key".');
    }
    entries[key] = value;
  }
  return entries;
}

/// Builds a pretty-printed npm `package.json` with validation.
String buildPackageJson(PackageJsonOptions options) {
  final name = options.name.trim();
  if (name.isEmpty) {
    throw const FormatException('Package name is required.');
  }
  if (name.length > 214 ||
      !RegExp(
        r'^(@[a-z0-9][a-z0-9._-]*/)?[a-z0-9][a-z0-9._-]*$',
      ).hasMatch(name)) {
    throw const FormatException(
      'Package name must be lowercase, URL-safe, and at most 214 characters.',
    );
  }
  final version = options.version.trim();
  if (!RegExp(r'^\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?$').hasMatch(version)) {
    throw const FormatException('Version must be a valid semver string.');
  }
  final entryPoint = options.entryPoint.trim();
  if (entryPoint.isEmpty) {
    throw const FormatException('Entry point is required.');
  }
  final moduleType = options.moduleType.trim().toLowerCase();
  if (moduleType != 'commonjs' && moduleType != 'module') {
    throw const FormatException("Module type must be 'commonjs' or 'module'.");
  }
  final scripts = _parsePackageEntries(options.scripts, 'Script');
  final dependencies = _parsePackageEntries(options.dependencies, 'Dependency');
  final keywords = options.keywords
      .split(',')
      .map((keyword) => keyword.trim())
      .where((keyword) => keyword.isNotEmpty)
      .toSet()
      .toList();
  final manifest = <String, Object>{'name': name, 'version': version};
  final description = options.description.trim();
  if (description.isNotEmpty) manifest['description'] = description;
  manifest['main'] = entryPoint;
  manifest['type'] = moduleType;
  final license = options.license.trim();
  if (license.isNotEmpty) manifest['license'] = license;
  final author = options.author.trim();
  if (author.isNotEmpty) manifest['author'] = author;
  if (keywords.isNotEmpty) manifest['keywords'] = keywords;
  if (scripts.isNotEmpty) manifest['scripts'] = scripts;
  if (dependencies.isNotEmpty) manifest['dependencies'] = dependencies;
  const encoder = JsonEncoder.withIndent('  ');
  return '${encoder.convert(manifest)}\n';
}

class PackageJsonGeneratorScreen extends StatefulWidget {
  const PackageJsonGeneratorScreen({super.key});

  @override
  State<PackageJsonGeneratorScreen> createState() =>
      _PackageJsonGeneratorScreenState();
}

class _PackageJsonGeneratorScreenState
    extends State<PackageJsonGeneratorScreen> {
  final _nameController = TextEditingController(text: 'my-package');
  final _versionController = TextEditingController(text: '1.0.0');
  final _descriptionController = TextEditingController(
    text: 'A helpful offline utility package.',
  );
  final _entryController = TextEditingController(text: 'index.js');
  final _authorController = TextEditingController(text: 'Your Name');
  final _licenseController = TextEditingController(text: 'MIT');
  final _keywordsController = TextEditingController(text: 'utility, offline');
  final _scriptsController = TextEditingController(
    text: 'build=tsc\nstart=node index.js',
  );
  final _dependenciesController = TextEditingController();
  String _moduleType = 'commonjs';

  @override
  void dispose() {
    _nameController.dispose();
    _versionController.dispose();
    _descriptionController.dispose();
    _entryController.dispose();
    _authorController.dispose();
    _licenseController.dispose();
    _keywordsController.dispose();
    _scriptsController.dispose();
    _dependenciesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildPackageJson(
        PackageJsonOptions(
          name: _nameController.text,
          version: _versionController.text,
          description: _descriptionController.text,
          entryPoint: _entryController.text,
          moduleType: _moduleType,
          license: _licenseController.text,
          author: _authorController.text,
          keywords: _keywordsController.text,
          scripts: _scriptsController.text,
          dependencies: _dependenciesController.text,
        ),
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('package.json Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a valid npm package.json manifest with package metadata, '
            'module type, author, license, keywords, scripts, and dependencies.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _nameController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Package name',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _versionController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Version',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Description',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _entryController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Entry point',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _moduleType,
                  decoration: const InputDecoration(
                    labelText: 'Module type',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'commonjs',
                      child: Text('CommonJS'),
                    ),
                    DropdownMenuItem(value: 'module', child: Text('ES Module')),
                  ],
                  onChanged: (value) => setState(() {
                    _moduleType = value ?? 'commonjs';
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _authorController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Author',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _licenseController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'License',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _keywordsController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Keywords',
              helperText: 'Comma-separated.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _scriptsController,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Scripts',
              helperText: 'One name=command per line.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dependenciesController,
            minLines: 2,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Dependencies',
              helperText: 'Optional; one name=version per line.',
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
                          'package.json',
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
                    minLines: 10,
                    maxLines: 24,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
