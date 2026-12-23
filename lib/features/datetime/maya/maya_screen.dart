import 'package:flutter/material.dart';

const _tzolkinNames = [
  "Imix",
  "Ik'",
  "Ak'b'al",
  "K'an",
  'Chikchan',
  'Kimi',
  "Manik'",
  'Lamat',
  'Muluk',
  'Ok',
  'Chuwen',
  'Eb',
  "B'en",
  'Ix',
  'Men',
  "Kib'",
  "Kab'an",
  "Etz'nab",
  'Kawak',
  'Ajaw',
];

const _haabMonths = [
  'Pop',
  "Wo'",
  'Sip',
  "Sotz'",
  'Sek',
  'Xul',
  "Yaxk'in",
  'Mol',
  "Ch'en",
  'Yax',
  "Sak'",
  'Keh',
  'Mak',
  "K'ank'in",
  'Muwan',
  'Pax',
  "K'ayab'",
  "Kumk'u",
  'Wayeb',
];

const _mayaCorrelation = 584283;

class MayaLongCount {
  const MayaLongCount({
    required this.baktun,
    required this.katun,
    required this.tun,
    required this.uinal,
    required this.kin,
  });

  final int baktun;
  final int katun;
  final int tun;
  final int uinal;
  final int kin;

  int get totalDays =>
      baktun * 144000 + katun * 7200 + tun * 360 + uinal * 20 + kin;

  String get formatted => '$baktun.$katun.$tun.$uinal.$kin';
}

class MayaCalendarDate {
  const MayaCalendarDate({
    required this.longCount,
    required this.tzolkinNumber,
    required this.tzolkinName,
    required this.haabDay,
    required this.haabMonth,
  });

  final MayaLongCount longCount;
  final int tzolkinNumber;
  final String tzolkinName;
  final int haabDay;
  final String haabMonth;

  String get tzolkin => '$tzolkinNumber $tzolkinName';
  String get haab => "$haabDay $haabMonth";
}

MayaLongCount longCountFromDays(int totalDays) {
  if (totalDays < 0) {
    throw ArgumentError('Long Count days must be non-negative.');
  }
  if (totalDays > 10000000) {
    throw ArgumentError('Long Count days must be at most 10000000.');
  }
  var remaining = totalDays;
  final baktun = remaining ~/ 144000;
  remaining %= 144000;
  final katun = remaining ~/ 7200;
  remaining %= 7200;
  final tun = remaining ~/ 360;
  remaining %= 360;
  final uinal = remaining ~/ 20;
  final kin = remaining % 20;
  return MayaLongCount(
    baktun: baktun,
    katun: katun,
    tun: tun,
    uinal: uinal,
    kin: kin,
  );
}

int daysFromLongCount(MayaLongCount longCount) {
  if (longCount.baktun < 0 ||
      longCount.katun < 0 ||
      longCount.tun < 0 ||
      longCount.uinal < 0 ||
      longCount.kin < 0) {
    throw ArgumentError('Long Count fields must be non-negative.');
  }
  if (longCount.katun > 19 ||
      longCount.tun > 19 ||
      longCount.uinal > 19 ||
      longCount.kin > 19) {
    throw ArgumentError('Katun, tun, uinal, and kin must be between 0 and 19.');
  }
  if (longCount.baktun > 999) {
    throw ArgumentError('Baktun must be at most 999.');
  }
  return longCount.totalDays;
}

int _gregorianToJdn(int year, int month, int day) {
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

DateTime _jdnToGregorian(int jdn) {
  final a = jdn + 32044;
  final b = (4 * a + 3) ~/ 146097;
  final c = a - (146097 * b) ~/ 4;
  final d = (4 * c + 3) ~/ 1461;
  final e = c - (1461 * d) ~/ 4;
  final m = (5 * e + 2) ~/ 153;
  final day = e - (153 * m + 2) ~/ 5 + 1;
  final month = m + 3 - 12 * (m ~/ 10);
  final year = 100 * b + d - 4800 + m ~/ 10;
  return DateTime.utc(year, month, day);
}

MayaCalendarDate _mayaDateFromDays(int days) {
  final longCount = longCountFromDays(days);
  final tzolkinNumber = ((days + 3) % 13) + 1;
  final tzolkinName = _tzolkinNames[(days + 19) % 20];
  final haabOffset = (days + 348) % 365;
  final haabMonthIndex = haabOffset ~/ 20;
  final haabDay = haabOffset % 20;
  return MayaCalendarDate(
    longCount: longCount,
    tzolkinNumber: tzolkinNumber,
    tzolkinName: tzolkinName,
    haabDay: haabDay,
    haabMonth: _haabMonths[haabMonthIndex],
  );
}

/// Parses a Gregorian date in yyyy-mm-dd format.
DateTime parseMayaGregorianDate(String input) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(input.trim());
  if (match == null) {
    throw FormatException(
      'Expected Gregorian date in yyyy-mm-dd format, got "$input".',
    );
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw FormatException('Invalid Gregorian date "$input".');
  }
  return date;
}

