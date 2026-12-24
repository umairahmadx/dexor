import 'package:flutter/material.dart';

class SpfTerm {
  const SpfTerm({
    required this.qualifier,
    required this.name,
    required this.value,
    required this.raw,
  });

  final String qualifier;
  final String name;
  final String value;
  final String raw;

  bool get isModifier => qualifier.isEmpty;
}

class SpfValidationResult {
  const SpfValidationResult({
    required this.terms,
    required this.lookupCount,
    required this.warnings,
    required this.errors,
  });

  final List<SpfTerm> terms;
  final int lookupCount;
  final List<String> warnings;
  final List<String> errors;

  bool get isValid => errors.isEmpty;
}

class DmarcTag {
  const DmarcTag({required this.name, required this.value});

  final String name;
  final String value;
}

class DmarcValidationResult {
  const DmarcValidationResult({
    required this.tags,
    required this.warnings,
    required this.errors,
  });

  final List<DmarcTag> tags;
  final List<String> warnings;
  final List<String> errors;

  bool get isValid => errors.isEmpty;

  String? valueOf(String name) {
    final lower = name.toLowerCase();
    for (final tag in tags) {
      if (tag.name == lower) return tag.value;
    }
    return null;
  }
}

bool _isValidIpv4(String input) {
  final parts = input.split('.');
  if (parts.length != 4) return false;
  for (final part in parts) {
    if (!RegExp(r'^(0|[1-9]\d{0,2})$').hasMatch(part)) return false;
    final value = int.tryParse(part);
    if (value == null || value < 0 || value > 255) return false;
  }
  return true;
}

bool _isValidIpv6(String input) {
  if (input.isEmpty || input.contains(':::')) return false;
  var work = input;
  if (work.contains('.')) {
    final lastColon = work.lastIndexOf(':');
    if (lastColon < 0) return false;
    final ipv4 = work.substring(lastColon + 1);
    if (!_isValidIpv4(ipv4)) return false;
    work = '${work.substring(0, lastColon + 1)}0:0';
  }
  if (work.startsWith(':') && !work.startsWith('::')) return false;
  if (work.endsWith(':') && !work.endsWith('::')) return false;
  final compressed = work.split('::');
  if (compressed.length > 2) return false;
  List<String> splitSide(String side) =>
      side.isEmpty ? <String>[] : side.split(':');
  final left = splitSide(compressed.first);
  final right = compressed.length == 2 ? splitSide(compressed[1]) : <String>[];
  for (final group in [...left, ...right]) {
    if (!RegExp(r'^[0-9A-Fa-f]{1,4}$').hasMatch(group)) return false;
  }
  final total = left.length + right.length;
  if (compressed.length == 2) {
    return total <= 7;
  }
  return total == 8;
}

void _validateSpfCidrList(String value, String mechanism, List<String> errors) {
  final parts = value.split('/').where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) {
    errors.add('SPF $mechanism mechanism has an incomplete CIDR suffix.');
    return;
  }
  if (parts.length > 2) {
    errors.add('SPF $mechanism mechanism has too many CIDR suffixes.');
    return;
  }
  final first = int.tryParse(parts.first);
  if (first == null || first < 0 || first > 32) {
    errors.add('Invalid IPv4 CIDR prefix in SPF $mechanism mechanism.');
    return;
  }
  if (parts.length == 2) {
    final second = int.tryParse(parts[1]);
    if (second == null || second < 0 || second > 128) {
      errors.add('Invalid IPv6 CIDR prefix in SPF $mechanism mechanism.');
    }
  }
}

void _validateSpfDomainCidr(
  String value,
  String mechanism,
  List<String> errors,
) {
  if (value.isEmpty) return;
  var cidrPart = '';
  if (value.startsWith('/')) {
    cidrPart = value;
  } else {
    final slash = value.indexOf('/');
    if (slash >= 0) {
      cidrPart = value.substring(slash);
    }
  }
  if (cidrPart.isNotEmpty) {
    _validateSpfCidrList(cidrPart, mechanism, errors);
  }
}

