import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

double _normalizeSiderealDegrees(double degrees) {
  final normalized = degrees % 360.0;
  return normalized < 0 ? normalized + 360.0 : normalized;
}

/// Converts a UTC DateTime to Julian Date.
double julianDateUtc(DateTime utc) {
  final date = utc.toUtc();
  final year = date.year;
  final month = date.month;
  final day =
      date.day +
      (date.hour +
              date.minute / 60.0 +
              date.second / 3600.0 +
              date.millisecond / 3600000.0 +
              date.microsecond / 1000000000.0) /
          24.0;
  final adjustedYear = month <= 2 ? year - 1 : year;
  final adjustedMonth = month <= 2 ? month + 12 : month;
  final a = (adjustedYear / 100.0).floor();
  final b = 2 - a + (a / 4.0).floor();
  return (365.25 * (adjustedYear + 4716)).floor() +
      (30.6001 * (adjustedMonth + 1)).floor() +
      day +
      b -
      1524.5;
}

/// Computes Greenwich Mean Sidereal Time in degrees for a UTC instant.
double gmstDegrees(DateTime utc) {
  final julianDate = julianDateUtc(utc);
  final d = julianDate - 2451545.0;
  final t = d / 36525.0;
  final value =
      280.46061837 +
      360.98564736629 * d +
      0.000387933 * t * t -
      t * t * t / 38710000.0;
  return _normalizeSiderealDegrees(value);
}

/// Computes local mean sidereal time in degrees (longitude east-positive).
double localSiderealDegrees(DateTime utc, double longitudeDegrees) {
  if (!longitudeDegrees.isFinite ||
      longitudeDegrees < -180 ||
      longitudeDegrees > 180) {
    throw ArgumentError('Longitude must be between -180 and 180 degrees.');
  }
  return _normalizeSiderealDegrees(gmstDegrees(utc) + longitudeDegrees);
}

/// Formats a sidereal angle in degrees as HH:MM:SS sidereal time.
String formatSiderealTime(double degrees) {
  if (!degrees.isFinite) {
    throw ArgumentError('Sidereal angle must be finite.');
  }
  final normalized = _normalizeSiderealDegrees(degrees);
  var totalSeconds = (normalized / 15.0 * 3600.0).round();
  if (totalSeconds >= 86400) totalSeconds = 0;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  String pad2(int value) => value.toString().padLeft(2, '0');
  return '${pad2(hours)}:${pad2(minutes)}:${pad2(seconds)}';
}

class SiderealTimeResult {
  const SiderealTimeResult({
    required this.julianDate,
    required this.gmstDegrees,
    required this.lstDegrees,
  });

  final double julianDate;
  final double gmstDegrees;
  final double lstDegrees;

  String get gmstTime => formatSiderealTime(gmstDegrees);
  String get lstTime => formatSiderealTime(lstDegrees);
}

SiderealTimeResult calculateSiderealTime(
  DateTime utc,
  double longitudeDegrees,
) {
  return SiderealTimeResult(
    julianDate: julianDateUtc(utc),
    gmstDegrees: gmstDegrees(utc),
    lstDegrees: localSiderealDegrees(utc, longitudeDegrees),
  );
}

DateTime _parseUtcInput(String input) {
  final trimmed = input.trim();
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})(?::(\d{2}))?$',
  ).firstMatch(trimmed);
  if (match == null) {
    throw FormatException(
      'Expected UTC date and time as yyyy-mm-dd HH:mm or yyyy-mm-dd HH:mm:ss, got "$input".',
    );
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = int.tryParse(match.group(6) ?? '0') ?? 0;
  if (hour > 23 || minute > 59 || second > 59) {
    throw const FormatException('Invalid UTC time.');
  }
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw const FormatException('Invalid UTC date.');
  }
  return DateTime.utc(year, month, day, hour, minute, second);
}

class SiderealTimeScreen extends StatefulWidget {
  const SiderealTimeScreen({super.key});

  @override
  State<SiderealTimeScreen> createState() => _SiderealTimeScreenState();
}

class _SiderealTimeScreenState extends State<SiderealTimeScreen> {
  final _dateTimeController = TextEditingController(text: '2000-01-01 12:00');
  final _longitudeController = TextEditingController(text: '0');

  @override
  void dispose() {
    _dateTimeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    SiderealTimeResult? result;
    var error = '';
    try {
      final utc = _parseUtcInput(_dateTimeController.text);
      final longitude = double.tryParse(_longitudeController.text.trim());
      if (longitude == null ||
          !longitude.isFinite ||
          longitude < -180 ||
          longitude > 180) {
        throw const FormatException(
          'Longitude must be a number between -180 and 180.',
        );
      }
      result = calculateSiderealTime(utc, longitude);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Sidereal Time Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Calculate Julian Date, Greenwich Mean Sidereal Time, and local '
            'sidereal time for a UTC instant and east-positive longitude.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _dateTimeController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'UTC date and time',
              hintText: 'yyyy-mm-dd HH:mm',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _longitudeController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Longitude (degrees east)',
              border: OutlineInputBorder(),
            ),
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Sidereal time',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (result != null)
                        CopyButton(
                          text:
                              'JD ${result.julianDate.toStringAsFixed(6)}\n'
                              'GMST ${result.gmstDegrees.toStringAsFixed(4)}° ${result.gmstTime}\n'
                              'LST ${result.lstDegrees.toStringAsFixed(4)}° ${result.lstTime}',
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (result != null) ...[
                    _SiderealRow(
                      label: 'Julian Date',
                      value: result.julianDate.toStringAsFixed(6),
                    ),
                    _SiderealRow(
                      label: 'GMST',
                      value:
                          '${result.gmstDegrees.toStringAsFixed(4)}° / ${result.gmstTime}',
                    ),
                    _SiderealRow(
                      label: 'LST',
                      value:
                          '${result.lstDegrees.toStringAsFixed(4)}° / ${result.lstTime}',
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

class _SiderealRow extends StatelessWidget {
  const _SiderealRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}