/// Parses a Maya Long Count in baktun.katun.tun.uinal.kin format.
MayaLongCount parseLongCount(String input) {
  final match = RegExp(
    r'^(\d+)\.(\d+)\.(\d+)\.(\d+)\.(\d+)$',
  ).firstMatch(input.trim());
  if (match == null) {
    throw FormatException(
      'Expected Long Count in b.katun.tun.uinal.kin format, got "$input".',
    );
  }
  final values = [
    for (var group = 1; group <= 5; group++) int.parse(match.group(group)!),
  ];
  final longCount = MayaLongCount(
    baktun: values[0],
    katun: values[1],
    tun: values[2],
    uinal: values[3],
    kin: values[4],
  );
  if (values[0] > 999 ||
      values[1] > 19 ||
      values[2] > 19 ||
      values[3] > 19 ||
      values[4] > 19) {
    throw const FormatException(
      'Long Count fields out of range (baktun 0-999, others 0-19).',
    );
  }
  return longCount;
}

String formatMayaGregorianDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Converts a Gregorian date to the Maya Long Count, Tzolkin, and Haab.
MayaCalendarDate gregorianToMaya(DateTime date) {
  final jdn = _gregorianToJdn(date.year, date.month, date.day);
  final days = jdn - _mayaCorrelation;
  if (days < 0) {
    throw const FormatException(
      'Gregorian date is before the Maya epoch (3114 BCE).',
    );
  }
  return _mayaDateFromDays(days);
}

/// Converts a Maya Long Count to a proleptic Gregorian date.
DateTime mayaToGregorian(MayaLongCount longCount) {
  final days = daysFromLongCount(longCount);
  final date = _jdnToGregorian(_mayaCorrelation + days);
  if (date.year < 1 || date.year > 9999) {
    throw ArgumentError('Result is outside the supported Gregorian range.');
  }
  return date;
}

class MayaCalendarScreen extends StatefulWidget {
  const MayaCalendarScreen({super.key});

  @override
  State<MayaCalendarScreen> createState() => _MayaCalendarScreenState();
}

class _MayaCalendarScreenState extends State<MayaCalendarScreen> {
  final _gregorianController = TextEditingController(text: '2012-12-21');
  final _longCountController = TextEditingController(text: '13.0.0.0.0');
  bool _gregorianToMaya = true;

  @override
  void dispose() {
    _gregorianController.dispose();
    _longCountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var subtitle = '';
    var secondary = '';
    var error = '';
    if (_gregorianToMaya) {
      try {
        final date = parseMayaGregorianDate(_gregorianController.text);
        final maya = gregorianToMaya(date);
        output = maya.longCount.formatted;
        subtitle = 'Tzolkin: ${maya.tzolkin}';
        secondary = 'Haab: ${maya.haab}';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        final longCount = parseLongCount(_longCountController.text);
        final date = mayaToGregorian(longCount);
        output = formatMayaGregorianDate(date);
        final maya = _mayaDateFromDays(longCount.totalDays);
        subtitle = 'Tzolkin: ${maya.tzolkin}';
        secondary = 'Haab: ${maya.haab}';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Maya Calendar Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert dates between the Gregorian calendar and the Maya Long '
            'Count, Tzolkin, and Haab calendars (GMT correlation 584283).',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Gregorian → Maya')),
              ButtonSegment(value: false, label: Text('Maya → Gregorian')),
            ],
            selected: {_gregorianToMaya},
            onSelectionChanged: (selection) =>
                setState(() => _gregorianToMaya = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _gregorianToMaya
                ? _gregorianController
                : _longCountController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: _gregorianToMaya ? 'Gregorian date' : 'Long Count',
              hintText: _gregorianToMaya ? '2012-12-21' : '13.0.0.0.0',
              border: const OutlineInputBorder(),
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
                    _gregorianToMaya ? 'Maya date' : 'Gregorian date',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(output, style: theme.textTheme.headlineSmall),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(subtitle, style: theme.textTheme.bodyMedium),
                  ],
                  if (secondary.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(secondary, style: theme.textTheme.bodyMedium),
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
