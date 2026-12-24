import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class DkimRecord {
  const DkimRecord({
    required this.version,
    required this.keyType,
    required this.publicKey,
    required this.publicKeyBytes,
    required this.hashes,
    required this.serviceTypes,
    required this.flags,
    required this.notes,
    required this.warnings,
  });

  final String? version;
  final String keyType;
  final String publicKey;
  final List<int> publicKeyBytes;
  final List<String> hashes;
  final List<String> serviceTypes;
  final List<String> flags;
  final String? notes;
  final List<String> warnings;

  bool get isEmptyKey => publicKey.isEmpty;
  bool get isTesting => flags.contains('y');
  String get status {
    if (isEmptyKey) return 'Revoked / empty key';
    return warnings.isEmpty ? 'Valid DKIM key record' : 'Valid with warnings';
  }

  String get keySizeLabel =>
      isEmptyKey ? 'Revoked (empty)' : '${publicKeyBytes.length} bytes';
  String get hashLabel =>
      hashes.isEmpty ? 'Default (sha256)' : hashes.join(', ');
  String get serviceLabel =>
      serviceTypes.isEmpty ? '*' : serviceTypes.join(', ');
  String get flagsLabel => flags.isEmpty ? 'None' : flags.join(', ');
}

const Set<String> _knownDkimTags = {'v', 'k', 'p', 'h', 's', 't', 'n', 'g'};

/// Parses and validates a DKIM DNS TXT key record.
DkimRecord parseDkimRecord(String input) {
  if (input.length > 500000) {
    throw ArgumentError('DKIM record input must be at most 500000 characters.');
  }
  var text = input.trim();
  if (text.isEmpty) {
    throw const FormatException('Enter a DKIM DNS TXT record.');
  }
  if (text.length >= 2 && text.startsWith('"') && text.endsWith('"')) {
    text = text.substring(1, text.length - 1).trim();
  }
  final tags = <String, String>{};
  final order = <String>[];
  for (final rawSegment in text.split(';')) {
    final segment = rawSegment.trim();
    if (segment.isEmpty) continue;
    final equals = segment.indexOf('=');
    if (equals <= 0) {
      throw FormatException('Malformed DKIM tag segment: "$segment".');
    }
    final tag = segment.substring(0, equals).trim().toLowerCase();
    final value = segment.substring(equals + 1).trim();
    if (tag.isEmpty) {
      throw FormatException('Malformed DKIM tag segment: "$segment".');
    }
    if (tags.containsKey(tag)) {
      throw FormatException('Duplicate DKIM tag "$tag".');
    }
    tags[tag] = value;
    order.add(tag);
  }
  if (tags.isEmpty) {
    throw const FormatException('DKIM record contains no tags.');
  }
  if (!tags.containsKey('p')) {
    throw const FormatException(
      'DKIM record is missing required "p" public key tag.',
    );
  }
  final warnings = <String>[];
  final version = tags['v'];
  if (version != null && version != 'DKIM1') {
    throw FormatException(
      'Unsupported DKIM version "$version" (expected DKIM1).',
    );
  }
  if (version == null) {
    warnings.add('Missing v=DKIM1 tag.');
  } else if (order.first != 'v') {
    warnings.add('The v=DKIM1 tag should appear first.');
  }
  final keyTypeRaw = tags['k']?.trim().toLowerCase();
  final keyType = keyTypeRaw == null || keyTypeRaw.isEmpty ? 'rsa' : keyTypeRaw;
  if (keyType != 'rsa' && keyType != 'ed25519') {
    throw FormatException(
      'Unsupported DKIM key type "$keyType" (expected rsa or ed25519).',
    );
  }
  final publicKeyRaw = tags['p']!.replaceAll(RegExp(r'\s+'), '');
  var publicKeyBytes = const <int>[];
  if (publicKeyRaw.isEmpty) {
    warnings.add('Empty p= tag marks the public key as revoked.');
  } else {
    try {
      publicKeyBytes = base64.decode(base64.normalize(publicKeyRaw));
    } on FormatException {
      throw const FormatException('DKIM public key p= is not valid base64.');
    }
    if (keyType == 'ed25519' && publicKeyBytes.length != 32) {
      warnings.add('Ed25519 public key should be 32 bytes.');
    }
  }
  final hashes = <String>[];
  if (tags.containsKey('h')) {
    final tokens = tags['h']!
        .split(':')
        .map((token) => token.trim().toLowerCase())
        .where((token) => token.isNotEmpty)
        .toList();
    if (tokens.isEmpty) {
      throw const FormatException('DKIM h= hash list must not be empty.');
    }
    for (final token in tokens) {
      if (!const ['sha1', 'sha256', 'sha512'].contains(token)) {
        warnings.add('Unsupported hash algorithm "$token" in h=.');
      }
      if (!hashes.contains(token)) hashes.add(token);
    }
  } else {
    warnings.add('Missing h= tag; receivers assume sha256.');
  }
  var serviceTypes = <String>[];
  if (tags.containsKey('s')) {
    final tokens = tags['s']!
        .split(':')
        .map((token) => token.trim().toLowerCase())
        .where((token) => token.isNotEmpty)
        .toList();
    if (tokens.isEmpty) {
      throw const FormatException('DKIM s= service list must not be empty.');
    }
    for (final token in tokens) {
      if (token != 'email' && token != '*') {
        warnings.add('Unknown service type "$token" in s=.');
      }
      if (!serviceTypes.contains(token)) serviceTypes.add(token);
    }
  } else {
    serviceTypes = ['*'];
  }
  final flags = <String>[];
  if (tags.containsKey('t')) {
    final tokens = tags['t']!
        .split(':')
        .map((token) => token.trim().toLowerCase())
        .where((token) => token.isNotEmpty)
        .toList();
    for (final token in tokens) {
      if (token != 'y' && token != 's') {
        warnings.add('Unknown flag "$token" in t=.');
      }
      if (!flags.contains(token)) flags.add(token);
    }
  }
  final notesRaw = tags['n'];
  final notes = notesRaw == null || notesRaw.isEmpty ? null : notesRaw;
  for (final tag in tags.keys) {
    if (!_knownDkimTags.contains(tag)) {
      warnings.add('Unknown DKIM tag "$tag".');
    }
  }
  return DkimRecord(
    version: version,
    keyType: keyType,
    publicKey: publicKeyRaw,
    publicKeyBytes: publicKeyBytes,
    hashes: hashes,
    serviceTypes: serviceTypes,
    flags: flags,
    notes: notes,
    warnings: warnings,
  );
}

