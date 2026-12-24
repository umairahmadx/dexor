import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class CaaRecord {
  const CaaRecord({
    required this.flags,
    required this.tag,
    required this.value,
    required this.issuer,
    required this.parameters,
    required this.warnings,
    required this.errors,
  });

  final int? flags;
  final String? tag;
  final String value;
  final String? issuer;
  final Map<String, String> parameters;
  final List<String> warnings;
  final List<String> errors;

  bool get isValid => errors.isEmpty;
  bool get isCritical => flags != null && (flags! & 1) != 0;
  bool get hasReservedFlags => flags != null && (flags! & 0xFE) != 0;

  String get status {
    if (!isValid) return 'Invalid CAA record';
    return warnings.isEmpty
        ? 'Valid CAA record'
        : 'Valid CAA record with warnings';
  }

  String get flagsLabel {
    if (flags == null) return '(invalid)';
    final notes = <String>[];
    if (isCritical) notes.add('issuer critical');
    if (hasReservedFlags) notes.add('reserved bits set');
    if (notes.isEmpty) return '$flags (non-critical)';
    return '$flags (${notes.join(', ')})';
  }

  String get tagLabel => tag ?? '(missing)';
  String get valueLabel => value.isEmpty ? '(empty)' : value;
  String get issuerLabel => issuer == null
      ? '(none)'
      : (issuer!.isEmpty ? '(none - issuance disallowed)' : issuer!);

  String get parametersLabel {
    if (parameters.isEmpty) return 'None';
    return parameters.entries
        .map((entry) => '${entry.key}=${entry.value}')
        .join('; ');
  }
}

String? _caaDomainError(String domain) {
  if (domain.isEmpty) return 'CAA issuer domain must not be empty.';
  if (domain.endsWith('.')) {
    return 'CAA issuer "$domain" must not end with a dot.';
  }
  if (domain.contains('://') || domain.contains('/') || domain.contains(' ')) {
    return 'CAA issuer "$domain" must be a bare domain name.';
  }
  if (!domain.contains('.')) {
    return 'CAA issuer "$domain" must be a fully qualified domain name.';
  }
  if (domain.length > 253) {
    return 'CAA issuer "$domain" exceeds 253 characters.';
  }
  final labels = domain.split('.');
  if (labels.every((label) => RegExp(r'^\d+$').hasMatch(label))) {
    return 'CAA issuer "$domain" must be a hostname, not an IP address.';
  }
  for (final label in labels) {
    if (label.isEmpty || label.length > 63) {
      return 'CAA issuer "$domain" has an invalid label length.';
    }
    if (!RegExp(r'^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$').hasMatch(label)) {
      return 'CAA issuer label "$label" contains invalid characters.';
    }
  }
  return null;
}

String _unescapeCaaQuoted(String value) {
  final output = StringBuffer();
  var index = 0;
  while (index < value.length) {
    final char = value[index];
    if (char == '\\' && index + 1 < value.length) {
      output.write(value[index + 1]);
      index += 2;
    } else {
      output.write(char);
      index++;
    }
  }
  return output.toString();
}

