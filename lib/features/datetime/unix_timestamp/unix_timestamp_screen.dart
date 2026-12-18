import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class UnixTimestampScreen extends StatefulWidget {
  const UnixTimestampScreen({super.key});

  @override
  State<UnixTimestampScreen> createState() => _UnixTimestampScreenState();
}

class _UnixTimestampScreenState extends State<UnixTimestampScreen> {
  final _timestampController = TextEditingController();
  DateTime? _parsedDateTime;
  String _timestampError = '';

  DateTime _dateToConvert = DateTime.now();
  final _isoController = TextEditingController();
  String _isoError = '';

  @override
  void initState() {
    super.initState();
    _useCurrentTime();
    _isoController.text = _dateToConvert.toIso8601String().split('.').first;
  }

  @override
  void dispose() {
    _timestampController.dispose();
    _isoController.dispose();
    super.dispose();
  }

  void _parseTimestamp(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _parsedDateTime = null;
        _timestampError = '';
      });
      return;
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      setState(() {
        _parsedDateTime = null;
        _timestampError = 'Enter a whole number of seconds or milliseconds.';
      });
      return;
    }
    // Timestamps with 12+ digits are treated as milliseconds since epoch.
    final milliseconds = parsed.abs() >= 100000000000 ? parsed : parsed * 1000;
    final date = DateTime.fromMillisecondsSinceEpoch(milliseconds);
    setState(() {
      _parsedDateTime = date;
      _timestampError = '';
    });
  }

  void _useCurrentTime() {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    _timestampController.text = now.toString();
    _parseTimestamp(now.toString());
  }

  Future<void> _pickDateToConvert() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateToConvert,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateToConvert),
    );
    if (time == null || !mounted) return;
    setState(() {
      _dateToConvert = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
        0,
      );
      _isoController.text = _dateToConvert.toIso8601String().split('.').first;
      _isoError = '';
    });
  }

  void _parseIso(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _isoError = 'Enter an ISO-8601 date, e.g. 2026-04-24T12:30:00';
      });
      return;
    }
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) {
      setState(() => _isoError = 'Unrecognised date format.');
      return;
    }
    setState(() {
      _dateToConvert = parsed;
      _isoError = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parsed = _parsedDateTime;
    final seconds = _dateToConvert.millisecondsSinceEpoch ~/ 1000;
    final milliseconds = _dateToConvert.millisecondsSinceEpoch;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Unix Timestamp'),
        actions: [
          if (parsed != null)
            CopyButton(
              text: parsed.millisecondsSinceEpoch.toString(),
              label: 'Copy',
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Timestamp to date',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _timestampController,
                  onChanged: _parseTimestamp,
                  decoration: const InputDecoration(
                    labelText: 'Unix timestamp',
                    hintText: '1640995200',
                    helperText: 'Seconds or 13-digit milliseconds',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.all(12),
                  ),
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: _useCurrentTime,
                icon: const Icon(Icons.schedule),
                label: const Text('Now'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (parsed != null) ...[
            _TimestampBit(
              label: 'Date (UTC, ISO-8601)',
              value: parsed.toUtc().toIso8601String(),
            ),
            _TimestampBit(label: 'Date (Local)', value: parsed.toString()),
            _TimestampBit(
              label: 'Date (UTC)',
              value:
                  '${parsed.toUtc().year}-${_p(parsed.toUtc().month)}-${_p(parsed.toUtc().day)} '
                  '${_p(parsed.toUtc().hour)}:${_p(parsed.toUtc().minute)}:${_p(parsed.toUtc().second)} UTC',
            ),
            _TimestampBit(label: 'Weekday', value: _getWeekday(parsed.weekday)),
            _TimestampBit(
              label: 'Milliseconds',
              value: parsed.millisecondsSinceEpoch.toString(),
            ),
            _TimestampBit(
              label: 'Microseconds',
              value: parsed.microsecondsSinceEpoch.toString(),
            ),
          ] else if (_timestampError.isNotEmpty)
            Text(
              _timestampError,
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.red),
            ),
          const SizedBox(height: 24),
          Text(
            'Date to timestamp',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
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
                          _dateToConvert.toString(),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _pickDateToConvert,
                        icon: const Icon(Icons.edit_calendar),
                        label: const Text('Pick'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _isoController,
                    onChanged: _parseIso,
                    decoration: InputDecoration(
                      labelText: 'ISO-8601 date',
                      hintText: '2026-04-24T12:30:00',
                      errorText: _isoError.isEmpty ? null : _isoError,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _TimestampBit(
                    label: 'Unix seconds',
                    value: seconds.toString(),
                  ),
                  _TimestampBit(
                    label: 'Unix milliseconds',
                    value: milliseconds.toString(),
                  ),
                  _TimestampBit(
                    label: 'ISO-8601',
                    value: _dateToConvert.toIso8601String(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _p(int v) => v.toString().padLeft(2, '0');

  String _getWeekday(int day) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return weekdays[day - 1];
  }
}

class _TimestampBit extends StatelessWidget {
  const _TimestampBit({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelSmall),
              const SizedBox(height: 4),
              SelectableText(
                value,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
