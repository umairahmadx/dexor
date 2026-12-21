import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum FakeDataField {
  fullName,
  firstName,
  lastName,
  email,
  phone,
  address,
  city,
  country,
  company,
  jobTitle,
  username,
  website,
  uuid,
}

extension FakeDataFieldInfo on FakeDataField {
  String get label => switch (this) {
    FakeDataField.fullName => 'Full name',
    FakeDataField.firstName => 'First name',
    FakeDataField.lastName => 'Last name',
    FakeDataField.email => 'Email',
    FakeDataField.phone => 'Phone',
    FakeDataField.address => 'Address',
    FakeDataField.city => 'City',
    FakeDataField.country => 'Country',
    FakeDataField.company => 'Company',
    FakeDataField.jobTitle => 'Job title',
    FakeDataField.username => 'Username',
    FakeDataField.website => 'Website',
    FakeDataField.uuid => 'UUID',
  };
}

const List<FakeDataField> defaultFakeDataFields = [
  FakeDataField.fullName,
  FakeDataField.email,
  FakeDataField.phone,
  FakeDataField.address,
  FakeDataField.company,
  FakeDataField.jobTitle,
];

const _firstNames = [
  'Liam',
  'Olivia',
  'Noah',
  'Emma',
  'Aisha',
  'Mateo',
  'Sofia',
  'Ethan',
  'Mei',
  'Ravi',
  'Amara',
  'Lucas',
  'Zara',
  'Hugo',
  'Nora',
  'Kai',
  'Priya',
  'Omar',
  'Clara',
  'Jonas',
];

const _lastNames = [
  'Carter',
  'Bennett',
  'Hughes',
  'Patel',
  'Nguyen',
  'Garcia',
  'Okafor',
  'Silva',
  'Khan',
  'Kim',
  'Rossi',
  'Novak',
  'Fischer',
  'Dubois',
  'Walsh',
  'Mendez',
  'Ibrahim',
  'Singh',
  'Larsen',
  'Chen',
];

const _domains = [
  'example.com',
  'mail.test',
  'inbox.dev',
  'post.co',
  'demo.org',
  'sample.net',
];

const _streetNames = [
  'Maple Street',
  'Oak Avenue',
  'Cedar Lane',
  'Lake View Road',
  'Pine Street',
  'Elm Drive',
  'Harbor Way',
  'Market Street',
  'Park Avenue',
  'River Road',
  'Sunset Boulevard',
  'Willow Lane',
];

class _FakeLocation {
  const _FakeLocation(this.city, this.region, this.country);

  final String city;
  final String region;
  final String country;
}

const _locations = [
  _FakeLocation('New York', 'NY', 'United States'),
  _FakeLocation('London', 'England', 'United Kingdom'),
  _FakeLocation('Toronto', 'ON', 'Canada'),
  _FakeLocation('Sydney', 'NSW', 'Australia'),
  _FakeLocation('Berlin', 'Berlin', 'Germany'),
  _FakeLocation('Paris', 'Ile-de-France', 'France'),
  _FakeLocation('Tokyo', 'Tokyo', 'Japan'),
  _FakeLocation('Bengaluru', 'Karnataka', 'India'),
  _FakeLocation('Lahore', 'Punjab', 'Pakistan'),
  _FakeLocation('Sao Paulo', 'SP', 'Brazil'),
  _FakeLocation('Amsterdam', 'North Holland', 'Netherlands'),
  _FakeLocation('Singapore', 'Singapore', 'Singapore'),
];

const _companies = [
  'Northwind Labs',
  'Blue Harbor Systems',
  'Lumen Works',
  'Clearwater Analytics',
  'Brightline Studio',
  'Copperleaf Digital',
  'Juniper Networks',
  'Redwood Software',
  'Silverpine Media',
  'Summit Cloud',
  'Orbit Interactive',
  'Greenfield Robotics',
  'Harbor & Pine',
  'Nimbus Data',
];

const _jobTitles = [
  'Software Engineer',
  'Senior Backend Developer',
  'Product Manager',
  'Data Analyst',
  'UX Designer',
  'QA Engineer',
  'DevOps Engineer',
  'Marketing Specialist',
  'Customer Success Manager',
  'Financial Analyst',
  'Graphic Designer',
  'Technical Writer',
  'Operations Coordinator',
  'Research Scientist',
];

String _fakeUuid(math.Random random) {
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0F) | 0x40;
  bytes[8] = (bytes[8] & 0x3F) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20, 32)}';
}

