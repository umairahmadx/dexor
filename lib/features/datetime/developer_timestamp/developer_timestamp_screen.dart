import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const Map<String, String> developerTimestampFormats = <String, String>{
  'unix-seconds': 'Unix seconds',
  'unix-milliseconds': 'Unix milliseconds',
  'unix-microseconds': 'Unix microseconds',
  'windows-filetime': 'Windows FILETIME',
  'dotnet-ticks': '.NET DateTime ticks',
  'mac-hfs': 'Mac HFS+ seconds',
  'excel-serial': 'Excel / OLE serial date',
  'iso-8601': 'ISO 8601 date',
};

const int _fileTimeUnixEpochOffset = 116444736000000000;
const int _dotNetUnixEpochOffset = 621355968000000000;
const int _macHfsUnixEpochOffset = 2082844800;
const double _excelUnixEpochDays = 25569;

String _formatTimestampDecimal(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  var text = value.toStringAsFixed(6);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text == '-0' ? '0' : text;
}

class DeveloperTimestamp {
  const DeveloperTimestamp(this.utc);

  final DateTime utc;

  int get unixSeconds => (utc.microsecondsSinceEpoch / 1000000).floor();
  int get unixMilliseconds => (utc.microsecondsSinceEpoch / 1000).floor();
  int get unixMicroseconds => utc.microsecondsSinceEpoch;
  int get windowsFileTime =>
      utc.microsecondsSinceEpoch * 10 + _fileTimeUnixEpochOffset;
  int get dotNetTicks =>
      utc.microsecondsSinceEpoch * 10 + _dotNetUnixEpochOffset;
  int get macHfsSeconds => unixSeconds + _macHfsUnixEpochOffset;
  double get excelSerial =>
      utc.microsecondsSinceEpoch / 86400000000 + _excelUnixEpochDays;

  String get excelSerialLabel => _formatTimestampDecimal(excelSerial);
  String get isoUtc => utc.toIso8601String();
  String get localLabel => utc.toLocal().toString();
  String get report => [
    'UTC: $isoUtc',
    'Unix seconds: $unixSeconds',
    'Unix milliseconds: $unixMilliseconds',
    'Unix microseconds: $unixMicroseconds',
    'Windows FILETIME: $windowsFileTime',
    '.NET ticks: $dotNetTicks',
    'Mac HFS+ seconds: $macHfsSeconds',
    'Excel / OLE serial: $excelSerialLabel',
  ].join('\n');
}

DateTime _fromTimestampMicroseconds(int microseconds) {
  try {
    return DateTime.fromMicrosecondsSinceEpoch(microseconds, isUtc: true);
  } catch (_) {
    throw const FormatException(
      'Timestamp is outside the supported date range.',
    );
  }
}

DateTime _fromTimestampMicrosecondsDouble(double microseconds) {
  if (!microseconds.isFinite || microseconds.abs() > 9e18) {
    throw const FormatException(
      'Timestamp is outside the supported date range.',
    );
  }
  return _fromTimestampMicroseconds(microseconds.round());
}

int _parseTimestampInt(String input, String label) {
  final value = int.tryParse(input);
  if (value == null) {
    throw FormatException('Enter a valid $label value.');
  }
  return value;
}

double _parseTimestampDouble(String input, String label) {
  final value = double.tryParse(input);
  if (value == null || !value.isFinite) {
    throw FormatException('Enter a valid $label value.');
  }
  return value;
}

String _normalizeTimestampFormat(String format) {
  return format.trim().toLowerCase().replaceAll('_', '-').replaceAll(' ', '-');
}

DateTime _parseIsoTimestamp(String input) {
  final parsed = DateTime.tryParse(input);
  if (parsed == null) {
    throw const FormatException('Enter a valid ISO 8601 date.');
  }
  if (parsed.isUtc) return parsed;
  return DateTime.utc(
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
    parsed.millisecond,
    parsed.microsecond,
  );
}

DeveloperTimestamp developerTimestampFromDateTime(DateTime date) {
  return DeveloperTimestamp(date.toUtc());
}

