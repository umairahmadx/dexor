import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shared_widgets.dart';

/// Static, approximate UTC offsets in MINUTES. These do NOT account for DST.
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

class TimezoneScreen extends StatefulWidget {
  const TimezoneScreen({super.key});

  @override
  State<TimezoneScreen> createState() => _TimezoneScreenState();
}

class _TimezoneScreenState extends State<TimezoneScreen> {
  DateTime _base = DateTime(2026, 1, 1, 12, 0);
  String _baseZone = 'UTC';
  List<(String, DateTime)> _conversions = [];
  String _conversionsText = '';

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

  void _convert() {
    final baseOffset = _zoneOffsets[_baseZone]!;
    // Interpret _base as wall time in the base zone, derive the true UTC instant.
    final utcInstant = _base.subtract(Duration(minutes: baseOffset));
    final list = <(String, DateTime)>[];
    final buffer = StringBuffer();
    _zoneOffsets.forEach((zone, offset) {
      final local = utcInstant.add(Duration(minutes: offset));
      list.add((zone, local));
      buffer.writeln('$zone: ${_format(local)}');
    });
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
                        const SizedBox(height: 12),
                        InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Base zone',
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
                            items: _zoneOffsets.keys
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
                    'Offsets are approximate and static. They do NOT account '
                    'for daylight saving time (DST).',
                    style: TextStyle(color: AppColors.amber),
                  ),
                ),
                const SizedBox(height: 16),
                for (final (zone, local) in _conversions)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(zone, style: theme.textTheme.bodyMedium),
                          Text(
                            _format(local),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFamily: 'monospace',
                            ),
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
