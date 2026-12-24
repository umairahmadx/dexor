import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const String _geohashAlphabet = '0123456789bcdefghjkmnpqrstuvwxyz';

class GeohashResult {
  const GeohashResult({
    required this.geohash,
    required this.latitude,
    required this.longitude,
    required this.minLatitude,
    required this.maxLatitude,
    required this.minLongitude,
    required this.maxLongitude,
  });

  final String geohash;
  final double latitude;
  final double longitude;
  final double minLatitude;
  final double maxLatitude;
  final double minLongitude;
  final double maxLongitude;

  int get precision => geohash.length;

  String get boundsLabel =>
      '${minLatitude.toStringAsFixed(6)}, '
      '${minLongitude.toStringAsFixed(6)} to '
      '${maxLatitude.toStringAsFixed(6)}, '
      '${maxLongitude.toStringAsFixed(6)}';
}

double _validateCoordinate(double value, {required bool latitude}) {
  final limit = latitude ? 90.0 : 180.0;
  final label = latitude ? 'Latitude' : 'Longitude';
  if (!value.isFinite || value < -limit || value > limit) {
    throw FormatException('$label must be between -$limit and $limit.');
  }
  return value == 0 ? 0.0 : value;
}

double _parseCoordinate(String input, {required bool latitude}) {
  final label = latitude ? 'Latitude' : 'Longitude';
  var text = input.trim();
  if (text.isEmpty) {
    throw FormatException('$label is required.');
  }
  text = text
      .replaceAll('′', "'")
      .replaceAll('’', "'")
      .replaceAll('″', '"')
      .replaceAll('”', '"');
  String? hemisphere;
  final startMatch = RegExp(
    r'^([NSEW])\s*',
    caseSensitive: false,
  ).firstMatch(text);
  if (startMatch != null) {
    hemisphere = startMatch.group(1)!.toUpperCase();
    text = text.substring(startMatch.end).trim();
  } else {
    final endMatch = RegExp(
      r'\s*([NSEW])\s*$',
      caseSensitive: false,
    ).firstMatch(text);
    if (endMatch != null) {
      hemisphere = endMatch.group(1)!.toUpperCase();
      text = text.substring(0, endMatch.start).trim();
    }
  }
  var negativeSign = false;
  if (text.startsWith('-')) {
    negativeSign = true;
    text = text.substring(1).trim();
  } else if (text.startsWith('+')) {
    text = text.substring(1).trim();
  }
  if (text.isEmpty) {
    throw FormatException('Enter a valid $label value.');
  }
  double value;
  if (RegExp(r'^\d+(?:\.\d+)?$').hasMatch(text)) {
    final parsed = double.tryParse(text);
    if (parsed == null || !parsed.isFinite) {
      throw FormatException('Enter a valid $label value.');
    }
    value = negativeSign ? -parsed : parsed;
  } else {
    final match = RegExp(
      r'''^(\d+(?:\.\d+)?)\s*(?:°|deg|d)?\s*(?:(\d+(?:\.\d+)?)\s*(?:'|min|m)?\s*)?(?:(\d+(?:\.\d+)?)\s*(?:"|sec|s)?)?$''',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) {
      throw FormatException('Enter a valid $label value or DMS coordinate.');
    }
    final degrees = double.parse(match.group(1)!);
    final minutes = match.group(2) == null
        ? 0.0
        : double.parse(match.group(2)!);
    final seconds = match.group(3) == null
        ? 0.0
        : double.parse(match.group(3)!);
    if (degrees != degrees.roundToDouble() &&
        (match.group(2) != null || match.group(3) != null)) {
      throw const FormatException(
        'Degrees must be a whole number when minutes or seconds are present.',
      );
    }
    if (minutes >= 60 || seconds >= 60) {
      throw const FormatException('DMS minutes and seconds must be below 60.');
    }
    value = degrees + minutes / 60 + seconds / 3600;
    if (negativeSign) value = -value;
  }
  if (hemisphere != null) {
    if (latitude && hemisphere != 'N' && hemisphere != 'S') {
      throw const FormatException('Latitude must use N or S hemisphere.');
    }
    if (!latitude && hemisphere != 'E' && hemisphere != 'W') {
      throw const FormatException('Longitude must use E or W hemisphere.');
    }
    final hemiNegative = hemisphere == 'S' || hemisphere == 'W';
    if (negativeSign && !hemiNegative) {
      throw const FormatException('Conflicting sign and hemisphere.');
    }
    if (hemiNegative) value = -value.abs();
  }
  return _validateCoordinate(value, latitude: latitude);
}

double parseLatitude(String input) => _parseCoordinate(input, latitude: true);

double parseLongitude(String input) => _parseCoordinate(input, latitude: false);

