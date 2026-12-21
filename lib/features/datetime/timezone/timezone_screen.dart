import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shared_widgets.dart';

enum _DstKind { us, eu, sydney, auckland }

/// Standard UTC offsets in MINUTES. DST is applied for zones listed in
/// [_dstKinds] using the current rules for those regions.
const Map<String, int> _zoneOffsets = {
  'UTC': 0,
  'America/New_York': -300,
  'America/Chicago': -360,
  'America/Denver': -420,
  'America/Los_Angeles': -480,
  'America/Mexico_City': -360,
  'America/Sao_Paulo': -180,
  'America/Argentina/Buenos_Aires': -180,
  'Europe/London': 0,
  'Europe/Paris': 60,
  'Europe/Berlin': 60,
  'Europe/Madrid': 60,
  'Europe/Rome': 60,
  'Europe/Moscow': 180,
  'Africa/Cairo': 120,
  'Africa/Johannesburg': 120,
  'Africa/Lagos': 60,
  'Asia/Karachi': 300,
  'Asia/Kolkata': 330,
  'Asia/Dubai': 240,
  'Asia/Bangkok': 420,
  'Asia/Jakarta': 420,
  'Asia/Singapore': 480,
  'Asia/Hong_Kong': 480,
  'Asia/Shanghai': 480,
  'Asia/Seoul': 540,
  'Asia/Tokyo': 540,
  'Australia/Perth': 480,
  'Australia/Sydney': 600,
  'Pacific/Auckland': 720,
};

const Map<String, _DstKind> _dstKinds = {
  'America/New_York': _DstKind.us,
  'America/Chicago': _DstKind.us,
  'America/Denver': _DstKind.us,
  'America/Los_Angeles': _DstKind.us,
  'Europe/London': _DstKind.eu,
  'Europe/Paris': _DstKind.eu,
  'Europe/Berlin': _DstKind.eu,
  'Europe/Madrid': _DstKind.eu,
  'Europe/Rome': _DstKind.eu,
  'Australia/Sydney': _DstKind.sydney,
  'Pacific/Auckland': _DstKind.auckland,
};

int _nthSunday(int year, int month, int n) {
  final firstWeekday = DateTime.utc(year, month, 1).weekday % 7; // 0=Sun
  final firstSunday = 1 + ((7 - firstWeekday) % 7);
  return firstSunday + 7 * (n - 1);
}

int _lastSunday(int year, int month) {
  final lastDay = DateTime.utc(year, month + 1, 0);
  final weekday = lastDay.weekday % 7; // 0=Sun
  return lastDay.day - weekday;
}

int _offsetFor(String zone, DateTime utc) {
  final base = _zoneOffsets[zone]!;
  final kind = _dstKinds[zone];
  if (kind == null) return base;
  final year = utc.year;
  switch (kind) {
    case _DstKind.us:
      // 2:00 local standard time on the 2nd Sunday of March, and 2:00 local
      // daylight time on the 1st Sunday of November.
      final usStart = DateTime.utc(
        year,
        3,
        _nthSunday(year, 3, 2),
      ).add(Duration(minutes: 120 - base));
      final usEnd = DateTime.utc(
        year,
        11,
        _nthSunday(year, 11, 1),
      ).add(Duration(minutes: 120 - (base + 60)));
      final usActive = !utc.isBefore(usStart) && utc.isBefore(usEnd);
      return usActive ? base + 60 : base;
    case _DstKind.eu:
      // 01:00 UTC on the last Sunday of March and October.
      final euStart = DateTime.utc(year, 3, _lastSunday(year, 3), 1);
      final euEnd = DateTime.utc(year, 10, _lastSunday(year, 10), 1);
      final euActive = !utc.isBefore(euStart) && utc.isBefore(euEnd);
      return euActive ? base + 60 : base;
    case _DstKind.sydney:
      // Southern hemisphere: first Sunday of October to first Sunday of April.
      final sydneyStart = DateTime.utc(
        year,
        10,
        _nthSunday(year, 10, 1),
        2,
      ).subtract(const Duration(hours: 10));
      final sydneyEnd = DateTime.utc(
        year,
        4,
        _nthSunday(year, 4, 1),
        3,
      ).subtract(const Duration(hours: 11));
      final sydneyActive =
          !utc.isBefore(sydneyStart) || utc.isBefore(sydneyEnd);
      return sydneyActive ? base + 60 : base;
    case _DstKind.auckland:
      final aucklandStart = DateTime.utc(
        year,
        9,
        _lastSunday(year, 9),
        2,
      ).subtract(const Duration(hours: 12));
      final aucklandEnd = DateTime.utc(
        year,
        4,
        _nthSunday(year, 4, 1),
        3,
      ).subtract(const Duration(hours: 13));
      final aucklandActive =
          !utc.isBefore(aucklandStart) || utc.isBefore(aucklandEnd);
      return aucklandActive ? base + 60 : base;
  }
}

