import 'dart:math' as math;

import 'package:flutter/material.dart';

const int _gpxMaxXmlLength = 2000000;
const double _earthRadiusMeters = 6371000;

class GpxTrackPoint {
  const GpxTrackPoint({
    required this.latitude,
    required this.longitude,
    this.elevationMeters,
    this.time,
  });

  final double latitude;
  final double longitude;
  final double? elevationMeters;
  final DateTime? time;
}

class GpxTrackSegment {
  const GpxTrackSegment({required this.points});

  final List<GpxTrackPoint> points;
}

double haversineDistanceMeters(
  double latitude1,
  double longitude1,
  double latitude2,
  double longitude2,
) {
  const toRadians = math.pi / 180;
  final phi1 = latitude1 * toRadians;
  final phi2 = latitude2 * toRadians;
  final deltaPhi = (latitude2 - latitude1) * toRadians;
  final deltaLambda = (longitude2 - longitude1) * toRadians;
  final sinPhi = math.sin(deltaPhi / 2);
  final sinLambda = math.sin(deltaLambda / 2);
  final a =
      sinPhi * sinPhi + math.cos(phi1) * math.cos(phi2) * sinLambda * sinLambda;
  final clamped = a < 0 ? 0.0 : (a > 1 ? 1.0 : a);
  return 2 *
      _earthRadiusMeters *
      math.atan2(math.sqrt(clamped), math.sqrt(1 - clamped));
}

class GpxAnalysisResult {
  const GpxAnalysisResult({
    required this.pointCount,
    required this.segmentCount,
    required this.distanceMeters,
    required this.elevationGainMeters,
    required this.elevationLossMeters,
    required this.minElevationMeters,
    required this.maxElevationMeters,
    required this.startTime,
    required this.endTime,
    required this.durationSeconds,
    required this.averageSpeedKmh,
    required this.maxSpeedKmh,
    required this.averagePaceSecondsPerKm,
  });

  final int pointCount;
  final int segmentCount;
  final double distanceMeters;
  final double elevationGainMeters;
  final double elevationLossMeters;
  final double? minElevationMeters;
  final double? maxElevationMeters;
  final DateTime? startTime;
  final DateTime? endTime;
  final double? durationSeconds;
  final double? averageSpeedKmh;
  final double? maxSpeedKmh;
  final double? averagePaceSecondsPerKm;

  String get distanceLabel => distanceMeters >= 1000
      ? '${(distanceMeters / 1000).toStringAsFixed(2)} km'
      : '${distanceMeters.toStringAsFixed(0)} m';

  String get elevationGainLabel =>
      '${elevationGainMeters.toStringAsFixed(1)} m';
  String get elevationLossLabel =>
      '${elevationLossMeters.toStringAsFixed(1)} m';

  String get elevationRangeLabel {
    if (minElevationMeters == null || maxElevationMeters == null) return '—';
    return '${minElevationMeters!.toStringAsFixed(1)}–'
        '${maxElevationMeters!.toStringAsFixed(1)} m';
  }

