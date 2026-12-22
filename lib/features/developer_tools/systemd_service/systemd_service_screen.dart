import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const systemdRestartPolicies = <String>[
  'no',
  'on-failure',
  'always',
  'on-abnormal',
  'on-abort',
  'on-watchdog',
];

class SystemdServiceOptions {
  const SystemdServiceOptions({
    this.serviceName = 'myapp',
    this.description = 'My Application',
    this.execStart = '/usr/bin/env myapp',
    this.workingDirectory = '',
    this.user = '',
    this.group = '',
    this.environment = const [],
    this.restart = 'on-failure',
    this.afterNetwork = true,
    this.enableOnBoot = true,
  });

  final String serviceName;
  final String description;
  final String execStart;
  final String workingDirectory;
  final String user;
  final String group;
  final List<String> environment;
  final String restart;
  final bool afterNetwork;
  final bool enableOnBoot;
}

String _escapeSystemdEnvironment(String value) =>
    value.replaceAll('\\', '\\\\').replaceAll('"', '\\"').replaceAll('%', '%%');

/// Builds a systemd service unit file from the selected options.
String buildSystemdServiceUnit(SystemdServiceOptions options) {
  final serviceName = options.serviceName.trim();
  if (!RegExp(r'^[A-Za-z0-9_.@-]+$').hasMatch(serviceName)) {
    throw ArgumentError(
      'Service name may contain letters, digits, dots, underscores, @, and hyphens.',
    );
  }
  final description = options.description.trim();
  if (description.isEmpty ||
      description.contains('\n') ||
      description.contains('\r')) {
    throw ArgumentError('Description is required and must be a single line.');
  }
  final execStart = options.execStart.trim();
  if (execStart.isEmpty ||
      execStart.contains('\n') ||
      execStart.contains('\r')) {
    throw ArgumentError('ExecStart is required and must be a single line.');
  }
  if (!systemdRestartPolicies.contains(options.restart)) {
    throw ArgumentError('Invalid restart policy "${options.restart}".');
  }
  final workingDirectory = options.workingDirectory.trim();
  if (workingDirectory.contains('\n') || workingDirectory.contains('\r')) {
    throw ArgumentError('Working directory must be a single line.');
  }
  final user = options.user.trim();
  if (user.isNotEmpty && !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(user)) {
    throw ArgumentError(
      'User may contain letters, digits, dots, underscores, and hyphens.',
    );
  }
  final group = options.group.trim();
  if (group.isNotEmpty && !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(group)) {
    throw ArgumentError(
      'Group may contain letters, digits, dots, underscores, and hyphens.',
    );
  }
  final environmentLines = <String>[];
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
    final value = _escapeSystemdEnvironment(variable.substring(equals + 1));
    environmentLines.add('Environment="$key=$value"');
  }
  final unitName = serviceName.endsWith('.service')
      ? serviceName
      : '$serviceName.service';
  final lines = <String>[
    '# $unitName',
    '[Unit]',
    'Description=$description',
    if (options.afterNetwork) 'After=network.target',
    '',
    '[Service]',
    'Type=simple',
    'ExecStart=$execStart',
    if (workingDirectory.isNotEmpty) 'WorkingDirectory=$workingDirectory',
    if (user.isNotEmpty) 'User=$user',
    if (group.isNotEmpty) 'Group=$group',
    ...environmentLines,
    'Restart=${options.restart}',
    if (options.restart != 'no') 'RestartSec=5',
    if (options.enableOnBoot) ...[
      '',
      '[Install]',
      'WantedBy=multi-user.target',
    ],
  ];
  return lines.join('\n');
}

class SystemdServiceScreen extends StatefulWidget {
  const SystemdServiceScreen({super.key});

  @override
  State<SystemdServiceScreen> createState() => _SystemdServiceScreenState();
}

class _SystemdServiceScreenState extends State<SystemdServiceScreen> {
  final _nameController = TextEditingController(text: 'myapp');
  final _descriptionController = TextEditingController(text: 'My Application');
  final _execController = TextEditingController(text: '/usr/bin/env myapp');
  final _workingDirectoryController = TextEditingController();
  final _userController = TextEditingController();
  final _groupController = TextEditingController();
  final _environmentController = TextEditingController(text: 'PORT=8080');
  String _restart = 'on-failure';
  bool _afterNetwork = true;
  bool _enableOnBoot = true;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _execController.dispose();
    _workingDirectoryController.dispose();
    _userController.dispose();
    _groupController.dispose();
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
    final serviceName = _nameController.text.trim();
    final unitName = serviceName.endsWith('.service')
        ? serviceName
        : '$serviceName.service';
    var unit = '';
    var error = '';
    try {
      unit = buildSystemdServiceUnit(
        SystemdServiceOptions(
          serviceName: serviceName,
          description: _descriptionController.text,
          execStart: _execController.text,
          workingDirectory: _workingDirectoryController.text,
          user: _userController.text,
          group: _groupController.text,
          environment: _parseLines(_environmentController.text),
          restart: _restart,
          afterNetwork: _afterNetwork,
          enableOnBoot: _enableOnBoot,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = unit.isEmpty ? 0 : unit.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Systemd Service Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a copy-ready systemd .service unit file with an exec '
            'command, environment variables, restart policy, and install target.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Service name',
              helperText: 'Used for the unit filename, e.g. myapp.service.',
              border: OutlineInputBorder(),
            ),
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
          TextField(
            controller: _execController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'ExecStart',
              helperText: 'Command systemd runs to start the service.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _workingDirectoryController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Working directory',
              hintText: '/opt/myapp',
              border: OutlineInputBorder(),
            ),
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
                    hintText: 'Optional',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _groupController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Group',
                    hintText: 'Optional',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _environmentController,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Environment variables',
              hintText: 'KEY=VALUE per line',
              alignLabelWithHint: true,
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
            items: systemdRestartPolicies
                .map(
                  (policy) =>
                      DropdownMenuItem(value: policy, child: Text(policy)),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _restart = value ?? 'on-failure'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Start after network'),
            subtitle: const Text('Adds After=network.target to the unit.'),
            value: _afterNetwork,
            onChanged: (value) => setState(() => _afterNetwork = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable on boot'),
            subtitle: const Text('Adds the [Install] WantedBy target.'),
            value: _enableOnBoot,
            onChanged: (value) => setState(() => _enableOnBoot = value),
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
                          'Systemd unit file',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: unit),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: unit,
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
            info: [unitName, '$lineCount line(s)', 'Restart=$_restart'],
          ),
        ],
      ),
    );
  }
}