/// Parses and validates an SPF TXT record.
SpfValidationResult validateSpfRecord(String input) {
  if (input.length > 500000) {
    throw ArgumentError('SPF record must be at most 500000 characters.');
  }
  final normalized = input.replaceFirst('\uFEFF', '').trim();
  if (normalized.isEmpty) {
    return const SpfValidationResult(
      terms: [],
      lookupCount: 0,
      warnings: [],
      errors: ['SPF record is required.'],
    );
  }
  final tokens = normalized
      .split(RegExp(r'\s+'))
      .where((token) => token.isNotEmpty)
      .toList();
  if (tokens.isEmpty) {
    return const SpfValidationResult(
      terms: [],
      lookupCount: 0,
      warnings: [],
      errors: ['SPF record is required.'],
    );
  }
  final terms = <SpfTerm>[];
  final warnings = <String>[];
  final errors = <String>[];
  var lookupCount = 0;
  var versionCount = 0;

  for (var index = 0; index < tokens.length; index++) {
    final token = tokens[index];
    final lowerToken = token.toLowerCase();
    if (lowerToken == 'v=spf1') {
      versionCount++;
      if (index != 0) {
        // Duplicate versions are reported once after parsing.
      }
      continue;
    }
    if (index == 0) {
      if (lowerToken.startsWith('v=')) {
        errors.add('Unsupported SPF version token "$token".');
        continue;
      }
      errors.add('SPF record must start with v=spf1.');
    }
    if (lowerToken.startsWith('v=')) {
      errors.add('Unsupported SPF version token "$token".');
      continue;
    }
    final modifierMatch = RegExp(
      r'^([A-Za-z][A-Za-z0-9_.-]*)=(.*)$',
    ).firstMatch(token);
    if (modifierMatch != null) {
      final name = modifierMatch.group(1)!.toLowerCase();
      final value = modifierMatch.group(2)!.trim();
      if (name != 'redirect' && name != 'exp') {
        warnings.add('Unknown SPF modifier "$name" was ignored.');
        continue;
      }
      if (value.isEmpty) {
        errors.add('SPF modifier "$name" requires a domain.');
        continue;
      }
      if (name == 'redirect') lookupCount++;
      terms.add(SpfTerm(qualifier: '', name: name, value: value, raw: token));
      continue;
    }
    var qualifier = '+';
    var rest = token;
    if (rest.isNotEmpty && '+-~?'.contains(rest[0])) {
      qualifier = rest[0];
      rest = rest.substring(1);
    }
    if (rest.isEmpty) {
      errors.add('Malformed SPF term "$token".');
      continue;
    }
    final nameMatch = RegExp(r'^([A-Za-z][A-Za-z0-9]*)').firstMatch(rest);
    if (nameMatch == null) {
      errors.add('Malformed SPF term "$token".');
      continue;
    }
    final name = nameMatch.group(1)!.toLowerCase();
    final after = rest.substring(nameMatch.group(1)!.length);
    var value = '';
    if (after.isNotEmpty) {
      if (after.startsWith(':')) {
        value = after.substring(1);
      } else if (after.startsWith('/')) {
        value = after;
      } else {
        errors.add('Unexpected syntax in SPF term "$token".');
        continue;
      }
    }
    terms.add(
      SpfTerm(qualifier: qualifier, name: name, value: value, raw: token),
    );
    switch (name) {
      case 'all':
        if (after.isNotEmpty) {
          errors.add('SPF all mechanism does not accept an argument.');
        }
      case 'ip4':
        if (!after.startsWith(':') || value.isEmpty) {
          errors.add('SPF ip4 mechanism requires an IPv4 address.');
          break;
        }
        final slash4 = value.indexOf('/');
        final address4 = slash4 >= 0 ? value.substring(0, slash4) : value;
        final prefix4 = slash4 >= 0 ? value.substring(slash4 + 1) : '';
        if (!_isValidIpv4(address4)) {
          errors.add('Invalid IPv4 address "$address4" in SPF ip4 mechanism.');
        } else if (slash4 >= 0) {
          final prefix = int.tryParse(prefix4);
          if (prefix == null || prefix < 0 || prefix > 32) {
            errors.add('Invalid IPv4 CIDR prefix in SPF ip4 mechanism.');
          }
        }
      case 'ip6':
        if (!after.startsWith(':') || value.isEmpty) {
          errors.add('SPF ip6 mechanism requires an IPv6 address.');
          break;
        }
        final slash6 = value.indexOf('/');
        final address6 = slash6 >= 0 ? value.substring(0, slash6) : value;
        final prefix6 = slash6 >= 0 ? value.substring(slash6 + 1) : '';
        if (!_isValidIpv6(address6)) {
          errors.add('Invalid IPv6 address "$address6" in SPF ip6 mechanism.');
        } else if (slash6 >= 0) {
          final prefix = int.tryParse(prefix6);
          if (prefix == null || prefix < 0 || prefix > 128) {
            errors.add('Invalid IPv6 CIDR prefix in SPF ip6 mechanism.');
          }
        }
      case 'include':
        if (!after.startsWith(':') || value.isEmpty || value.startsWith('/')) {
          errors.add('SPF include mechanism requires a domain.');
          break;
        }
        lookupCount++;
      case 'a':
        lookupCount++;
        if (after.startsWith(':') && (value.isEmpty || value.startsWith('/'))) {
          errors.add('SPF a mechanism requires a domain after ":".');
        } else {
          _validateSpfDomainCidr(value, 'a', errors);
        }
      case 'mx':
        lookupCount++;
        if (after.startsWith(':') && (value.isEmpty || value.startsWith('/'))) {
          errors.add('SPF mx mechanism requires a domain after ":".');
        } else {
          _validateSpfDomainCidr(value, 'mx', errors);
        }
      case 'ptr':
        lookupCount++;
        if (value.startsWith('/')) {
          errors.add('SPF ptr mechanism does not support CIDR suffixes.');
        }
        warnings.add(
          'SPF ptr mechanism is deprecated; prefer a, mx, or include.',
        );
      case 'exists':
        if (!after.startsWith(':') || value.isEmpty || value.startsWith('/')) {
          errors.add('SPF exists mechanism requires a domain.');
          break;
        }
        lookupCount++;
      default:
        errors.add('Unknown SPF mechanism "$name".');
    }
  }

  if (versionCount == 0 &&
      !errors.any(
        (error) =>
            error.contains('version') ||
            error.contains('SPF record must start with'),
      )) {
    errors.add('SPF record must start with v=spf1.');
  }
  if (versionCount > 1) {
    errors.add('Multiple v=spf1 tokens found.');
  }
  final allTerms = terms.where((term) => term.name == 'all').toList();
  if (allTerms.length > 1) {
    errors.add('Multiple all mechanisms are not allowed.');
  }
  if (allTerms.length == 1 && terms.isNotEmpty) {
    final allIndex = terms.indexOf(allTerms.first);
    if (allIndex != terms.length - 1) {
      warnings.add('SPF all mechanism should be the final term.');
    }
  }
  final hasAll = allTerms.isNotEmpty;
  final hasRedirect = terms.any((term) => term.name == 'redirect');
  if (!hasAll && !hasRedirect) {
    warnings.add(
      'SPF record has no all or redirect mechanism; evaluation may not terminate.',
    );
  }
  if (hasAll && hasRedirect) {
    warnings.add(
      'SPF redirect modifier is ignored because an all mechanism exists.',
    );
  }
  if (lookupCount > 10) {
    errors.add('SPF record exceeds 10 DNS lookups (found $lookupCount).');
  }
  if (terms.isEmpty) {
    warnings.add('SPF record has no mechanisms.');
  }
  return SpfValidationResult(
    terms: List<SpfTerm>.unmodifiable(terms),
    lookupCount: lookupCount,
    warnings: List<String>.unmodifiable(warnings),
    errors: List<String>.unmodifiable(errors),
  );
}