String _padTwo(int value) => value.toString().padLeft(2, '0');

String _formatDms(double value, {required bool latitude, int precision = 2}) {
  _validateCoordinate(value, latitude: latitude);
  if (precision < 0 || precision > 6) {
    throw ArgumentError('DMS precision must be between 0 and 6.');
  }
  final absolute = value.abs();
  final scale = math.pow(10, precision).toInt();
  final totalUnits = (absolute * 3600 * scale).round();
  final unitsPerDegree = 3600 * scale;
  final unitsPerMinute = 60 * scale;
  final degrees = totalUnits ~/ unitsPerDegree;
  final remainder = totalUnits % unitsPerDegree;
  final minutes = remainder ~/ unitsPerMinute;
  final secondUnits = remainder % unitsPerMinute;
  final seconds = secondUnits / scale;
  final String secondsText;
  if (precision == 0) {
    secondsText = _padTwo(seconds.round());
  } else {
    final parts = seconds.toStringAsFixed(precision).split('.');
    secondsText = '${parts[0].padLeft(2, '0')}.${parts[1]}';
  }
  final hemisphere = latitude
      ? (value < 0 ? 'S' : 'N')
      : (value < 0 ? 'W' : 'E');
  return '$degrees°${_padTwo(minutes)}′$secondsText″$hemisphere';
}

String formatLatitudeDms(double latitude, {int precision = 2}) =>
    _formatDms(latitude, latitude: true, precision: precision);

String formatLongitudeDms(double longitude, {int precision = 2}) =>
    _formatDms(longitude, latitude: false, precision: precision);

String formatCoordinatesDms(
  double latitude,
  double longitude, {
  int precision = 2,
}) {
  return '${formatLatitudeDms(latitude, precision: precision)}, '
      '${formatLongitudeDms(longitude, precision: precision)}';
}

String encodeGeohash(double latitude, double longitude, {int precision = 9}) {
  if (!latitude.isFinite || latitude < -90 || latitude > 90) {
    throw ArgumentError('Latitude must be between -90 and 90.');
  }
  if (!longitude.isFinite || longitude < -180 || longitude > 180) {
    throw ArgumentError('Longitude must be between -180 and 180.');
  }
  if (precision < 1 || precision > 12) {
    throw ArgumentError('Geohash precision must be between 1 and 12.');
  }
  var minLatitude = -90.0;
  var maxLatitude = 90.0;
  var minLongitude = -180.0;
  var maxLongitude = 180.0;
  var isLongitude = true;
  var characterValue = 0;
  var bits = 0;
  final buffer = StringBuffer();
  final totalBits = precision * 5;
  for (var bitIndex = 0; bitIndex < totalBits; bitIndex++) {
    int bit;
    if (isLongitude) {
      final midpoint = (minLongitude + maxLongitude) / 2;
      if (longitude >= midpoint) {
        bit = 1;
        minLongitude = midpoint;
      } else {
        bit = 0;
        maxLongitude = midpoint;
      }
    } else {
      final midpoint = (minLatitude + maxLatitude) / 2;
      if (latitude >= midpoint) {
        bit = 1;
        minLatitude = midpoint;
      } else {
        bit = 0;
        maxLatitude = midpoint;
      }
    }
    characterValue = (characterValue << 1) | bit;
    bits++;
    if (bits == 5) {
      buffer.write(_geohashAlphabet[characterValue]);
      characterValue = 0;
      bits = 0;
    }
    isLongitude = !isLongitude;
  }
  return buffer.toString();
}

GeohashResult decodeGeohash(String geohash) {
  final normalized = geohash.trim().toLowerCase();
  if (normalized.isEmpty) {
    throw const FormatException('Geohash is required.');
  }
  if (normalized.length > 12) {
    throw ArgumentError('Geohash must be at most 12 characters.');
  }
  var minLatitude = -90.0;
  var maxLatitude = 90.0;
  var minLongitude = -180.0;
  var maxLongitude = 180.0;
  var isLongitude = true;
  for (final character in normalized.split('')) {
    final value = _geohashAlphabet.indexOf(character);
    if (value < 0) {
      throw FormatException('Invalid geohash character "$character".');
    }
    for (var bitIndex = 4; bitIndex >= 0; bitIndex--) {
      final bit = (value >> bitIndex) & 1;
      if (isLongitude) {
        final midpoint = (minLongitude + maxLongitude) / 2;
        if (bit == 1) {
          minLongitude = midpoint;
        } else {
          maxLongitude = midpoint;
        }
      } else {
        final midpoint = (minLatitude + maxLatitude) / 2;
        if (bit == 1) {
          minLatitude = midpoint;
        } else {
          maxLatitude = midpoint;
        }
      }
      isLongitude = !isLongitude;
    }
  }
  return GeohashResult(
    geohash: normalized,
    latitude: (minLatitude + maxLatitude) / 2,
    longitude: (minLongitude + maxLongitude) / 2,
    minLatitude: minLatitude,
    maxLatitude: maxLatitude,
    minLongitude: minLongitude,
    maxLongitude: maxLongitude,
  );
}