class FakeDataGenerator {
  static List<Map<String, String>> generate({
    int count = 10,
    int seed = 42,
    List<FakeDataField> fields = defaultFakeDataFields,
  }) {
    if (count < 1 || count > 1000) {
      throw ArgumentError('Record count must be between 1 and 1000.');
    }
    final uniqueFields = <FakeDataField>[];
    for (final field in fields) {
      if (!uniqueFields.contains(field)) uniqueFields.add(field);
    }
    if (uniqueFields.isEmpty) {
      throw ArgumentError('Select at least one field to generate.');
    }
    final random = math.Random(seed);
    final records = <Map<String, String>>[];
    for (var index = 0; index < count; index++) {
      final first = _firstNames[random.nextInt(_firstNames.length)];
      final last = _lastNames[random.nextInt(_lastNames.length)];
      final domain = _domains[random.nextInt(_domains.length)];
      final location = _locations[random.nextInt(_locations.length)];
      final street = _streetNames[random.nextInt(_streetNames.length)];
      final company = _companies[random.nextInt(_companies.length)];
      final jobTitle = _jobTitles[random.nextInt(_jobTitles.length)];
      final number = 100 + random.nextInt(9800);
      final zip = 10000 + random.nextInt(89999);
      final suffix = 10 + random.nextInt(90);
      final phoneArea = 100 + random.nextInt(900);
      final phoneLine = 1000 + random.nextInt(9000);
      final username = '${first.toLowerCase()}_${last.toLowerCase()}$suffix';
      final email =
          '${first.toLowerCase()}.${last.toLowerCase()}.$index@$domain';
      final website =
          'https://${first.toLowerCase()}-${last.toLowerCase()}.$domain';
      final values = <FakeDataField, String>{
        FakeDataField.fullName: '$first $last',
        FakeDataField.firstName: first,
        FakeDataField.lastName: last,
        FakeDataField.email: email,
        FakeDataField.phone: '+1 (555) $phoneArea-$phoneLine',
        FakeDataField.address:
            '$number $street, ${location.city}, ${location.region} $zip',
        FakeDataField.city: location.city,
        FakeDataField.country: location.country,
        FakeDataField.company: company,
        FakeDataField.jobTitle: jobTitle,
        FakeDataField.username: username,
        FakeDataField.website: website,
        FakeDataField.uuid: _fakeUuid(random),
      };
      records.add({
        for (final field in uniqueFields) field.label: values[field]!,
      });
    }
    return records;
  }

  static String formatJson(List<Map<String, String>> records) {
    return const JsonEncoder.withIndent('  ').convert(records);
  }

  static String _escapeCsv(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  static String formatCsv(List<Map<String, String>> records) {
    if (records.isEmpty) return '';
    final headers = records.first.keys.toList(growable: false);
    final lines = <String>[headers.map(_escapeCsv).join(',')];
    for (final record in records) {
      lines.add(
        headers.map((header) => _escapeCsv(record[header] ?? '')).join(','),
      );
    }
    return lines.join('\n');
  }
}

class FakeDataScreen extends StatefulWidget {
  const FakeDataScreen({super.key});

  @override
  State<FakeDataScreen> createState() => _FakeDataScreenState();
}

class _FakeDataScreenState extends State<FakeDataScreen> {
  final _countController = TextEditingController(text: '10');
  final _seedController = TextEditingController(text: '42');
  final Set<FakeDataField> _selectedFields = {...defaultFakeDataFields};
  String _outputFormat = 'json';
  String _output = '';
  String _error = '';
  int _recordCount = 0;

  @override
  void initState() {
    super.initState();
    _runGeneration();
  }

  @override
  void dispose() {
    _countController.dispose();
    _seedController.dispose();
    super.dispose();
  }

  void _runGeneration() {
    final count = int.tryParse(_countController.text.trim());
    final seed = int.tryParse(_seedController.text.trim());
    if (count == null) {
      _output = '';
      _error = 'Enter a valid record count.';
      _recordCount = 0;
      return;
    }
    if (seed == null) {
      _output = '';
      _error = 'Enter a valid integer seed.';
      _recordCount = 0;
      return;
    }
    try {
      final fields = [
        for (final field in FakeDataField.values)
          if (_selectedFields.contains(field)) field,
      ];
      final records = FakeDataGenerator.generate(
        count: count,
        seed: seed,
        fields: fields,
      );
      _output = _outputFormat == 'json'
          ? FakeDataGenerator.formatJson(records)
          : FakeDataGenerator.formatCsv(records);
      _error = '';
      _recordCount = records.length;
    } on ArgumentError catch (error) {
      _output = '';
      _error = '${error.message}';
      _recordCount = 0;
    } catch (error) {
      _output = '';
      _error = 'Error: $error';
      _recordCount = 0;
    }
  }

  void _generate() {
    setState(_runGeneration);
  }

  void _clearError() {
    if (_error.isNotEmpty) setState(() => _error = '');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fake Data Generator'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Generate deterministic fake people, contact details, '
                  'addresses, and companies for testing and mock data.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _countController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => _clearError(),
                        decoration: const InputDecoration(
                          labelText: 'Count',
                          helperText: '1–1000 records',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _seedController,
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                        ),
                        onChanged: (_) => _clearError(),
                        decoration: const InputDecoration(
                          labelText: 'Seed',
                          helperText: 'Repeatable output',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Fields', style: theme.textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final field in FakeDataField.values)
                      FilterChip(
                        label: Text(field.label),
                        selected: _selectedFields.contains(field),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedFields.add(field);
                            } else if (_selectedFields.length > 1) {
                              _selectedFields.remove(field);
                            }
                            _error = '';
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _outputFormat,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Output format',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'json', child: Text('JSON')),
                          DropdownMenuItem(value: 'csv', child: Text('CSV')),
                        ],
                        onChanged: (value) => setState(() {
                          _outputFormat = value ?? 'json';
                          _error = '';
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _generate,
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('Generate Data'),
                      ),
                    ),
                  ],
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  height: 320,
                  child: ThemedCodeEditor(
                    initialValue: _output,
                    onChanged: (_) {},
                    readOnly: true,
                    hint: 'Generated records will appear here',
                    minLines: 8,
                  ),
                ),
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              '$_recordCount records',
              _outputFormat.toUpperCase(),
              '${_selectedFields.length} fields',
            ],
          ),
        ],
      ),
    );
  }
}