bool _isValidDmarcReportUri(String uri) {
  return RegExp(
    r'^mailto:[^@\s,]+@[^@\s,]+\.[A-Za-z]{2,}(?:![0-9]+[kmgtKMGT]?)?$',
    caseSensitive: false,
  ).hasMatch(uri);
}

/// Parses and validates a DMARC DNS TXT record.
DmarcValidationResult validateDmarcRecord(String input) {
  if (input.length > 500000) {
    throw ArgumentError('DMARC record must be at most 500000 characters.');
  }
  final normalized = input.replaceFirst('\uFEFF', '').trim();
  if (normalized.isEmpty) {
    return const DmarcValidationResult(
      tags: [],
      warnings: [],
      errors: ['DMARC record is required.'],
    );
  }
  final segments = normalized
      .split(';')
      .map((segment) => segment.trim())
      .where((segment) => segment.isNotEmpty)
      .toList();
  if (segments.isEmpty) {
    return const DmarcValidationResult(
      tags: [],
      warnings: [],
      errors: ['DMARC record is required.'],
    );
  }
  final tags = <DmarcTag>[];
  final warnings = <String>[];
  final errors = <String>[];
  final seen = <String>{};
  final values = <String, String>{};

  for (final segment in segments) {
    final equals = segment.indexOf('=');
    if (equals <= 0) {
      errors.add('Malformed DMARC tag "$segment".');
      continue;
    }
    final rawName = segment.substring(0, equals).trim();
    final value = segment.substring(equals + 1).trim();
    if (!RegExp(r'^[A-Za-z][A-Za-z0-9_]*$').hasMatch(rawName)) {
      errors.add('Invalid DMARC tag name "$rawName".');
      continue;
    }
    final name = rawName.toLowerCase();
    if (!seen.add(name)) {
      errors.add('Duplicate DMARC tag "$name".');
      continue;
    }
    tags.add(DmarcTag(name: name, value: value));
    values[name] = value;
  }

  if (tags.isEmpty) {
    errors.add('DMARC record has no tags.');
  } else {
    final first = tags.first;
    if (first.name != 'v' || first.value.toUpperCase() != 'DMARC1') {
      errors.add('DMARC record must start with v=DMARC1.');
    }
  }
  final version = values['v'];
  if (version != null && version.toUpperCase() != 'DMARC1') {
    errors.add('DMARC version must be DMARC1.');
  }

  String? policy;
  final pValue = values['p'];
  if (pValue == null || pValue.isEmpty) {
    errors.add('DMARC record is missing required p tag.');
  } else {
    final lowerP = pValue.toLowerCase();
    if (!const {'none', 'quarantine', 'reject'}.contains(lowerP)) {
      errors.add('Invalid DMARC p value "$pValue".');
    } else {
      policy = lowerP;
    }
  }

  for (final name in ['sp', 'np']) {
    final value = values[name];
    if (value == null) continue;
    if (!const {'none', 'quarantine', 'reject'}.contains(value.toLowerCase())) {
      errors.add('Invalid DMARC $name value "$value".');
    }
  }

  for (final name in ['adkim', 'aspf']) {
    final value = values[name];
    if (value == null) continue;
    if (!const {'r', 's'}.contains(value.toLowerCase())) {
      errors.add('Invalid DMARC $name value "$value" (expected r or s).');
    }
  }

  final pctValue = values['pct'];
  if (pctValue != null) {
    final pct = int.tryParse(pctValue);
    if (pct == null || pct < 0 || pct > 100) {
      errors.add('Invalid DMARC pct value "$pctValue" (expected 0-100).');
    } else if (pct < 100 && policy != null && policy != 'none') {
      warnings.add(
        'DMARC pct is $pct; policy applies to only $pct% of messages.',
      );
    }
  }

  final riValue = values['ri'];
  if (riValue != null) {
    final ri = int.tryParse(riValue);
    if (ri == null || ri <= 0) {
      errors.add(
        'Invalid DMARC ri value "$riValue" (expected positive seconds).',
      );
    }
  }

  final foValue = values['fo'];
  if (foValue != null) {
    if (foValue.isEmpty) {
      errors.add('DMARC fo value must not be empty.');
    } else {
      for (final token in foValue.split(':')) {
        if (!const {'0', '1', 'd', 's'}.contains(token.toLowerCase())) {
          errors.add('Invalid DMARC fo value "$token".');
        }
      }
    }
  }

  for (final name in ['rua', 'ruf']) {
    final value = values[name];
    if (value == null) continue;
    if (value.isEmpty) {
      errors.add('DMARC $name must contain at least one mailto: URI.');
      continue;
    }
    for (final uri in value.split(',').map((part) => part.trim())) {
      if (!_isValidDmarcReportUri(uri)) {
        errors.add('Invalid DMARC $name URI "$uri".');
      }
    }
  }

  final rfValue = values['rf'];
  if (rfValue != null) {
    for (final token in rfValue.split(':')) {
      if (token.toLowerCase() != 'afrf') {
        warnings.add('Unknown DMARC rf format "$token".');
      }
    }
  }

  const knownTags = {
    'v',
    'p',
    'sp',
    'np',
    'pct',
    'rua',
    'ruf',
    'fo',
    'rf',
    'ri',
    'adkim',
    'aspf',
  };
  for (final tag in tags) {
    if (!knownTags.contains(tag.name)) {
      warnings.add('Unknown DMARC tag "${tag.name}" was ignored.');
    }
  }
  if ((policy == 'quarantine' || policy == 'reject') &&
      (values['rua'] == null || values['rua']!.isEmpty)) {
    warnings.add(
      'DMARC policy is enforcing but no rua aggregate report address is configured.',
    );
  }
  return DmarcValidationResult(
    tags: List<DmarcTag>.unmodifiable(tags),
    warnings: List<String>.unmodifiable(warnings),
    errors: List<String>.unmodifiable(errors),
  );
}

