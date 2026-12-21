import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Converts a proleptic Gregorian calendar date to its Julian Day Number at
/// noon (JDN).
int gregorianToJulianDayNumber(int year, int month, int day) {
  if (month < 1 || month > 12) {
    throw ArgumentError('Month must be between 1 and 12.');
  }
  if (day < 1) {
    throw ArgumentError('Day must be at least 1.');
  }
  final daysInMonth = DateTime.utc(year, month + 1, 0).day;
  if (day > daysInMonth) {
    throw ArgumentError('Day must be valid for the given month and year.');
  }
  final a = (14 - month) ~/ 12;
  final y = year + 4800 - a;
  final m = month + 12 * a - 3;
  return day +
      (153 * m + 2) ~/ 5 +
      365 * y +
      y ~/ 4 -
      y ~/ 100 +
      y ~/ 400 -
      32045;
}

/// Converts a calendar date and time of day to a fractional Julian Day (JD).
double julianDayFromDateTime(DateTime dateTime) {
  final jdn = gregorianToJulianDayNumber(
    dateTime.year,
    dateTime.month,
    dateTime.day,
  );
  final fraction =
      (dateTime.hour +
          dateTime.minute / 60 +
          dateTime.second / 3600 +
          dateTime.millisecond / 3600000) /
      24.0;
  return jdn + fraction - 0.5;
}

/// Converts a fractional Julian Day (JD) to a UTC Gregorian date and time.
DateTime julianDayToDateTime(double julianDay) {
  if (!julianDay.isFinite || julianDay < 0 || julianDay > 5373484.5) {
    throw ArgumentError(
      'Julian day must be a finite value between 0 and 5373484.5.',
    );
  }
  final shifted = julianDay + 0.5;
  var jdn = shifted.floor();
  var totalMilliseconds = ((shifted - jdn) * 86400000).round();
  if (totalMilliseconds >= 86400000) {
    jdn += 1;
    totalMilliseconds -= 86400000;
  }
  final a = jdn + 32044;
  final b = (4 * a + 3) ~/ 146097;
  final c = a - (146097 * b) ~/ 4;
  final d = (4 * c + 3) ~/ 1461;
  final e = c - (1461 * d) ~/ 4;
  final m = (5 * e + 2) ~/ 153;
  final day = e - (153 * m + 2) ~/ 5 + 1;
  final month = m + 3 - 12 * (m ~/ 10);
  final year = 100 * b + d - 4800 + (m ~/ 10);
  return DateTime.utc(
    year,
    month,
    day,
  ).add(Duration(milliseconds: totalMilliseconds));
}

/// Returns the Modified Julian Day (MJD), where MJD = JD - 2400000.5.
double modifiedJulianDay(double julianDay) {
  if (!julianDay.isFinite) {
    throw ArgumentError('Julian day must be finite.');
  }
  return julianDay - 2400000.5;
}

String _pad(int value, [int width = 2]) => value.toString().padLeft(width, '0');

String _formatDate(DateTime value) =>
    '${_pad(value.year, 4)}-${_pad(value.month)}-${_pad(value.day)}';

String _formatTime(DateTime value) =>
    '${_pad(value.hour)}:${_pad(value.minute)}:${_pad(value.second)}';

String _formatDateTime(DateTime value) =>
    '${_formatDate(value)} ${_formatTime(value)}';

String _formatJulian(double value) => value.toStringAsFixed(5);

const List<String> _weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

class JulianDateScreen extends StatefulWidget {
  const JulianDateScreen({super.key});

  @override
  State<JulianDateScreen> createState() => _JulianDateScreenState();
}

class _JulianDateScreenState extends State<JulianDateScreen> {
  final _jdController = TextEditingController(text: '2451545.0');
  DateTime _dateTime = DateTime.utc(2000, 1, 1, 12);
  bool _dateToJulian = true;