  String get durationLabel {
    final duration = durationSeconds;
    if (duration == null) return '—';
    final total = duration.round();
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final seconds = total % 60;
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  String get averageSpeedLabel {
    final speed = averageSpeedKmh;
    if (speed == null) return '—';
    return '${speed.toStringAsFixed(2)} km/h';
  }

  String get maxSpeedLabel {
    final speed = maxSpeedKmh;
    if (speed == null) return '—';
    return '${speed.toStringAsFixed(2)} km/h';
  }

  String get averagePaceLabel {
    final pace = averagePaceSecondsPerKm;
    if (pace == null || !pace.isFinite) return '—';
    final total = pace.round();
    final minutes = total ~/ 60;
    final seconds = total % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')} /km';
  }

  String get startTimeLabel =>
      startTime == null ? '—' : startTime!.toUtc().toIso8601String();
  String get endTimeLabel =>
      endTime == null ? '—' : endTime!.toUtc().toIso8601String();
}

Map<String, String> _gpxAttributes(String attributes) {
  final result = <String, String>{};
  final pattern = RegExp(
    r'''([A-Za-z_:][A-Za-z0-9_.:-]*)\s*=\s*["']([^"']*)["']''',
  );
  for (final match in pattern.allMatches(attributes)) {
    result[match.group(1)!.toLowerCase()] = match.group(2)!;
  }
  return result;
}

double _gpxReadCoordinate(
  Map<String, String> attributes,
  String name,
  double limit,
) {
  final raw = attributes[name];
  if (raw == null || raw.trim().isEmpty) {
    throw FormatException('GPX track point is missing the $name attribute.');
  }
  final value = double.tryParse(raw.trim());
  if (value == null || !value.isFinite || value.abs() > limit) {
    throw FormatException('Invalid GPX $name value "$raw".');
  }
  return value;
}

GpxTrackPoint _gpxParsePoint(String attributes, String inner) {
  final values = _gpxAttributes(attributes);
  final latitude = _gpxReadCoordinate(values, 'lat', 90);
  final longitude = _gpxReadCoordinate(values, 'lon', 180);
  double? elevation;
  final elevationMatch = RegExp(
    r'<ele\b[^>]*>\s*([^<]+?)\s*</ele\s*>',
    caseSensitive: false,
  ).firstMatch(inner);
  if (elevationMatch != null) {
    elevation = double.tryParse(elevationMatch.group(1)!.trim());
    if (elevation == null || !elevation.isFinite) {
      throw const FormatException('Invalid elevation value in GPX track.');
    }
  }
  DateTime? time;
  final timeMatch = RegExp(
    r'<time\b[^>]*>\s*([^<]+?)\s*</time\s*>',
    caseSensitive: false,
  ).firstMatch(inner);
  if (timeMatch != null) {
    time = DateTime.tryParse(timeMatch.group(1)!.trim());
    if (time == null) {
      throw const FormatException('Invalid time value in GPX track.');
    }
  }
  return GpxTrackPoint(
    latitude: latitude,
    longitude: longitude,
    elevationMeters: elevation,
    time: time,
  );
}

List<GpxTrackSegment> parseGpxTrackSegments(String xml) {
  if (xml.length > _gpxMaxXmlLength) {
    throw ArgumentError(
      'GPX input must be at most $_gpxMaxXmlLength characters.',
    );
  }
  final normalized = xml
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) {
    throw const FormatException('GPX input is empty.');
  }
  final segments = <GpxTrackSegment>[];
  var current = <GpxTrackPoint>[];
  var sawSegmentTag = false;
  final pattern = RegExp(
    r'<trkseg\b[^>]*>|</trkseg\s*>|<trkpt\b([^>]*?)(?:/>|>([\s\S]*?)</trkpt\s*>)',
    caseSensitive: false,
  );
  for (final match in pattern.allMatches(normalized)) {
    final token = match.group(0)!;
    final lower = token.toLowerCase();
    if (lower.startsWith('<trkseg')) {
      sawSegmentTag = true;
      if (current.isNotEmpty) {
        segments.add(GpxTrackSegment(points: List.unmodifiable(current)));
        current = <GpxTrackPoint>[];
      }
      continue;
    }
    if (lower.startsWith('</trkseg')) {
      if (current.isNotEmpty) {
        segments.add(GpxTrackSegment(points: List.unmodifiable(current)));
        current = <GpxTrackPoint>[];
      }
      continue;
    }
    final attributes = match.group(1) ?? '';
    final inner = match.group(2) ?? '';
    current.add(_gpxParsePoint(attributes, inner));
  }
  if (current.isNotEmpty) {
    segments.add(GpxTrackSegment(points: List.unmodifiable(current)));
  }
  if (segments.isEmpty) {
    throw const FormatException('No GPX track points found.');
  }
  if (!sawSegmentTag && segments.length > 1) {
    return [
      GpxTrackSegment(points: [for (final s in segments) ...s.points]),
    ];
  }
  return segments;
}

