import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const opensslKeyTypes = <String>['rsa2048', 'rsa3072', 'rsa4096', 'ec256'];

const opensslKeyTypeLabels = <String, String>{
  'rsa2048': 'RSA 2048',
  'rsa3072': 'RSA 3072',
  'rsa4096': 'RSA 4096',
  'ec256': 'ECDSA P-256',
};

class OpensslCommandOptions {
  const OpensslCommandOptions({
    this.commonName = 'localhost',
    this.sanEntries = const [],
    this.includeSan = true,
    this.days = 365,
    this.keyType = 'rsa2048',
    this.keyFile = 'server.key',
    this.certFile = 'server.crt',
  });

  final String commonName;
  final List<String> sanEntries;
  final bool includeSan;
  final int days;
  final String keyType;
  final String keyFile;
  final String certFile;
}

String _shellQuoteOpensslArg(String value) {
  if (RegExp(r'^[A-Za-z0-9_@%+=:,./-]+$').hasMatch(value)) return value;
  return "'${value.replaceAll("'", "'\\''")}'";
}

bool _isIpv4(String value) {
  final parts = value.split('.');
  if (parts.length != 4) return false;
  for (final part in parts) {
    final number = int.tryParse(part);
    if (number == null || number < 0 || number > 255) return false;
  }
  return true;
}

List<String> _normalizeSanEntries(OpensslCommandOptions options) {
  final candidates = options.sanEntries
      .map((entry) => entry.trim())
      .where((entry) => entry.isNotEmpty)
      .toList(growable: false);
  final source = candidates.isEmpty ? [options.commonName.trim()] : candidates;
  if (source.length > 32) {
    throw ArgumentError(
      'Subject alternative names can contain at most 32 entries.',
    );
  }
  final seen = <String>{};
  final normalized = <String>[];
  for (final entry in source) {
    if (entry.length > 253 || !RegExp(r'^[A-Za-z0-9*._:-]+$').hasMatch(entry)) {
      throw ArgumentError(
        'Invalid subject alternative name "$entry". Use DNS names or IP addresses.',
      );
    }
    final lower = entry.toLowerCase();
    if (!seen.add(lower)) continue;
    if (entry.contains(':')) {
      normalized.add('IP:$entry');
    } else if (RegExp(r'^[0-9.]+$').hasMatch(entry)) {
      if (!_isIpv4(entry)) {
        throw ArgumentError('Invalid IP address "$entry".');
      }
      normalized.add('IP:$entry');
    } else {
      normalized.add('DNS:$entry');
    }
  }
  return normalized;
}

/// Builds a copy-ready OpenSSL self-signed certificate command.
String buildOpensslCommand(OpensslCommandOptions options) {
  final commonName = options.commonName.trim();
  if (commonName.isEmpty ||
      commonName.length > 253 ||
      !RegExp(r'^[A-Za-z0-9*._:-]+$').hasMatch(commonName)) {
    throw ArgumentError(
      'Common name must be a hostname with letters, digits, dots, *, underscores, and hyphens.',
    );
  }
  if (!opensslKeyTypes.contains(options.keyType)) {
    throw ArgumentError('Invalid key type "${options.keyType}".');
  }
  if (options.days < 1 || options.days > 3650) {
    throw ArgumentError('Valid days must be between 1 and 3650.');
  }
  for (final file in [options.keyFile, options.certFile]) {
    if (file.trim().isEmpty ||
        file.contains('\n') ||
        file.contains('\r') ||
        file.contains('\u0000')) {
      throw ArgumentError('Key and certificate filenames are required.');
    }
  }
  final sanList = options.includeSan ? _normalizeSanEntries(options) : null;
  final parts = <String>['openssl', 'req', '-x509', '-newkey'];
  if (options.keyType == 'ec256') {
    parts.add('ec');
    parts.addAll(['-pkeyopt', 'ec_paramgen_curve:prime256v1']);
  } else {
    final bits = options.keyType.replaceFirst('rsa', '');
    parts.add('rsa:$bits');
  }
  parts.addAll([
    '-sha256',
    '-nodes',
    '-days',
    '${options.days}',
    '-keyout',
    _shellQuoteOpensslArg(options.keyFile),
    '-out',
    _shellQuoteOpensslArg(options.certFile),
    '-subj',
    '"/CN=$commonName"',
  ]);
  if (sanList != null && sanList.isNotEmpty) {
    parts.addAll(['-addext', '"subjectAltName=${sanList.join(',')}"']);
  }
  return parts.join(' ');
}

class OpensslCommandScreen extends StatefulWidget {
  const OpensslCommandScreen({super.key});

  @override
  State<OpensslCommandScreen> createState() => _OpensslCommandScreenState();
}

class _OpensslCommandScreenState extends State<OpensslCommandScreen> {
  final _commonNameController = TextEditingController(text: 'localhost');
  final _sanController = TextEditingController(text: 'localhost, 127.0.0.1');
  final _daysController = TextEditingController(text: '365');
  final _keyFileController = TextEditingController(text: 'server.key');
  final _certFileController = TextEditingController(text: 'server.crt');
  String _keyType = 'rsa2048';
  bool _includeSan = true;

  @override
  void dispose() {
    _commonNameController.dispose();
    _sanController.dispose();
    _daysController.dispose();
    _keyFileController.dispose();
    _certFileController.dispose();
    super.dispose();
  }

  List<String> _parseSanEntries(String value) => value
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split(RegExp(r'[\n,]'))
      .map((entry) => entry.trim())
      .where((entry) => entry.isNotEmpty)
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = int.tryParse(_daysController.text.trim());
    var command = '';
    var error = '';
    if (days == null) {
      error = 'Valid days must be a whole number.';
    } else {
      try {
        command = buildOpensslCommand(
          OpensslCommandOptions(
            commonName: _commonNameController.text,
            sanEntries: _parseSanEntries(_sanController.text),
            includeSan: _includeSan,
            days: days,
            keyType: _keyType,
            keyFile: _keyFileController.text,
            certFile: _certFileController.text,
          ),
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('OpenSSL Command Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate an OpenSSL command for a self-signed TLS certificate '
            'with SAN entries, RSA or ECDSA keys, and custom validity.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _commonNameController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Common name',
              helperText:
                  'Hostname used for /CN, e.g. localhost or example.com.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _sanController,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            enabled: _includeSan,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Subject alternative names',
              hintText: 'example.com, www.example.com, 127.0.0.1',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include subjectAltName extension'),
            subtitle: const Text(
              'Adds DNS and IP entries required by modern browsers.',
            ),
            value: _includeSan,
            onChanged: (value) => setState(() => _includeSan = value),
          ),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _keyType,
            decoration: const InputDecoration(
              labelText: 'Key type',
              border: OutlineInputBorder(),
            ),
            items: opensslKeyTypes
                .map(
                  (type) => DropdownMenuItem(
                    value: type,
                    child: Text(opensslKeyTypeLabels[type]!),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _keyType = value ?? 'rsa2048'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _daysController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Valid days',
              helperText: '1–3650 days.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _keyFileController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Key file',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _certFileController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Certificate file',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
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
                          'OpenSSL command',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: command),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: command,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 6,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              opensslKeyTypeLabels[_keyType]!,
              '${days ?? '?'} day(s)',
              _includeSan ? 'SAN enabled' : 'SAN disabled',
            ],
          ),
        ],
      ),
    );
  }
}
