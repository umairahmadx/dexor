import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class CronScreen extends StatefulWidget {
  const CronScreen({super.key});

  @override
  State<CronScreen> createState() => _CronScreenState();
}

class _CronScreenState extends State<CronScreen> {
  final _controller = TextEditingController(text: '*/5 * * * *');
  List<DateTime> _runs = [];
  String _runsText = '';
  String _error = '';

  static const Map<String, String> _monthNames = {
    'JAN': '1',
    'FEB': '2',
    'MAR': '3',
    'APR': '4',
    'MAY': '5',
    'JUN': '6',
    'JUL': '7',
    'AUG': '8',
    'SEP': '9',
    'OCT': '10',
    'NOV': '11',
    'DEC': '12',
  };

  static const Map<String, String> _dayNames = {
    'SUN': '0',
    'MON': '1',
    'TUE': '2',
    'WED': '3',
    'THU': '4',
    'FRI': '5',
    'SAT': '6',
  };

  static const Map<String, String> _macros = {
    '@yearly': '0 0 1 1 *',
    '@annually': '0 0 1 1 *',
    '@monthly': '0 0 1 * *',
    '@weekly': '0 0 * * 0',
    '@daily': '0 0 * * *',
    '@midnight': '0 0 * * *',
    '@hourly': '0 * * * *',
  };

  @override
  void initState() {
    super.initState();
    _compute();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _normalize(String expression) {
    final trimmed = expression.trim().toLowerCase();
    if (trimmed.startsWith('@')) {
      return _macros[trimmed] ?? trimmed;
    }
    return trimmed.toUpperCase();
  }

  String _replaceNames(String field, Map<String, String> names) {
    var result = field.toUpperCase();
    names.forEach((name, value) {
      result = result.replaceAll(name, value);
    });
    return result;
  }

  (Set<int>, Set<int>, Set<int>, Set<int>, Set<int>, bool, bool)? _parseCron(
    String expr,
  ) {
    final fields = _normalize(expr)
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (fields.length != 5) return null;
    final allowed = RegExp(r'^[\d*,\-/A-Za-z]+$');
    for (final f in fields) {
      if (!allowed.hasMatch(f)) return null;
    }
    try {
      final monthField = _replaceNames(fields[3], _monthNames);
      final dowField = _replaceNames(fields[4], _dayNames);
      final minutes = _expand(fields[0], 0, 59);
      final hours = _expand(fields[1], 0, 23);
      final doms = _expand(fields[2], 1, 31);
      final months = _expand(monthField, 1, 12);
      final dows = _expand(dowField, 0, 7, dow: true);
      final domRestricted = fields[2] != '*' && !fields[2].startsWith('*/');
      final dowRestricted = dowField != '*' && !dowField.startsWith('*/');
      return (minutes, hours, doms, months, dows, domRestricted, dowRestricted);
    } catch (_) {
      return null;
    }
  }

  void _compute() {
    final expr = _controller.text.trim();
    final sets = _parseCron(expr);
    if (sets == null) {
      setState(() {
        _runs = [];
        _runsText = '';
        _error = 'Invalid cron expression. Expected 5 fields or an @macro.';
      });
      return;
    }

    final (minutes, hours, doms, months, dows, domRestricted, dowRestricted) =
        sets;
    final now = DateTime.now();
    var candidate = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    ).add(const Duration(minutes: 1));
    final limit = candidate.add(const Duration(days: 365 * 5));

    final results = <DateTime>[];
    while (candidate.isBefore(limit) && results.length < 10) {
      final cronDow = candidate.weekday % 7; // 0 = Sunday
      final monthMatches = months.contains(candidate.month);
      final domMatches = doms.contains(candidate.day);
      final dowMatches = dows.contains(cronDow);
      final bool dayMatches;
      if (domRestricted && dowRestricted) {
        dayMatches = domMatches || dowMatches;
      } else if (domRestricted) {
        dayMatches = domMatches;
      } else if (dowRestricted) {
        dayMatches = dowMatches;
      } else {
        dayMatches = true;
      }
      if (minutes.contains(candidate.minute) &&
          hours.contains(candidate.hour) &&
          monthMatches &&
          dayMatches) {
        results.add(candidate);
      }
      candidate = candidate.add(const Duration(minutes: 1));
    }

    final buffer = StringBuffer();
    for (final r in results) {
      buffer.writeln(_format(r));
    }

    setState(() {
      _runs = results;
      _runsText = buffer.toString().trim();
      _error = results.isEmpty
          ? 'No upcoming runs found in the next 5 years.'
          : '';
    });
  }

  String _format(DateTime dt) {
    final local =
        '${dt.year}-${_p(dt.month)}-${_p(dt.day)} ${_p(dt.hour)}:${_p(dt.minute)}';
    final utc = dt.toUtc();
    final utcStr =
        '${utc.year}-${_p(utc.month)}-${_p(utc.day)} ${_p(utc.hour)}:${_p(utc.minute)}';
    return '$local (local) / $utcStr UTC';
  }

  String _p(int v) => v.toString().padLeft(2, '0');

  /// Returns the five field value-sets, or null if the expression is invalid.
  Set<int> _expand(String field, int min, int max, {bool dow = false}) {
    final result = <int>{};
    for (final part in field.split(',')) {
      if (part.isEmpty) throw const FormatException('empty part');
      var rangePart = part;
      var step = 1;
      if (part.contains('/')) {
        final segs = part.split('/');
        if (segs.length != 2) throw const FormatException('bad step');
        rangePart = segs[0];
        step = int.parse(segs[1]);
        if (step <= 0) throw const FormatException('bad step');
      }
      late int start;
      late int end;
      if (rangePart == '*') {
        start = min;
        end = max;
      } else if (rangePart.contains('-')) {
        final segs = rangePart.split('-');
        if (segs.length != 2) throw const FormatException('bad range');
        start = int.parse(segs[0]);
        end = int.parse(segs[1]);
      } else {
        start = int.parse(rangePart);
        end = part.contains('/') ? max : start;
      }
      if (start < min || end > max || start > end) {
        throw const FormatException('out of range');
      }
      for (var v = start; v <= end; v += step) {
        result.add(v);
      }
    }
    if (dow) {
      // 7 == 0 in cron day-of-week.
      if (result.contains(7)) {
        result.remove(7);
        result.add(0);
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cron Parser'),
        actions: [
          if (_runsText.isNotEmpty) CopyButton(text: _runsText, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _controller,
                  onFieldSubmitted: (_) => _compute(),
                  decoration: InputDecoration(
                    labelText: 'Cron expression',
                    hintText: '*/5 * * * * or @daily',
                    helperText: 'Supports *, ranges, lists, steps, JAN-DEC, SUN-SAT and @macros.',
                    errorText: _error.isEmpty ? null : _error,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in const [
                      '*/5 * * * *',
                      '0 * * * *',
                      '0 9 * * MON-FRI',
                      '@daily',
                      '@weekly',
                      '@monthly',
                    ])
                      ActionChip(
                        label: Text(preset),
                        onPressed: () {
                          _controller.text = preset;
                          _compute();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _compute,
                  icon: const Icon(Icons.schedule),
                  label: const Text('Compute next runs'),
                ),
                const SizedBox(height: 16),
                if (_runs.isEmpty)
                  Center(
                    child: Text(
                      _error.isEmpty ? 'No runs computed yet' : _error,
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                else
                  for (final r in _runs)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _format(r),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          ToolStatusBar(info: ['Runs: ${_runs.length}']),
        ],
      ),
    );
  }
}
