import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class DockerfileOptions {
  const DockerfileOptions({
    this.baseImage = 'node:20-alpine',
    this.workDirectory = '/app',
    this.dependencyFiles = 'package*.json',
    this.installCommand = 'npm ci --omit=dev',
    this.exposePort = 3000,
    this.startCommand = 'npm start',
    this.user = 'node',
  });

  final String baseImage;
  final String workDirectory;
  final String dependencyFiles;
  final String installCommand;
  final int exposePort;
  final String startCommand;
  final String user;
}

List<String> splitDockerCommand(String command) {
  final tokens = <String>[];
  final buffer = StringBuffer();
  String? quote;
  for (final rune in command.runes) {
    final character = String.fromCharCode(rune);
    if (quote != null) {
      if (character == quote) {
        quote = null;
      } else {
        buffer.write(character);
      }
      continue;
    }
    if (character == '"' || character == "'") {
      quote = character;
    } else if (RegExp(r'\s').hasMatch(character)) {
      if (buffer.isNotEmpty) {
        tokens.add(buffer.toString());
        buffer.clear();
      }
    } else {
      buffer.write(character);
    }
  }
  if (quote != null) {
    throw ArgumentError('Start command has an unterminated quote.');
  }
  if (buffer.isNotEmpty) tokens.add(buffer.toString());
  return tokens;
}

/// Builds a Dockerfile from the installed base image and command settings.
String buildDockerfile(DockerfileOptions options) {
  final baseImage = options.baseImage.trim();
  if (baseImage.isEmpty ||
      baseImage.contains('\n') ||
      baseImage.contains('\r') ||
      RegExp(r'\s').hasMatch(baseImage)) {
    throw ArgumentError('Base image is required and cannot contain spaces.');
  }
  final workDirectory = options.workDirectory.trim();
  if (workDirectory.isEmpty ||
      !workDirectory.startsWith('/') ||
      workDirectory.contains('\n') ||
      workDirectory.contains('\r') ||
      RegExp(r'\s').hasMatch(workDirectory)) {
    throw ArgumentError(
      'Working directory must be an absolute path without spaces.',
    );
  }
  final dependencyFiles = options.dependencyFiles.trim();
  if (dependencyFiles.contains('\n') || dependencyFiles.contains('\r')) {
    throw ArgumentError('Dependency files must be a single line.');
  }
  final installCommand = options.installCommand.trim();
  if (installCommand.contains('\n') || installCommand.contains('\r')) {
    throw ArgumentError('Install command must be a single line.');
  }
  if (options.exposePort < 1 || options.exposePort > 65535) {
    throw ArgumentError('Expose port must be between 1 and 65535.');
  }
  final startCommand = options.startCommand.trim();
  if (startCommand.contains('\n') || startCommand.contains('\r')) {
    throw ArgumentError('Start command must be a single line.');
  }
  final user = options.user.trim();
  if (user.isNotEmpty && !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(user)) {
    throw ArgumentError(
      'User may contain letters, digits, dots, underscores, and hyphens.',
    );
  }
  final lines = <String>['FROM $baseImage', 'WORKDIR $workDirectory'];
  if (dependencyFiles.isNotEmpty) {
    lines.add('COPY $dependencyFiles ./');
  }
  if (installCommand.isNotEmpty) {
    lines.add('RUN $installCommand');
  }
  lines.add('COPY . .');
  lines.add('EXPOSE ${options.exposePort}');
  if (user.isNotEmpty) lines.add('USER $user');
  if (startCommand.isNotEmpty) {
    final tokens = splitDockerCommand(startCommand);
    if (tokens.isNotEmpty) {
      lines.add('CMD ${jsonEncode(tokens)}');
    }
  }
  return lines.join('\n');
}

class DockerfileScreen extends StatefulWidget {
  const DockerfileScreen({super.key});

  @override
  State<DockerfileScreen> createState() => _DockerfileScreenState();
}

class _DockerfileScreenState extends State<DockerfileScreen> {
  final _baseController = TextEditingController(text: 'node:20-alpine');
  final _workdirController = TextEditingController(text: '/app');
  final _dependencyController = TextEditingController(text: 'package*.json');
  final _installController = TextEditingController(text: 'npm ci --omit=dev');
  final _portController = TextEditingController(text: '3000');
  final _startController = TextEditingController(text: 'npm start');
  final _userController = TextEditingController(text: 'node');

  @override
  void dispose() {
    _baseController.dispose();
    _workdirController.dispose();
    _dependencyController.dispose();
    _installController.dispose();
    _portController.dispose();
    _startController.dispose();
    _userController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final port = int.tryParse(_portController.text.trim());
    var dockerfile = '';
    var error = '';
    if (port == null) {
      error = 'Expose port must be a whole number between 1 and 65535.';
    } else {
      try {
        dockerfile = buildDockerfile(
          DockerfileOptions(
            baseImage: _baseController.text,
            workDirectory: _workdirController.text,
            dependencyFiles: _dependencyController.text,
            installCommand: _installController.text,
            exposePort: port,
            startCommand: _startController.text,
            user: _userController.text,
          ),
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final lineCount = dockerfile.isEmpty ? 0 : dockerfile.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Dockerfile Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a Dockerfile with a base image, dependency install layer, '
            'source copy, exposed port, optional USER, and exec-form CMD.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _baseController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Base image',
              hintText: 'node:20-alpine',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _workdirController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Working directory',
              hintText: '/app',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dependencyController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Dependency files',
              helperText: 'Left empty to skip the dependency cache layer.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _installController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Install command',
              helperText: 'Left empty to skip RUN install.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _portController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Expose port',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _userController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'User',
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
            controller: _startController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Start command',
              helperText: 'Converted to exec-form CMD; empty omits CMD.',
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
                          'Dockerfile',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: dockerfile),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: dockerfile,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 8,
                    maxLines: 18,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              'FROM ${_baseController.text.trim()}',
              'Port ${port ?? '?'}',
              '$lineCount line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
