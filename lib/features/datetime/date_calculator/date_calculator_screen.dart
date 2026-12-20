import 'package:flutter/material.dart';

DateTime _dateOnly(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

int daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;

/// Adds [days] calendar days and returns a normalized UTC date.
DateTime addDays(DateTime date, int days) =>
    _dateOnly(date).add(Duration(days: days));

/// Adds [months] calendar months, clamping the day to the target month length.
DateTime addMonths(DateTime date, int months) {
  final totalMonths = date.year * 12 + (date.month - 1) + months;
  final year = totalMonths ~/ 12;
  final month = totalMonths % 12 + 1;
  final day = date.day > daysInMonth(year, month)
      ? daysInMonth(year, month)
      : date.day;
  return DateTime.utc(year, month, day);
}

/// Adds [years] calendar years, clamping leap-day dates to Feb 28.
DateTime addYears(DateTime date, int years) => addMonths(date, years * 12);

/// Adds [days] business days (Monday–Friday), skipping weekends.
DateTime addBusinessDays(DateTime date, int days) {
  var current = _dateOnly(date);
  var remaining = days;
  while (remaining != 0) {
    if (remaining > 0) {
      current = current.add(const Duration(days: 1));
      if (current.weekday <= DateTime.friday) remaining--;
    } else {
      current = current.subtract(const Duration(days: 1));
      if (current.weekday <= DateTime.friday) remaining++;
    }
  }
  return current;
}

/// Absolute number of calendar days between [a] and [b].
int daysBetween(DateTime a, DateTime b) {
  final first = _dateOnly(a);
  final second = _dateOnly(b);
  return second.difference(first).inDays.abs();
}

/// Number of weekdays (Monday–Friday) between [a] and [b], inclusive of both
/// endpoints.
int weekdaysBetween(DateTime a, DateTime b) {
  var start = _dateOnly(a);
  var end = _dateOnly(b);
  if (start.isAfter(end)) {
    final swap = start;
    start = end;
    end = swap;
  }
  var count = 0;
  var current = start;
  while (!current.isAfter(end)) {
    if (current.weekday <= DateTime.friday) count++;
    current = current.add(const Duration(days: 1));
  }
  return count;
}

String formatDate(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

String weekdayName(DateTime date) {
  const names = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return names[date.weekday - 1];
}

class DateCalculatorScreen extends StatefulWidget {
  const DateCalculatorScreen({super.key});

  @override
  State<DateCalculatorScreen> createState() => _DateCalculatorScreenState();
}

class _DateCalculatorScreenState extends State<DateCalculatorScreen> {
  final _amountController = TextEditingController(text: '30');
  late DateTime _startDate;
  late DateTime _endDate;
  late DateTime _baseDate;
  String _unit = 'Days';
  bool _add = true;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _startDate = DateTime(today.year, today.month, today.day);
    _endDate = _startDate.add(const Duration(days: 30));
    _baseDate = _startDate;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(
    String label,
    DateTime initial,
    ValueChanged<DateTime> onPicked,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      helpText: 'Select $label',
    );
    if (picked == null) return;
    setState(() => onPicked(DateTime(picked.year, picked.month, picked.day)));
  }

  DateTime? _calculateBase() {
    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null || amount < 0) return null;
    final signed = _add ? amount : -amount;
    return switch (_unit) {
      'Business days' => addBusinessDays(_baseDate, signed),
      'Weeks' => addDays(_baseDate, signed * 7),
      'Months' => addMonths(_baseDate, signed),
      'Years' => addYears(_baseDate, signed),
      _ => addDays(_baseDate, signed),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalDays = daysBetween(_startDate, _endDate);
    final weeks = totalDays ~/ 7;
    final remainingDays = totalDays % 7;
    final weekdays = weekdaysBetween(_startDate, _endDate);
    final amountValid =
        int.tryParse(_amountController.text.trim()) != null &&
        int.parse(_amountController.text.trim()) >= 0;
    final resultDate = _calculateBase();

    return Scaffold(
      appBar: AppBar(title: const Text('Date Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Date Difference',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Start date',
                              style: theme.textTheme.labelMedium,
                            ),
                            const SizedBox(height: 6),
                            OutlinedButton.icon(
                              onPressed: () => _pickDate(
                                'start date',
                                _startDate,
                                (date) => _startDate = date,
                              ),
                              icon: const Icon(Icons.calendar_today),
                              label: Text(formatDate(_startDate)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'End date',
                              style: theme.textTheme.labelMedium,
                            ),
                            const SizedBox(height: 6),
                            OutlinedButton.icon(
                              onPressed: () => _pickDate(
                                'end date',
                                _endDate,
                                (date) => _endDate = date,
                              ),
                              icon: const Icon(Icons.event),
                              label: Text(formatDate(_endDate)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _ResultRow(label: 'Total days', value: '$totalDays'),
                  _ResultRow(
                    label: 'Weeks',
                    value: '$weeks wk $remainingDays d',
                  ),
                  _ResultRow(label: 'Weekdays (inclusive)', value: '$weekdays'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Add or Subtract',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Base date',
                              style: theme.textTheme.labelMedium,
                            ),
                            const SizedBox(height: 6),
                            OutlinedButton.icon(
                              onPressed: () => _pickDate(
                                'base date',
                                _baseDate,
                                (date) => _baseDate = date,
                              ),
                              icon: const Icon(Icons.calendar_month),
                              label: Text(formatDate(_baseDate)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Amount',
                            border: const OutlineInputBorder(),
                            errorText: amountValid ? null : 'Enter 0 or more',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _unit,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Days', child: Text('Days')),
                      DropdownMenuItem(
                        value: 'Business days',
                        child: Text('Business days (Mon–Fri)'),
                      ),
                      DropdownMenuItem(value: 'Weeks', child: Text('Weeks')),
                      DropdownMenuItem(value: 'Months', child: Text('Months')),
                      DropdownMenuItem(value: 'Years', child: Text('Years')),
                    ],
                    onChanged: (value) =>
                        setState(() => _unit = value ?? 'Days'),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('Add')),
                      ButtonSegment(value: false, label: Text('Subtract')),
                    ],
                    selected: {_add},
                    onSelectionChanged: (selection) =>
                        setState(() => _add = selection.first),
                  ),
                  const SizedBox(height: 16),
                  if (resultDate == null)
                    Text(
                      'Enter a valid amount to calculate the date.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    Text('Result date', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 4),
                    SelectableText(
                      '${formatDate(resultDate)} (${weekdayName(resultDate)})',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