/// Parses and validates a DNS CAA resource record value.
CaaRecord parseCaaRecord(String input) {
  if (input.length > 500000) {
    throw ArgumentError('CAA record must be at most 500000 characters.');
  }
  final text = input.trim();
  final warnings = <String>[];
  final errors = <String>[];
  if (text.isEmpty) {
    return const CaaRecord(
      flags: null,
      tag: null,
      value: '',
      issuer: null,
      parameters: {},
      warnings: [],
      errors: ['CAA record is required.'],
    );
  }
  var index = 0;
  String readToken() {
    while (index < text.length && RegExp(r'\s').hasMatch(text[index])) {
      index++;
    }
    final start = index;
    while (index < text.length && !RegExp(r'\s').hasMatch(text[index])) {
      index++;
    }
    return text.substring(start, index);
  }

  final flagsToken = readToken();
  final tagToken = readToken();
  final rest = text.substring(index).trim();

  int? flags;
  if (!RegExp(r'^\d+$').hasMatch(flagsToken)) {
    errors.add('CAA flags must be an integer from 0 to 255.');
  } else {
    final parsed = int.tryParse(flagsToken);
    if (parsed == null || parsed < 0 || parsed > 255) {
      errors.add('CAA flags must be between 0 and 255.');
    } else {
      flags = parsed;
      if ((parsed & 0xFE) != 0) {
        warnings.add('Reserved CAA flag bits are set in flags $parsed.');
      }
    }
  }

  String? tag;
  if (tagToken.isEmpty) {
    errors.add('CAA record is missing a tag.');
  } else {
    final lowerTag = tagToken.toLowerCase();
    if (!RegExp(r'^[a-z0-9]+$').hasMatch(lowerTag)) {
      errors.add('CAA tag "$tagToken" may contain only letters and digits.');
    } else {
      tag = lowerTag;
      if (tagToken != lowerTag) {
        warnings.add('CAA tag "$tagToken" should be lowercase.');
      }
    }
  }

  var value = '';
  if (rest.isEmpty) {
    errors.add('CAA record is missing a value.');
  } else if (rest.startsWith('"')) {
    if (rest.length < 2 || !rest.endsWith('"')) {
      errors.add('Unterminated quoted CAA value.');
      value = rest;
    } else {
      value = _unescapeCaaQuoted(rest.substring(1, rest.length - 1));
      if (value.trim().isEmpty) {
        errors.add('CAA value must not be empty.');
      }
    }
  } else {
    value = rest;
  }

  String? issuer;
  final parameters = <String, String>{};
  final knownTags = const {'issue', 'issuewild', 'issuemail', 'iodef'};
  if (tag != null && !knownTags.contains(tag)) {
    warnings.add('Unknown CAA tag "$tag".');
    if (flags != null && (flags & 1) != 0) {
      warnings.add(
        'Critical flag is set on unknown CAA tag "$tag"; CAs that do not '
        'understand it must refuse issuance.',
      );
    }
  } else if (tag != null && value.trim().isNotEmpty) {
    if (tag == 'issue' || tag == 'issuewild' || tag == 'issuemail') {
      final trimmedValue = value.trim();
      if (trimmedValue == ';') {
        issuer = '';
      } else {
        final segments = trimmedValue.split(';');
        final issuerRaw = segments.first.trim();
        if (issuerRaw.isEmpty) {
          errors.add(
            'CAA $tag value must include an issuer domain (or ";" to disallow '
            'issuance).',
          );
        } else {
          final issuerLower = issuerRaw.toLowerCase();
          if (issuerRaw != issuerLower) {
            warnings.add('CAA issuer "$issuerRaw" should be lowercase.');
          }
          final domainError = _caaDomainError(issuerLower);
          if (domainError != null) {
            errors.add(domainError);
          }
          issuer = issuerLower;
        }
        for (final rawParam in segments.skip(1)) {
          final segment = rawParam.trim();
          if (segment.isEmpty) continue;
          final equals = segment.indexOf('=');
          if (equals <= 0 || equals == segment.length - 1) {
            errors.add('Malformed CAA parameter "$segment".');
            continue;
          }
          final keyRaw = segment.substring(0, equals).trim();
          final paramValue = segment.substring(equals + 1).trim();
          final key = keyRaw.toLowerCase();
          if (!RegExp(r'^[a-z0-9-]+$').hasMatch(key)) {
            errors.add('Invalid CAA parameter name "$keyRaw".');
            continue;
          }
          if (keyRaw != key) {
            warnings.add('CAA parameter "$keyRaw" should be lowercase.');
          }
          if (paramValue.isEmpty) {
            errors.add('CAA parameter "$key" must have a value.');
            continue;
          }
          if (parameters.containsKey(key)) {
            errors.add('Duplicate CAA parameter "$key".');
            continue;
          }
          parameters[key] = paramValue;
          if (key == 'accounturi') {
            if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(paramValue)) {
              errors.add('CAA accounturi must be an absolute URI.');
            }
          } else if (key == 'validationmethods') {
            final methods = paramValue
                .split(',')
                .map((method) => method.trim().toLowerCase())
                .where((method) => method.isNotEmpty)
                .toList();
            if (methods.isEmpty) {
              errors.add(
                'CAA validationmethods must list at least one method.',
              );
            }
            for (final method in methods) {
              if (!RegExp(r'^[a-z0-9-]+$').hasMatch(method)) {
                errors.add('Invalid CAA validation method "$method".');
              }
            }
          } else {
            warnings.add('Unknown CAA parameter "$key".');
          }
        }
      }
    } else if (tag == 'iodef') {
      final trimmed = value.trim();
      if (!RegExp(
        r'^(mailto:|https?://)',
        caseSensitive: false,
      ).hasMatch(trimmed)) {
        errors.add('CAA iodef value must be a mailto:, http:, or https: URI.');
      } else if (trimmed.toLowerCase().startsWith('mailto:')) {
        final address = trimmed.substring(7);
        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)) {
          errors.add('CAA iodef mailto address "$address" is not valid.');
        }
      } else if (trimmed.contains(RegExp(r'\s'))) {
        errors.add('CAA iodef URL must not contain whitespace.');
      } else {
        final schemeEnd = trimmed.indexOf('://');
        final remainder = schemeEnd >= 0
            ? trimmed.substring(schemeEnd + 3)
            : '';
        final authority = remainder.split('/').first;
        if (authority.isEmpty) {
          errors.add('CAA iodef URL must include a host.');
        }
      }
    }
  }

  return CaaRecord(
    flags: flags,
    tag: tag,
    value: value,
    issuer: issuer,
    parameters: parameters,
    warnings: warnings,
    errors: errors,
  );
}