class GpsCoordinatesScreen extends StatefulWidget {
  const GpsCoordinatesScreen({super.key});

  @override
  State<GpsCoordinatesScreen> createState() => _GpsCoordinatesScreenState();
}

class _GpsCoordinatesScreenState extends State<GpsCoordinatesScreen> {
  final _latitudeController = TextEditingController(text: '40.7128');
  final _longitudeController = TextEditingController(text: '-74.0060');
  final _precisionController = TextEditingController(text: '9');
  final _geohashController = TextEditingController(text: 'ezs42');

  @override
  void dispose() {
    _latitudeController.dispose();
    _longitudeController.dispose();
    _precisionController.dispose();
    _geohashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    double? latitude;
    double? longitude;
    String? geohash;
    var coordinateError = '';
    try {
      latitude = parseLatitude(_latitudeController.text);
      longitude = parseLongitude(_longitudeController.text);
      final precision = int.tryParse(_precisionController.text.trim());
      if (precision == null) {
        throw const FormatException('Geohash precision must be an integer.');
      }
      geohash = encodeGeohash(latitude, longitude, precision: precision);
    } on FormatException catch (caught) {
      coordinateError = caught.message;
    } on ArgumentError catch (caught) {
      coordinateError = '${caught.message}';
    }
    GeohashResult? decoded;
    var decodeError = '';
    try {
      decoded = decodeGeohash(_geohashController.text);
    } on FormatException catch (caught) {
      decodeError = caught.message;
    } on ArgumentError catch (caught) {
      decodeError = '${caught.message}';
    }
    final coordinateReport = latitude == null || longitude == null
        ? ''
        : 'Latitude: ${latitude.toStringAsFixed(6)}\n'
              'Longitude: ${longitude.toStringAsFixed(6)}\n'
              'DMS: ${formatCoordinatesDms(latitude, longitude)}\n'
              'Geohash: ${geohash ?? ''}';
    final decodeReport = decoded == null
        ? ''
        : 'Geohash: ${decoded.geohash}\n'
              'Latitude: ${decoded.latitude.toStringAsFixed(6)}\n'
              'Longitude: ${decoded.longitude.toStringAsFixed(6)}\n'
              'Bounds: ${decoded.boundsLabel}';
    return Scaffold(
      appBar: AppBar(title: const Text('GPS Coordinate Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert decimal and DMS latitude/longitude coordinates, format '
            'DMS, and encode or decode geohashes offline.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _latitudeController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Latitude',
              helperText: 'Decimal degrees or DMS, e.g. 40°42′46.08″N.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _longitudeController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Longitude',
              helperText: 'Decimal degrees or DMS, e.g. 74°00′21.60″W.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _precisionController,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Geohash precision',
              helperText: '1–12 characters.',
              border: OutlineInputBorder(),
            ),
          ),
          if (coordinateError.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              coordinateError,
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
                          'Converted coordinates',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: coordinateReport),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (latitude == null || longitude == null)
                    Text(
                      'Enter valid latitude and longitude values.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    _detailRow(
                      theme,
                      'Decimal latitude',
                      latitude.toStringAsFixed(6),
                    ),
                    _detailRow(
                      theme,
                      'Decimal longitude',
                      longitude.toStringAsFixed(6),
                    ),
                    _detailRow(
                      theme,
                      'Latitude (DMS)',
                      formatLatitudeDms(latitude),
                    ),
                    _detailRow(
                      theme,
                      'Longitude (DMS)',
                      formatLongitudeDms(longitude),
                    ),
                    _detailRow(theme, 'Geohash', geohash ?? ''),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Decode geohash',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _geohashController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Geohash to decode',
              border: OutlineInputBorder(),
            ),
          ),
          if (decodeError.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              decodeError,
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
                          'Decoded geohash',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: decodeReport),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (decoded == null)
                    Text(
                      'Enter a valid geohash to decode its center and bounds.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    _detailRow(
                      theme,
                      'Latitude',
                      decoded.latitude.toStringAsFixed(6),
                    ),
                    _detailRow(
                      theme,
                      'Longitude',
                      decoded.longitude.toStringAsFixed(6),
                    ),
                    _detailRow(theme, 'Bounds', decoded.boundsLabel),
                    _detailRow(
                      theme,
                      'Precision',
                      '${decoded.precision} characters',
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

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
