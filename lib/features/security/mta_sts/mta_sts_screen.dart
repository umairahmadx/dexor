import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class MtaStsPolicy {
  const MtaStsPolicy({
    required this.version,
    required this.mode,
    required this.maxAge,
    required this.mxPatterns,
    required this.warnings,
    required this.errors,
  });

  final String? version;
  final String? mode;
  final int? maxAge;
  final List<String> mxPatterns;
  final List<String> warnings;
  final List<String> errors;

  bool get isValid => errors.isEmpty;
  String get status => isValid ? 'Valid MTA-STS policy' : 'Invalid policy';

  String get mxLabel => mxPatterns.isEmpty ? '(none)' : mxPatterns.join(', ');
  String get maxAgeLabel => maxAge == null ? '(missing)' : '$maxAge seconds';
}

class MtaStsDnsRecord {
  const MtaStsDnsRecord({
    required this.version,
    required this.id,
    required this.warnings,
    required this.errors,
  });

  final String? version;
  final String? id;
  final List<String> warnings;
  final List<String> errors;

  bool get isValid => errors.isEmpty;
  String get status =>
      isValid ? 'Valid MTA-STS DNS record' : 'Invalid DNS record';
}

String? _mtaStsMxPatternError(String pattern) {
  if (pattern.isEmpty) return 'mx pattern must not be empty.';
  if (pattern == '*') {
    return 'mx pattern "*" must name a domain or use a wildcard like '
        '*.example.com.';
  }
  if (pattern.endsWith('.')) {
    return 'mx pattern "$pattern" must not end with a dot.';
  }
  var host = pattern;
  if (host.startsWith('*.')) {
    host = host.substring(2);
  } else if (host.contains('*')) {
    return 'mx pattern "$pattern" may only use a wildcard as the leftmost '
        'label.';
  }
  if (host.isEmpty ||
      host.startsWith('.') ||
      host.contains('..') ||
      host.endsWith('.')) {
    return 'mx pattern "$pattern" is not a valid domain name.';
  }
  if (host.length > 253) {
    return 'mx pattern "$pattern" exceeds 253 characters.';
  }
  final labels = host.split('.');
  if (labels.every((label) => RegExp(r'^\d+$').hasMatch(label))) {
    return 'mx pattern "$pattern" must be a hostname, not an IP address.';
  }
  for (final label in labels) {
    if (label.isEmpty || label.length > 63) {
      return 'mx pattern "$pattern" has an invalid label length.';
    }
    if (!RegExp(r'^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$').hasMatch(label)) {
      return 'mx pattern "$label" contains invalid characters or hyphens.';
    }
  }
  return null;
}