DeveloperTimestamp parseDeveloperTimestamp(
  String input, {
  String format = 'unix-seconds',
}) {
  final text = input.trim();
  if (text.isEmpty) {
    throw const FormatException('Enter a timestamp value.');
  }
  final normalized = _normalizeTimestampFormat(format);
  final DateTime utc;
  switch (normalized) {
    case 'iso-8601':
    case 'iso8601':
    case 'iso':
      utc = _parseIsoTimestamp(text);
    case 'unix-seconds':
    case 'unix':
      final asInt = int.tryParse(text);
      if (asInt != null) {
        utc = _fromTimestampMicroseconds(asInt * 1000000);
      } else {
        final seconds = _parseTimestampDouble(text, 'Unix seconds');
        utc = _fromTimestampMicrosecondsDouble(seconds * 1000000);
      }
    case 'unix-milliseconds':
    case 'unix-ms':
      final value = _parseTimestampInt(text, 'Unix milliseconds');
      utc = _fromTimestampMicroseconds(value * 1000);
    case 'unix-microseconds':
    case 'unix-us':
      final value = _parseTimestampInt(text, 'Unix microseconds');
      utc = _fromTimestampMicroseconds(value);
    case 'windows-filetime':
    case 'filetime':
      final value = _parseTimestampInt(text, 'Windows FILETIME');
      if (value < 0) {
        throw const FormatException('Windows FILETIME must be non-negative.');
      }
      utc = _fromTimestampMicroseconds(
        (value - _fileTimeUnixEpochOffset) ~/ 10,
      );
    case 'dotnet-ticks':
    case 'ticks':
      final value = _parseTimestampInt(text, '.NET ticks');
      if (value < 0) {
        throw const FormatException('.NET ticks must be non-negative.');
      }
      utc = _fromTimestampMicroseconds((value - _dotNetUnixEpochOffset) ~/ 10);
    case 'mac-hfs':
    case 'mac-hfs-seconds':
    case 'hfs':
      final value = _parseTimestampInt(text, 'Mac HFS+ seconds');
      utc = _fromTimestampMicroseconds(
        (value - _macHfsUnixEpochOffset) * 1000000,
      );
    case 'excel-serial':
    case 'excel':
    case 'ole-serial':
      final value = _parseTimestampDouble(text, 'Excel serial date');
      utc = _fromTimestampMicrosecondsDouble(
        (value - _excelUnixEpochDays) * 86400000000,
      );
    default:
      throw FormatException('Unsupported timestamp format "$format".');
  }
  return DeveloperTimestamp(utc);
}

const String _defaultDeveloperTimestamp = '1767225600';

class DeveloperTimestampScreen extends StatefulWidget {
  const DeveloperTimestampScreen({super.key});

  @override
  State<DeveloperTimestampScreen> createState() =>
      _DeveloperTimestampScreenState();
}

class _DeveloperTimestampScreenState extends State<DeveloperTimestampScreen> {
  final _controller = TextEditingController(text: _defaultDeveloperTimestamp);
  String _format = 'unix-seconds';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    DeveloperTimestamp? converted;
    var error = '';
    try {
      converted = parseDeveloperTimestamp(_controller.text, format: _format);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Developer Timestamp Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Unix seconds, milliseconds, or microseconds, Windows '
            'FILETIME, .NET ticks, Mac HFS+ seconds, Excel/OLE serial dates, '
            'and ISO 8601 timestamps.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Timestamp value',
              helperText: 'Numeric timestamp or ISO 8601 date.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _format,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Input format',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final entry in developerTimestampFormats.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (value) =>
                setState(() => _format = value ?? 'unix-seconds'),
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
                          'Converted timestamps',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: converted?.report ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (converted == null)
                    Text(
                      'Enter a valid timestamp to see converted values.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    _detailRow(theme, 'UTC ISO 8601', converted.isoUtc),
                    _detailRow(theme, 'Local time', converted.localLabel),
                    _detailRow(
                      theme,
                      'Unix seconds',
                      '${converted.unixSeconds}',
                    ),
                    _detailRow(
                      theme,
                      'Unix milliseconds',
                      '${converted.unixMilliseconds}',
                    ),
                    _detailRow(
                      theme,
                      'Unix microseconds',
                      '${converted.unixMicroseconds}',
                    ),
                    _detailRow(
                      theme,
                      'Windows FILETIME',
                      '${converted.windowsFileTime}',
                    ),
                    _detailRow(theme, '.NET ticks', '${converted.dotNetTicks}'),
                    _detailRow(
                      theme,
                      'Mac HFS+ seconds',
                      '${converted.macHfsSeconds}',
                    ),
                    _detailRow(
                      theme,
                      'Excel / OLE serial',
                      converted.excelSerialLabel,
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
            width: 130,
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
