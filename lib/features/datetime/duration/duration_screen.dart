import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class DurationScreen extends StatefulWidget {
  const DurationScreen({super.key});

  @override
  State<DurationScreen> createState() => _DurationScreenState();
}

class _DurationScreenState extends State<DurationScreen> {
  DateTime _start = DateTime(2026, 1, 1, 9, 0);
  DateTime _end = DateTime(2026, 1, 3, 14, 30);
  DateTime? _addStart;
  final _addDays = TextEditingController(text: '0');
  final _addHours = TextEditingController(text: '0');
  final _addMinutes = TextEditingController(text: '0');
  DateTime? _addedResult;

  @override
  void dispose() {
    _addDays.dispose();
    _addHours.dispose();
    _addMinutes.dispose();
    super.dispose();
  }

  String _fmt(DateTime dt) =>
      '${dt.year}-${_p(dt.month)}-${_p(dt.day)} ${_p(dt.hour)}:${_p(dt.minute)}';

  String _p(int v) => v.toString().padLeft(2, '0');

  Future<void> _pick(bool isStart) async {
    final current = isStart ? _start : _end;
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (date == null) return;
    if (!mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null) return;
    setState(() {
      final picked = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _pickAddStart() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _addStart ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (date == null) return;
    if (!mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_addStart ?? DateTime.now()),
    );
    if (time == null) return;
    setState(() {
      _addStart = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _addDuration() {
    if (_addStart == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pick a start time first')));
      return;
    }
    final d = int.tryParse(_addDays.text) ?? 0;
    final h = int.tryParse(_addHours.text) ?? 0;
    final m = int.tryParse(_addMinutes.text) ?? 0;
    setState(() {
      _addedResult = _addStart!.add(Duration(days: d, hours: h, minutes: m));
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final diff = _end.difference(_start);
    final total = diff.abs();
    final negative = diff.isNegative;
    final days = total.inDays;
    final hours = total.inHours % 24;
    final minutes = total.inMinutes % 60;
    final seconds = total.inSeconds % 60;
    final totalSeconds = total.inSeconds;
    final totalHours = (totalSeconds / 3600).toStringAsFixed(2);

    final breakdown =
        '${days}d ${hours}h ${minutes}m ${seconds}s'
        '${negative ? ' (negative)' : ''}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Duration Calculator'),
        actions: [CopyButton(text: breakdown, label: 'Copy')],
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
                      children: [
                        _PickerRow(
                          label: 'Start',
                          value: _fmt(_start),
                          onPressed: () => _pick(true),
                        ),
                        const SizedBox(height: 8),
                        _PickerRow(
                          label: 'End',
                          value: _fmt(_end),
                          onPressed: () => _pick(false),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Difference',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          breakdown,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Total seconds: $totalSeconds',
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          'Total hours: $totalHours',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add duration to start',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _PickerRow(
                          label: 'Start',
                          value: _addStart == null
                              ? 'not set'
                              : _fmt(_addStart!),
                          onPressed: _pickAddStart,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _addDays,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Days',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.all(12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                controller: _addHours,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Hours',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.all(12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                controller: _addMinutes,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Minutes',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.all(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: _addDuration,
                          icon: const Icon(Icons.add),
                          label: const Text('Add'),
                        ),
                        if (_addedResult != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Result: ${_fmt(_addedResult!)}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          ToolStatusBar(info: ['Total seconds: $totalSeconds', 'Days: $days']),
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.label,
    required this.value,
    required this.onPressed,
  });

  final String label;
  final String value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelSmall),
              const SizedBox(height: 4),
              Text(
                value,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
        FilledButton.tonalIcon(
          onPressed: onPressed,
          icon: const Icon(Icons.edit),
          label: const Text('Pick'),
        ),
      ],
    );
  }
}
