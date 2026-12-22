import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SshConfigOptions {
  const SshConfigOptions({
    this.hostAlias = 'myserver',
    this.hostName = 'example.com',
    this.user = 'deploy',
    this.port = 22,
    this.identityFile = '~/.ssh/id_ed25519',
    this.forwardAgent = false,
    this.keepAlive = true,
    this.compression = false,
    this.extraOptions = const [],
  });

  final String hostAlias;
  final String hostName;
  final String user;
  final int port;
  final String identityFile;
  final bool forwardAgent;
  final bool keepAlive;
  final bool compression;
  final List<String> extraOptions;
}

/// Builds an OpenSSH client host block for `~/.ssh/config`.
String buildSshConfig(SshConfigOptions options) {
  final alias = options.hostAlias.trim();
  if (alias.isEmpty || !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(alias)) {
    throw ArgumentError(
      'Host alias may contain letters, digits, dots, underscores, and hyphens.',
    );
  }
  final hostName = options.hostName.trim();
  if (hostName.isNotEmpty &&
      !RegExp(r'^[A-Za-z0-9._:-]+$').hasMatch(hostName)) {
    throw ArgumentError(
      'Host name must be a hostname or IP address without spaces.',
    );
  }
  final user = options.user.trim();
  if (user.isNotEmpty && !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(user)) {
    throw ArgumentError(
      'User may contain letters, digits, dots, underscores, and hyphens.',
    );
  }
  if (options.port < 1 || options.port > 65535) {
    throw ArgumentError('Port must be between 1 and 65535.');
  }
  final identityFile = options.identityFile.trim();
  if (identityFile.contains('\n') || identityFile.contains('\r')) {
    throw ArgumentError('Identity file must be a single line.');
  }
  final lines = <String>['Host $alias'];
  if (hostName.isNotEmpty) lines.add('    HostName $hostName');
  if (user.isNotEmpty) lines.add('    User $user');
  lines.add('    Port ${options.port}');
  if (identityFile.isNotEmpty) lines.add('    IdentityFile $identityFile');
  if (options.keepAlive) lines.add('    ServerAliveInterval 60');
  if (options.forwardAgent) lines.add('    ForwardAgent yes');
  if (options.compression) lines.add('    Compression yes');
  for (final rawOption in options.extraOptions) {
    final option = rawOption.trim();
    if (option.isEmpty) continue;
    if (option.contains('\n') || option.contains('\r')) {
      throw ArgumentError('Extra options must be single lines.');
    }
    lines.add('    $option');
  }
  return lines.join('\n');
}

class SshConfigScreen extends StatefulWidget {
  const SshConfigScreen({super.key});

  @override
  State<SshConfigScreen> createState() => _SshConfigScreenState();
}

class _SshConfigScreenState extends State<SshConfigScreen> {
  final _aliasController = TextEditingController(text: 'myserver');
  final _hostNameController = TextEditingController(text: 'example.com');
  final _userController = TextEditingController(text: 'deploy');
  final _portController = TextEditingController(text: '22');
  final _identityController = TextEditingController(text: '~/.ssh/id_ed25519');
  final _extraController = TextEditingController();
  bool _keepAlive = true;
  bool _forwardAgent = false;
  bool _compression = false;

  @override
  void dispose() {
    _aliasController.dispose();
    _hostNameController.dispose();
    _userController.dispose();
    _portController.dispose();
    _identityController.dispose();
    _extraController.dispose();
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
    final port = int.tryParse(_portController.text.trim());
    final alias = _aliasController.text.trim();
    var config = '';
    var error = '';
    if (port == null) {
      error = 'Port must be a whole number between 1 and 65535.';
    } else {
      try {
        config = buildSshConfig(
          SshConfigOptions(
            hostAlias: alias,
            hostName: _hostNameController.text,
            user: _userController.text,
            port: port,
            identityFile: _identityController.text,
            forwardAgent: _forwardAgent,
            keepAlive: _keepAlive,
            compression: _compression,
            extraOptions: _parseLines(_extraController.text),
          ),
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final lineCount = config.isEmpty ? 0 : config.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('SSH Config Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a ready-to-paste ~/.ssh/config host block with identity '
            'files, ports, keep-alive, and forwarding options.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aliasController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Host alias',
                    helperText: 'Short name used with ssh.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _hostNameController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Host name',
                    helperText: 'DNS name or IP address.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _userController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'User',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _portController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Port',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _identityController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Identity file',
              hintText: '~/.ssh/id_ed25519',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Keep connection alive'),
            subtitle: const Text('Adds ServerAliveInterval 60.'),
            value: _keepAlive,
            onChanged: (value) => setState(() => _keepAlive = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Forward SSH agent'),
            subtitle: const Text('Adds ForwardAgent yes.'),
            value: _forwardAgent,
            onChanged: (value) => setState(() => _forwardAgent = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable compression'),
            subtitle: const Text('Adds Compression yes.'),
            value: _compression,
            onChanged: (value) => setState(() => _compression = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _extraController,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Extra options',
              hintText: 'LocalForward 8080 localhost:80',
              helperText: 'Optional directives, one per line.',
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
                          'SSH config',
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
              alias.isEmpty ? 'Host ?' : 'Host $alias',
              'Port ${port ?? '?'}',
              '$lineCount line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
