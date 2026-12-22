import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class ZodiacSign {
  const ZodiacSign({
    required this.name,
    required this.element,
    required this.modality,
    required this.rulingPlanet,
    required this.dateRange,
  });

  final String name;
  final String element;
  final String modality;
  final String rulingPlanet;
  final String dateRange;
}

const zodiacSigns = <ZodiacSign>[
  ZodiacSign(
    name: 'Aries',
    element: 'Fire',
    modality: 'Cardinal',
    rulingPlanet: 'Mars',
    dateRange: 'Mar 21 – Apr 19',
  ),
  ZodiacSign(
    name: 'Taurus',
    element: 'Earth',
    modality: 'Fixed',
    rulingPlanet: 'Venus',
    dateRange: 'Apr 20 – May 20',
  ),
  ZodiacSign(
    name: 'Gemini',
    element: 'Air',
    modality: 'Mutable',
    rulingPlanet: 'Mercury',
    dateRange: 'May 21 – Jun 20',
  ),
  ZodiacSign(
    name: 'Cancer',
    element: 'Water',
    modality: 'Cardinal',
    rulingPlanet: 'Moon',
    dateRange: 'Jun 21 – Jul 22',
  ),
  ZodiacSign(
    name: 'Leo',
    element: 'Fire',
    modality: 'Fixed',
    rulingPlanet: 'Sun',
    dateRange: 'Jul 23 – Aug 22',
  ),
  ZodiacSign(
    name: 'Virgo',
    element: 'Earth',
    modality: 'Mutable',
    rulingPlanet: 'Mercury',
    dateRange: 'Aug 23 – Sep 22',
  ),
  ZodiacSign(
    name: 'Libra',
    element: 'Air',
    modality: 'Cardinal',
    rulingPlanet: 'Venus',
    dateRange: 'Sep 23 – Oct 22',
  ),
  ZodiacSign(
    name: 'Scorpio',
    element: 'Water',
    modality: 'Fixed',
    rulingPlanet: 'Pluto',
    dateRange: 'Oct 23 – Nov 21',
  ),
  ZodiacSign(
    name: 'Sagittarius',
    element: 'Fire',
    modality: 'Mutable',
    rulingPlanet: 'Jupiter',
    dateRange: 'Nov 22 – Dec 21',
  ),
  ZodiacSign(
    name: 'Capricorn',
    element: 'Earth',
    modality: 'Cardinal',
    rulingPlanet: 'Saturn',
    dateRange: 'Dec 22 – Jan 19',
  ),
  ZodiacSign(
    name: 'Aquarius',
    element: 'Air',
    modality: 'Fixed',
    rulingPlanet: 'Uranus',
    dateRange: 'Jan 20 – Feb 18',
  ),
  ZodiacSign(
    name: 'Pisces',
    element: 'Water',
    modality: 'Mutable',
    rulingPlanet: 'Neptune',
    dateRange: 'Feb 19 – Mar 20',
  ),
];

/// Returns the Western zodiac sign for a calendar date.
ZodiacSign zodiacSignForDate(DateTime date) {
  final month = date.month;
  final day = date.day;
  if ((month == 3 && day >= 21) || (month == 4 && day <= 19)) {
    return zodiacSigns[0];
  }
  if ((month == 4 && day >= 20) || (month == 5 && day <= 20)) {
    return zodiacSigns[1];
  }
  if ((month == 5 && day >= 21) || (month == 6 && day <= 20)) {
    return zodiacSigns[2];
  }
  if ((month == 6 && day >= 21) || (month == 7 && day <= 22)) {
    return zodiacSigns[3];
  }
  if ((month == 7 && day >= 23) || (month == 8 && day <= 22)) {
    return zodiacSigns[4];
  }
  if ((month == 8 && day >= 23) || (month == 9 && day <= 22)) {
    return zodiacSigns[5];
  }
  if ((month == 9 && day >= 23) || (month == 10 && day <= 22)) {
    return zodiacSigns[6];
  }
  if ((month == 10 && day >= 23) || (month == 11 && day <= 21)) {
    return zodiacSigns[7];
  }
  if ((month == 11 && day >= 22) || (month == 12 && day <= 21)) {
    return zodiacSigns[8];
  }
  if ((month == 12 && day >= 22) || (month == 1 && day <= 19)) {
    return zodiacSigns[9];
  }
  if ((month == 1 && day >= 20) || (month == 2 && day <= 18)) {
    return zodiacSigns[10];
  }
  return zodiacSigns[11];
}

class ZodiacScreen extends StatefulWidget {
  const ZodiacScreen({super.key});

  @override
  State<ZodiacScreen> createState() => _ZodiacScreenState();
}

class _ZodiacScreenState extends State<ZodiacScreen> {
  DateTime _date = DateTime.now();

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
    final sign = zodiacSignForDate(_date);
    final copyText = [
      'Birth date: ${_formatDate(_date)}',
      'Zodiac sign: ${sign.name}',
      'Element: ${sign.element}',
      'Modality: ${sign.modality}',
      'Ruling planet: ${sign.rulingPlanet}',
      'Date range: ${sign.dateRange}',
    ].join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Zodiac Sign Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Look up the Western zodiac sign, element, modality, ruling planet, '
            'and date range for a birth date.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Birth date: ${_formatDate(_date)}',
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
                          'Zodiac sign',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: copyText, label: 'Details'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _ZodiacRow(label: 'Sign', value: sign.name),
                  _ZodiacRow(label: 'Element', value: sign.element),
                  _ZodiacRow(label: 'Modality', value: sign.modality),
                  _ZodiacRow(label: 'Ruling planet', value: sign.rulingPlanet),
                  _ZodiacRow(label: 'Date range', value: sign.dateRange),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(info: [_formatDate(_date), sign.element]),
        ],
      ),
    );
  }
}

class _ZodiacRow extends StatelessWidget {
  const _ZodiacRow({required this.label, required this.value});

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
