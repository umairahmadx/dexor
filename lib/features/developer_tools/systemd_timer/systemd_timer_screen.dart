import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SystemdTimerOptions {
  const SystemdTimerOptions({
    this.timerName = 'backup',
    this.description = 'Nightly backup',
    this.onCalendar = '*-*-* 03:00:00',
    this.unit = 'backup.service',
    this.persistent = true,
    this.randomizedDelaySec = '5min',
  });

  final String timerName;
  final String description;
  final String onCalendar;
  final String unit;
  final bool persistent;
  final String randomizedDelaySec;
}

/// Generates a systemd .timer unit that schedules a companion service.
String buildSystemdTimer(SystemdTimerOptions options) {
  final timerName = options.timerName.trim();
  if (timerName.isEmpty || !RegExp(r'^[A-Za-z0-9_.@-]+$').hasMatch(timerName)) {
    throw ArgumentError(
      'Timer name must contain only letters, digits, dots, underscores, @, or hyphens.',
    );
  }
  final description = options.description.trim();
  if (description.isEmpty) {
    throw ArgumentError('Description is required.');
  }
  if (description.contains('\n') || description.contains('\r')) {
    throw ArgumentError('Description must be a single line.');
  }
  final onCalendar = options.onCalendar.trim();
  if (onCalendar.isEmpty) {
    throw ArgumentError('OnCalendar schedule is required.');
  }
  if (onCalendar.contains('\n') || onCalendar.contains('\r')) {
    throw ArgumentError('OnCalendar schedule must be a single line.');
  }
  final unit = options.unit.trim().isEmpty
      ? '$timerName.service'
      : options.unit.trim();
  if (!RegExp(r'^[A-Za-z0-9_.@-]+\.service$').hasMatch(unit)) {
    throw ArgumentError('Unit must be a .service unit name.');
  }
  final delay = options.randomizedDelaySec.trim();
  if (delay.contains('\n') || delay.contains('\r')) {
    throw ArgumentError('Randomized delay must be a single line.');
  }
  final timerLines = <String>[
    '[Unit]',
    'Description=$description',
    '',
    '[Timer]',
    'OnCalendar=$onCalendar',
    if (options.persistent) 'Persistent=true',
    if (delay.isNotEmpty) 'RandomizedDelaySec=$delay',
    'Unit=$unit',
    '',
    '[Install]',
    'WantedBy=timers.target',
  ];
  return '${timerLines.join('\n')}\n';
}

class SystemdTimerScreen extends StatefulWidget {
  const SystemdTimerScreen({super.key});

  @override
  State<SystemdTimerScreen> createState() => _SystemdTimerScreenState();
}

class _SystemdTimerScreenState extends State<SystemdTimerScreen> {
  final _nameController = TextEditingController(text: 'backup');
  final _descriptionController = TextEditingController(text: 'Nightly backup');
  final _calendarController = TextEditingController(text: '*-*-* 03:00:00');
  final _unitController = TextEditingController(text: 'backup.service');
  final _delayController = TextEditingController(text: '5min');
  bool _persistent = true;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _calendarController.dispose();
    _unitController.dispose();
    _delayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var content = '';
    var error = '';
    try {
      content = buildSystemdTimer(
        SystemdTimerOptions(
          timerName: _nameController.text,
          description: _descriptionController.text,
          onCalendar: _calendarController.text,
          unit: _unitController.text,
          persistent: _persistent,
          randomizedDelaySec: _delayController.text,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = content.isEmpty ? 0 : content.trim().split('\n').length;
    final timerName = _nameController.text.trim().isEmpty
        ? 'timer'
        : _nameController.text.trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Systemd Timer Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a systemd .timer unit with calendar scheduling, '
            'persistence, randomized delay, and a companion service target.',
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
                    labelText: 'Timer name',
                    helperText: 'Save as <name>.timer.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _unitController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Target unit',
                    helperText: 'Companion .service unit.',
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
          TextField(
            controller: _calendarController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'OnCalendar',
              helperText: 'Example: *-*-* 03:00:00 or Mon *-*-* 09:00:00.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _delayController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Randomized delay',
              helperText: 'Optional, e.g. 5min. Leave empty to omit.',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Persistent'),
            subtitle: const Text('Run missed schedules after boot.'),
            value: _persistent,
            onChanged: (value) => setState(() => _persistent = value),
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
                          'Timer unit',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '$timerName.timer',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(width: 8),
                      CopyButton(text: content),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: content,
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
              '$timerName.timer',
              '$lineCount line(s)',
              _persistent ? 'persistent' : 'volatile',
            ],
          ),
        ],
      ),
    );
  }
}
