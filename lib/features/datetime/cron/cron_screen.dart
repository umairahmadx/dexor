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

  void _compute() {
    final expr = _controller.text.trim();
    final sets = _parseCron(expr);
    if (sets == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invalid cron expression')));
      setState(() {
        _runs = [];
        _runsText = '';
      });
      return;
    }

    final (minutes, hours, doms, months, dows) = sets;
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
      if (minutes.contains(candidate.minute) &&
          hours.contains(candidate.hour) &&
          doms.contains(candidate.day) &&
          months.contains(candidate.month) &&
          dows.contains(cronDow)) {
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
  (Set<int>, Set<int>, Set<int>, Set<int>, Set<int>)? _parseCron(String expr) {
    final fields = expr
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (fields.length != 5) return null;
    final allowed = RegExp(r'^[\d*,\-/]+$');
    for (final f in fields) {
      if (!allowed.hasMatch(f)) return null;
    }
    try {
      final minutes = _expand(fields[0], 0, 59);
      final hours = _expand(fields[1], 0, 23);
      final doms = _expand(fields[2], 1, 31);
      final months = _expand(fields[3], 1, 12);
      final dows = _expand(fields[4], 0, 7, dow: true);
      return (minutes, hours, doms, months, dows);
    } catch (_) {
      return null;
    }
  }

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
                  decoration: InputDecoration(
                    labelText: 'Cron expression',
                    hintText: '*/5 * * * *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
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
                      'No runs computed yet',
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