/// Parses and validates an MTA-STS policy file.
MtaStsPolicy parseMtaStsPolicy(String input) {
  if (input.length > 500000) {
    throw ArgumentError('MTA-STS policy must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final warnings = <String>[];
  final errors = <String>[];
  if (normalized.trim().isEmpty) {
    return const MtaStsPolicy(
      version: null,
      mode: null,
      maxAge: null,
      mxPatterns: [],
      warnings: [],
      errors: ['MTA-STS policy is required.'],
    );
  }
  String? version;
  String? mode;
  int? maxAge;
  final mxPatterns = <String>[];
  final seenMx = <String>{};
  var firstField = '';
  var versionSeen = false;
  var modeSeen = false;
  var maxAgeSeen = false;
  for (final rawLine in normalized.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final colon = line.indexOf(':');
    if (colon <= 0) {
      errors.add('Malformed policy line: "$line".');
      continue;
    }
    final key = line.substring(0, colon).trim().toLowerCase();
    final value = line.substring(colon + 1).trim();
    if (firstField.isEmpty) firstField = key;
    if (key != 'version' && key != 'mode' && key != 'mx' && key != 'max_age') {
      warnings.add('Unknown policy field "$key".');
      continue;
    }
    switch (key) {
      case 'version':
        if (versionSeen) {
          errors.add('Duplicate version field in MTA-STS policy.');
          continue;
        }
        versionSeen = true;
        version = value;
        if (value != 'STSv1') {
          errors.add('Unsupported MTA-STS version "$value" (expected STSv1).');
        }
      case 'mode':
        if (modeSeen) {
          errors.add('Duplicate mode field in MTA-STS policy.');
          continue;
        }
        modeSeen = true;
        final normalizedMode = value.toLowerCase();
        if (!const ['enforce', 'testing', 'none'].contains(normalizedMode)) {
          errors.add(
            'Invalid MTA-STS mode "$value" (expected enforce, testing, or '
            'none).',
          );
        } else {
          mode = normalizedMode;
        }
      case 'max_age':
        if (maxAgeSeen) {
          errors.add('Duplicate max_age field in MTA-STS policy.');
          continue;
        }
        maxAgeSeen = true;
        if (!RegExp(r'^\d+$').hasMatch(value)) {
          errors.add('max_age must be a non-negative integer.');
          continue;
        }
        final parsed = int.tryParse(value);
        if (parsed == null) {
          errors.add('max_age is too large.');
          continue;
        }
        maxAge = parsed;
        if (parsed < 86400) {
          warnings.add(
            'max_age $parsed is below the recommended minimum of 86400 '
            'seconds.',
          );
        } else if (parsed > 31557600) {
          warnings.add('max_age $parsed exceeds one year (31557600 seconds).');
        }
      case 'mx':
        if (value.isEmpty) {
          errors.add('mx pattern must not be empty.');
          continue;
        }
        final rawPattern = value.toLowerCase();
        if (value != rawPattern) {
          warnings.add('mx pattern "$value" should be lowercase.');
        }
        final patternError = _mtaStsMxPatternError(rawPattern);
        if (patternError != null) {
          errors.add(patternError);
          continue;
        }
        if (!seenMx.add(rawPattern)) {
          warnings.add('Duplicate mx pattern "$rawPattern" was ignored.');
          continue;
        }
        mxPatterns.add(rawPattern);
    }
  }
  if (version == null && !versionSeen) {
    errors.add('Policy is missing required version field.');
  } else if (versionSeen && firstField.isNotEmpty && firstField != 'version') {
    warnings.add('The version field should be the first line of the policy.');
  }
  if (!modeSeen) {
    errors.add('Policy is missing required mode field.');
  }
  if (!maxAgeSeen) {
    errors.add('Policy is missing required max_age field.');
  }
  if (mode != null && mode != 'none' && mxPatterns.isEmpty) {
    errors.add('Policy with mode "$mode" must include at least one mx field.');
  }
  if (mode == 'none' && mxPatterns.isNotEmpty) {
    warnings.add('mx patterns are ignored when mode is none.');
  }
  return MtaStsPolicy(
    version: version,
    mode: mode,
    maxAge: maxAge,
    mxPatterns: mxPatterns,
    warnings: warnings,
    errors: errors,
  );
}

/// Parses and validates an MTA-STS DNS TXT record (`v=STSv1; id=...`).
MtaStsDnsRecord parseMtaStsDnsRecord(String input) {
  if (input.length > 500000) {
    throw ArgumentError(
      'MTA-STS DNS record must be at most 500000 characters.',
    );
  }
  var text = input.trim();
  if (text.isEmpty) {
    return const MtaStsDnsRecord(
      version: null,
      id: null,
      warnings: [],
      errors: ['MTA-STS DNS record is required.'],
    );
  }
  if (text.length >= 2 && text.startsWith('"') && text.endsWith('"')) {
    text = text.substring(1, text.length - 1).trim();
  }
  final warnings = <String>[];
  final errors = <String>[];
  final tags = <String, String>{};
  for (final rawSegment in text.split(';')) {
    final segment = rawSegment.trim();
    if (segment.isEmpty) continue;
    final equals = segment.indexOf('=');
    if (equals <= 0) {
      errors.add('Malformed DNS tag segment: "$segment".');
      continue;
    }
    final tag = segment.substring(0, equals).trim().toLowerCase();
    final value = segment.substring(equals + 1).trim();
    if (tag.isEmpty) {
      errors.add('Malformed DNS tag segment: "$segment".');
      continue;
    }
    if (tag != 'v' && tag != 'id') {
      warnings.add('Unknown MTA-STS DNS tag "$tag".');
      continue;
    }
    if (tags.containsKey(tag)) {
      errors.add('Duplicate MTA-STS DNS tag "$tag".');
      continue;
    }
    tags[tag] = value;
  }
  final version = tags['v'];
  final id = tags['id'];
  if (!tags.containsKey('v')) {
    errors.add('MTA-STS DNS record is missing required v=STSv1 tag.');
  } else if (version != 'STSv1') {
    errors.add('Unsupported MTA-STS DNS version "$version" (expected STSv1).');
  }
  if (!tags.containsKey('id')) {
    errors.add('MTA-STS DNS record is missing required id tag.');
  } else if (!RegExp(r'^[A-Za-z0-9]{1,32}$').hasMatch(id ?? '')) {
    errors.add('MTA-STS id must be 1 to 32 alphanumeric characters.');
  }
  return MtaStsDnsRecord(
    version: version,
    id: id,
    warnings: warnings,
    errors: errors,
  );
}

String formatMtaStsPolicyReport(MtaStsPolicy policy) {
  return [
    'Type: MTA-STS policy file',
    'Status: ${policy.status}',
    'Version: ${policy.version ?? '(missing)'}',
    'Mode: ${policy.mode ?? '(missing)'}',
    'Max age: ${policy.maxAgeLabel}',
    'MX patterns: ${policy.mxLabel}',
    if (policy.warnings.isNotEmpty) 'Warnings: ${policy.warnings.join('; ')}',
    if (policy.errors.isNotEmpty) 'Errors: ${policy.errors.join('; ')}',
  ].join('\n');
}

String formatMtaStsDnsReport(MtaStsDnsRecord record) {
  return [
    'Type: MTA-STS DNS TXT record',
    'Status: ${record.status}',
    'Version: ${record.version ?? '(missing)'}',
    'ID: ${record.id ?? '(missing)'}',
    if (record.warnings.isNotEmpty) 'Warnings: ${record.warnings.join('; ')}',
    if (record.errors.isNotEmpty) 'Errors: ${record.errors.join('; ')}',
  ].join('\n');
}

const String _defaultMtaStsPolicy =
    'version: STSv1\n'
    'mode: enforce\n'
    'mx: mail.example.com\n'
    'mx: *.example.net\n'
    'max_age: 86400';

const String _defaultMtaStsDns = 'v=STSv1; id=20240101000000Z';

class MtaStsValidatorScreen extends StatefulWidget {
  const MtaStsValidatorScreen({super.key});

  @override
  State<MtaStsValidatorScreen> createState() => _MtaStsValidatorScreenState();
}

class _MtaStsValidatorScreenState extends State<MtaStsValidatorScreen> {
  final _controller = TextEditingController(text: _defaultMtaStsPolicy);
  String _mode = 'policy';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _switchMode(String mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      _controller.text = mode == 'policy'
          ? _defaultMtaStsPolicy
          : _defaultMtaStsDns;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    MtaStsPolicy? policy;
    MtaStsDnsRecord? record;
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        if (_mode == 'policy') {
          policy = parseMtaStsPolicy(_controller.text);
        } else {
          record = parseMtaStsDnsRecord(_controller.text);
        }
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final valid = _mode == 'policy'
        ? (policy?.isValid ?? false)
        : (record?.isValid ?? false);
    final status = _mode == 'policy'
        ? (policy?.status ?? '')
        : (record?.status ?? '');
    final warnings = _mode == 'policy'
        ? (policy?.warnings ?? const <String>[])
        : (record?.warnings ?? const <String>[]);
    final errors = _mode == 'policy'
        ? (policy?.errors ?? const <String>[])
        : (record?.errors ?? const <String>[]);
    final report = _mode == 'policy'
        ? (policy == null ? '' : formatMtaStsPolicyReport(policy))
        : (record == null ? '' : formatMtaStsDnsReport(record));
    return Scaffold(
      appBar: AppBar(title: const Text('MTA-STS Policy Validator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Validate an MTA-STS policy file or DNS TXT record, including '
            'version, mode, max_age, MX patterns, and id fields.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'policy', label: Text('Policy file')),
              ButtonSegment(value: 'dns', label: Text('DNS TXT record')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) => _switchMode(selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: _mode == 'policy'
                  ? 'MTA-STS policy file'
                  : 'MTA-STS DNS TXT record',
              alignLabelWithHint: true,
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'MTA-STS validation',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (policy != null || record != null) ...[
                    _detailRow(theme, 'Status', status, highlightError: !valid),
                    if (policy != null) ...[
                      _detailRow(
                        theme,
                        'Version',
                        policy.version ?? '(missing)',
                      ),
                      _detailRow(theme, 'Mode', policy.mode ?? '(missing)'),
                      _detailRow(theme, 'Max age', policy.maxAgeLabel),
                      _detailRow(theme, 'MX patterns', policy.mxLabel),
                    ],
                    if (record != null) ...[
                      _detailRow(
                        theme,
                        'Version',
                        record.version ?? '(missing)',
                      ),
                      _detailRow(theme, 'ID', record.id ?? '(missing)'),
                    ],
                    if (warnings.isNotEmpty)
                      _detailRow(theme, 'Warnings', warnings.join('\n')),
                    if (errors.isNotEmpty)
                      _detailRow(
                        theme,
                        'Errors',
                        errors.join('\n'),
                        highlightError: true,
                      ),
                  ] else
                    Text(
                      'Enter a policy file or DNS record to validate.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    ThemeData theme,
    String label,
    String value, {
    bool highlightError = false,
  }) {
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
                color: highlightError ? theme.colorScheme.error : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
