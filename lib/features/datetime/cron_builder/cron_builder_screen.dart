import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class CronPreset {
  const CronPreset(this.label, this.minute, this.hour, this.dayOfMonth, this.month, this.dayOfWeek);

  final String label;
  final String minute;
  final String hour;
  final String dayOfMonth;
  final String month;
  final String dayOfWeek;

  String get expression =>
      buildCronExpression(
        minute: minute,
        hour: hour,
        dayOfMonth: dayOfMonth,
        month: month,
        dayOfWeek: dayOfWeek,
      );
}

const cronPresets = <CronPreset>[
  CronPreset('Every minute', '*', '*', '*', '*', '*'),
  CronPreset('Every 5 minutes', '*/5', '*', '*', '*', '*'),
  CronPreset('Every 15 minutes', '*/15', '*', '*', '*', '*'),
  CronPreset('Every 30 minutes', '*/30', '*', '*', '*', '*'),
  CronPreset('Every hour', '0', '*', '*', '*', '*'),
  CronPreset('Every day at midnight', '0', '0', '*', '*', '*'),
  CronPreset('Every weekday at 09:00', '0', '9', '*', '*', '1-5'),
  CronPreset('Every Sunday at midnight', '0', '0', '*', '*', '0'),
  CronPreset('First day of every month', '0', '0', '1', '*', '*'),
  CronPreset('Every January 1', '0', '0', '1', '1', '*'),
];

String buildCronExpression({
  String minute = '*',
  String hour = '*',
  String dayOfMonth = '*',
  String month = '*',
  String dayOfWeek = '*',
}) {
  final fields = [minute, hour, dayOfMonth, month, dayOfWeek]
      .map((field) => field.trim())
      .toList();
  if (fields.any((field) => field.isEmpty || field.contains(RegExp(r'\s')))) {
    throw ArgumentError('Cron fields must be non-empty and contain no spaces.');
  }
  return fields.join(' ');
}

String _formatHourMinute(String hour, String minute) {
  final hourValue = int.tryParse(hour);
  final minuteValue = int.tryParse(minute);
  if (hourValue == null || minuteValue == null) return '$hour:$minute';
  return '${hourValue.toString().padLeft(2, '0')}:'
      '${minuteValue.toString().padLeft(2, '0')}';
}

String describeCronExpression(String expression) {
  final fields = expression
      .trim()
      .split(RegExp(r'\s+'))
      .where((field) => field.isNotEmpty)
      .toList();
  if (fields.length != 5) return 'Custom schedule: ${expression.trim()}';
  final [minute, hour, dayOfMonth, month, dayOfWeek] = fields;
  if (minute == '*' &&
      hour == '*' &&
      dayOfMonth == '*' &&
      month == '*' &&
      dayOfWeek == '*') {
    return 'Every minute';
  }
  if (minute.startsWith('*/') && hour == '*' && dayOfMonth == '*' && month == '*' && dayOfWeek == '*') {
    final step = minute.substring(2);
    return 'Every $step minutes';
  }
  if (minute == '0' && hour == '*' && dayOfMonth == '*' && month == '*' && dayOfWeek == '*') {
    return 'Every hour';
  }
  if (RegExp(r'^\d+$').hasMatch(minute) &&
      hour == '*' &&
      dayOfMonth == '*' &&
      month == '*' &&
      dayOfWeek == '*') {
    return 'At minute $minute of every hour';
  }
  if (RegExp(r'^\d+$').hasMatch(minute) &&
      RegExp(r'^\d+$').hasMatch(hour)) {
    final time = _formatHourMinute(hour, minute);
    if (dayOfMonth == '*' && month == '*' && dayOfWeek == '*') {
      return 'Every day at $time';
    }
    if (dayOfMonth == '*' && month == '*' && dayOfWeek == '1-5') {
      return 'At $time, Monday through Friday';
    }
    if (dayOfMonth == '*' && month == '*' && RegExp(r'^[0-6]$').hasMatch(dayOfWeek)) {
      const names = [
        'Sunday',
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
      ];
      return 'At $time every ${names[int.parse(dayOfWeek)]}';
    }
    if (RegExp(r'^\d+$').hasMatch(dayOfMonth) &&
        month == '*' &&
        dayOfWeek == '*') {
      return 'On day $dayOfMonth of every month at $time';
    }
    if (RegExp(r'^\d+$').hasMatch(dayOfMonth) &&
        RegExp(r'^\d+$').hasMatch(month) &&
        dayOfWeek == '*') {
      final monthValue = int.parse(month);
      if (monthValue >= 1 && monthValue <= 12) {
        const months = [
          'January',
          'February',
          'March',
          'April',
          'May',
          'June',
          'July',
          'August',
          'September',
          'October',
          'November',
          'December',
        ];
        return 'On ${months[monthValue - 1]} $dayOfMonth at $time';
      }
    }
  }
  return 'Custom schedule: ${expression.trim()}';
}