class SpfDmarcValidatorScreen extends StatefulWidget {
  const SpfDmarcValidatorScreen({super.key});

  @override
  State<SpfDmarcValidatorScreen> createState() =>
      _SpfDmarcValidatorScreenState();
}

class _SpfDmarcValidatorScreenState extends State<SpfDmarcValidatorScreen> {
  final _spfController = TextEditingController(
    text: 'v=spf1 ip4:192.0.2.0/24 include:_spf.example.com ~all',
  );
  final _dmarcController = TextEditingController(
    text:
        'v=DMARC1; p=quarantine; rua=mailto:dmarc@example.com; '
        'pct=100; adkim=s; aspf=r',
  );

  @override
  void dispose() {
    _spfController.dispose();
    _dmarcController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    SpfValidationResult? spf;
    DmarcValidationResult? dmarc;
    var error = '';
    try {
      spf = validateSpfRecord(_spfController.text);
      dmarc = validateDmarcRecord(_dmarcController.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('SPF & DMARC Validator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Validate SPF and DMARC TXT records offline, including '
            'mechanisms, DNS lookup limits, policy tags, and report URIs.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _spfController,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'SPF record',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          if (spf != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'SPF validation',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      spf.isValid ? 'Valid SPF record' : 'Invalid SPF record',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: spf.isValid ? null : theme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'DNS lookup mechanisms: ${spf.lookupCount} / 10',
                      style: theme.textTheme.bodySmall,
                    ),
                    if (spf.terms.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Terms: ${spf.terms.map((term) => term.raw).join(', ')}',
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                    ],
                    for (final message in spf.errors)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: SelectableText(
                          'error: $message',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ),
                    for (final message in spf.warnings)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: SelectableText(
                          'warning: $message',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _dmarcController,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'DMARC record',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          if (dmarc != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'DMARC validation',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      dmarc.isValid
                          ? 'Valid DMARC record'
                          : 'Invalid DMARC record',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: dmarc.isValid ? null : theme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (dmarc.tags.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Tags: ${dmarc.tags.map((tag) => '${tag.name}=${tag.value}').join('; ')}',
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                    ],
                    for (final message in dmarc.errors)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: SelectableText(
                          'error: $message',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ),
                    for (final message in dmarc.warnings)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: SelectableText(
                          'warning: $message',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