String _offsetLabel(int minutes) {
  final sign = minutes < 0 ? '-' : '+';
  final absMinutes = minutes.abs();
  final hours = (absMinutes ~/ 60).toString().padLeft(2, '0');
  final mins = (absMinutes % 60).toString().padLeft(2, '0');
  return 'UTC$sign$hours:$mins';
}

/// Returns all supported IANA-style time zone names in sorted order.
List<String> timezoneZoneNames() => _zoneOffsets.keys.toList()..sort();

/// Returns the UTC offset in minutes for [zone] at the given [utc] instant.
int timezoneOffsetFor(String zone, DateTime utc) {
  if (!_zoneOffsets.containsKey(zone)) {
    throw ArgumentError('Unknown timezone "$zone".');
  }
  return _offsetFor(zone, utc);
}

/// Formats a UTC offset in minutes as `UTC+HH:MM` or `UTC-HH:MM`.
String timezoneOffsetLabel(int minutes) => _offsetLabel(minutes);

class TimezoneScreen extends StatefulWidget {
  const TimezoneScreen({super.key});

  @override
  State<TimezoneScreen> createState() => _TimezoneScreenState();
}

class _TimezoneScreenState extends State<TimezoneScreen> {
  DateTime _base = _nowRounded();
  String _baseZone = 'UTC';
  List<(String, DateTime, int)> _conversions = [];
  String _conversionsText = '';

  static DateTime _nowRounded() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, now.hour, now.minute);
  }

  Future<void> _pickBase() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _base,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null) return;
    if (!mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_base),
    );
    if (time == null) return;
    setState(() {
      _base = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
    _convert();
  }

  void _setNow() {
    setState(() => _base = _nowRounded());
    _convert();
  }

  void _convert() {
    // Resolve the base wall time to a UTC instant using the offset that
    // applies around that date (two passes handle DST transitions).
    final baseAsUtc = DateTime.utc(
      _base.year,
      _base.month,
      _base.day,
      _base.hour,
      _base.minute,
    );
    var baseOffset = _offsetFor(_baseZone, baseAsUtc);
    var utcInstant = baseAsUtc.subtract(Duration(minutes: baseOffset));
    baseOffset = _offsetFor(_baseZone, utcInstant);
    utcInstant = baseAsUtc.subtract(Duration(minutes: baseOffset));

    final list = <(String, DateTime, int)>[];
    final buffer = StringBuffer();
    final zones = _zoneOffsets.keys.toList()..sort();
    for (final zone in zones) {
      final offset = _offsetFor(zone, utcInstant);
      final local = utcInstant.add(Duration(minutes: offset));
      list.add((zone, local, offset));
      buffer.writeln('$zone (${_offsetLabel(offset)}): ${_format(local)}');
    }
    setState(() {
      _conversions = list;
      _conversionsText = buffer.toString().trim();
    });
  }

  String _format(DateTime dt) =>
      '${dt.year}-${_p(dt.month)}-${_p(dt.day)} ${_p(dt.hour)}:${_p(dt.minute)}';

  String _p(int v) => v.toString().padLeft(2, '0');

  @override
  void initState() {
    super.initState();
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Timezone Converter'),
        actions: [
          if (_conversionsText.isNotEmpty)
            CopyButton(text: _conversionsText, label: 'Copy all'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Base: ${_format(_base)} ($_baseZone)',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: _pickBase,
                              icon: const Icon(Icons.edit),
                              label: const Text('Pick'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _setNow,
                              icon: const Icon(Icons.schedule),
                              label: const Text('Now'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Base time zone',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            contentPadding: const EdgeInsets.all(12),
                          ),
                          child: DropdownButton<String>(
                            value: _baseZone,
                            isExpanded: true,
                            isDense: true,
                            underline: const SizedBox.shrink(),
                            items: (_zoneOffsets.keys.toList()..sort())
                                .map(
                                  (z) => DropdownMenuItem(
                                    value: z,
                                    child: Text(z),
                                  ),
                                )
                                .toList(),
                            onChanged: (z) {
                              if (z == null) return;
                              setState(() => _baseZone = z);
                              _convert();
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.amber),
                  ),
                  child: const Text(
                    'DST is applied for US, EU/UK and Australian/New Zealand '
                    'zones using standard rules. Other zones use fixed '
                    'offsets, so verify unusual historical dates.',
                    style: TextStyle(color: AppColors.amber),
                  ),
                ),
                const SizedBox(height: 16),
                for (final (zone, local, offset) in _conversions)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              zone,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _format(local),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontFamily: 'monospace',
                                ),
                              ),
                              Text(
                                _offsetLabel(offset),
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ToolStatusBar(info: ['Base: $_baseZone', 'Time: ${_format(_base)}']),
        ],
      ),
    );
  }
}
