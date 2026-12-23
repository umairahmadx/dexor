import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class VCardOptions {
  const VCardOptions({
    this.firstName = 'Jane',
    this.lastName = 'Doe',
    this.organization = 'Dexor Labs',
    this.jobTitle = 'Engineer',
    this.phone = '+1 555 0100',
    this.email = 'jane@example.com',
    this.website = 'https://example.com',
    this.address = '',
    this.notes = '',
  });

  final String firstName;
  final String lastName;
  final String organization;
  final String jobTitle;
  final String phone;
  final String email;
  final String website;
  final String address;
  final String notes;
}

String _escapeVCardText(String value) {
  final normalized = value.replaceAll('\r', '');
  return normalized
      .replaceAll('\\', '\\\\')
      .replaceAll(';', '\\;')
      .replaceAll(',', '\\,')
      .replaceAll('\n', '\\n');
}

String _singleLineVCardField(String value, String label) {
  final trimmed = value.trim();
  if (trimmed.contains('\n') || trimmed.contains('\r')) {
    throw FormatException('$label must be a single line.');
  }
  return trimmed;
}

/// Builds a vCard 3.0 contact card with escaped text fields.
String buildVCard(VCardOptions options) {
  final firstName = _singleLineVCardField(options.firstName, 'First name');
  final lastName = _singleLineVCardField(options.lastName, 'Last name');
  if (firstName.isEmpty && lastName.isEmpty) {
    throw ArgumentError('Enter a first name, last name, or both.');
  }
  final organization = _singleLineVCardField(
    options.organization,
    'Organization',
  );
  final jobTitle = _singleLineVCardField(options.jobTitle, 'Job title');
  final phone = _singleLineVCardField(options.phone, 'Phone');
  final email = _singleLineVCardField(options.email, 'Email');
  final website = _singleLineVCardField(options.website, 'Website');
  final address = _singleLineVCardField(options.address, 'Address');
  final notes = options.notes.trim();
  final fullName = '$firstName $lastName'.trim();
  final lines = <String>[
    'BEGIN:VCARD',
    'VERSION:3.0',
    'N:${_escapeVCardText(lastName)};${_escapeVCardText(firstName)};;;',
    'FN:${_escapeVCardText(fullName)}',
  ];
  if (organization.isNotEmpty) {
    lines.add('ORG:${_escapeVCardText(organization)}');
  }
  if (jobTitle.isNotEmpty) lines.add('TITLE:${_escapeVCardText(jobTitle)}');
  if (phone.isNotEmpty) lines.add('TEL;TYPE=CELL:${_escapeVCardText(phone)}');
  if (email.isNotEmpty) {
    lines.add('EMAIL;TYPE=INTERNET:${_escapeVCardText(email)}');
  }
  if (website.isNotEmpty) lines.add('URL:${_escapeVCardText(website)}');
  if (address.isNotEmpty) {
    lines.add('ADR;TYPE=WORK:;;${_escapeVCardText(address)};;;;');
  }
  if (notes.isNotEmpty) lines.add('NOTE:${_escapeVCardText(notes)}');
  lines.addAll(['END:VCARD']);
  return '${lines.join('\r\n')}\r\n';
}

class VCardGeneratorScreen extends StatefulWidget {
  const VCardGeneratorScreen({super.key});

  @override
  State<VCardGeneratorScreen> createState() => _VCardGeneratorScreenState();
}

class _VCardGeneratorScreenState extends State<VCardGeneratorScreen> {
  final _firstController = TextEditingController(text: 'Jane');
  final _lastController = TextEditingController(text: 'Doe');
  final _organizationController = TextEditingController(text: 'Dexor Labs');
  final _titleController = TextEditingController(text: 'Engineer');
  final _phoneController = TextEditingController(text: '+1 555 0100');
  final _emailController = TextEditingController(text: 'jane@example.com');
  final _websiteController = TextEditingController(text: 'https://example.com');
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _firstController.dispose();
    _lastController.dispose();
    _organizationController.dispose();
    _titleController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _websiteController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildVCard(
        VCardOptions(
          firstName: _firstController.text,
          lastName: _lastController.text,
          organization: _organizationController.text,
          jobTitle: _titleController.text,
          phone: _phoneController.text,
          email: _emailController.text,
          website: _websiteController.text,
          address: _addressController.text,
          notes: _notesController.text,
        ),
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('vCard Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Create a vCard 3.0 contact card with name, organization, phone, '
            'email, website, address, and notes for importing into contacts.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _firstController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'First name',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _lastController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Last name',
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
                  controller: _organizationController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Organization',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _titleController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Job title',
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
                  controller: _phoneController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Phone',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _emailController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _websiteController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Website',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Address',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Notes',
              helperText:
                  'Newlines allowed; commas and semicolons are escaped.',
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'vCard output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 10,
                    maxLines: 24,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
