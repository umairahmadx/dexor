import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../encoding_tools/base32/base32_screen.dart' show base32Decode;

const _otpAlgorithms = {'SHA1', 'SHA256', 'SHA512'};

/// Builds a Key URI Format `otpauth://totp/...` provisioning URI.
String buildOtpAuthUri({
  String issuer = 'Dexor',
  String account = 'user@example.com',
  String secret = 'JBSWY3DPEHPK3PXP',
  String algorithm = 'SHA1',
  int digits = 6,
  int period = 30,
}) {
  if (issuer.length > 200) {
    throw ArgumentError('Issuer must be at most 200 characters.');
  }
  if (account.length > 200) {
    throw ArgumentError('Account must be at most 200 characters.');
  }
  final cleanIssuer = issuer.trim();
  final cleanAccount = account.trim();
  if (cleanIssuer.isEmpty) {
    throw ArgumentError('Issuer is required.');
  }
  if (cleanAccount.isEmpty) {
    throw ArgumentError('Account is required.');
  }
  if (cleanIssuer.contains('\n') ||
      cleanIssuer.contains('\r') ||
      cleanAccount.contains('\n') ||
      cleanAccount.contains('\r')) {
    throw const FormatException('Issuer and account must be single lines.');
  }
  final normalizedSecret = secret.toUpperCase().replaceAll(RegExp(r'\s+'), '');
  if (normalizedSecret.isEmpty) {
    throw ArgumentError('Base32 secret is required.');
  }
  if (normalizedSecret.length > 200) {
    throw ArgumentError('Base32 secret must be at most 200 characters.');
  }
  try {
    final bytes = base32Decode(normalizedSecret);
    if (bytes.isEmpty) {
      throw const FormatException('empty');
    }
  } on FormatException {
    throw const FormatException(
      'Secret must be valid Base32 using A–Z and 2–7.',
    );
  }
  final normalizedAlgorithm = algorithm.trim().toUpperCase();
  if (!_otpAlgorithms.contains(normalizedAlgorithm)) {
    throw ArgumentError('Algorithm must be SHA1, SHA256, or SHA512.');
  }
  if (digits != 6 && digits != 8) {
    throw ArgumentError('Digits must be 6 or 8.');
  }
  if (period < 15 || period > 120) {
    throw ArgumentError('Period must be between 15 and 120 seconds.');
  }
  final label =
      '${Uri.encodeComponent(cleanIssuer)}:${Uri.encodeComponent(cleanAccount)}';
  final parameters = <String, String>{
    'secret': normalizedSecret,
    'issuer': cleanIssuer,
    'algorithm': normalizedAlgorithm,
    'digits': '$digits',
    'period': '$period',
  };
  final query = parameters.entries
      .map(
        (entry) =>
            '${Uri.encodeComponent(entry.key)}=${Uri.encodeComponent(entry.value)}',
      )
      .join('&');
  return 'otpauth://totp/$label?$query';
}

class OtpAuthUriScreen extends StatefulWidget {
  const OtpAuthUriScreen({super.key});

  @override
  State<OtpAuthUriScreen> createState() => _OtpAuthUriScreenState();
}

class _OtpAuthUriScreenState extends State<OtpAuthUriScreen> {
  final _issuerController = TextEditingController(text: 'Dexor');
  final _accountController = TextEditingController(text: 'user@example.com');
  final _secretController = TextEditingController(text: 'JBSWY3DPEHPK3PXP');
  final _periodController = TextEditingController(text: '30');
  String _algorithm = 'SHA1';
  int _digits = 6;

  @override
  void dispose() {
    _issuerController.dispose();
    _accountController.dispose();
    _secretController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final period = int.tryParse(_periodController.text.trim());
    var output = '';
    var error = '';
    if (period == null) {
      error = 'Period must be a whole number of seconds.';
    } else {
      try {
        output = buildOtpAuthUri(
          issuer: _issuerController.text,
          account: _accountController.text,
          secret: _secretController.text,
          algorithm: _algorithm,
          digits: _digits,
          period: period,
        );
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('OTP Auth URI Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Build an otpauth://totp provisioning URI for authenticator apps '
            'from an issuer, account, Base32 secret, and TOTP parameters.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _issuerController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Issuer',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _accountController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Account',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _secretController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Base32 secret',
              helperText: 'Spaces and lowercase letters are normalized.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _algorithm,
                  decoration: const InputDecoration(
                    labelText: 'Algorithm',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'SHA1', child: Text('SHA1')),
                    DropdownMenuItem(value: 'SHA256', child: Text('SHA256')),
                    DropdownMenuItem(value: 'SHA512', child: Text('SHA512')),
                  ],
                  onChanged: (value) => setState(() {
                    _algorithm = value ?? 'SHA1';
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _digits,
                  decoration: const InputDecoration(
                    labelText: 'Digits',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 6, child: Text('6')),
                    DropdownMenuItem(value: 8, child: Text('8')),
                  ],
                  onChanged: (value) => setState(() {
                    _digits = value ?? 6;
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _periodController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Period (seconds)',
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
                          'otpauth URI',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(fontFamily: 'monospace'),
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
