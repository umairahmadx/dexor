import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SecurityTxtOptions {
  const SecurityTxtOptions({
    this.contact = 'mailto:security@example.com',
    this.expires = '2027-12-31',
    this.preferredLanguages = 'en',
    this.canonical = '',
    this.policy = '',
    this.acknowledgments = '',
    this.encryption = '',
    this.hiring = '',
  });

  final String contact;
  final String expires;
  final String preferredLanguages;
  final String canonical;
  final String policy;
  final String acknowledgments;
  final String encryption;
  final String hiring;
}

void _validateSingleLineUrl(
  String value,
  String label, {
  bool allowMailto = false,
}) {
  if (value.isEmpty) return;
  final isHttps = value.startsWith('https://') && value.length > 8;
  final isHttp = value.startsWith('http://') && value.length > 7;
  final isMailto =
      allowMailto && value.startsWith('mailto:') && value.length > 7;
  final validScheme = isHttps || isHttp || isMailto;
  if (!validScheme || RegExp(r'\s').hasMatch(value)) {
    final schemes = allowMailto
        ? 'mailto:, http://, or https://'
        : 'http:// or https://';
    throw ArgumentError(
      '$label must start with $schemes and contain no spaces.',
    );
  }
}

void _validateSecurityTxtExpiry(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) {
    throw ArgumentError('Expires must be a valid date in YYYY-MM-DD format.');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (year < 1 || year > 9999 || month < 1 || month > 12) {
    throw ArgumentError('Expires must be a valid date in YYYY-MM-DD format.');
  }
  final daysInMonth = DateTime.utc(year, month + 1, 0).day;
  if (day < 1 || day > daysInMonth) {
    throw ArgumentError('Expires must be a valid date in YYYY-MM-DD format.');
  }
}

void _validateLanguages(String value) {
  if (value.isEmpty) return;
  for (final rawLanguage in value.split(',')) {
    final language = rawLanguage.trim();
    if (language.isEmpty) {
      throw ArgumentError('Preferred languages must be comma-separated codes.');
    }
    if (!RegExp(r'^[A-Za-z]{2,3}(?:-[A-Za-z0-9]{2,8})*$').hasMatch(language)) {
      throw ArgumentError(
        'Invalid language code "$language". Use codes like en or en-US.',
      );
    }
  }
}

/// Builds an RFC 9116 `security.txt` file from the provided fields.
String buildSecurityTxt(SecurityTxtOptions options) {
  for (final entry in {
    'Contact': options.contact,
    'Expires': options.expires,
    'Preferred languages': options.preferredLanguages,
    'Canonical URL': options.canonical,
    'Policy URL': options.policy,
    'Acknowledgments URL': options.acknowledgments,
    'Encryption URL': options.encryption,
    'Hiring URL': options.hiring,
  }.entries) {
    if (entry.value.contains('\n') || entry.value.contains('\r')) {
      throw ArgumentError('${entry.key} must be a single line.');
    }
  }
  final contact = options.contact.trim();
  if (contact.isEmpty) {
    throw ArgumentError('Contact is required.');
  }
  _validateSingleLineUrl(contact, 'Contact', allowMailto: true);
  final expires = options.expires.trim();
  _validateSecurityTxtExpiry(expires);
  final languages = options.preferredLanguages
      .split(',')
      .map((language) => language.trim())
      .where((language) => language.isNotEmpty)
      .join(', ');
  _validateLanguages(languages);
  final canonical = options.canonical.trim();
  final policy = options.policy.trim();
  final acknowledgments = options.acknowledgments.trim();
  final encryption = options.encryption.trim();
  final hiring = options.hiring.trim();
  _validateSingleLineUrl(canonical, 'Canonical URL');
  _validateSingleLineUrl(policy, 'Policy URL');
  _validateSingleLineUrl(acknowledgments, 'Acknowledgments URL');
  _validateSingleLineUrl(encryption, 'Encryption URL');
  _validateSingleLineUrl(hiring, 'Hiring URL');
  final lines = <String>[
    'Contact: $contact',
    'Expires: $expires',
    if (languages.isNotEmpty) 'Preferred-Languages: $languages',
    if (canonical.isNotEmpty) 'Canonical: $canonical',
    if (policy.isNotEmpty) 'Policy: $policy',
    if (acknowledgments.isNotEmpty) 'Acknowledgments: $acknowledgments',
    if (hiring.isNotEmpty) 'Hiring: $hiring',
    if (encryption.isNotEmpty) 'Encryption: $encryption',
  ];
  return lines.join('\n');
}

class SecurityTxtScreen extends StatefulWidget {
  const SecurityTxtScreen({super.key});

  @override
  State<SecurityTxtScreen> createState() => _SecurityTxtScreenState();
}

class _SecurityTxtScreenState extends State<SecurityTxtScreen> {
  final _contactController = TextEditingController(
    text: 'mailto:security@example.com',
  );
  late final TextEditingController _expiresController;
  final _languagesController = TextEditingController(text: 'en');
  final _canonicalController = TextEditingController();
  final _policyController = TextEditingController();
  final _acknowledgmentsController = TextEditingController();
  final _encryptionController = TextEditingController();
  final _hiringController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final expiry = DateTime.now().toUtc().add(const Duration(days: 365));
    final year = expiry.year.toString().padLeft(4, '0');
    final month = expiry.month.toString().padLeft(2, '0');
    final day = expiry.day.toString().padLeft(2, '0');
    _expiresController = TextEditingController(text: '$year-$month-$day');
  }

  @override
  void dispose() {
    _contactController.dispose();
    _expiresController.dispose();
    _languagesController.dispose();
    _canonicalController.dispose();
    _policyController.dispose();
    _acknowledgmentsController.dispose();
    _encryptionController.dispose();
    _hiringController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var content = '';
    var error = '';
    try {
      content = buildSecurityTxt(
        SecurityTxtOptions(
          contact: _contactController.text,
          expires: _expiresController.text,
          preferredLanguages: _languagesController.text,
          canonical: _canonicalController.text,
          policy: _policyController.text,
          acknowledgments: _acknowledgmentsController.text,
          encryption: _encryptionController.text,
          hiring: _hiringController.text,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = content.isEmpty ? 0 : content.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Security.txt Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate an RFC 9116 security.txt file for vulnerability '
            'disclosure contacts, expiry, policy links, and acknowledgments.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _contactController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Contact',
              helperText: 'mailto:, http://, or https:// URL.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _expiresController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Expires',
              helperText: 'YYYY-MM-DD.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _languagesController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Preferred languages',
              helperText: 'Comma-separated language codes, e.g. en, de-DE.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _canonicalController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Canonical URL',
              hintText: 'https://example.com/.well-known/security.txt',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _policyController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Policy URL',
              hintText: 'https://example.com/security-policy',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _acknowledgmentsController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Acknowledgments URL',
              hintText: 'https://example.com/thanks',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _encryptionController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Encryption URL',
              hintText: 'https://example.com/pgp-key.txt',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _hiringController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Hiring URL',
              hintText: 'https://example.com/jobs',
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
                          'Security.txt file',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: content),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: content,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 8,
                    maxLines: 18,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              'RFC 9116',
              '$lineCount line(s)',
              'Save as /.well-known/security.txt',
            ],
          ),
        ],
      ),
    );
  }
}