GpxAnalysisResult analyzeGpx(String xml) {
  final segments = parseGpxTrackSegments(xml);
  var pointCount = 0;
  var distanceMeters = 0.0;
  var elevationGain = 0.0;
  var elevationLoss = 0.0;
  double? minElevation;
  double? maxElevation;
  DateTime? firstTime;
  DateTime? lastTime;
  double? maxSpeedKmh;
  for (final segment in segments) {
    GpxTrackPoint? previous;
    for (final point in segment.points) {
      pointCount++;
      final elevation = point.elevationMeters;
      if (elevation != null) {
        if (minElevation == null || elevation < minElevation) {
          minElevation = elevation;
        }
        if (maxElevation == null || elevation > maxElevation) {
          maxElevation = elevation;
        }
        if (previous?.elevationMeters != null) {
          final delta = elevation - previous!.elevationMeters!;
          if (delta > 0) {
            elevationGain += delta;
          } else if (delta < 0) {
            elevationLoss -= delta;
          }
        }
      }
      final time = point.time;
      if (time != null) {
        firstTime ??= time;
        lastTime = time;
        if (previous?.time != null) {
          final deltaSeconds =
              time.difference(previous!.time!).inMilliseconds / 1000.0;
          if (deltaSeconds < 0) {
            throw const FormatException(
              'GPX timestamps must be in chronological order.',
            );
          }
          if (deltaSeconds > 0) {
            final intervalDistance = haversineDistanceMeters(
              previous.latitude,
              previous.longitude,
              point.latitude,
              point.longitude,
            );
            final speed = intervalDistance / deltaSeconds * 3.6;
            if (maxSpeedKmh == null || speed > maxSpeedKmh) {
              maxSpeedKmh = speed;
            }
          }
        }
      }
      if (previous != null) {
        distanceMeters += haversineDistanceMeters(
          previous.latitude,
          previous.longitude,
          point.latitude,
          point.longitude,
        );
      }
      previous = point;
    }
  }
  double? durationSeconds;
  if (firstTime != null && lastTime != null) {
    durationSeconds = lastTime.difference(firstTime).inMilliseconds / 1000.0;
    if (durationSeconds < 0) {
      throw const FormatException(
        'GPX timestamps must be in chronological order.',
      );
    }
  }
  double? averageSpeedKmh;
  double? averagePaceSecondsPerKm;
  if (durationSeconds != null && durationSeconds > 0) {
    averageSpeedKmh = distanceMeters / durationSeconds * 3.6;
    if (distanceMeters > 0) {
      averagePaceSecondsPerKm = durationSeconds / (distanceMeters / 1000);
    }
  }
  return GpxAnalysisResult(
    pointCount: pointCount,
    segmentCount: segments.length,
    distanceMeters: distanceMeters,
    elevationGainMeters: elevationGain,
    elevationLossMeters: elevationLoss,
    minElevationMeters: minElevation,
    maxElevationMeters: maxElevation,
    startTime: firstTime,
    endTime: lastTime,
    durationSeconds: durationSeconds,
    averageSpeedKmh: averageSpeedKmh,
    maxSpeedKmh: maxSpeedKmh,
    averagePaceSecondsPerKm: averagePaceSecondsPerKm,
  );
}

class GpxTrackScreen extends StatefulWidget {
  const GpxTrackScreen({super.key});

  @override
  State<GpxTrackScreen> createState() => _GpxTrackScreenState();
}

class _GpxTrackScreenState extends State<GpxTrackScreen> {
  final _controller = TextEditingController(
    text:
        '<?xml version="1.0"?>\n'
        '<gpx version="1.1">\n'
        '<trk><name>Sample track</name><trkseg>\n'
        '<trkpt lat="52.5200" lon="13.4050">'
        '<ele>34</ele><time>2024-01-01T10:00:00Z</time></trkpt>\n'
        '<trkpt lat="52.5210" lon="13.4050">'
        '<ele>40</ele><time>2024-01-01T10:01:00Z</time></trkpt>\n'
        '<trkpt lat="52.5210" lon="13.4070">'
        '<ele>37</ele><time>2024-01-01T10:02:00Z</time></trkpt>\n'
        '</trkseg></trk>\n'
        '</gpx>\n',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    GpxAnalysisResult? result;
    var error = '';
    try {
      result = analyzeGpx(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('GPX Track Analyzer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Paste GPX track XML to calculate total distance, elevation gain '
            'and loss, duration, average and maximum speed, and average pace.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 18,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'GPX XML',
              alignLabelWithHint: true,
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
                  Text(
                    'Track summary',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (result == null)
                    Text(
                      'Paste valid GPX track points to analyze a track.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    _resultRow(theme, 'Points', '${result.pointCount}'),
                    _resultRow(theme, 'Segments', '${result.segmentCount}'),
                    _resultRow(theme, 'Distance', result.distanceLabel),
                    _resultRow(
                      theme,
                      'Elevation gain',
                      result.elevationGainLabel,
                    ),
                    _resultRow(
                      theme,
                      'Elevation loss',
                      result.elevationLossLabel,
                    ),
                    _resultRow(
                      theme,
                      'Elevation range',
                      result.elevationRangeLabel,
                    ),
                    _resultRow(theme, 'Duration', result.durationLabel),
                    _resultRow(
                      theme,
                      'Average speed',
                      result.averageSpeedLabel,
                    ),
                    _resultRow(theme, 'Max speed', result.maxSpeedLabel),
                    _resultRow(theme, 'Average pace', result.averagePaceLabel),
                    _resultRow(theme, 'Start time', result.startTimeLabel),
                    _resultRow(theme, 'End time', result.endTimeLabel),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 124,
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
              style: theme.textTheme.bodySmall?.copyWith(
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