String formatDkimReport(DkimRecord record) {
  return [
    'Status: ${record.status}',
    'Version: ${record.version ?? '(missing)'}',
    'Key type: ${record.keyType}',
    'Public key: ${record.keySizeLabel}',
    'Hash algorithms: ${record.hashLabel}',
    'Service: ${record.serviceLabel}',
    'Flags: ${record.flagsLabel}',
    if (record.notes != null) 'Notes: ${record.notes}',
    if (record.warnings.isNotEmpty) 'Warnings: ${record.warnings.join('; ')}',
  ].join('\n');
}

const String _defaultDkimRecord =
    'v=DKIM1; k=rsa; p=AQAB; h=sha256:sha512; s=email; t=y; '
    'n=Example key';

class DkimValidatorScreen extends StatefulWidget {
  const DkimValidatorScreen({super.key});

  @override
  State<DkimValidatorScreen> createState() => _DkimValidatorScreenState();
}

class _DkimValidatorScreenState extends State<DkimValidatorScreen> {
  final _controller = TextEditingController(text: _defaultDkimRecord);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    DkimRecord? record;
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        record = parseDkimRecord(_controller.text);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final info = record;
    return Scaffold(
      appBar: AppBar(title: const Text('DKIM Record Validator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Validate a DKIM DNS TXT key record, inspect key type, hashes, '
            'service types, flags, and warnings.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'DKIM DNS TXT record',
              helperText: 'Semicolon-separated tags such as v=DKIM1; p=...',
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
                          'DKIM record details',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(
                        text: info == null ? '' : formatDkimReport(info),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (info != null) ...[
                    _detailRow(theme, 'Status', info.status),
                    _detailRow(theme, 'Version', info.version ?? '(missing)'),
                    _detailRow(theme, 'Key type', info.keyType),
                    _detailRow(theme, 'Public key', info.keySizeLabel),
                    _detailRow(theme, 'Hash algorithms', info.hashLabel),
                    _detailRow(theme, 'Service', info.serviceLabel),
                    _detailRow(theme, 'Flags', info.flagsLabel),
                    if (info.notes != null)
                      _detailRow(theme, 'Notes', info.notes!),
                    if (info.warnings.isNotEmpty)
                      _detailRow(theme, 'Warnings', info.warnings.join('\n')),
                  ] else
                    Text(
                      'Enter a DKIM record to validate.',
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

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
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
