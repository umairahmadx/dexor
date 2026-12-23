import 'package:flutter/material.dart';

class DateRangeOverlapResult {
  const DateRangeOverlapResult({
    required this.firstDays,
    required this.secondDays,
    required this.unionStart,
    required this.unionEnd,
    required this.spanDays,
    required this.overlapStart,
    required this.overlapEnd,
    required this.overlapDays,
    required this.gapDays,
    required this.combinedDays,
  });

  final int firstDays;
  final int secondDays;
  final DateTime unionStart;
  final DateTime unionEnd;
  final int spanDays;
  final DateTime? overlapStart;
  final DateTime? overlapEnd;
  final int overlapDays;
  final int gapDays;
  final int combinedDays;

  bool get overlaps => overlapDays > 0;
}

DateTime parseDateRangeDate(String input) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(input.trim());
  if (match == null) {
    throw FormatException('Expected date in yyyy-mm-dd format, got "$input".');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw FormatException('Invalid date "$input".');
  }
  return date;
}

String formatDateRangeDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

DateTime _dateOnly(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

int _inclusiveDays(DateTime start, DateTime end) =>
    end.difference(start).inDays + 1;

/// Computes overlap, gap, union span, and coverage for two date ranges.
DateRangeOverlapResult compareDateRanges(
  DateTime firstStart,
  DateTime firstEnd,
  DateTime secondStart,
  DateTime secondEnd,
) {
  final aStart = _dateOnly(firstStart);
  final aEnd = _dateOnly(firstEnd);
  final bStart = _dateOnly(secondStart);
  final bEnd = _dateOnly(secondEnd);
  if (aEnd.isBefore(aStart)) {
    throw ArgumentError('Range A end must not be before its start.');
  }
  if (bEnd.isBefore(bStart)) {
    throw ArgumentError('Range B end must not be before its start.');
  }
  final firstDays = _inclusiveDays(aStart, aEnd);
  final secondDays = _inclusiveDays(bStart, bEnd);
  final unionStart = aStart.isBefore(bStart) ? aStart : bStart;
  final unionEnd = aEnd.isAfter(bEnd) ? aEnd : bEnd;
  final spanDays = _inclusiveDays(unionStart, unionEnd);
  final overlapStart = aStart.isAfter(bStart) ? aStart : bStart;
  final overlapEnd = aEnd.isBefore(bEnd) ? aEnd : bEnd;
  final overlaps = !overlapEnd.isBefore(overlapStart);
  final overlapDays = overlaps ? _inclusiveDays(overlapStart, overlapEnd) : 0;
  final gapDays = overlaps
      ? 0
      : (overlapStart.difference(overlapEnd).inDays - 1)
            .clamp(0, 1 << 30)
            .toInt();
  return DateRangeOverlapResult(
    firstDays: firstDays,
    secondDays: secondDays,
    unionStart: unionStart,
    unionEnd: unionEnd,
    spanDays: spanDays,
    overlapStart: overlaps ? overlapStart : null,
    overlapEnd: overlaps ? overlapEnd : null,
    overlapDays: overlapDays,
    gapDays: gapDays,
    combinedDays: firstDays + secondDays - overlapDays,
  );
}

class DateRangeOverlapScreen extends StatefulWidget {
  const DateRangeOverlapScreen({super.key});

  @override
  State<DateRangeOverlapScreen> createState() => _DateRangeOverlapScreenState();
}

class _DateRangeOverlapScreenState extends State<DateRangeOverlapScreen> {
  final _aStartController = TextEditingController(text: '2024-01-01');
  final _aEndController = TextEditingController(text: '2024-01-31');
  final _bStartController = TextEditingController(text: '2024-01-20');
  final _bEndController = TextEditingController(text: '2024-02-10');

  @override
  void dispose() {
    _aStartController.dispose();
    _aEndController.dispose();
    _bStartController.dispose();
    _bEndController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    DateRangeOverlapResult? result;
    var error = '';
    try {
      result = compareDateRanges(
        parseDateRangeDate(_aStartController.text),
        parseDateRangeDate(_aEndController.text),
        parseDateRangeDate(_bStartController.text),
        parseDateRangeDate(_bEndController.text),
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Date Range Overlap Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compare two inclusive date ranges to find their overlap, union '
            'span, gap days, and combined coverage.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aStartController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Range A start',
                    hintText: 'yyyy-mm-dd',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _aEndController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Range A end',
                    hintText: 'yyyy-mm-dd',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _bStartController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Range B start',
                    hintText: 'yyyy-mm-dd',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _bEndController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Range B end',
                    hintText: 'yyyy-mm-dd',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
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
                  Text(
                    'Range overlap',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (result != null) ...[
                    Text('Range A: ${result.firstDays} day(s)'),
                    Text('Range B: ${result.secondDays} day(s)'),
                    Text(
                      result.overlaps
                          ? 'Overlap: '
                                '${formatDateRangeDate(result.overlapStart!)} → '
                                '${formatDateRangeDate(result.overlapEnd!)} '
                                '(${result.overlapDays} day(s))'
                          : 'Overlap: none (${result.gapDays} gap day(s))',
                    ),
                    Text(
                      'Union span: '
                      '${formatDateRangeDate(result.unionStart)} → '
                      '${formatDateRangeDate(result.unionEnd)} '
                      '(${result.spanDays} day(s))',
                    ),
                    Text('Combined covered days: ${result.combinedDays}'),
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
