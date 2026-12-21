import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SunriseSunsetResult {
  const SunriseSunsetResult({
    required this.date,
    required this.status,
    required this.solarNoonMinutes,
    required this.dayLengthMinutes,
    this.sunriseMinutes,
    this.sunsetMinutes,
  });

  final DateTime date;

  /// One of `normal`, `polar-day`, or `polar-night`.
  final String status;
  final double? sunriseMinutes;
  final double? sunsetMinutes;
  final double solarNoonMinutes;
  final double dayLengthMinutes;

  bool get isPolarDay => status == 'polar-day';
  bool get isPolarNight => status == 'polar-night';
  bool get isPolar => isPolarDay || isPolarNight;

  String get sunriseLabel =>
      sunriseMinutes == null ? '—' : formatClockMinutes(sunriseMinutes!);
  String get sunsetLabel =>
      sunsetMinutes == null ? '—' : formatClockMinutes(sunsetMinutes!);
  String get solarNoonLabel => formatClockMinutes(solarNoonMinutes);
  String get dayLengthLabel => formatDayLength(dayLengthMinutes);
}

String formatClockMinutes(double minutes) {
  var normalized = minutes % 1440;
  if (normalized < 0) normalized += 1440;
  var rounded = normalized.round();
  if (rounded >= 1440) rounded -= 1440;
  final hours = rounded ~/ 60;
  final mins = rounded % 60;
  return '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}';
}

String formatDayLength(double minutes) {
  final total = minutes.round();
  final hours = total ~/ 60;
  final mins = total % 60;
  if (hours == 0) return '${mins}m';
  return '${hours}h ${mins}m';
}

/// Computes approximate sunrise, sunset, solar noon, and day length using NOAA
/// solar position equations.
SunriseSunsetResult calculateSunriseSunset({
  required DateTime date,
  required double latitude,
  required double longitude,
  double timezoneOffsetHours = 0,
}) {
  if (!latitude.isFinite || latitude < -90 || latitude > 90) {
    throw ArgumentError('Latitude must be between -90 and 90 degrees.');
  }
  if (!longitude.isFinite || longitude < -180 || longitude > 180) {
    throw ArgumentError('Longitude must be between -180 and 180 degrees.');
  }
  if (!timezoneOffsetHours.isFinite ||
      timezoneOffsetHours < -14 ||
      timezoneOffsetHours > 14) {
    throw ArgumentError('Timezone offset must be between -14 and 14 hours.');
  }
  final startOfYear = DateTime.utc(date.year, 1, 1);
  final dayOfYear =
      DateTime.utc(
        date.year,
        date.month,
        date.day,
      ).difference(startOfYear).inDays +
      1;
  final gamma = 2 * math.pi / 365 * (dayOfYear - 1);
  final equationOfTime =
      229.18 *
      (0.000075 +
          0.001868 * math.cos(gamma) -
          0.032077 * math.sin(gamma) -
          0.014615 * math.cos(2 * gamma) -
          0.040849 * math.sin(2 * gamma));
  final declination =
      0.006918 -
      0.399912 * math.cos(gamma) +
      0.070257 * math.sin(gamma) -
      0.006758 * math.cos(2 * gamma) +
      0.000907 * math.sin(2 * gamma) -
      0.002697 * math.cos(3 * gamma) +
      0.00148 * math.sin(3 * gamma);
  final solarNoonMinutes =
      720 - 4 * longitude - equationOfTime + timezoneOffsetHours * 60;
  final latitudeRadians = latitude * math.pi / 180;
  final cosLatitude = math.cos(latitudeRadians);
  final normalizedDate = DateTime(date.year, date.month, date.day);
  if (cosLatitude.abs() < 1e-9) {
    final polarDay = latitude > 0 ? declination >= 0 : declination <= 0;
    return SunriseSunsetResult(
      date: normalizedDate,
      status: polarDay ? 'polar-day' : 'polar-night',
      solarNoonMinutes: solarNoonMinutes,
      dayLengthMinutes: polarDay ? 1440 : 0,
    );
  }
  final zenithRadians = 90.833 * math.pi / 180;
  final cosHourAngle =
      math.cos(zenithRadians) / (cosLatitude * math.cos(declination)) -
      math.tan(latitudeRadians) * math.tan(declination);
  if (cosHourAngle > 1) {
    return SunriseSunsetResult(
      date: normalizedDate,
      status: 'polar-night',
      solarNoonMinutes: solarNoonMinutes,
      dayLengthMinutes: 0,
    );
  }
  if (cosHourAngle < -1) {
    return SunriseSunsetResult(
      date: normalizedDate,
      status: 'polar-day',
      solarNoonMinutes: solarNoonMinutes,
      dayLengthMinutes: 1440,
    );
  }
  final hourAngleDegrees =
      math.acos(cosHourAngle.clamp(-1.0, 1.0)) * 180 / math.pi;
  return SunriseSunsetResult(
    date: normalizedDate,
    status: 'normal',
    sunriseMinutes: solarNoonMinutes - 4 * hourAngleDegrees,
    sunsetMinutes: solarNoonMinutes + 4 * hourAngleDegrees,
    solarNoonMinutes: solarNoonMinutes,
    dayLengthMinutes: 8 * hourAngleDegrees,
  );
}