String formatCaaReport(CaaRecord record) {
  return [
    'Type: DNS CAA record',
    'Status: ${record.status}',
    'Flags: ${record.flagsLabel}',
    'Tag: ${record.tagLabel}',
    'Value: ${record.valueLabel}',
    'Issuer: ${record.issuerLabel}',
    'Parameters: ${record.parametersLabel}',
    if (record.warnings.isNotEmpty) 'Warnings: ${record.warnings.join('; ')}',
    if (record.errors.isNotEmpty) 'Errors: ${record.errors.join('; ')}',
  ].join('\n');
}

const String _defaultCaaRecord = '0 issue "letsencrypt.org"';

class CaaValidatorScreen extends StatefulWidget {
  const CaaValidatorScreen({super.key});

  @override
  State<CaaValidatorScreen> createState() => _CaaValidatorScreenState();
}

class _CaaValidatorScreenState extends State<CaaValidatorScreen> {
  final _controller = TextEditingController(text: _defaultCaaRecord);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    CaaRecord? record;
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        record = parseCaaRecord(_controller.text);
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final report = record == null ? '' : formatCaaReport(record);
    return Scaffold(
      appBar: AppBar(title: const Text('CAA Record Validator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Validate DNS Certification Authority Authorization records, '
            'including flags, tags, issuer domains, parameters, and iodef '
            'reporting URIs.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 3,
            maxLines: 7,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'CAA record',
              helperText:
                  'Examples: 0 issue "letsencrypt.org" or '
                  '0 iodef "mailto:security@example.com"',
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
                          'CAA record validation',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (record != null) ...[
                    _detailRow(
                      theme,
                      'Status',
                      record.status,
                      highlightError: !record.isValid,
                    ),
                    _detailRow(theme, 'Flags', record.flagsLabel),
                    _detailRow(theme, 'Tag', record.tagLabel),
                    _detailRow(theme, 'Value', record.valueLabel),
                    _detailRow(theme, 'Issuer', record.issuerLabel),
                    _detailRow(theme, 'Parameters', record.parametersLabel),
                    if (record.warnings.isNotEmpty)
                      _detailRow(theme, 'Warnings', record.warnings.join('\n')),
                    if (record.errors.isNotEmpty)
                      _detailRow(
                        theme,
                        'Errors',
                        record.errors.join('\n'),
                        highlightError: true,
                      ),
                  ] else
                    Text(
                      'Enter a CAA record to validate.',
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
            width: 120,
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