class CronBuilderScreen extends StatefulWidget {
  const CronBuilderScreen({super.key});

  @override
  State<CronBuilderScreen> createState() => _CronBuilderScreenState();
}

class _CronBuilderScreenState extends State<CronBuilderScreen> {
  final _minuteController = TextEditingController(text: '*');
  final _hourController = TextEditingController(text: '*');
  final _dayOfMonthController = TextEditingController(text: '*');
  final _monthController = TextEditingController(text: '*');
  final _dayOfWeekController = TextEditingController(text: '*');
  String _presetLabel = 'Every minute';
  bool _syncing = false;

  @override
  void dispose() {
    _minuteController.dispose();
    _hourController.dispose();
    _dayOfMonthController.dispose();
    _monthController.dispose();
    _dayOfWeekController.dispose();
    super.dispose();
  }

  String get _expression {
    try {
      return buildCronExpression(
        minute: _minuteController.text,
        hour: _hourController.text,
        dayOfMonth: _dayOfMonthController.text,
        month: _monthController.text,
        dayOfWeek: _dayOfWeekController.text,
      );
    } catch (_) {
      return '';
    }
  }

  String get _description {
    final expression = _expression;
    return expression.isEmpty
        ? 'Fill in all five fields to build a cron expression.'
        : describeCronExpression(expression);
  }

  void _applyPreset(String label) {
    final preset = cronPresets.firstWhere((item) => item.label == label);
    _syncing = true;
    _minuteController.text = preset.minute;
    _hourController.text = preset.hour;
    _dayOfMonthController.text = preset.dayOfMonth;
    _monthController.text = preset.month;
    _dayOfWeekController.text = preset.dayOfWeek;
    _syncing = false;
    setState(() => _presetLabel = label);
  }

  void _onFieldChanged() {
    if (_syncing) return;
    setState(() => _presetLabel = 'Custom');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expression = _expression;
    final labels = [
      'Every minute',
      ...cronPresets.map((preset) => preset.label).where((label) => label != 'Every minute'),
      'Custom',
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cron Expression Builder'),
        actions: [
          if (expression.isNotEmpty)
            CopyButton(text: expression, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _presetLabel,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Preset',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final label in labels)
                      DropdownMenuItem(value: label, child: Text(label)),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    if (value == 'Custom') {
                      setState(() => _presetLabel = 'Custom');
                    } else {
                      _applyPreset(value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _CronField(
                      controller: _minuteController,
                      label: 'Minute',
                      hint: '0-59',
                      onChanged: _onFieldChanged,
                    ),
                    _CronField(
                      controller: _hourController,
                      label: 'Hour',
                      hint: '0-23',
                      onChanged: _onFieldChanged,
                    ),
                    _CronField(
                      controller: _dayOfMonthController,
                      label: 'Day of month',
                      hint: '1-31',
                      width: 150,
                      onChanged: _onFieldChanged,
                    ),
                    _CronField(
                      controller: _monthController,
                      label: 'Month',
                      hint: '1-12',
                      onChanged: _onFieldChanged,
                    ),
                    _CronField(
                      controller: _dayOfWeekController,
                      label: 'Day of week',
                      hint: '0-6',
                      width: 150,
                      onChanged: _onFieldChanged,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Generated cron expression',
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          expression.isEmpty ? '—' : expression,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _description,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Fields: minute (0-59), hour (0-23), day of month (1-31), '
                  'month (1-12), day of week (0-6, Sunday = 0). '
                  'Use *, ranges (1-5), lists (1,3,5), and steps (*/15).',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              _presetLabel,
              if (expression.isEmpty) 'Incomplete' else '5 fields',
              'Local builder',
            ],
          ),
        ],
      ),
    );
  }
}

class _CronField extends StatelessWidget {
  const _CronField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.onChanged,
    this.width = 120,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final VoidCallback onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        onChanged: (_) => onChanged(),
      ),
    );
  }
}