class SunriseSunsetScreen extends StatefulWidget {
  const SunriseSunsetScreen({super.key});

  @override
  State<SunriseSunsetScreen> createState() => _SunriseSunsetScreenState();
}

class _SunriseSunsetScreenState extends State<SunriseSunsetScreen> {
  final _latitudeController = TextEditingController(text: '40.7128');
  final _longitudeController = TextEditingController(text: '-74.0060');
  final _timezoneController = TextEditingController(text: '-4');
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _latitudeController.dispose();
    _longitudeController.dispose();
    _timezoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    SunriseSunsetResult? result;
    var error = '';
    final latitude = double.tryParse(_latitudeController.text.trim());
    final longitude = double.tryParse(_longitudeController.text.trim());
    final timezone = double.tryParse(_timezoneController.text.trim());
    if (latitude == null || longitude == null || timezone == null) {
      error = 'Enter numeric latitude, longitude, and timezone offset.';
    } else {
      try {
        result = calculateSunriseSunset(
          date: _date,
          latitude: latitude,
          longitude: longitude,
          timezoneOffsetHours: timezone,
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final copyText = result == null
        ? ''
        : [
            'Date: ${_formatDate(_date)}',
            'Latitude: ${latitude ?? 0}, Longitude: ${longitude ?? 0}',
            'Timezone: UTC${timezone != null && timezone >= 0 ? '+' : ''}${timezone ?? 0}',
            'Sunrise: ${result.sunriseLabel}',
            'Sunset: ${result.sunsetLabel}',
            'Solar noon: ${result.solarNoonLabel}',
            'Day length: ${result.dayLengthLabel}',
          ].join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Sunrise & Sunset Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Estimate sunrise, sunset, solar noon, and day length for any date '
            'and location using NOAA solar position equations.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Date: ${_formatDate(_date)}',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today),
                label: const Text('Change date'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _latitudeController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Latitude',
              helperText: 'Decimal degrees, -90 to 90 (north positive).',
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
            decoration: const InputDecoration(
              labelText: 'Longitude',
              helperText: 'Decimal degrees, -180 to 180 (east positive).',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _timezoneController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Timezone offset (hours)',
              helperText: 'UTC offset, e.g. -4 for EDT or +5.5 for IST.',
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
          if (result != null) ...[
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
                            'Solar times',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: copyText, label: 'Times'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (result.isPolar)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          result.isPolarDay
                              ? 'Polar day — the sun stays above the horizon.'
                              : 'Polar night — the sun does not rise.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    _SolarRow(label: 'Sunrise', value: result.sunriseLabel),
                    _SolarRow(label: 'Sunset', value: result.sunsetLabel),
                    _SolarRow(
                      label: 'Solar noon',
                      value: result.solarNoonLabel,
                    ),
                    _SolarRow(
                      label: 'Day length',
                      value: result.dayLengthLabel,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ToolStatusBar(
              info: [
                '${latitude!.toStringAsFixed(4)}, ${longitude!.toStringAsFixed(4)}',
                result.status == 'normal' ? 'Normal daylight' : result.status,
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SolarRow extends StatelessWidget {
  const _SolarRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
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
