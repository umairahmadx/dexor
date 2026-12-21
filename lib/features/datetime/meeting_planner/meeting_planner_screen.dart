import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../timezone/timezone_screen.dart'
    show timezoneOffsetFor, timezoneOffsetLabel, timezoneZoneNames;

/// Converts a wall-clock time in [baseZone] to the corresponding UTC instant.
DateTime baseWallTimeToUtc(DateTime wallTime, String baseZone) {
  final baseAsUtc = DateTime.utc(
    wallTime.year,
    wallTime.month,
    wallTime.day,
    wallTime.hour,
    wallTime.minute,
    wallTime.second,
  );
  var offset = timezoneOffsetFor(baseZone, baseAsUtc);
  var utcInstant = baseAsUtc.subtract(Duration(minutes: offset));
  offset = timezoneOffsetFor(baseZone, utcInstant);
  return baseAsUtc.subtract(Duration(minutes: offset));
}

class MeetingZoneTime {
  const MeetingZoneTime({
    required this.zone,
    required this.localTime,
    required this.offsetMinutes,
  });

  final String zone;
  final DateTime localTime;
  final int offsetMinutes;

  String get offsetLabel => timezoneOffsetLabel(offsetMinutes);

  bool get isBusinessHours =>
      localTime.weekday >= DateTime.monday &&
      localTime.weekday <= DateTime.friday &&
      localTime.hour >= 9 &&
      localTime.hour < 17;
}

/// Computes local times for [zones] at a base wall time in [baseZone].
List<MeetingZoneTime> participantTimes({
  required DateTime baseWallTime,
  required String baseZone,
  required List<String> zones,
}) {
  final utcInstant = baseWallTimeToUtc(baseWallTime, baseZone);
  return [
    for (final zone in zones)
      () {
        final offset = timezoneOffsetFor(zone, utcInstant);
        return MeetingZoneTime(
          zone: zone,
          localTime: utcInstant.add(Duration(minutes: offset)),
          offsetMinutes: offset,
        );
      }(),
  ];
}

int businessHoursCount(List<MeetingZoneTime> times) =>
    times.where((time) => time.isBusinessHours).length;

String formatMeetingDateTime(DateTime value) {
  String pad(int number) => number.toString().padLeft(2, '0');
  return '${value.year.toString().padLeft(4, '0')}-${pad(value.month)}-'
      '${pad(value.day)} ${pad(value.hour)}:${pad(value.minute)}';
}

class MeetingPlannerScreen extends StatefulWidget {
  const MeetingPlannerScreen({super.key});

  @override
  State<MeetingPlannerScreen> createState() => _MeetingPlannerScreenState();
}

class _MeetingPlannerScreenState extends State<MeetingPlannerScreen> {
  late DateTime _base;
  String _baseZone = 'UTC';
  final Set<String> _selectedZones = {
    'UTC',
    'America/New_York',
    'Europe/London',
    'Asia/Kolkata',
    'Asia/Tokyo',
  };
  late final List<String> _allZones;

  @override
  void initState() {
    super.initState();
    _allZones = timezoneZoneNames();
    final now = DateTime.now();
    _base = DateTime.utc(now.year, now.month, now.day, now.hour, now.minute);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_base.year, _base.month, _base.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _base = DateTime.utc(
        picked.year,
        picked.month,
        picked.day,
        _base.hour,
        _base.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _base.hour, minute: _base.minute),
    );
    if (picked == null) return;
    setState(() {
      _base = DateTime.utc(
        _base.year,
        _base.month,
        _base.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final zones = _selectedZones.toList()..sort();
    final times = participantTimes(
      baseWallTime: _base,
      baseZone: _baseZone,
      zones: zones,
    );
    final inBusinessHours = businessHoursCount(times);
    final copyText = times
        .map(
          (time) =>
              '${time.zone} (${time.offsetLabel}): '
              '${formatMeetingDateTime(time.localTime)} — '
              '${time.isBusinessHours ? 'business hours' : 'off hours'}',
        )
        .join('\n');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Timezone Meeting Planner'),
        actions: [
          if (copyText.isNotEmpty) CopyButton(text: copyText, label: 'Times'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Pick a meeting date, time, and base timezone, then compare local '
            'times for participant timezones and see who is inside business '
            'hours (09:00–17:00, Monday–Friday).',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Date', style: theme.textTheme.labelLarge),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    '${_base.year.toString().padLeft(4, '0')}-'
                    '${_base.month.toString().padLeft(2, '0')}-'
                    '${_base.day.toString().padLeft(2, '0')}',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('Time', style: theme.textTheme.labelLarge),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule),
                  label: Text(
                    '${_base.hour.toString().padLeft(2, '0')}:'
                    '${_base.minute.toString().padLeft(2, '0')}',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _baseZone,
            decoration: const InputDecoration(
              labelText: 'Base timezone',
              border: OutlineInputBorder(),
            ),
            items: _allZones
                .map((zone) => DropdownMenuItem(value: zone, child: Text(zone)))
                .toList(),
            onChanged: (value) => setState(() => _baseZone = value ?? 'UTC'),
          ),
          const SizedBox(height: 16),
          Text('Participant timezones', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 2,
            children: [
              for (final zone in _allZones)
                FilterChip(
                  label: Text(zone),
                  selected: _selectedZones.contains(zone),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedZones.add(zone);
                      } else {
                        _selectedZones.remove(zone);
                      }
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Participant times',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    times.isEmpty
                        ? 'Select at least one participant timezone.'
                        : '$inBusinessHours of ${times.length} zone(s) within '
                              'business hours (09:00–17:00 Mon–Fri).',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  for (final time in times) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${time.zone} (${time.offsetLabel})',
                                  style: theme.textTheme.bodyMedium,
                                ),
                                Text(
                                  formatMeetingDateTime(time.localTime),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            time.isBusinessHours
                                ? 'Business hours'
                                : 'Off hours',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: time.isBusinessHours
                                  ? Colors.green.shade700
                                  : theme.colorScheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (time != times.last) const Divider(height: 1),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${times.length} zone(s) selected',
              '$inBusinessHours in business hours',
            ],
          ),
        ],
      ),
    );
  }
}