  @override
  void dispose() {
    _jdController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_dateTime.year, _dateTime.month, _dateTime.day),
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime.utc(
        picked.year,
        picked.month,
        picked.day,
        _dateTime.hour,
        _dateTime.minute,
        _dateTime.second,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime.utc(
        _dateTime.year,
        _dateTime.month,
        _dateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final julianDay = julianDayFromDateTime(_dateTime);
    final mjd = modifiedJulianDay(julianDay);
    DateTime? converted;
    double? parsedJd;
    var error = '';
    if (!_dateToJulian) {
      parsedJd = double.tryParse(_jdController.text.trim());
      if (parsedJd == null) {
        error = 'Enter a valid Julian day number.';
      } else {
        try {
          converted = julianDayToDateTime(parsedJd);
        } on ArgumentError catch (exception) {
          error = '${exception.message}';
        }
      }
    }
    final copyText = _dateToJulian
        ? 'Gregorian: ${_formatDateTime(_dateTime)}\n'
              'Julian Day (JD): ${_formatJulian(julianDay)}\n'
              'Modified Julian Day (MJD): ${_formatJulian(mjd)}'
        : converted == null
        ? ''
        : 'Julian Day (JD): ${_formatJulian(parsedJd!)}\n'
              'Gregorian: ${_formatDateTime(converted)}\n'
              'Weekday: ${_weekdayNames[converted.weekday - 1]}';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Julian Date Converter'),
        actions: [
          if (copyText.isNotEmpty) CopyButton(text: copyText, label: 'Result'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert proleptic Gregorian calendar dates and times to Julian '
            'Day numbers (JD and MJD) and back. JD 2451545.0 corresponds to '
            '2000-01-01 12:00.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<bool>(
            isExpanded: true,
            initialValue: _dateToJulian,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: true, child: Text('Date → Julian Day')),
              DropdownMenuItem(value: false, child: Text('Julian Day → Date')),
            ],
            onChanged: (value) {
              setState(() {
                _dateToJulian = value ?? true;
                error = '';
              });
            },
          ),
          const SizedBox(height: 12),
          if (_dateToJulian) ...[
            Row(
              children: [
                Text('Date', style: theme.textTheme.labelLarge),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(_formatDate(_dateTime)),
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
                    label: Text(_formatTime(_dateTime)),
                  ),
                ),
              ],
            ),
          ] else ...[
            TextField(
              controller: _jdController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) {
                if (error.isNotEmpty) setState(() => error = '');
              },
              decoration: const InputDecoration(
                labelText: 'Julian Day',
                helperText: 'Fractional JD, e.g. 2451545.0',
                border: OutlineInputBorder(),
              ),
            ),
          ],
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
          if (_dateToJulian)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Julian Day values',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _JulianRow(
                      label: 'Julian Day (JD)',
                      value: _formatJulian(julianDay),
                    ),
                    _JulianRow(
                      label: 'Modified Julian Day (MJD)',
                      value: _formatJulian(mjd),
                    ),
                    _JulianRow(
                      label: 'Gregorian',
                      value: _formatDateTime(_dateTime),
                    ),
                  ],
                ),
              ),
            )
          else if (converted != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Converted date',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _JulianRow(
                      label: 'Gregorian',
                      value: _formatDateTime(converted),
                    ),
                    _JulianRow(
                      label: 'Weekday',
                      value: _weekdayNames[converted.weekday - 1],
                    ),
                    _JulianRow(
                      label: 'Modified Julian Day (MJD)',
                      value: _formatJulian(modifiedJulianDay(parsedJd!)),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _dateToJulian
                  ? 'Calendar date → JD/MJD'
                  : error.isEmpty
                  ? 'JD → Gregorian date'
                  : 'Invalid Julian day',
            ],
          ),
        ],
      ),
    );
  }
}

class _JulianRow extends StatelessWidget {
  const _JulianRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
          const SizedBox(width: 12),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
